from __future__ import annotations

import json
from pathlib import Path

from fastapi.testclient import TestClient
import httpx
from pydantic import SecretStr
import pytest
from sqlalchemy import select

from app.config import Settings
from app.db.backup import ORDERED_TABLE_NAMES
from app.db.base import Base, build_engine, create_session_factory
from app.db.models import (
    CommitmentGroup,
    CommitmentGroupMember,
    EmailOtpCode,
    GroupMistakeBounty,
    LocalAuthAccount,
    User,
    UserWallet,
)
from app.main import create_app
import app.routes.auth as auth_route_mod
from app.services.commitment_group_service import (
    CommitmentGroupError,
    CommitmentGroupService,
)
from app.services.gemini_service import GeminiService
from app.services.wallet_service import earn_wallet_reward


@pytest.mark.anyio
async def test_t176_grade_short_text_answer_uses_medium_thinking_and_strips_scratchpad() -> None:
    captured_requests: list[tuple[str, dict]] = []

    async def _handler(request: httpx.Request) -> httpx.Response:
        body = json.loads(request.content.decode('utf-8'))
        captured_requests.append((str(request.url.path), body))
        candidate_json = {
            '_reasoningScratchpad': 'Đổi 0,5 m = 50 cm, khớp đáp án chuẩn 50 cm.',
            'result': 'correct',
            'feedbackVi': 'Bạn quy đổi đơn vị chính xác!',
            'hintVi': None,
        }
        return httpx.Response(
            200,
            json={
                'candidates': [
                    {
                        'content': {
                            'parts': [{'text': json.dumps(candidate_json, ensure_ascii=False)}]
                        }
                    }
                ]
            },
        )

    cfg = Settings(
        _env_file=None,
        app_env='test',
        gemini_mock_mode=False,
        gemini_api_key=SecretStr('AQ.test-key-t176'),
        gemini_primary_model='gemini-3-flash-preview',
    )
    svc = GeminiService(cfg, transport=httpx.MockTransport(_handler))

    res, fb, hint = await svc.grade_short_text_answer(
        question_prompt='Biên độ tổng hợp của hai dao động là bao nhiêu?',
        accepted_answers=['50 cm', '0,5 m'],
        rubric_steps=['Áp dụng công thức tổng hợp dao động'],
        answer_value='0,5 m',
        reasoning_text='Tổng hợp hai dao động cùng pha',
        subject_code='VAT_LY',
        grade_level='Lớp 11',
    )
    assert res == 'correct'
    assert fb == 'Bạn quy đổi đơn vị chính xác!'
    assert hint is None
    assert len(captured_requests) == 1
    path, sent_body = captured_requests[0]
    assert 'gemini-3-flash-preview:generateContent' in path
    gen_cfg = sent_body['generationConfig']
    assert gen_cfg['thinkingConfig'] == {'thinkingLevel': 'medium'}
    assert gen_cfg['maxOutputTokens'] >= 2400


def test_t176_backup_table_coverage_and_delete_me_purges_email_otp(tmp_path: Path) -> None:
    assert set(ORDERED_TABLE_NAMES) == {t.name for t in Base.metadata.sorted_tables}
    assert len(ORDERED_TABLE_NAMES) == len(set(ORDERED_TABLE_NAMES))

    cfg = Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path / "t176_del.db"}',
        jwt_secret_key='t176-secret-key-for-testing-only-32bytes!',
    )
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    session_factory = create_session_factory(engine)
    app = create_app(cfg)

    with TestClient(app) as client:
        reg = client.post(
            '/v1/auth/register',
            json={
                'email': 'student.del@gmail.com',
                'password': 'SafePassword123!',
                'alias': 'Minh Khoa',
            },
        )
        assert reg.status_code in (200, 201), reg.text
        token = reg.json()['idToken']

        with session_factory() as db:
            otp_before = db.scalar(
                select(EmailOtpCode).where(EmailOtpCode.email == 'student.del@gmail.com')
            )
            assert otp_before is not None

        del_res = client.delete('/v1/me', headers={'Authorization': f'Bearer {token}'})
        assert del_res.status_code == 202, del_res.text

        with session_factory() as db:
            assert (
                db.scalar(select(EmailOtpCode).where(EmailOtpCode.email == 'student.del@gmail.com'))
                is None
            )
            assert (
                db.scalar(
                    select(LocalAuthAccount).where(
                        LocalAuthAccount.email == 'student.del@gmail.com'
                    )
                )
                is None
            )
    engine.dispose()


def test_t176_production_never_leaks_otp_and_google_oauth_blocks_pre_hijack(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    prod_cfg = Settings(
        _env_file=None,
        app_env='production',
        database_url=f'sqlite+pysqlite:///{tmp_path / "t176_prod.db"}',
        jwt_secret_key='t176-production-secret-key-at-least-32-bytes!!',
        email_verify_dns_mx=False,
        smtp_user='',
        smtp_password=SecretStr(''),
        resend_api_key=SecretStr(''),
    )
    prod_engine = build_engine(prod_cfg)
    Base.metadata.create_all(bind=prod_engine)
    prod_app = create_app(prod_cfg)

    with TestClient(prod_app) as client:
        reg_prod = client.post(
            '/v1/auth/register',
            json={
                'email': 'real.student@gmail.com',
                'password': 'StrongPassword123!',
                'alias': 'Bảo Trân',
            },
        )
        assert reg_prod.status_code in (200, 201), reg_prod.text
        prod_body = reg_prod.json()
        assert 'instantVerifyCode' not in prod_body
        assert 'devPreviewCode' not in prod_body
        assert prod_body['verificationSent'] is False
    prod_engine.dispose()

    # Pre-hijack defense test: attacker registers victim@gmail.com without verifying email,
    # then victim signs in with verified Google OAuth -> attacker password MUST no longer work!
    test_cfg = Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path / "t176_oauth.db"}',
        jwt_secret_key='t176-oauth-test-secret-key-at-least-32-bytes!!',
    )
    oauth_engine = build_engine(test_cfg)
    Base.metadata.create_all(bind=oauth_engine)
    oauth_app = create_app(test_cfg)

    monkeypatch.setattr(
        auth_route_mod,
        'verify_google_id_token',
        lambda raw_token, settings: {
            'sub': '109876543210987654321',
            'email': 'victim.owner@gmail.com',
            'name': 'Chủ Thật',
        },
    )

    with TestClient(oauth_app) as client:
        atk_reg = client.post(
            '/v1/auth/register',
            json={
                'email': 'victim.owner@gmail.com',
                'password': 'AttackerPassword999!',
                'alias': 'Kẻ Giả Mạo',
            },
        )
        assert atk_reg.status_code in (200, 201)

        goog_res = client.post(
            '/v1/auth/google',
            json={'id_token': 'mock-valid-google-id-token', 'alias': 'Chủ Thật'},
        )
        assert goog_res.status_code == 200, goog_res.text
        assert goog_res.json()['emailVerified'] is True

        atk_login = client.post(
            '/v1/auth/login',
            json={'email': 'victim.owner@gmail.com', 'password': 'AttackerPassword999!'},
        )
        assert atk_login.status_code == 401
    oauth_engine.dispose()


def test_t176_bounty_rescue_rejects_empty_canonical_short_answer_and_wallet_stage_reward(
    tmp_path: Path,
) -> None:
    cfg = Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path / "t176_bounty.db"}',
    )
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    sf = create_session_factory(engine)

    with sf() as db:
        u1 = User(id='u_author', auth_subject='sub_a', alias='An', grade_band='Lớp 12')
        u2 = User(id='u_rescuer', auth_subject='sub_r', alias='Bình', grade_band='Lớp 12')
        db.add_all([u1, u2, UserWallet(user_id='u_rescuer', coins=30)])
        db.flush()
        grp = CommitmentGroup(
            id='grp_t176',
            owner_id=u1.id,
            group_code='T176GR',
            name='Nhóm Toán 12',
        )
        db.add(grp)
        db.flush()
        db.add_all(
            [
                CommitmentGroupMember(
                    id='gm_1', group_id=grp.id, user_id=u1.id, role='owner', status='active'
                ),
                CommitmentGroupMember(
                    id='gm_2', group_id=grp.id, user_id=u2.id, role='member', status='active'
                ),
            ]
        )
        bounty = GroupMistakeBounty(
            id='bnt_empty_canon',
            group_id=grp.id,
            author_user_id=u1.id,
            subject_code='TOAN',
            question_id='q_sa_missing',
            prompt_excerpt='Tính cực trị hàm số',
            question_payload_json={
                'questionFormat': 'short_answer',
                'shortAnswerCanonical': '',
            },
            reward_coins=15,
            status='open',
        )
        db.add(bounty)
        db.commit()

        svc = CommitmentGroupService(db)
        with pytest.raises(CommitmentGroupError) as exc_info:
            svc.rescue_bounty(
                u2,
                grp.id,
                bounty.id,
                chosen_option_index=None,
                short_answer_text='bất kỳ chuỗi nào',
                explanation_vi='Đoán bừa',
            )
        assert exc_info.value.status_code == 422

        _, delta_s3 = earn_wallet_reward(
            db,
            user_id=u2.id,
            source_type='boss_victory',
            source_id='group_match_3_100',
            duration_minutes=3,
            idempotency_key='idem_boss_s3',
        )
        assert delta_s3 == 37

        _, delta_capped = earn_wallet_reward(
            db,
            user_id=u2.id,
            source_type='boss_victory',
            source_id='group_match_999_101',
            duration_minutes=999,
            idempotency_key='idem_boss_cap',
        )
        assert delta_capped == 65
    engine.dispose()

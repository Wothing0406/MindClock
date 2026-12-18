from __future__ import annotations

from datetime import datetime, timedelta, timezone
from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.db.models import User, UserWallet, XpLedger
from app.main import create_app
from app.services.progression import build_streak_snapshot


def test_t177_streak_snapshot_detects_4_emotional_states() -> None:
    tz = 'Asia/Ho_Chi_Minh'
    now = datetime(2026, 12, 18, 12, 0, tzinfo=timezone.utc)

    # 1. Cold start
    s_cold = build_streak_snapshot(
        xp_events=[],
        report_dates=[],
        time_zone=tz,
        now=now,
        shields_available=0,
    )
    assert s_cold['streakState'] == 'cold_start'
    assert s_cold['streak'] == 0

    # 2. Lit today (today + yesterday)
    s_lit = build_streak_snapshot(
        xp_events=[
            (now - timedelta(days=1), 'challenge_correct', 15),
            (now, 'challenge_correct', 15),
        ],
        report_dates=[],
        time_zone=tz,
        now=now,
        shields_available=1,
    )
    assert s_lit['streakState'] == 'lit_today'
    assert s_lit['streak'] == 2

    # 3. At risk today (yesterday + 2 days ago, today not done yet)
    s_risk = build_streak_snapshot(
        xp_events=[
            (now - timedelta(days=2), 'challenge_correct', 15),
            (now - timedelta(days=1), 'challenge_correct', 15),
        ],
        report_dates=[],
        time_zone=tz,
        now=now,
        shields_available=1,
    )
    assert s_risk['streakState'] == 'at_risk_today'
    assert s_risk['streak'] == 2

    # 4. Broken recoverable (had 3-day run ending 2 days ago, missed yesterday)
    s_broken = build_streak_snapshot(
        xp_events=[
            (now - timedelta(days=4), 'challenge_correct', 15),
            (now - timedelta(days=3), 'challenge_correct', 15),
            (now - timedelta(days=2), 'challenge_correct', 15),
        ],
        report_dates=[],
        time_zone=tz,
        now=now,
        shields_available=1,
    )
    assert s_broken['streakState'] == 'broken_recoverable'
    assert s_broken['lostStreakDays'] == 3
    assert s_broken['canBridgeYesterday'] is True
    assert s_broken['canRecoverWithShield'] is True
    assert s_broken['canRecoverWithQuest'] is True


def test_t177_recover_yesterday_streak_with_shield_and_quest_cooldown(tmp_path: Path) -> None:
    cfg = Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{(tmp_path / "t177_recover.db").as_posix()}',
        allow_dev_bearer=True,
        gemini_mock_mode=True,
        gemini_api_key=SecretStr('AQ.TEST'),
        jwt_secret_key='t177-streak-recovery-secret-key-32bytes!',
    )
    app = create_app(cfg)
    engine = build_engine(cfg)
    sf = create_session_factory(engine)

    with TestClient(app) as client:
        # User A recovers via Shield
        reg_a = client.post(
            '/v1/auth/register',
            json={
                'email': 'shield.t177@gmail.com',
                'password': 'SafePassword123!',
                'alias': 'Shield User',
            },
        )
        assert reg_a.status_code in (200, 201), reg_a.text
        headers_a = {'Authorization': f'Bearer {reg_a.json()["idToken"]}'}
        uid_a = reg_a.json()['uid']
        assert client.get('/v1/wallet', headers=headers_a).status_code == 200
        with sf() as db:
            u_a = db.query(User).filter(User.auth_subject == uid_a).one()
            w_a = db.get(UserWallet, u_a.id)
            assert w_a is not None
            w_a.streak_shields = 1
            now_utc = datetime.now(timezone.utc)
            db.add_all(
                [
                    XpLedger(
                        user_id=u_a.id,
                        source_type='alarm_session',
                        source_id='s_d3',
                        reason='challenge_correct',
                        delta=15,
                        created_at=now_utc - timedelta(days=3),
                    ),
                    XpLedger(
                        user_id=u_a.id,
                        source_type='alarm_session',
                        source_id='s_d2',
                        reason='challenge_correct',
                        delta=15,
                        created_at=now_utc - timedelta(days=2),
                    ),
                ]
            )
            db.commit()

        before = client.get('/v1/progress/summary', headers=headers_a).json()
        assert before['streakState'] == 'broken_recoverable'
        assert before['lostStreakDays'] == 2

        rec = client.post('/v1/streak/recover', headers=headers_a, json={'mode': 'shield'})
        assert rec.status_code == 200, rec.text
        rec_body = rec.json()
        assert rec_body['recovered'] is True
        assert rec_body['wallet']['streakShields'] == 0
        assert rec_body['progress']['streak'] == 3
        assert rec_body['progress']['streakState'] == 'at_risk_today'

        # Re-submitting recover when yesterday already bridged returns 409
        rec_dup = client.post('/v1/streak/recover', headers=headers_a, json={'mode': 'shield'})
        assert rec_dup.status_code == 409

        # User B recovers via 3-question quest (no shield needed)
        reg_b = client.post(
            '/v1/auth/register',
            json={
                'email': 'quest.t177@gmail.com',
                'password': 'SafePassword123!',
                'alias': 'Quest User',
            },
        )
        assert reg_b.status_code in (200, 201), reg_b.text
        headers_b = {'Authorization': f'Bearer {reg_b.json()["idToken"]}'}
        uid_b = reg_b.json()['uid']
        assert client.get('/v1/wallet', headers=headers_b).status_code == 200
        with sf() as db:
            u_b = db.query(User).filter(User.auth_subject == uid_b).one()
            now_utc = datetime.now(timezone.utc)
            db.add(
                XpLedger(
                    user_id=u_b.id,
                    source_type='alarm_session',
                    source_id='s_qb_d2',
                    reason='challenge_correct',
                    delta=15,
                    created_at=now_utc - timedelta(days=2),
                )
            )
            db.commit()

        # Submitting quest mode without questToken/answers must be rejected (422)
        rec_q_bypass = client.post('/v1/streak/recover', headers=headers_b, json={'mode': 'quest'})
        assert rec_q_bypass.status_code == 422

        # Start 3-question quest and submit verified answers
        quest_start = client.post('/v1/streak/recover-quest/start', headers=headers_b)
        assert quest_start.status_code == 200, quest_start.text
        quest_data = quest_start.json()
        assert len(quest_data['questions']) == 3

        from app.db.models import Question
        with sf() as db:
            q_ids = [q['questionId'] for q in quest_data['questions']]
            q_rows = {q.id: q for q in db.query(Question).filter(Question.id.in_(q_ids)).all()}
        answers = []
        for q_item in quest_data['questions']:
            q_row = q_rows[q_item['questionId']]
            spec = q_row.answer_spec_json or {}
            if 'correctOptionIndex' in spec:
                ans_val = str(spec['correctOptionIndex'])
            else:
                ans_val = str((spec.get('accepted') or [''])[0])
            answers.append({'questionId': q_item['questionId'], 'answer': ans_val})

        rec_q = client.post(
            '/v1/streak/recover',
            headers=headers_b,
            json={
                'mode': 'quest',
                'questToken': quest_data['questToken'],
                'answers': answers,
            },
        )
        assert rec_q.status_code == 200, rec_q.text
        assert rec_q.json()['progress']['streak'] == 2
    engine.dispose()

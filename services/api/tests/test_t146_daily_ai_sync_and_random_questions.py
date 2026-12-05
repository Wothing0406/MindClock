from __future__ import annotations

from datetime import date
import json
from pathlib import Path

from fastapi.testclient import TestClient
import httpx

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.main import create_app
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.question_generator import (
    compute_challenge_difficulty_tier,
    pick_random_challenge_angle,
    sync_daily_curriculum_with_ai_if_needed,
)

FORBIDDEN_BLOOM_TAGS = ('Nhận biết', 'Thông hiểu', 'Vận dụng', 'Vận dụng cao')


def _settings(tmp_path: Path, *, mock: bool = True) -> Settings:
    return Settings(
        app_env='test',
        database_url=f'sqlite:///{tmp_path / "t146.db"}',
        allow_dev_bearer=True,
        gemini_mock_mode=mock,
        gemini_api_key='AQ.TEST_KEY_REDACTED',
        jwt_secret_key='t146-secret-key-for-testing-only-32bytes!',
    )


def test_daily_curriculum_sync_calls_ai_strictly_once_per_day(tmp_path: Path) -> None:
    cfg = _settings(tmp_path, mock=False)
    app = create_app(cfg)
    ai_calls: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        ai_calls.append(request.url.path)
        body = json.dumps(
            {
                'confirmedWeekTopicTitleVi': 'Nguyên hàm & Tích phân thực tế (Tuần cập nhật AI)',
                'freshSubtopics': [
                    'Tính diện tích hình phẳng thực tế',
                    'Ứng dụng tích phân tính thể tích vật thể',
                    'Bài toán vận tốc – quãng đường',
                ],
                'trainingHintsVi': 'Ngẫu nhiên phối hợp nhiều bước tính và bẫy đơn vị thời gian.',
                'freshRealWorldContextVi': 'Mô hình tối ưu điện năng mặt trời tại Việt Nam 2026',
            },
            ensure_ascii=False,
        )
        return httpx.Response(
            200,
            json={'candidates': [{'content': {'parts': [{'text': body}]}}]},
        )

    with TestClient(app):
        engine = build_engine(cfg)
        session_factory = create_session_factory(engine)
        with session_factory() as db:
            store = FirestoreBankStore(db, settings=cfg)
            factory = lambda: httpx.Client(transport=httpx.MockTransport(handler))

            # Lần 1 ngày 2026-12-05 -> gọi AI đúng 1 lần
            first = sync_daily_curriculum_with_ai_if_needed(
                store,
                settings=cfg,
                subject='TOAN',
                grade='12',
                ref_date=date(2026, 12, 5),
                client_factory=factory,
            )
            # Lần 2 & 3 trong cùng ngày -> đọc cache ngày, KHÔNG gọi AI nữa
            second = sync_daily_curriculum_with_ai_if_needed(
                store,
                settings=cfg,
                subject='TOAN',
                grade='12',
                ref_date=date(2026, 12, 5),
                client_factory=factory,
            )
            third = sync_daily_curriculum_with_ai_if_needed(
                store,
                settings=cfg,
                subject='TOAN',
                grade='12',
                ref_date=date(2026, 12, 5),
                client_factory=factory,
            )
            assert len(ai_calls) == 1
            assert first['aiSynced'] is True
            assert second['confirmedWeekTopicTitleVi'] == first['confirmedWeekTopicTitleVi']
            assert third['docId'] == '2026-12-05_12_TOAN'

            # Sang ngày mới 2026-12-06 -> tự gọi lại AI đúng 1 lần mới
            next_day = sync_daily_curriculum_with_ai_if_needed(
                store,
                settings=cfg,
                subject='TOAN',
                grade='12',
                ref_date=date(2026, 12, 6),
                client_factory=factory,
            )
            assert len(ai_calls) == 2
            assert next_day['syncedDate'] == '2026-12-06'
            db.commit()
        engine.dispose()


def test_random_angles_and_zero_bloom_taxonomy_labels(tmp_path: Path) -> None:
    app = create_app(_settings(tmp_path, mock=True))
    with TestClient(app) as client:
        res = client.post(
            '/v1/exams/generate-practice',
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'questionCount': 6,
                'mcqOnly': True,
            },
        )
        assert res.status_code == 200
        data = res.json()
        assert len(data['questions']) == 6

        serialized = json.dumps(data, ensure_ascii=False)
        for bad in FORBIDDEN_BLOOM_TAGS:
            assert bad not in serialized, f'Vẫn còn nhãn "{bad}" trong JSON trả về'

        tier4 = compute_challenge_difficulty_tier(player_level=5, boss_level=4)
        for bad in FORBIDDEN_BLOOM_TAGS:
            assert bad not in tier4['labelVi']

        # Góc ra đề ngẫu nhiên có nhiều biến thể khác nhau
        angles = {pick_random_challenge_angle() for _ in range(25)}
        assert len(angles) >= 3

        # /v1/curriculum/memory trả về dailySync cùng metadata tuần học
        mem = client.get(
            '/v1/curriculum/memory',
            headers={'Authorization': 'Bearer dev:t146_u:hs12@mindclock.vn'},
        )
        assert mem.status_code == 200
        assert 'dailySync' in mem.json()

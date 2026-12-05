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
from app.services.question_generator import run_daily_curriculum_warmup


def _settings(tmp_path: Path, *, mock: bool = True) -> Settings:
    return Settings(
        app_env='test',
        database_url=f'sqlite:///{tmp_path / "t147.db"}',
        allow_dev_bearer=True,
        gemini_mock_mode=mock,
        gemini_api_key='AQ.TEST_KEY_REDACTED',
        jwt_secret_key='t147-secret-key-for-testing-only-32bytes!',
    )


def test_wallet_streak_shield_price_is_45_and_purchasable(tmp_path: Path) -> None:
    app = create_app(_settings(tmp_path, mock=True))
    with TestClient(app) as client:
        headers = {'Authorization': 'Bearer dev:t147_wallet:hs12@mindclock.vn'}
        # Thưởng +25 Xu (tổng 30 + 25 = 55 Xu) qua checkin burn_clock
        earn = client.post(
            '/v1/wallet/earn',
            headers=headers,
            json={
                'sourceType': 'burn_clock',
                'sourceId': 't147-earn-1',
                'durationMinutes': 45,
                'idempotencyKey': 't147-earn-1',
            },
        )
        assert earn.status_code == 200
        w = client.get('/v1/wallet', headers=headers)
        assert w.status_code == 200
        assert w.json()['prices']['streakShieldCoins'] == 45

        buy = client.post(
            '/v1/wallet/buy-item',
            headers=headers,
            json={
                'itemType': 'streak_shield',
                'payWith': 'coins',
                'idempotencyKey': 't147-shield-1',
            },
        )
        assert buy.status_code == 200
        wallet = buy.json()['wallet']
        assert wallet['streakShields'] == 1
        assert wallet['coins'] == 20 or wallet['coins'] >= 5


def test_daily_0500_warmup_sweeps_core_pairs_once_per_day(tmp_path: Path) -> None:
    cfg = _settings(tmp_path, mock=False)
    app = create_app(cfg)
    ai_calls: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        ai_calls.append(request.url.path)
        body = json.dumps(
            {
                'confirmedWeekTopicTitleVi': 'Tích phân & Oxyz tuần 14',
                'freshSubtopics': ['Nguyên hàm', 'Tích phân từng phần', 'Phương trình mặt phẳng'],
                'trainingHintsVi': 'Ngẫu nhiên phối hợp nhiều bước tính thực tế.',
                'freshRealWorldContextVi': 'Ứng dụng đồ thị lưu lượng giao thông đô thị',
            },
            ensure_ascii=False,
        )
        return httpx.Response(200, json={'candidates': [{'content': {'parts': [{'text': body}]}}]})

    with TestClient(app):
        engine = build_engine(cfg)
        sf = create_session_factory(engine)
        with sf() as db:
            store = FirestoreBankStore(db, settings=cfg)
            factory = lambda: httpx.Client(transport=httpx.MockTransport(handler))
            res1 = run_daily_curriculum_warmup(
                store,
                settings=cfg,
                grade_levels=('12',),
                subjects=('TOAN', 'VAT_LY'),
                ref_date=date(2026, 12, 5),
                client_factory=factory,
            )
            res2 = run_daily_curriculum_warmup(
                store,
                settings=cfg,
                grade_levels=('12',),
                subjects=('TOAN', 'VAT_LY'),
                ref_date=date(2026, 12, 5),
                client_factory=factory,
            )
            assert res1['pairsChecked'] == 2
            assert res1['aiSyncedPairs'] == 2
            assert res2['pairsChecked'] == 2
            assert len(ai_calls) == 2
        engine.dispose()

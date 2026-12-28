"""Tests for Alembic migration 0022 (rank_ledger, player_rank_projections, daily_quest_instances, fsrs6_card_states) and rank sync API."""

from pathlib import Path

from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from pydantic import SecretStr
import sqlalchemy as sa

from app.config import Settings
from app.main import create_app


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 'test_0022.db'
    return Settings(
        _env_file=None,
        app_env='test',
        local_dev_bearer_uid_fallback=True,
        gemini_mock_mode=True,
        database_url=f'sqlite:///{db_file.as_posix()}',
        gemini_api_key=SecretStr(''),
    )


def _hdrs(uid: str) -> dict[str, str]:
    return {'Authorization': f'Bearer dev:{uid}'}


def test_migration_0022_upgrade_downgrade_cycle(tmp_path: Path) -> None:
    db_file = tmp_path / 'alembic_0022.db'
    db_url = f'sqlite:///{db_file.as_posix()}'
    api_root = Path(__file__).resolve().parents[1]
    cfg = Config(str(api_root / 'alembic.ini'))
    cfg.set_main_option('script_location', str(api_root / 'alembic'))
    cfg.set_main_option('sqlalchemy.url', db_url)

    command.upgrade(cfg, 'head')
    engine = sa.create_engine(db_url)
    insp = sa.inspect(engine)
    for tbl in ('rank_ledger', 'player_rank_projections', 'daily_quest_instances', 'fsrs6_card_states'):
        assert insp.has_table(tbl), f'Missing table {tbl}'

    command.downgrade(cfg, '0021_study_sprints_and_alarm_sync')
    insp2 = sa.inspect(engine)
    for tbl in ('rank_ledger', 'player_rank_projections', 'daily_quest_instances', 'fsrs6_card_states'):
        assert not insp2.has_table(tbl), f'Table {tbl} should be dropped on downgrade'

    command.upgrade(cfg, 'head')
    insp3 = sa.inspect(engine)
    assert insp3.has_table('rank_ledger')
    engine.dispose()


def test_rank_ledger_sync_idempotency_and_ab_isolation(tmp_path: Path) -> None:
    app = create_app(_settings(tmp_path))
    batch = {
        'entries': [
            {
                'idempotencyKey': 'ev_toan_01',
                'subject': 'TOAN',
                'mode': 'quick_practice',
                'itemId': 'q_1',
                'tier': 2,
                'assisted': False,
                'rapidGuess': False,
                'correct': True,
                'elapsedMs': 9500,
                'deltaElo': 9,
                'eloAfter': 1009,
            },
            {
                'idempotencyKey': 'ev_toan_rapid',
                'subject': 'TOAN',
                'mode': 'quick_practice',
                'itemId': 'q_2',
                'tier': 2,
                'assisted': False,
                'rapidGuess': True,
                'correct': True,
                'elapsedMs': 900,
                'deltaElo': 15,
                'eloAfter': 1024,
            },
            {
                'idempotencyKey': 'ev_pvp_01',
                'subject': 'VAT_LY',
                'mode': 'team_pvp_2v2',
                'itemId': 'PVP-1234',
                'tier': 2,
                'assisted': False,
                'rapidGuess': False,
                'correct': True,
                'elapsedMs': 0,
                'deltaElo': 12,
                'eloAfter': 1012,
            },
        ]
    }
    with TestClient(app) as client:
        r1 = client.post('/v1/sync/rank-ledger', headers=_hdrs('student_a'), json=batch)
        assert r1.status_code == 200
        assert r1.json()['data'] == {'inserted': 3, 'skipped': 0}

        # Gửi lại cùng batch phải bỏ qua 100% (idempotent)
        r2 = client.post('/v1/sync/rank-ledger', headers=_hdrs('student_a'), json=batch)
        assert r2.status_code == 200
        assert r2.json()['data'] == {'inserted': 0, 'skipped': 3}

        sum_a = client.get('/v1/sync/rank-summary', headers=_hdrs('student_a')).json()['data']
        assert sum_a['pvpElo'] == 1012
        assert sum_a['masteryBySubject']['TOAN']['elo'] == 1009  # rapidGuess bị đóng băng delta = 0
        assert sum_a['masteryBySubject']['TOAN']['attempts'] == 1

        # Cô lập người dùng A/B
        sum_b = client.get('/v1/sync/rank-summary', headers=_hdrs('student_b')).json()['data']
        assert sum_b['pvpElo'] == 1000
        assert sum_b['masteryBySubject'] == {}


def test_daily_quests_sync_idempotent_claim_and_ab_isolation(tmp_path: Path) -> None:
    app = create_app(_settings(tmp_path))
    day = '2026-12-28'
    with TestClient(app) as client:
        g_a = client.get(f'/v1/sync/daily-quests?localDate={day}', headers=_hdrs('student_a'))
        assert g_a.status_code == 200
        qs_a = g_a.json()['data']['quests']
        assert {q['questId'] for q in qs_a} == {'practice_3', 'solo_focus', 'arena_match'}
        assert all(q['progress'] == 0 and not q['claimed'] for q in qs_a)

        # Chưa đủ tiến độ -> 400
        r_inc = client.post(
            '/v1/sync/daily-quests/claim',
            headers=_hdrs('student_a'),
            json={'localDate': day, 'questId': 'practice_3', 'progress': 2},
        )
        assert r_inc.status_code == 400

        # Quest lạ -> 404
        r_404 = client.post(
            '/v1/sync/daily-quests/claim',
            headers=_hdrs('student_a'),
            json={'localDate': day, 'questId': 'unknown_quest', 'progress': 1},
        )
        assert r_404.status_code == 404

        # Đủ tiến độ -> cộng 15 Xu (30 -> 45)
        r_ok = client.post(
            '/v1/sync/daily-quests/claim',
            headers=_hdrs('student_a'),
            json={'localDate': day, 'questId': 'practice_3', 'progress': 3},
        )
        assert r_ok.status_code == 200
        d1 = r_ok.json()['data']
        assert d1['claimed'] is True
        assert d1['alreadyClaimed'] is False
        assert d1['rewardCoins'] == 15
        assert d1['coins'] == 45

        # Claim lần 2 -> idempotent, không cộng trùng
        r_dup = client.post(
            '/v1/sync/daily-quests/claim',
            headers=_hdrs('student_a'),
            json={'localDate': day, 'questId': 'practice_3', 'progress': 3},
        )
        assert r_dup.status_code == 200
        d2 = r_dup.json()['data']
        assert d2['alreadyClaimed'] is True
        assert d2['rewardCoins'] == 0
        assert d2['coins'] == 45

        # User B hoàn toàn cô lập
        g_b = client.get(f'/v1/sync/daily-quests?localDate={day}', headers=_hdrs('student_b'))
        assert g_b.status_code == 200
        qs_b = {q['questId']: q for q in g_b.json()['data']['quests']}
        assert qs_b['practice_3']['progress'] == 0
        assert qs_b['practice_3']['claimed'] is False

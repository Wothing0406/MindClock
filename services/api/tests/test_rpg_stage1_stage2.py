"""Unit & API tests for MindClock Đấu Trường RPG Stage 1 & Stage 2 (T201–T205)."""

from __future__ import annotations

from pathlib import Path
import random

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.game.rpg_classes_and_items import (
    ITEM_ORDER,
    RPG_HERO_CLASSES,
    RPG_TACTICAL_ITEMS,
    compute_boss_hp_for_session,
    get_public_rpg_catalog,
    get_rpg_class_spec,
    roll_combo_reward_item,
)
from app.main import create_app
from app.services.boss_arena_service import THPT_SUBJECT_BOSS_ROSTER
from app.services.rpg_battle_arena_service import RPG_BATTLE_HUB, RpgArenaError


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 'rpg_stage12.db'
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


def _correct_payload(q: dict, *, elapsed_ms: int = 4_000, use_ultimate: bool = False) -> dict:
    fmt = str(q.get('questionFormat') or 'MULTIPLE_CHOICE').upper()
    body: dict = {'elapsedMs': elapsed_ms, 'useUltimate': use_ultimate}
    if fmt == 'MULTIPLE_CHOICE':
        body['selectedIndex'] = int(q['correctIndex'])
    elif fmt == 'TRUE_FALSE':
        body['tfChoices'] = [bool(st['isTrue']) for st in q['statements']]
    else:
        body['shortAnswerText'] = str(q['shortAnswer']['canonical'])
    return body


def _wrong_payload(q: dict) -> dict:
    fmt = str(q.get('questionFormat') or 'MULTIPLE_CHOICE').upper()
    if fmt == 'MULTIPLE_CHOICE':
        return {'selectedIndex': (int(q['correctIndex']) + 1) % 4, 'elapsedMs': 9_000}
    if fmt == 'TRUE_FALSE':
        return {'tfChoices': [not bool(st['isTrue']) for st in q['statements']], 'elapsedMs': 9_000}
    return {'shortAnswerText': '99999', 'elapsedMs': 9_000}


def test_t201_all_12_bosses_have_unique_bespoke_sprites() -> None:
    roster = list(THPT_SUBJECT_BOSS_ROSTER.values())
    assert len(roster) == 12
    sprites = [b['bossSpriteId'] for b in roster]
    assert len(set(sprites)) == 12
    for sid in sprites:
        assert sid.startswith('boss-'), f'Expected bespoke boss-* sprite, got {sid}'


def test_t204_classes_items_ranked_fairness_and_boss_hp_formula() -> None:
    catalog = get_public_rpg_catalog()
    assert {c['classId'] for c in catalog['classes']} == {'warrior', 'mage', 'archer', 'tank'}
    assert tuple(i['itemId'] for i in catalog['items']) == ITEM_ORDER
    assert RPG_TACTICAL_ITEMS['freeze']['allowedInRanked'] is False

    archer_pve = get_rpg_class_spec('archer', is_ranked=False)
    archer_ranked = get_rpg_class_spec('archer', is_ranked=True)
    assert archer_pve['speedBonusPvE'] is True
    assert archer_ranked['speedBonusPvE'] is False

    rng = random.Random(42)
    for _ in range(30):
        item = roll_combo_reward_item(is_ranked=True, rng=rng)
        assert item['itemId'] != 'freeze'

    # Classroom formula: N * Q * 30 clamped [10_000, 50_000]
    assert compute_boss_hp_for_session(player_count=30, question_count=15, mode='classroom') == 13_500
    assert compute_boss_hp_for_session(player_count=5, question_count=10, mode='classroom') == 10_000
    assert compute_boss_hp_for_session(player_count=100, question_count=30, mode='classroom') == 50_000
    assert compute_boss_hp_for_session(player_count=1, question_count=10, mode='solo') == 900
    assert set(RPG_HERO_CLASSES.keys()) == {'warrior', 'mage', 'archer', 'tank'}


def test_t202_t205_pin_lookup_combo_drop_items_posture_break_and_resurrect(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)

    with TestClient(app) as client:
        cat = client.get('/v1/rpg/catalog')
        assert cat.status_code == 200
        assert len(cat.json()['data']['classes']) == 4

        created = client.post(
            '/v1/rpg/raids',
            headers=_hdrs('t205_hero'),
            json={
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'bossLevel': 2,
                'mode': 'solo',
                'classId': 'archer',
                'questionCount': 10,
            },
        )
        assert created.status_code == 200
        raid = created.json()['data']
        pin = raid['pinCode']
        assert len(pin) == 6 and pin.isdigit()
        assert raid['members'][0]['classId'] == 'archer'
        assert raid['members'][0]['maxHp'] == 1000
        assert raid['members'][0]['maxMp'] == 300

        # Resolve by 6-digit PIN!
        by_pin = client.get(f'/v1/rpg/raids/{pin}', headers=_hdrs('t205_hero'))
        assert by_pin.status_code == 200
        assert by_pin.json()['data']['raidId'] == raid['raidId']

        started = client.post(f'/v1/rpg/raids/{pin}/start', headers=_hdrs('t205_hero'), json={})
        assert started.status_code == 200
        qs = started.json()['data']['questions']
        assert len(qs) >= 3
        assert all('correctIndex' not in q and 'shortAnswer' not in q and 'optionDiagnosticsVi' not in q for q in qs)

        # 3 consecutive fast correct hits -> item drop (Posture Break trimmed per product simplicity)
        dropped_any = None
        for i in range(3):
            q_now = client.get(f'/v1/rpg/raids/{pin}', headers=_hdrs('t205_hero')).json()['data']
            if q_now['status'] != 'IN_BATTLE':
                break
            idx = q_now['currentQuestionIndex']
            server_q = RPG_BATTLE_HUB.get_raid(pin).questions[idx]
            resp = client.post(
                f'/v1/rpg/raids/{pin}/answer',
                headers=_hdrs('t205_hero'),
                json=_correct_payload(server_q, elapsed_ms=3_000),
            )
            assert resp.status_code == 200
            out = resp.json()['turnOutcome']
            if out.get('itemDropped'):
                dropped_any = out['itemDropped']
        assert dropped_any is not None

        # Test Shield use + block wrong answer directly via hub for deterministic state
        session = RPG_BATTLE_HUB.get_raid(pin)
        if session.status == 'IN_BATTLE':
            m = next(iter(session.members.values()))
            m.inventory['shield'] = 1
            m.mp = max(m.mp, 100)
            hp_before = m.hp
            use_res = client.post(f'/v1/rpg/raids/{pin}/use-item', headers=_hdrs('t205_hero'), json={'itemId': 'shield'})
            assert use_res.status_code == 200
            assert use_res.json()['data']['effect']['itemId'] == 'shield'

            wrong_res = client.post(
                f'/v1/rpg/raids/{pin}/answer',
                headers=_hdrs('t205_hero'),
                json=_wrong_payload(session.questions[session.current_question_index]),
            )
            assert wrong_res.status_code == 200
            assert wrong_res.json()['turnOutcome']['shieldBlocked'] is True
            assert wrong_res.json()['raid']['members'][0]['hp'] == hp_before

            # Route /resurrect đã bị gỡ bỏ theo phạm vi tinh gọn
            rev_removed = client.post(f'/v1/rpg/raids/{pin}/resurrect', headers=_hdrs('t205_hero'))
            assert rev_removed.status_code in {404, 405}
        else:
            rev_removed = client.post(f'/v1/rpg/raids/{pin}/resurrect', headers=_hdrs('t205_hero'))
            assert rev_removed.status_code in {404, 405}


def test_shared_boss_balance_and_sympy_question_gate() -> None:
    from app.services.boss_arena_service import compute_shared_boss_hp, load_boss_balance_config
    from app.services.question_generator import verify_and_reconcile_question_payload

    cfg = load_boss_balance_config()
    assert cfg['baseHp'] == 160
    assert compute_shared_boss_hp(boss_level=1, player_level=1, party_size=1) == 160
    assert compute_shared_boss_hp(boss_level=1, player_level=1, party_size=2) == 240

    bad_item = {
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Tìm giá trị biểu thức sau đây khi rút gọn.',
        'shortAnswer': {'canonical': '2'},
        'solution': {'stepByStepVi': ['Bước 1: Giá trị bằng 2.']},
        'verifyEquation': {'lhs': 'x^2 - 1', 'rhs': 'x^2 + 1'},
    }
    ok_bad, reason_bad = verify_and_reconcile_question_payload(bad_item, subject_spec={'subject': 'TOAN'})
    assert not ok_bad and 'Kiểm chứng đại số thất bại' in reason_bad

    good_item = {
        'questionFormat': 'SHORT_ANSWER',
        'stem': 'Rút gọn hằng đẳng thức đáng nhớ.',
        'shortAnswer': {'canonical': '2'},
        'solution': {'stepByStepVi': ['Bước 1: Giá trị bằng 2.']},
        'verifyEquation': {'lhs': '(x - 1)*(x + 1)', 'rhs': 'x^2 - 1'},
    }
    ok_good, _ = verify_and_reconcile_question_payload(good_item, subject_spec={'subject': 'TOAN'})
    assert ok_good and good_item.get('sympyVerified') is True


def test_suggested_rivals_by_ability_and_arena_badges(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)

    with TestClient(app) as client:
        # 3 users opt-in with different grades/subjects
        for uid, alias, grade, subjs in [
            ('rv_me', 'An Nhiên', 'Lớp 12', ['TOAN']),
            ('rv_peer', 'Gia Huy', 'Lớp 12', ['TOAN']),
            ('rv_other', 'Bảo Trân', 'Lớp 10', ['TOAN']),
            ('rv_priv', 'Ẩn Danh', 'Lớp 12', ['TOAN']),
        ]:
            client.patch(
                '/v1/me',
                headers=_hdrs(uid),
                json={'alias': alias, 'gradeLevel': grade, 'selectedSubjects': subjs},
            )
            if uid != 'rv_priv':
                client.post(
                    '/v1/me/consent',
                    headers=_hdrs(uid),
                    json={'scope': 'weekly_leaderboard_opt_in', 'version': '2026-12', 'granted': True},
                )

        res = client.get('/v1/pvp/suggested-rivals?subject=TOAN&limit=5', headers=_hdrs('rv_me'))
        assert res.status_code == 200
        data = res.json()['data']
        aliases = [s['alias'] for s in data['suggestions']]
        assert 'Ẩn Danh' not in aliases
        assert 'An Nhiên' not in aliases
        assert aliases[0] == 'Gia Huy'  # same grade + closest ability score ranked first
        assert data['suggestions'][0]['suggestedGameModeVi'] == '1v1 Đấu trí'

        sc = client.get('/v1/profile/showcase', headers=_hdrs('rv_me'))
        assert sc.status_code == 200
        arena_badges = sc.json()['arenaBadges']
        assert len(arena_badges) == 4
        assert all('nameVi' in b and 'unlockRuleVi' in b and 'unlocked' in b for b in arena_badges)


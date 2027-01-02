from __future__ import annotations

import importlib.util
from pathlib import Path
import re

from fastapi.testclient import TestClient

from app.config import IosWebApiSettings
from app.main import create_ios_web_app
from app.services.adaptive_proxy_service import (
    THETA_DEFAULT,
    THETA_MAX,
    THETA_MIN,
    fsrs6_retrievability,
    shifted_logistic_probability,
    update_shifted_logistic_theta,
)

BANNED_JARGON_RE = re.compile(
    r'\b(api|llm|json|rag|elo|fsrs|prompt|token|debug|mock|fallback|schema|fine-tune|latex)\b',
    re.IGNORECASE,
)
COFFEE_RE = re.compile(
    r'(cà\s*phê|cafe|coffee|espresso|americano|latte|cappuccino|bạc\s*xỉu|cafein|caffeine)',
    re.IGNORECASE,
)


def _load_api_arbiter_module():
    import sys

    mod_name = 't222_npc_dialogue_arbiter'
    if mod_name in sys.modules:
        return sys.modules[mod_name]
    path = Path(__file__).resolve().parents[2] / 'api' / 'app' / 'services' / 'npc_dialogue_arbiter.py'
    spec = importlib.util.spec_from_file_location(mod_name, path)
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    sys.modules[mod_name] = mod
    spec.loader.exec_module(mod)
    return mod


def _make_client(tmp_path, name: str = 't222.db') -> TestClient:
    db_file = tmp_path / name
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        local_auth_jwt_secret='t222-secret-key-for-unit-tests-only-123456',
    )
    app = create_ios_web_app(cfg)
    return TestClient(app)


def _register_user(client: TestClient, email: str, alias: str) -> str:
    res = client.post(
        '/api/v1/auth/register',
        json={
            'email': email,
            'password': 'StrongPassword!123',
            'alias': alias,
            'gradeBand': 'Lớp 12',
            'selectedSubjects': ['TOAN', 'VAT_LY'],
        },
    )
    assert res.status_code == 201, res.text
    return res.json()['data']['idToken']


def _assert_no_jargon(obj, path: str = 'root') -> None:
    if isinstance(obj, str):
        hit = BANNED_JARGON_RE.search(obj)
        assert not hit, f'Found banned tech jargon "{hit.group(0)}" at {path}: {obj}'
    elif isinstance(obj, dict):
        for k, v in obj.items():
            # Only inspect user-facing string values
            if k in {'fsmState', 'fsmTransitionPath', 'reason', 'priorityKey', 'npcId', 'activeNpcId',
                     'requestedNpcId', 'redirectedToNpcId', 'deferredNpcIds', 'actionRoute', 'category',
                     'subjectCode', 'topicCode', 'linhHintMode', 'notificationId', 'createdAt', 'nextReviewAt'}:
                continue
            _assert_no_jargon(v, f'{path}.{k}')
    elif isinstance(obj, list):
        for idx, item in enumerate(obj):
            _assert_no_jargon(item, f'{path}[{idx}]')


def test_t222_npc_arbiter_roles_cooldowns_priority_and_circadian() -> None:
    mod = _load_api_arbiter_module()
    fake_clock = [100.0]
    arbiter = mod.NpcDialogueArbiter(time_fn=lambda: fake_clock[0])

    # Cooldown matrix matches spec
    assert mod.NPC_SPECS['khoi'].cooldown_seconds == 30.0
    assert mod.NPC_SPECS['linh'].cooldown_seconds == 10.0
    assert mod.NPC_SPECS['minh'].cooldown_seconds == 45.0
    assert mod.NPC_SPECS['bao'].cooldown_seconds == 25.0

    # Zero banned jargon in ALL offline pools
    for npc_id, spec in mod.NPC_SPECS.items():
        for pool_name, lines in spec.offline_pools.items():
            assert len(lines) >= 3, f'{npc_id}.{pool_name} needs >= 3 offline lines'
            for line in lines:
                assert not BANNED_JARGON_RE.search(line), f'Jargon in {npc_id}.{pool_name}: {line}'

    # First turn: IDLE -> GREETING -> ACTIVE_TURN -> FALLBACK_OFFLINE
    r1 = arbiter.request_turn(
        user_id='u1',
        npc_id='khoi',
        event_type='KHOI_PACE',
        trigger='greeting',
        local_hour=9,
    )
    assert r1['allowed'] is True
    assert r1['fsmTransitionPath'] == ['IDLE', 'GREETING', 'ACTIVE_TURN', 'FALLBACK_OFFLINE']
    assert r1['activeNpcId'] == 'khoi'

    # Lower-priority concurrent turn is blocked by single-speaker lock
    r_blocked = arbiter.request_turn(
        user_id='u1',
        npc_id='bao',
        event_type='BAO_STREAK',
        trigger='streak',
        local_hour=9,
    )
    assert r_blocked['allowed'] is False
    assert r_blocked['reason'] == 'turn_locked'
    assert r_blocked['activeNpcId'] == 'khoi'

    # Higher-priority SYSTEM_ALERT preempts active lock
    r_alert = arbiter.request_turn(
        user_id='u1',
        npc_id='linh',
        event_type='SYSTEM_ALERT',
        trigger='system_alert',
        local_hour=9,
    )
    assert r_alert['allowed'] is True
    assert r_alert['activeNpcId'] == 'linh'
    assert r_alert['priority'] == 100

    # After active turn expires, Khôi is still in 30s cooldown
    fake_clock[0] += 15.0
    r_cd = arbiter.request_turn(
        user_id='u1',
        npc_id='khoi',
        event_type='KHOI_PACE',
        trigger='pace',
        local_hour=9,
    )
    assert r_cd['allowed'] is False
    assert r_cd['reason'] == 'cooling_down'
    assert r_cd['fsmState'] == 'COOLING_DOWN'

    # Priority queue selects LINH_TUTOR (70) over MINH_BOSS (60), KHOI_PACE (50), BAO_STREAK (40)
    fake_clock[0] += 40.0
    r_queue = arbiter.request_turn(
        user_id='u1',
        candidate_events=[
            {'npcId': 'bao', 'eventType': 'BAO_STREAK', 'trigger': 'streak'},
            {'npcId': 'khoi', 'eventType': 'KHOI_PACE', 'trigger': 'pace'},
            {'npcId': 'minh', 'eventType': 'MINH_BOSS', 'trigger': 'boss'},
            {'npcId': 'linh', 'eventType': 'LINH_TUTOR', 'trigger': 'tutor'},
        ],
        local_hour=14,
    )
    assert r_queue['allowed'] is True
    assert r_queue['npcId'] == 'linh'
    assert set(r_queue['deferredNpcIds']) == {'bao', 'khoi', 'minh'}

    # Role boundary: Khôi redirects academic question to Linh
    fake_clock[0] += 60.0
    r_redirect = arbiter.request_turn(
        user_id='u1',
        npc_id='khoi',
        event_type='DIRECT_USER_REPLY',
        trigger='greeting',
        message='Giải giúp mình phương trình bậc hai và tính giá trị x',
        local_hour=15,
    )
    assert r_redirect['allowed'] is True
    assert r_redirect['redirectedToNpcId'] == 'linh'
    assert 'Linh' in r_redirect['lineVi']

    # Circadian guard: NEVER suggest coffee after 20:00 (even if AI candidate tries!)
    for hr in (20, 21, 22, 23, 0, 3):
        fake_clock[0] += 60.0
        r_late = arbiter.request_turn(
            user_id='u1',
            npc_id='khoi',
            event_type='DIRECT_USER_REPLY',
            trigger='drink',
            local_hour=hr,
            online_available=True,
            ai_candidate_line='Tối rồi uống một ly cà phê sữa đá cho tỉnh táo nhé!',
        )
        assert r_late['allowed'] is True
        assert r_late['circadianGuardActive'] is True
        assert not COFFEE_RE.search(r_late['lineVi']), f'Coffee leaked at hour {hr}: {r_late["lineVi"]}'

    # 5-message anti-repeat ring buffer
    seen: list[str] = []
    for i in range(4):
        fake_clock[0] += 60.0
        resp = arbiter.request_turn(
            user_id='u_repeat',
            npc_id='minh',
            event_type='DIRECT_USER_REPLY',
            trigger='boss',
            local_hour=10,
        )
        assert resp['allowed'] is True
        seen.append(resp['lineVi'])
    assert len(set(seen)) == 4, f'Expected 4 unique lines before wrap, got: {seen}'


def test_t222_adaptive_math_shifted_logistic_and_fsrs6() -> None:
    # Exact guessing floors g=0.25 (MCQ_4), g=0.50 (TRUE_FALSE), g=0.0 (SHORT_ANSWER)
    assert abs(shifted_logistic_probability(1000, 1000, 'MCQ_4') - 0.625) < 1e-6
    assert abs(shifted_logistic_probability(1000, 1000, 'TRUE_FALSE') - 0.75) < 1e-6
    assert abs(shifted_logistic_probability(1000, 1000, 'SHORT_ANSWER') - 0.50) < 1e-6

    # Extreme clamping [600, 2200]
    hi, _, _ = update_shifted_logistic_theta(
        theta=2195.0, difficulty=2200.0, is_correct=True, question_format='SHORT_ANSWER', response_ms=3000
    )
    lo, _, _ = update_shifted_logistic_theta(
        theta=605.0, difficulty=600.0, is_correct=False, question_format='SHORT_ANSWER', response_ms=20000
    )
    assert THETA_MIN <= lo <= THETA_DEFAULT <= hi <= THETA_MAX
    assert hi == THETA_MAX
    assert lo == THETA_MIN

    # FSRS-6 retrievability decays over time and hits 0.90 at t == S
    r0 = fsrs6_retrievability(0.0, 5.0)
    r_at_s = fsrs6_retrievability(5.0, 5.0)
    r_late = fsrs6_retrievability(20.0, 5.0)
    assert abs(r0 - 1.0) < 1e-6
    assert abs(r_at_s - 0.90) < 1e-3
    assert r_late < r_at_s < r0


def test_t222_ios_web_api_notifications_arbiter_and_adaptive(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        token_a = _register_user(client, 'student_a@example.com', 'An')
        token_b = _register_user(client, 'student_b@example.com', 'Bình')
        hdr_a = {'Authorization': f'Bearer {token_a}'}
        hdr_b = {'Authorization': f'Bearer {token_b}'}

        # 1. Notifications auto-seed on first fetch & are deduplicated
        n1 = client.get('/api/v1/notifications', headers=hdr_a)
        assert n1.status_code == 200, n1.text
        n1_data = n1.json()['data']
        assert len(n1_data['items']) == 5
        assert n1_data['unreadCount'] == 5
        assert {it['category'] for it in n1_data['items']} == {
            'alarm', 'study', 'group', 'achievement', 'sleep'
        }
        _assert_no_jargon(n1_data, 'notifications')

        # Second fetch does NOT duplicate seeded rows
        n2 = client.get('/api/v1/notifications', headers=hdr_a)
        assert n2.status_code == 200
        assert len(n2.json()['data']['items']) == 5

        target_id = n1_data['items'][0]['notificationId']
        # A/B isolation: User B cannot mark User A's notification read
        r_forbid = client.post(f'/api/v1/notifications/{target_id}/read', headers=hdr_b)
        assert r_forbid.status_code == 404

        # User A marks one read
        r_one = client.post(f'/api/v1/notifications/{target_id}/read', headers=hdr_a)
        assert r_one.status_code == 200
        assert r_one.json()['data']['notification']['isRead'] is True
        assert r_one.json()['data']['unreadCount'] == 4

        # User A marks all read
        r_all = client.post('/api/v1/notifications/read-all', headers=hdr_a)
        assert r_all.status_code == 200
        assert r_all.json()['data']['unreadCount'] == 0
        assert r_all.json()['data']['markedCount'] == 4

        # 2. NPC Arbiter endpoint on ios_web_api
        arb = client.post(
            '/api/v1/npc/arbiter/turn',
            headers=hdr_a,
            json={
                'npcId': 'khoi',
                'eventType': 'DIRECT_USER_REPLY',
                'trigger': 'drink',
                'localHour': 22,
            },
        )
        assert arb.status_code == 200, arb.text
        arb_data = arb.json()['data']
        assert arb_data['allowed'] is True
        assert arb_data['circadianGuardActive'] is True
        assert not COFFEE_RE.search(arb_data['lineVi'])
        _assert_no_jargon(arb_data, 'npc_arbiter')

        # 3. Standalone Adaptive Bridge profile & persistence
        p_init = client.get('/api/v1/adaptive/profile?subjectCode=TOAN&localHour=21', headers=hdr_a)
        assert p_init.status_code == 200, p_init.text
        init_data = p_init.json()['data']
        required_keys = {
            'overallMasteryPercent',
            'masteryBandVi',
            'challengeTier',
            'challengeLabelVi',
            'topics',
            'bossRecommendation',
            'linhHintMode',
            'khoiPaceTipVi',
            'suggestedDrinkVi',
        }
        assert required_keys.issubset(init_data.keys())
        assert 1 <= init_data['challengeTier'] <= 4
        assert not COFFEE_RE.search(init_data['suggestedDrinkVi'])
        _assert_no_jargon(init_data, 'adaptive_init')

        # Record 2 correct attempts and 1 wrong attempt on separate topics
        rec1 = client.post(
            '/api/v1/adaptive/record-attempt',
            headers=hdr_a,
            json={
                'subjectCode': 'TOAN',
                'topicCode': 'dao_ham',
                'topicLabelVi': 'Đạo hàm',
                'isCorrect': True,
                'questionDifficulty': 1100,
                'questionFormat': 'MCQ_4',
                'responseMs': 5000,
                'hintCount': 0,
                'localHour': 10,
            },
        )
        assert rec1.status_code == 200, rec1.text
        rec1_data = rec1.json()['data']
        assert rec1_data['recorded'] is True
        assert rec1_data['masteryPercent'] > init_data['overallMasteryPercent']

        rec2 = client.post(
            '/api/v1/adaptive/record-attempt',
            headers=hdr_a,
            json={
                'subjectCode': 'TOAN',
                'topicCode': 'hinh_khong_gian',
                'topicLabelVi': 'Hình không gian',
                'isCorrect': False,
                'questionDifficulty': 1000,
                'questionFormat': 'SHORT_ANSWER',
                'responseMs': 40000,
                'hintCount': 2,
                'localHour': 22,
            },
        )
        assert rec2.status_code == 200, rec2.text
        profile_a = rec2.json()['data']['profile']
        assert len(profile_a['topics']) == 2
        assert profile_a['bossRecommendation']['available'] is True
        assert profile_a['bossRecommendation']['topicCode'] == 'hinh_khong_gian'
        assert not COFFEE_RE.search(profile_a['suggestedDrinkVi'])
        _assert_no_jargon(profile_a, 'adaptive_after')

        # User B remains isolated with empty topics
        profile_b = client.get('/api/v1/adaptive/profile?subjectCode=TOAN', headers=hdr_b).json()['data']
        assert profile_b['topics'] == []

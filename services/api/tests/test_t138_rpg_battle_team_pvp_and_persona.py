"""Kiểm thử toàn diện T138:
1. Luồng Trận Đánh Boss Chuẩn Game RPG 16-Bit (Co-op Party 2–4 & Solo, Ready Gate, HP/MP, Combo, Crit, Ultimate, Boss Counterattack).
2. Chế độ Thách Thức & Đấu Nhóm Thời Gian Thực (`1v1`, `2v2`, `3v3` chung bộ đề QĐ 764, chấm Chính xác + Tốc độ, chia thưởng EXP/Xu/Vật phẩm).
3. Hệ thống Tính Cách NPC Sống Động (`Persona Engine` 4 nhóm tính cách x 4 ngữ cảnh động + tự nhớ chiến công hạ Boss).
"""

from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app
from app.services.npc_persona_engine import (
    ARCHETYPE_CHEERFUL,
    ARCHETYPE_GRUFF,
    ARCHETYPE_MASTER,
    ARCHETYPE_SCHOLAR,
    CONTEXT_CONSECUTIVE_WRONG,
    CONTEXT_INACTIVE_RETURN,
    CONTEXT_JUST_DEFEATED_BOSS,
    CONTEXT_LONG_WIN_STREAK,
    PlayerPersonaContext,
    build_contextual_opening_line,
    build_gemini_persona_prompt_block,
)
from app.services.rpg_battle_arena_service import RPG_BATTLE_HUB


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 't138_rpg_arena.db'
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite:///{db_file.as_posix()}',
        local_dev_bearer_uid_fallback=True,
        gemini_mock_mode=True,
        gemini_api_key=SecretStr(''),
    )


def _hdrs(uid: str) -> dict[str, str]:
    return {'Authorization': f'Bearer dev:{uid}'}


def _correct_payload_for_question(q: dict, *, elapsed_ms: int, use_ultimate: bool = False) -> dict:
    fmt = q['questionFormat']
    body: dict = {'elapsedMs': elapsed_ms, 'useUltimate': use_ultimate}
    if fmt == 'MULTIPLE_CHOICE':
        body['selectedIndex'] = int(q['correctIndex'])
    elif fmt == 'TRUE_FALSE':
        body['tfChoices'] = [bool(st['isTrue']) for st in q['statements']]
    else:
        body['shortAnswerText'] = str(q['shortAnswer']['canonical'])
    return body


def _wrong_payload_for_question(q: dict, *, elapsed_ms: int = 12_000) -> dict:
    fmt = q['questionFormat']
    body: dict = {'elapsedMs': elapsed_ms}
    if fmt == 'MULTIPLE_CHOICE':
        body['selectedIndex'] = (int(q['correctIndex']) + 1) % 4
    elif fmt == 'TRUE_FALSE':
        body['tfChoices'] = [not bool(st['isTrue']) for st in q['statements']]
    else:
        body['shortAnswerText'] = '-999'
    return body


def test_t138_coop_boss_raid_party_lobby_ready_crit_combo_and_counter(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)

    with TestClient(app) as client:
        # 1. Đội trưởng tạo phòng Co-op 3 người săn Boss Vật lí Cấp 3
        create_res = client.post(
            '/v1/rpg/raids',
            headers=_hdrs('u_leader'),
            json={
                'subjectCode': 'VAT_LY',
                'gradeLevel': 'Lớp 12',
                'bossLevel': 3,
                'mode': 'coop',
                'maxPartySize': 3,
                'heroId': 'an-nhien',
            },
        )
        assert create_res.status_code == 200
        raid = create_res.json()['data']
        room_code = raid['roomCode']
        assert raid['status'] == 'LOBBY'
        assert raid['boss']['subjectCode'] == 'VAT_LY'
        assert raid['boss']['personaArchetype'] == ARCHETYPE_GRUFF

        # 2. Hai đồng đội vào phòng bằng roomCode (#RAID-XXXX)
        j2 = client.post(f'/v1/rpg/raids/{room_code}/join', headers=_hdrs('u_ally2'), json={'heroId': 'gia-huy'})
        j3 = client.post(f'/v1/rpg/raids/{room_code}/join', headers=_hdrs('u_ally3'), json={'heroId': 'linh-ban-hoc'})
        assert j2.status_code == 200 and j3.status_code == 200
        assert len(j3.json()['members']) == 3
        assert j3.json()['allReady'] is False

        # Chưa bấm Ready đủ cả đội -> chặn xuất trận (409 PARTY_NOT_READY)
        early_start = client.post(f'/v1/rpg/raids/{room_code}/start', headers=_hdrs('u_leader'), json={})
        assert early_start.status_code == 409

        # 3. Cả 3 thành viên bấm Sẵn sàng -> Xuất trận vào màn chiến đấu chính thức!
        for uid in ('u_leader', 'u_ally2', 'u_ally3'):
            r_resp = client.post(f'/v1/rpg/raids/{room_code}/ready', headers=_hdrs(uid), json={'isReady': True})
            assert r_resp.status_code == 200

        start_res = client.post(f'/v1/rpg/raids/{room_code}/start', headers=_hdrs('u_leader'), json={})
        assert start_res.status_code == 200
        battle = start_res.json()['data']
        assert battle['status'] == 'IN_BATTLE'
        assert battle['allReady'] is True
        initial_boss_hp = battle['boss']['currentHp']
        assert initial_boss_hp > 100
        qs = battle['questions']
        assert len(qs) >= 4
        # Wire payload MUST redact answers while raid is active
        assert all('correctIndex' not in q and 'shortAnswer' not in q and 'optionDiagnosticsVi' not in q for q in qs)
        server_qs = RPG_BATTLE_HUB.get_raid(room_code).questions

        # 4. Thành viên 1 trả lời Đúng & Nhanh (5s <= 18s) -> Nổ ĐÒN CHÍ MẠNG (CRIT), Combo x1, MP tăng lên 65
        ans1 = client.post(
            f'/v1/rpg/raids/{room_code}/answer',
            headers=_hdrs('u_leader'),
            json=_correct_payload_for_question(server_qs[0], elapsed_ms=5_000),
        )
        assert ans1.status_code == 200
        out1 = ans1.json()['turnOutcome']
        raid1 = ans1.json()['raid']
        assert out1['isCorrect'] is True
        assert out1['isCrit'] is True
        assert out1['damageDealt'] > 0
        assert raid1['partyCombo'] == 1
        assert raid1['boss']['currentHp'] < initial_boss_hp
        leader_m = next(m for m in raid1['members'] if m['alias'])
        assert leader_m['mp'] == 65

        # 5. Thành viên 2 nối đòn Đúng & Nhanh -> Combo x2 (tăng sát thương theo chuỗi)
        ans2 = client.post(
            f'/v1/rpg/raids/{room_code}/answer',
            headers=_hdrs('u_ally2'),
            json=_correct_payload_for_question(server_qs[1], elapsed_ms=8_000),
        )
        assert ans2.status_code == 200
        assert ans2.json()['raid']['partyCombo'] == 2

        # 6. Thành viên 1 nạp đầy 100 MP rồi tung Tuyệt Kỹ Tổ Đội (Ultimate 2.0x)
        ans3 = client.post(
            f'/v1/rpg/raids/{room_code}/answer',
            headers=_hdrs('u_leader'),
            json=_correct_payload_for_question(server_qs[2], elapsed_ms=7_000),
        )
        assert ans3.status_code == 200
        ans_ult = client.post(
            f'/v1/rpg/raids/{room_code}/answer',
            headers=_hdrs('u_leader'),
            json=_correct_payload_for_question(server_qs[3], elapsed_ms=6_000, use_ultimate=True),
        )
        assert ans_ult.status_code == 200
        assert ans_ult.json()['turnOutcome']['isUltimate'] is True

        # 7. Thành viên 3 trả lời SAI -> Nếu Boss còn sống thì mất chuỗi Combo = 0 & Boss phản đòn trừ HP cả đội!
        if ans_ult.json()['raid']['status'] == 'IN_BATTLE':
            hp_before = [m['hp'] for m in ans_ult.json()['raid']['members']]
            next_q_idx = ans_ult.json()['raid']['currentQuestionIndex']
            ans_wrong = client.post(
                f'/v1/rpg/raids/{room_code}/answer',
                headers=_hdrs('u_ally3'),
                json=_wrong_payload_for_question(server_qs[next_q_idx]),
            )
            assert ans_wrong.status_code == 200
            out_w = ans_wrong.json()['turnOutcome']
            raid_w = ans_wrong.json()['raid']
            assert out_w['isCorrect'] is False
            assert out_w['bossCounterDamage'] > 0
            assert raid_w['partyCombo'] == 0
            hp_after = [m['hp'] for m in raid_w['members']]
            assert all(after < before for before, after in zip(hp_before, hp_after))


def test_t138_team_pvp_1v1_2v2_3v3_shared_exam_and_team_rewards(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)

    with TestClient(app) as client:
        # Tạo phòng Đấu Nhóm 2v2 môn Toán
        create_res = client.post(
            '/v1/rpg/team-pvp/matches',
            headers=_hdrs('p_alpha_1'),
            json={'formatMode': '2v2', 'subjectCode': 'TOAN', 'gradeLevel': 'Lớp 12'},
        )
        assert create_res.status_code == 200
        m_code = create_res.json()['matchCode']

        # Đủ 4 người chia đều 2 đội Alpha (2) vs Omega (2)
        client.post(f'/v1/rpg/team-pvp/matches/{m_code}/join', headers=_hdrs('p_alpha_2'), json={'preferredTeam': 'ALPHA'})
        client.post(f'/v1/rpg/team-pvp/matches/{m_code}/join', headers=_hdrs('p_omega_1'), json={'preferredTeam': 'OMEGA'})
        j4 = client.post(f'/v1/rpg/team-pvp/matches/{m_code}/join', headers=_hdrs('p_omega_2'), json={'preferredTeam': 'OMEGA'})
        assert j4.status_code == 200
        assert j4.json()['teamAlpha']['memberCount'] == 2
        assert j4.json()['teamOmega']['memberCount'] == 2

        # Khai cuộc -> Hai đội nhận CHUNG một bộ đề QĐ 764
        st_a = client.post(f'/v1/rpg/team-pvp/matches/{m_code}/start', headers=_hdrs('p_alpha_1'), json={}).json()
        st_o = client.get(f'/v1/rpg/team-pvp/matches/{m_code}', headers=_hdrs('p_omega_1')).json()
        assert [q['questionId'] for q in st_a['questions']] == [q['questionId'] for q in st_o['questions']]

        qs = st_a['questions']
        # Wire payload MUST redact answers while Team PvP match is not FINISHED
        assert all('correctIndex' not in q and 'shortAnswer' not in q and 'optionDiagnosticsVi' not in q for q in qs)
        server_qs = RPG_BATTLE_HUB.get_team_pvp_match(m_code).questions
        # Đội Alpha giải đúng hết; Đội Omega sai câu cuối -> Alpha thắng theo độ chính xác (accuracy-primary)
        for q_i, q in enumerate(server_qs):
            for uid in ('p_alpha_1', 'p_alpha_2'):
                p_body = _correct_payload_for_question(q, elapsed_ms=8_000)
                p_body['questionIndex'] = q_i
                p_body.pop('useUltimate', None)
                r = client.post(f'/v1/rpg/team-pvp/matches/{m_code}/submit', headers=_hdrs(uid), json=p_body)
                assert r.status_code == 200
            for uid in ('p_omega_1', 'p_omega_2'):
                if q_i == len(qs) - 1 and uid == 'p_omega_2':
                    p_body = _wrong_payload_for_question(q, elapsed_ms=4_000)  # Khoanh sai nhanh -> 0 speedBonus!
                else:
                    p_body = _correct_payload_for_question(q, elapsed_ms=32_000)
                    p_body.pop('useUltimate', None)
                p_body['questionIndex'] = q_i
                r = client.post(f'/v1/rpg/team-pvp/matches/{m_code}/submit', headers=_hdrs(uid), json=p_body)
                assert r.status_code == 200
                if q_i == len(qs) - 1 and uid == 'p_omega_2':
                    assert r.json()['submission']['speedBonusPoints'] == 0

        final_state = client.get(f'/v1/rpg/team-pvp/matches/{m_code}', headers=_hdrs('p_alpha_1')).json()
        assert final_state['status'] == 'FINISHED'
        assert final_state['winnerTeam'] == 'ALPHA'
        assert final_state['teamAlpha']['totalScore'] > final_state['teamOmega']['totalScore']
        assert len(final_state['rewardsByUser']) == 4
        assert all(rw['expGranted'] > 0 and rw['coinsGranted'] > 0 and 'itemReward' in rw for rw in final_state['rewardsByUser'].values())

        # Kiểm tra thể thức 1v1 và 3v3 autoFillBots khởi tạo mượt
        for fmt_mode, expected_sz in (('1v1', 1), ('3v3', 3)):
            r_fmt = client.post(
                '/v1/rpg/team-pvp/matches',
                headers=_hdrs(f'u_{fmt_mode}'),
                json={'formatMode': fmt_mode, 'subjectCode': 'TIN_HOC', 'autoFillBots': True},
            )
            assert r_fmt.status_code == 200
            assert r_fmt.json()['teamAlpha']['memberCount'] == expected_sz
            assert r_fmt.json()['teamOmega']['memberCount'] == expected_sz


def test_t138_persona_engine_4_archetypes_and_4_dynamic_contexts(tmp_path: Path) -> None:
    # 1. Xác minh đủ 4 nhóm tính cách đặc trưng & 4 ngữ cảnh biến thiên
    actors = [
        ('minh-barista', ARCHETYPE_CHEERFUL),
        ('bao-thach-thuc', ARCHETYPE_GRUFF),
        ('ong-hoa-ngu-van', ARCHETYPE_SCHOLAR),
        ('thay-kien-toan', ARCHETYPE_MASTER),
    ]
    contexts = [
        (PlayerPersonaContext(win_streak=6), CONTEXT_LONG_WIN_STREAK),
        (PlayerPersonaContext(consecutive_wrong=3), CONTEXT_CONSECUTIVE_WRONG),
        (PlayerPersonaContext(days_inactive=5), CONTEXT_INACTIVE_RETURN),
        (PlayerPersonaContext(just_defeated_boss_level=4), CONTEXT_JUST_DEFEATED_BOSS),
    ]

    forbidden_profanity = ('ngu', 'dốt', 'cút', 'vô dụng', 'rác rưởi')

    for actor_id, expected_arch in actors:
        seen_lines: set[str] = set()
        for ctx, expected_state in contexts:
            res = build_contextual_opening_line(actor_id, ctx)
            assert res['archetype'] == expected_arch
            assert res['contextState'] == expected_state
            line_lower = res['openingLineVi'].lower()
            assert not any(bad in line_lower for bad in forbidden_profanity)
            seen_lines.add(res['openingLineVi'])
            prompt_block = build_gemini_persona_prompt_block(actor_id, ctx)
            assert expected_arch in prompt_block
        # Cùng 1 NPC nhưng 4 ngữ cảnh khác nhau bắt buộc sinh ra 4 câu thoại hoàn toàn khác nhau!
        assert len(seen_lines) == 4

    # 2. Kiểm tra endpoint /v1/cafe/npc/ask phản hồi linh hoạt theo playerContext
    cfg = _settings(tmp_path)
    app = create_app(cfg)
    with TestClient(app) as client:
        resp_boss_win = client.post(
            '/v1/cafe/npc/ask',
            headers=_hdrs('u_persona'),
            json={
                'npcId': 'bao-thach-thuc',
                'questionText': 'Chào anh Bảo!',
                'gradeLevel': 'Lớp 12',
                'playerContext': {'justDefeatedBossLevel': 5},
            },
        )
        assert resp_boss_win.status_code == 200
        body_win = resp_boss_win.json()
        assert body_win['personaArchetype'] == ARCHETYPE_GRUFF
        assert body_win['contextState'] == CONTEXT_JUST_DEFEATED_BOSS
        assert 'Boss' in body_win['replyTextVi'] or 'cao thủ' in body_win['replyTextVi']

        resp_inactive = client.post(
            '/v1/cafe/npc/ask',
            headers=_hdrs('u_persona_2'),
            json={
                'npcId': 'minh-barista',
                'questionText': 'Chào quán nhé!',
                'gradeLevel': 'Lớp 12',
                'playerContext': {'daysInactive': 6},
            },
        )
        assert resp_inactive.status_code == 200
        body_inact = resp_inactive.json()
        assert body_inact['personaArchetype'] == ARCHETYPE_CHEERFUL
        assert body_inact['contextState'] == CONTEXT_INACTIVE_RETURN
        assert '6 ngày' in body_inact['replyTextVi']

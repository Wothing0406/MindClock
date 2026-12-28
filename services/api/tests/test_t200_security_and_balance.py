"""T200 security, answer-redaction, server-elapsed anti-spoof, and Docker balance config tests."""

from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.db.base import Base, build_engine
from app.main import create_app
from app.services import boss_arena_service
from app.services.rpg_battle_arena_service import RPG_BATTLE_HUB, _redact_question_for_wire


def _settings(tmp_path: Path, **overrides) -> Settings:
    db_file = tmp_path / 't200_security.db'
    return Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        local_dev_bearer_uid_fallback=True,
        gemini_mock_mode=True,
        gemini_api_key=SecretStr(''),
        **overrides,
    )


def _hdrs(uid: str) -> dict[str, str]:
    return {'Authorization': f'Bearer dev:{uid}'}


def _assert_question_redacted(q: dict) -> None:
    for forbidden in ('solution', 'correctIndex', 'shortAnswer', 'optionDiagnosticsVi'):
        assert forbidden not in q, f'Leaked {forbidden} in active wire payload'
    for st in q.get('statements') or []:
        assert 'isTrue' not in st, 'Leaked statements[].isTrue in active wire payload'


def test_boss_balance_config_lives_inside_api_package() -> None:
    cfg_path = boss_arena_service._BOSS_BALANCE_PATH
    assert cfg_path.is_file()
    assert 'services' in cfg_path.parts and 'app' in cfg_path.parts and 'data' in cfg_path.parts
    cfg = boss_arena_service.load_boss_balance_config()
    assert cfg['baseHp'] == 160
    repo_root = Path(__file__).resolve().parents[3]
    godot_cfg = repo_root / 'game_godot' / 'data' / 'boss_balance_config.json'
    assert godot_cfg.is_file()
    assert godot_cfg.read_bytes() == cfg_path.read_bytes()


def test_redact_question_preserves_statement_text_and_strips_secrets() -> None:
    redacted = _redact_question_for_wire(
        {
            'questionFormat': 'TRUE_FALSE',
            'stem': 'Kiểm tra mệnh đề',
            'correctIndex': 2,
            'shortAnswer': {'canonical': '5'},
            'optionDiagnosticsVi': ['a', 'b', 'c', 'd'],
            'solution': {'stepByStepVi': ['secret']},
            'statements': [
                {'key': 'a', 'text': 'Dạng text', 'isTrue': True, 'explanationVi': 'secret'},
                {'key': 'b', 'textVi': 'Dạng textVi', 'isTrue': False, 'explanationVi': 'secret'},
            ],
        }
    )
    _assert_question_redacted(redacted)
    assert redacted['statements'] == [
        {'key': 'a', 'text': 'Dạng text'},
        {'key': 'b', 'textVi': 'Dạng textVi'},
    ]


def test_raid_and_pvp_membership_redaction_ranked_and_server_elapsed(tmp_path: Path) -> None:
    cfg = _settings(tmp_path)
    app = create_app(cfg)

    with TestClient(app) as client:
        # 1. Raid LOBBY redaction & outsider 403 NOT_IN_ROOM
        r_create = client.post(
            '/v1/rpg/raids',
            headers=_hdrs('raid_host'),
            json={'subjectCode': 'TOAN', 'gradeLevel': 'Lớp 12', 'mode': 'solo'},
        )
        assert r_create.status_code == 200
        raid_code = r_create.json()['roomCode']
        # Confirm LOBBY wire payload redacts answers even if questions exist
        raid_sess = RPG_BATTLE_HUB.get_raid(raid_code)
        raid_sess.questions = [
            {
                'questionId': 'q_tf_1',
                'questionFormat': 'TRUE_FALSE',
                'stem': 'Kiểm tra ẩn đáp án ở trạng thái LOBBY',
                'statements': [{'key': 'a', 'textVi': 'Mệnh đề a', 'isTrue': True, 'explanationVi': 'secret'}],
                'correctIndex': 1,
                'shortAnswer': {'canonical': '42'},
                'optionDiagnosticsVi': ['d0', 'd1', 'd2', 'd3'],
                'solution': {'stepByStepVi': ['secret']},
            }
        ]
        lobby_wire = client.get(f'/v1/rpg/raids/{raid_code}', headers=_hdrs('raid_host')).json()['data']
        assert lobby_wire['status'] == 'LOBBY'
        _assert_question_redacted(lobby_wire['questions'][0])

        outsider_raid = client.get(f'/v1/rpg/raids/{raid_code}', headers=_hdrs('raid_intruder'))
        assert outsider_raid.status_code == 403
        assert outsider_raid.json()['error']['code'] == 'NOT_IN_ROOM'

        # 2. Ranked Team PvP disabled by default (cafe_ranked_enabled=False)
        ranked_req = client.post(
            '/v1/rpg/team-pvp/matches',
            headers=_hdrs('pvp_host'),
            json={'formatMode': '1v1', 'subjectCode': 'TOAN', 'ranked': True},
        )
        assert ranked_req.status_code == 403
        assert ranked_req.json()['error']['code'] == 'RANKED_DISABLED'

        # 3. Team PvP membership 403 NOT_IN_MATCH, LOBBY/IN_PROGRESS redaction, server_elapsed anti-spoof
        m_create = client.post(
            '/v1/rpg/team-pvp/matches',
            headers=_hdrs('pvp_host'),
            json={'formatMode': '1v1', 'subjectCode': 'TOAN', 'autoFillBots': True},
        )
        assert m_create.status_code == 200
        match_code = m_create.json()['matchCode']

        outsider_match = client.get(f'/v1/rpg/team-pvp/matches/{match_code}', headers=_hdrs('pvp_intruder'))
        assert outsider_match.status_code == 403
        assert outsider_match.json()['error']['code'] == 'NOT_IN_MATCH'

        m_start = client.post(
            f'/v1/rpg/team-pvp/matches/{match_code}/start',
            headers=_hdrs('pvp_host'),
            json={},
        )
        assert m_start.status_code == 200
        for q_wire in m_start.json()['questions']:
            _assert_question_redacted(q_wire)

        # Spoof a large client elapsedMs (15000) immediately after start: server MUST trust server_elapsed (< min_read_ms)
        server_q0 = RPG_BATTLE_HUB.get_team_pvp_match(match_code).questions[0]
        fmt = server_q0['questionFormat']
        ans_body: dict = {'questionIndex': 0, 'elapsedMs': 15_000}
        if fmt == 'MULTIPLE_CHOICE':
            ans_body['selectedIndex'] = int(server_q0['correctIndex'])
        elif fmt == 'TRUE_FALSE':
            ans_body['tfChoices'] = [bool(st['isTrue']) for st in server_q0['statements']]
        else:
            ans_body['shortAnswerText'] = str(server_q0['shortAnswer']['canonical'])

        ans_res = client.post(
            f'/v1/rpg/team-pvp/matches/{match_code}/submit',
            headers=_hdrs('pvp_host'),
            json=ans_body,
        )
        assert ans_res.status_code == 200
        sub = ans_res.json()['submission']
        assert sub['isCorrect'] is True
        assert sub['rapidGuessFlag'] is True
        assert sub['speedBonusPoints'] == 0
        assert sub['elapsedMs'] < sub['minReadMs']
        assert sub['totalGainedPoints'] == sub['accuracyPoints']

        # Match still IN_PROGRESS -> still redacted
        mid_wire = client.get(f'/v1/rpg/team-pvp/matches/{match_code}', headers=_hdrs('pvp_host')).json()
        if mid_wire['status'] != 'FINISHED':
            for q_wire in mid_wire['questions']:
                _assert_question_redacted(q_wire)

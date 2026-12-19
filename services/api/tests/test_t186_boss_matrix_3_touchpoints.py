from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.services.boss_arena_service import THPT_SUBJECT_BOSS_ROSTER, list_unlocked_subject_bosses


def _settings(tmp_path: Path) -> Settings:
    db_file = tmp_path / 't186_boss.db'
    return Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        gemini_mock_mode=True,
    )


def test_t186_12_bosses_3_touchpoints_and_real_forecast(tmp_path: Path) -> None:
    # TC-1: 12 distinct bosses including CONG_NGHE_CN and CONG_NGHE_NN
    bosses = list_unlocked_subject_bosses(player_level=1, boss_level=1)
    codes = {b['subjectCode'] for b in bosses}
    assert len(THPT_SUBJECT_BOSS_ROSTER) == 12
    assert 'CONG_NGHE_CN' in codes
    assert 'CONG_NGHE_NN' in codes
    assert 'CONG_NGHE' not in codes

    cfg = _settings(tmp_path)
    app = create_app(cfg)
    ha = {'Authorization': 'Bearer dev:t186_user'}

    with TestClient(app) as client:
        assert client.get('/v1/me', headers=ha).status_code == 200

        # Create active VAT_LY matrix
        p1 = client.post(
            '/v1/matrices/parse',
            headers=ha,
            json={
                'subjectCode': 'VAT_LY',
                'gradeLevel': 'Lớp 12',
                'titleVi': 'GK1 Vật lí 12',
                'rawText': (
                    'Ma trận giữa kì Vật lí 12:\n'
                    '1. Từ trường và cảm ứng điện từ Faraday - 4 điểm\n'
                    '2. Khí lí tưởng và nhiệt động lực học - 3 điểm\n'
                ),
            },
        )
        assert p1.status_code == 200
        m1 = p1.json()['matrix']
        c1_ids = [c['id'] for c in m1['cells']]
        assert client.post(
            f"/v1/matrices/{m1['id']}/confirm",
            headers=ha,
            json={'confirmedCellIds': c1_ids},
        ).status_code == 200

        # TC-2: 3 touchpoints unlock | mid_check | end_test all return VAT_LY questions
        unlock = client.post(
            f"/v1/matrices/{m1['id']}/checkpoint-question",
            headers=ha,
            json={'phase': 'unlock', 'shiftId': 'shift_1'},
        )
        assert unlock.status_code == 200
        u_data = unlock.json()
        assert u_data['boss']['subjectCode'] == 'VAT_LY'
        assert len(u_data['questions']) == 1
        assert u_data['boss']['maxHp'] > 0
        target_cell_id = u_data['targetCell']['cellId']

        # TC-3: "Đang làm giấy, trả lời sau" zero penalty & does not consume mid_check
        defer = client.post(
            f"/v1/matrices/{m1['id']}/checkpoint-question",
            headers=ha,
            json={'phase': 'mid_check', 'shiftId': 'shift_1', 'deferredPaper': True},
        )
        assert defer.status_code == 200
        assert defer.json()['status'] == 'paused_for_paper'
        assert defer.json()['penaltyXp'] == 0
        assert defer.json()['streakLost'] is False

        # First real mid_check in shift_1 -> OK, second -> 409 MID_CHECK_ALREADY_USED
        mid1 = client.post(
            f"/v1/matrices/{m1['id']}/checkpoint-question",
            headers=ha,
            json={'phase': 'mid_check', 'shiftId': 'shift_1'},
        )
        assert mid1.status_code == 200
        assert mid1.json()['allowDeferPaper'] is True
        assert mid1.json()['midCheckWindowMinutes'] == [18, 32]
        assert len(mid1.json()['questions']) == 1

        mid2 = client.post(
            f"/v1/matrices/{m1['id']}/checkpoint-question",
            headers=ha,
            json={'phase': 'mid_check', 'shiftId': 'shift_1'},
        )
        assert mid2.status_code == 409
        assert mid2.json()['error']['code'] == 'MID_CHECK_ALREADY_USED'

        # end_test returns 3..5 questions
        end_res = client.post(
            f"/v1/matrices/{m1['id']}/checkpoint-question",
            headers=ha,
            json={'phase': 'end_test', 'shiftId': 'shift_1'},
        )
        assert end_res.status_code == 200
        assert 3 <= len(end_res.json()['questions']) <= 5

        # TC-4: Forecast insufficient_data with 0 or 1 attempt -> estimated after >= 2 attempts
        fc0 = client.get(f"/v1/matrices/{m1['id']}/forecast", headers=ha)
        assert fc0.json()['status'] == 'insufficient_data'

        sub1 = client.post(
            f"/v1/matrices/{m1['id']}/checkpoint-submit",
            headers=ha,
            json={'cellId': target_cell_id, 'correctCount': 1, 'totalCount': 1},
        )
        assert sub1.status_code == 200
        assert sub1.json()['damageDealt'] == 12
        fc1 = client.get(f"/v1/matrices/{m1['id']}/forecast", headers=ha)
        assert fc1.json()['status'] == 'insufficient_data'

        sub2 = client.post(
            f"/v1/matrices/{m1['id']}/checkpoint-submit",
            headers=ha,
            json={'cellId': target_cell_id, 'correctCount': 2, 'totalCount': 2},
        )
        assert sub2.status_code == 200
        fc2 = client.get(f"/v1/matrices/{m1['id']}/forecast", headers=ha)
        assert fc2.json()['status'] == 'estimated'
        assert fc2.json()['estimatedScoreMin'] is not None
        assert fc2.json()['estimatedScoreMax'] is not None

        # TC-5: Switching to a new CONG_NGHE_NN matrix immediately pulls CONG_NGHE_NN boss
        p2 = client.post(
            '/v1/matrices/parse',
            headers=ha,
            json={
                'subjectCode': 'CONG_NGHE_NN',
                'gradeLevel': 'Lớp 12',
                'titleVi': 'GK1 Trồng trọt',
                'rawText': 'Ma trận Công nghệ Nông nghiệp: Đất trồng, độ chua pH đất, phân bón NPK, vôi nông nghiệp, sâu bệnh IPM.',
            },
        )
        assert p2.status_code == 200
        m2 = p2.json()['matrix']
        assert client.post(
            f"/v1/matrices/{m2['id']}/confirm",
            headers=ha,
            json={'confirmedCellIds': [c['id'] for c in m2['cells']]},
        ).status_code == 200
        u2 = client.post(
            f"/v1/matrices/{m2['id']}/checkpoint-question",
            headers=ha,
            json={'phase': 'unlock', 'shiftId': 'shift_2'},
        )
        assert u2.status_code == 200
        assert u2.json()['boss']['subjectCode'] == 'CONG_NGHE_NN'

from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


def _make_client(tmp_path) -> TestClient:
    db_file = tmp_path / 't132_npc_dialogue.db'
    settings = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        allow_dev_bearer=True,
        gemini_mock_mode=True,
        jwt_secret_key='t132-secret-key-for-testing-only-32bytes!',
    )
    return TestClient(create_app(settings))


def test_t132_catalog_exposes_14_npcs_with_starter_prompts_and_ambient_lines(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t132_student:lop12@mindclock.vn'}
        res = client.get('/v1/cafe/npcs', headers=headers)
        assert res.status_code == 200
        data = res.json()
        assert len(data['npcs']) == 14
        by_id = {item['npcId']: item for item in data['npcs']}
        assert 'thay-kien-toan' in by_id
        assert 'ms-vy-anh' in by_id
        assert 'minh-barista' in by_id
        assert len(by_id['thay-kien-toan']['starterPromptsVi']) >= 3
        assert len(by_id['ms-vy-anh']['ambientLinesVi']) >= 2


def test_t132_rich_persona_and_gdpt2018_topic_dialogue_across_npcs(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t132_student:lop12@mindclock.vn'}

        # 1. Thầy Kiên Toán trả lời chuyên đề Xác suất có điều kiện & Bayes Lớp 12 (không trả câu 1 dòng chung chung)
        r_math = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'thay-kien-toan',
                'questionText': 'Thầy ơi bài xác suất có điều kiện công thức Bayes làm sao cho khỏi nhầm ạ?',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TOAN',
                'includeAudio': False,
            },
        )
        assert r_math.status_code == 200
        b_math = r_math.json()
        assert 'sơ đồ cây' in b_math['replyTextVi'].lower() or 'bayes' in b_math['replyTextVi'].lower()
        assert len(b_math['vietsubLines']) >= 1
        assert b_math['followUpHintVi']

        # 2. Ms. Vy trả lời chuyên đề Đảo ngữ Hardly...when
        r_eng = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'ms-vy-anh',
                'questionText': 'Chị chỉ em công thức đảo ngữ Hardly...when với ạ!',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'TIENG_ANH',
                'includeAudio': True,
            },
        )
        assert r_eng.status_code == 200
        b_eng = r_eng.json()
        assert 'hardly' in b_eng['replyTextVi'].lower()
        assert 'had' in b_eng['replyTextVi'].lower()
        assert 'audioWavBase64' in b_eng

        # 3. Tâm lý học sinh mệt / buồn ngủ -> Linh Bạn Học động viên ấm áp và gợi nhịp 15 phút
        r_mood = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'linh-ban-hoc',
                'questionText': 'Cậu ơi tớ buồn ngủ và áp lực quá không học nổi nữa',
                'gradeLevel': 'Lớp 12',
                'includeAudio': False,
            },
        )
        assert r_mood.status_code == 200
        b_mood = r_mood.json()
        assert '15 phút' in b_mood['replyTextVi']
        assert b_mood['gesture'] == 'cheer'

        # 4. Nối mạch nhiều lượt (recentTurns) khi học sinh gửi bước tính kiểm tra lại
        r_followup = client.post(
            '/v1/cafe/npc/ask',
            headers=headers,
            json={
                'npcId': 'anh-hai-ly',
                'questionText': 'Em tính ra T2 = 450K suy ra p2 = 3 atm đúng không anh?',
                'gradeLevel': 'Lớp 12',
                'subjectCode': 'VAT_LY',
                'recentTurns': [
                    {'role': 'user', 'contentVi': 'Bài khí lý tưởng đẳng tích 27 độ C lên 177 độ C làm sao anh?'},
                    {'role': 'assistant', 'contentVi': 'Nhớ cộng 273 đổi sang Kelvin trước nhé em!'},
                ],
                'includeAudio': False,
            },
        )
        assert r_followup.status_code == 200
        b_followup = r_followup.json()
        assert 'T2 = 450K' in b_followup['replyTextVi']
        assert b_followup['expression'] == 'happy'


def test_t132_dynamic_ambient_lines_curated_for_all_npcs(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t132_student:lop12@mindclock.vn'}
        for npc_slug in ('minh-barista', 'chi-trang-hoa', 'anh-khoa-it', 'coach-an-dgnl'):
            res = client.post(
                '/v1/cafe/npc/dynamic-lines',
                headers=headers,
                json={
                    'npcId': npc_slug,
                    'gradeLevel': 'Lớp 12',
                    'scenarios': ['cafe_greeting', 'break5m_ask'],
                },
            )
            assert res.status_code == 200
            lines = res.json()['linesByScenario']
            assert len(lines['cafe_greeting']) >= 1
            assert all(len(line) <= 44 for line in lines['cafe_greeting'])

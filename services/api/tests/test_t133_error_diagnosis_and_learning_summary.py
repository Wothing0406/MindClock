from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


def _make_client(tmp_path) -> TestClient:
    db_file = tmp_path / 't133_learning.db'
    settings = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        allow_dev_bearer=True,
        gemini_mock_mode=True,
        jwt_secret_key='t133-secret-key-for-testing-only-32bytes!',
    )
    return TestClient(create_app(settings))


def test_t133_learning_attempt_diagnosis_tracking_and_summary(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t133_student:lop12@mindclock.vn'}

        # 1. Làm sai câu Khí lý tưởng Lớp 12 -> ghi nhận Cần ôn lại & dueForReview=True
        r_wrong = client.post(
            '/v1/learning/record-attempt',
            headers=headers,
            json={
                'questionId': 'diag_ly12_khi_ly_tuong_01',
                'subjectCode': 'VAT_LY',
                'gradeBand': 'Lớp 12',
                'topicId': 'ly12_khi_ly_tuong',
                'topicTitleVi': 'Khí lý tưởng & Nhiệt độ Kelvin',
                'isCorrect': False,
            },
        )
        assert r_wrong.status_code == 200
        assert r_wrong.json()['dueForReview'] is True

        # 2. Ôn lại & làm đúng 3 lần liên tiếp chuyên đề Tiệm cận Toán 12 -> Đã nắm vững
        for _ in range(3):
            r_ok = client.post(
                '/v1/learning/record-attempt',
                headers=headers,
                json={
                    'questionId': 'diag_toan12_tiem_can_01',
                    'subjectCode': 'TOAN',
                    'gradeBand': 'Lớp 12',
                    'topicId': 'toan12_tiem_can',
                    'topicTitleVi': 'Tiệm cận đồ thị hàm phân thức',
                    'isCorrect': True,
                },
            )
            assert r_ok.status_code == 200

        # 3. Kiểm tra /v1/learning/summary phản ánh rõ đã luyện bao nhiêu câu & học được chuyên đề nào
        summary = client.get('/v1/learning/summary', headers=headers)
        assert summary.status_code == 200
        s_json = summary.json()
        assert s_json['totalPracticed'] == 4
        assert s_json['totalCorrect'] == 3
        assert s_json['accuracyPercent'] == 75
        by_topic = {t['topicId']: t for t in s_json['topics']}
        assert by_topic['toan12_tiem_can']['statusVi'] == 'Đã nắm vững'
        assert by_topic['ly12_khi_ly_tuong']['statusVi'] == 'Cần ôn lại'


def test_t133_morning_deck_prewarm_exact_solver_and_progressive_daily_difficulty(tmp_path) -> None:
    with _make_client(tmp_path) as client:
        headers = {'Authorization': 'Bearer dev:t133_prog:prog12@mindclock.vn'}

        # 1. Sáng Ngày 1: tạo trước Bộ Đề Sáng 4 câu (1 báo thức + 3 luyện tập) ở Bậc 1/4 · Nhận biết
        d1 = client.post(
            '/v1/learning/morning-deck/prepare',
            headers=headers,
            json={
                'targetDate': '2026-12-05',
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'deckSize': 4,
            },
        )
        assert d1.status_code == 200
        j1 = d1.json()
        assert j1['difficultyBand'] == 1
        assert 'Bậc 1/4' in j1['difficultyLabelVi']
        assert len(j1['items']) == 4
        assert j1['items'][0]['slot'] == 'alarm_primary'
        # Mọi câu đều có đủ 4 chẩn đoán lỗi sai cho 4 phương án
        for item in j1['items']:
            assert len(item['options']) == 4
            assert len(item['optionMisconceptionsVi']) == 4

        # 2. Học sinh rèn luyện đúng liên tiếp -> nâng Mastery Toán 12 lên >= 70
        for i in range(4):
            client.post(
                '/v1/learning/record-attempt',
                headers=headers,
                json={
                    'questionId': f'mastery_boost_{i}',
                    'subjectCode': 'TOAN',
                    'gradeBand': 'Lớp 12',
                    'topicId': 'toan12_xac_suat_dk',
                    'topicTitleVi': 'Xác suất Bayes',
                    'isCorrect': True,
                },
            )

        # 3. Sáng Ngày tiếp theo: Bộ Đề Sáng tự động nâng lên Bậc 3/4 · Vận dụng và KHÔNG trùng câu Ngày 1!
        d2 = client.post(
            '/v1/learning/morning-deck/prepare',
            headers=headers,
            json={
                'targetDate': '2026-12-06',
                'subjectCode': 'TOAN',
                'gradeLevel': 'Lớp 12',
                'deckSize': 4,
            },
        )
        assert d2.status_code == 200
        j2 = d2.json()
        assert j2['difficultyBand'] >= 3
        day1_prompts = {it['prompt'] for it in j1['items']}
        day2_prompts = {it['prompt'] for it in j2['items']}
        assert day1_prompts.isdisjoint(day2_prompts)

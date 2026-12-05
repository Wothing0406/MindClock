from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


def test_t142_boss_batch_10_no_repeat_and_scope_badge(tmp_path: Path) -> None:
    db_file = tmp_path / 't142_batch.db'
    cfg = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file.as_posix()}',
        auth_allow_dev_tokens=True,
        gemini_mock_mode=True,
    )
    with TestClient(create_app(cfg)) as client:
        headers = {'Authorization': 'Bearer dev:t142_boss_student'}

        # 1. Sinh batch 10 câu cho trận Boss Hóa 12 (chỉ MCQ 4 phương án)
        r1 = client.post(
            '/v1/bosses/encounter',
            headers=headers,
            json={
                'subjectCode': 'HOA_HOC',
                'gradeLevel': 'Lớp 12',
                'bossLevel': 3,
                'questionCount': 10,
                'mcqOnly': True,
                'includeSolutionForPractice': True,
            },
        )
        assert r1.status_code == 200
        d1 = r1.json()['data']
        assert len(d1['questions']) == 10
        assert d1['scopeBadgeVi'].startswith('Hóa 12 • ')
        assert 'Mức:' not in d1['scopeBadgeVi']
        assert 'Chương ' not in d1['scopeBadgeVi']

        ids1 = [q['questionId'] for q in d1['questions']]
        stems1 = [q['stem'] for q in d1['questions']]
        assert len(set(ids1)) == 10
        assert len(set(stems1)) == 10
        for q in d1['questions']:
            assert q['questionFormat'] == 'MULTIPLE_CHOICE'
            assert len(q['options']) == 4
            assert q['scopeBadgeVi'].startswith('Hóa 12 • ')
            assert 'Mức:' not in q['scopeBadgeVi']
            assert 'correctIndex' in q

        # 2. Prefetch batch tiếp theo (10 câu) kèm excludeQuestionIds -> 0 ID trùng
        r2 = client.post(
            '/v1/exams/generate-practice',
            headers=headers,
            json={
                'subjectCode': 'HOA_HOC',
                'gradeLevel': 'Lớp 12',
                'bossLevel': 3,
                'questionCount': 10,
                'excludeQuestionIds': ids1,
                'mcqOnly': True,
            },
        )
        assert r2.status_code == 200
        d2 = r2.json()['data']
        assert len(d2['questions']) == 10
        ids2 = [q['questionId'] for q in d2['questions']]
        assert len(set(ids2)) == 10
        assert set(ids1).isdisjoint(set(ids2))
        for q in d2['questions']:
            assert len(q['options']) == 4
            assert q['scopeBadgeVi'].startswith('Hóa 12 • ')

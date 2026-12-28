from fastapi.testclient import TestClient
from pydantic import SecretStr
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import Settings
from app.db.base import Base, build_engine
from app.db.models import Question
from app.main import create_app
from app.services.vnhsge_english_drafts import parse_english_draft, stage_english_drafts


def _setup(tmp_path, count=40):
    cfg = Settings(_env_file=None, app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path / "reviewed.db"}',
        gemini_mock_mode=True, gemini_api_key=SecretStr(''))
    engine = build_engine(cfg)
    Base.metadata.create_all(engine)
    drafts = [parse_english_draft({
        'ID': f'fake-{i}', 'Question': f'Question {i}: choose a fruit.\nA. apple\nB. chair\nC. door\nD. window',
        'Choice': 'A', 'Explanation': 'Apple is a fruit.', 'Image_Question': '', 'Image_Answer': '',
    }, source_file='synthetic/exam.json', source_revision='fake-revision') for i in range(count)]
    with Session(engine) as db, db.begin():
        stage_english_drafts(db, drafts)
        for q in db.scalars(select(Question)):
            q.status, q.source_type, q.approved_by = 'published', 'approved_bank', 'teacher-test'
            q.topic_id, q.rubric_revision = 'english_review', 1
            q.rubric_json = {**q.rubric_json, 'rights_status': 'approved', 'review_status': 'approved',
                'editor_id': 'editor-test', 'reviewer_id': 'teacher-test',
                'approved_at': '2026-01-01T00:00:00Z', 'scoring_policy_version': 'practice-v1',
                'curriculum': 'gdpt_2018'}
    return cfg, engine


def _gen(client, headers, **extra):
    return client.post('/v1/exams/generate', headers=headers, json={
        'subjectCode': 'TIENG_ANH', 'gradeLevel': 'Lớp 12', 'questionCount': 40,
        'pacingScope': 'full_year', **extra,
    })


def test_reviewed_practice_server_grading_and_owner(tmp_path):
    cfg, engine = _setup(tmp_path)
    a, b = {'Authorization': 'Bearer dev:reviewed-a'}, {'Authorization': 'Bearer dev:reviewed-b'}
    with TestClient(create_app(cfg)) as client:
        made = _gen(client, a, timedExam=False)
        assert made.status_code == 200
        data = made.json()['data']
        qs = data['questions']
        assert len(qs) == 40 and all('correctIndex' not in q and 'solution' not in q for q in qs)
        one = {'submissions': [{'questionId': qs[0]['questionId'], 'chosenOptionIndex': 0}]}
        denied = client.post('/v1/exams/grade-and-review', headers=b, json=one)
        assert denied.status_code == 404
        marked = client.post('/v1/exams/grade-and-review', headers=a, json=one)
        assert marked.status_code == 200 and marked.json()['data']['correctCount'] == 1
        repeat = client.post('/v1/exams/grade-and-review', headers=a, json=one)
        assert repeat.json()['data'] == marked.json()['data']
        changed = {'submissions': [{'questionId': qs[0]['questionId'], 'chosenOptionIndex': 1}]}
        assert client.post('/v1/exams/grade-and-review', headers=a, json=changed).status_code == 409
        whole = {'submissions': [{'questionId': q['questionId'], 'chosenOptionIndex': 0} for q in qs]}
        grade = client.post('/v1/exams/grade-and-review', headers=a, json=whole)
        assert grade.status_code == 200 and grade.json()['data']['correctCount'] == 40
        again = client.post('/v1/exams/grade-and-review', headers=a, json=whole)
        assert again.json()['data'] == grade.json()['data']
        new = _gen(client, a, timedExam=False, excludeQuestionIds=[q['questionId'] for q in qs])
        assert new.status_code == 409 and new.json()['error']['code'] == 'REVIEWED_EXAM_NOT_READY'
    engine.dispose()


def test_timed_exam_never_grades_one_question_and_english_40_requires_full_year(tmp_path):
    cfg, engine = _setup(tmp_path)
    a = {'Authorization': 'Bearer dev:reviewed-a'}
    with TestClient(create_app(cfg)) as client:
        bad = client.post('/v1/exams/generate', headers=a, json={
            'subjectCode': 'TIENG_ANH', 'questionCount': 40, 'pacingScope': 'auto'})
        assert bad.status_code == 422
        made = _gen(client, a, timedExam=True)
        assert made.status_code == 200
        q = made.json()['data']['questions'][0]
        one = client.post('/v1/exams/grade-and-review', headers=a, json={
            'submissions': [{'questionId': q['questionId'], 'chosenOptionIndex': 0}]})
        assert one.status_code == 422 and one.json()['error']['code'] == 'FULL_SUBMISSION_REQUIRED'
    engine.dispose()


def test_missing_reviewed_questions_returns_clear_error(tmp_path):
    cfg, engine = _setup(tmp_path, count=39)
    a = {'Authorization': 'Bearer dev:reviewed-a'}
    with TestClient(create_app(cfg)) as client:
        response = _gen(client, a)
        assert response.status_code == 409 and response.json()['error']['code'] == 'REVIEWED_EXAM_NOT_READY'
    engine.dispose()


def test_resume_reviewed_backup_is_owner_bound_and_reuses_session(tmp_path):
    cfg, engine = _setup(tmp_path)
    a, b = {'Authorization': 'Bearer dev:reviewed-a'}, {'Authorization': 'Bearer dev:reviewed-b'}
    with TestClient(create_app(cfg)) as client:
        saved = client.post('/v1/ai/backups', headers=a, json={
            'clientBackupId': 'reviewed-backup', 'taskType': 'exam_generate', 'subjectCode': 'TIENG_ANH',
            'titleVi': 'Đề Tiếng Anh', 'payload': {'subjectCode': 'TIENG_ANH', 'gradeLevel': 'Lớp 12',
                'questionCount': 40, 'timedExam': False, 'pacingScope': 'full_year'},
        })
        assert saved.status_code == 200
        backup_id = saved.json()['data']['backup']['id']
        assert client.post(f'/v1/ai/backups/{backup_id}/resume', headers=b).status_code in (403, 404)
        first = client.post(f'/v1/ai/backups/{backup_id}/resume', headers=a)
        assert first.status_code == 200
        result = first.json()['data']['result']
        assert len(result['questions']) == 40
        retry = client.post(f'/v1/ai/backups/{backup_id}/resume', headers=a)
        assert retry.status_code == 200
        assert retry.json()['data']['result']['sessionId'] == result['sessionId']
        ref = result['questions'][0]['questionId']
        graded = client.post('/v1/exams/grade-and-review', headers=a, json={
            'submissions': [{'questionId': ref, 'chosenOptionIndex': 0}]})
        assert graded.status_code == 200
        resumed = client.post(f'/v1/ai/backups/{backup_id}/resume', headers=a)
        restored = resumed.json()['data']['result']
        assert restored['sessionId'] == result['sessionId']
        assert restored['restoredAnswers'][0]['questionId'] == ref
        assert len(restored['restoredAnswers']) == 1
    engine.dispose()

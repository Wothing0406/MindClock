from fastapi.testclient import TestClient
from pydantic import SecretStr, ValidationError
import pytest

from app.config import Settings
from app.db.base import Base, build_engine
from app.main import create_app
from app.schemas import BossEncounterRequest, ExamGenerateRequest
from app.services.question_generator import generate_exam_or_practice_set
import app.routes.v1 as routes


def test_english_count_contract_is_bounded_by_subject():
    assert ExamGenerateRequest(subjectCode='TIENG_ANH', questionCount=40).question_count == 40
    assert ExamGenerateRequest(subjectCode='ENGLISH', questionCount=40).question_count == 40
    for subject, count in [('TIENG_ANH', 41), ('HOA_HOC', 29)]:
        with pytest.raises(ValidationError):
            ExamGenerateRequest(subjectCode=subject, questionCount=count)
    with pytest.raises(ValidationError):
        BossEncounterRequest(subjectCode='TIENG_ANH', questionCount=40)


def test_direct_generator_does_not_silently_reduce_english_count():
    cfg = Settings(_env_file=None, app_env='test', gemini_mock_mode=True, gemini_api_key=SecretStr(''))
    with pytest.raises(ValueError, match='chưa sẵn sàng'):
        generate_exam_or_practice_set(None, subject='TIENG_ANH', grade='Lớp 12', question_count=40, settings=cfg)


def test_practice_endpoint_fails_closed_before_generating(tmp_path, monkeypatch):
    cfg = Settings(_env_file=None, app_env='test', database_url=f'sqlite+pysqlite:///{tmp_path / "t202.db"}', gemini_mock_mode=True, gemini_api_key=SecretStr(''))
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    calls = []
    def fake_generate(*args, **kwargs):
        calls.append(kwargs['question_count'])
        return {'questions': []}
    monkeypatch.setattr(routes, 'generate_exam_or_practice_set', fake_generate)
    app = create_app(cfg)
    with TestClient(app) as client:
        res = client.post('/v1/exams/generate-practice', json={'subjectCode': 'TIENG_ANH', 'questionCount': 40})
        assert res.status_code == 401
        assert 'AUTH_REQUIRED' in res.text
        assert calls == []
        res = client.post('/v1/exams/generate', headers={'Authorization': 'Bearer dev:t202_test'}, json={'subjectCode': 'ENGLISH', 'questionCount': 40, 'pacingScope': 'full_year'})
        assert res.status_code == 409
        assert 'REVIEWED_EXAM_NOT_READY' in res.text
        assert calls == []
        res = client.post('/v1/exams/generate-practice', json={'subjectCode': 'HOA_HOC', 'questionCount': 40})
        assert res.status_code == 422
        assert calls == []
        headers = {'Authorization': 'Bearer dev:t202_test'}
        saved = client.post('/v1/ai/backups', headers=headers, json={
            'clientBackupId': 't202-test', 'taskType': 'exam_generate', 'subjectCode': 'TIENG_ANH',
            'titleVi': 'Bộ đề', 'payload': {'subjectCode': 'TIENG_ANH', 'gradeLevel': 'Lớp 12', 'questionCount': 40, 'pacingScope': 'full_year'},
        })
        assert saved.status_code == 200
        backup_id = saved.json()['data']['backup']['id']
        denied = client.post(f'/v1/ai/backups/{backup_id}/resume', headers={'Authorization': 'Bearer dev:t202_other'})
        assert denied.status_code in (403, 404)
        resumed = client.post(f'/v1/ai/backups/{backup_id}/resume', headers=headers)
        assert resumed.status_code == 409
        assert 'REVIEWED_EXAM_NOT_READY' in resumed.text
        assert calls == []
        res = client.post('/v1/exams/generate-practice', json={'subjectCode': 'TIENG_ANH', 'questionCount': 28})
        assert res.status_code == 200
        assert calls == [28]
    engine.dispose()

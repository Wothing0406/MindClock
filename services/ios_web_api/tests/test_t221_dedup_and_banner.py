from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import IosWebApiSettings
from app.db import AlarmSession, Question
from app.main import create_ios_web_app
from app.repositories.challenge_repository import ChallengeRepository


def test_t221_app_version_banner_has_no_latex_jargon(tmp_path) -> None:
    db_file = tmp_path / 't221_bff.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        local_auth_jwt_secret='t221-ios-web-secret-at-least-32-chars',
    )
    app = create_ios_web_app(cfg)
    client = TestClient(app)

    resp = client.get('/api/v1/app-version')
    assert resp.status_code == 200
    notes = resp.json()['data']['releaseNotesVi']
    assert 'latex' not in notes.lower()


def test_t221_challenge_repo_deprioritizes_recently_seen_questions(tmp_path) -> None:
    db_file = tmp_path / 't221_dedup_bff.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        local_auth_jwt_secret='t221-ios-web-secret-at-least-32-chars',
    )
    app = create_ios_web_app(cfg)
    with TestClient(app):
        sf = app.state.session_factory
        with sf() as db:
            db.add(
                Question(
                    id='q_seen_1',
                    subject_code='TOAN',
                    grade_band='Lớp 12',
                    topic_id='khao_sat_ham_so',
                    prompt='Tính đạo hàm y = x^3 - 3x.',
                    rubric_json={'hintVi': 'Dùng quy tắc lũy thừa.'},
                answer_spec_json={'options': ['3x^2 - 3', '3x^2', 'x^2 - 3', '3x'], 'correctIndex': 0},
                    status='published',
                )
            )
            db.add(
                Question(
                    id='q_fresh_2',
                    subject_code='TOAN',
                    grade_band='Lớp 12',
                    topic_id='khao_sat_ham_so',
                    prompt='Tìm cực tiểu của hàm số y = x^2 - 4x + 5.',
                    rubric_json={'hintVi': 'Tìm đỉnh parabol.'},
                answer_spec_json={'options': ['1', '2', '3', '4'], 'correctIndex': 0},
                    status='published',
                )
            )
            db.add(
                AlarmSession(
                    user_id='u_dedup',
                    alarm_id='morning_1',
                    local_session_id='s_seen_1',
                    question_id='q_seen_1',
                    question_revision=1,
                    local_date='2027-01-01',
                    time_zone='Asia/Ho_Chi_Minh',
                    state='completed',
                    wrong_attempts=0,
                )
            )
            db.commit()

            repo = ChallengeRepository(db)
            deck = repo.load_challenge_deck(
                subject_codes=['TOAN'],
                grade_band='Lớp 12',
                limit=2,
                user_id='u_dedup',
            )
            assert len(deck) == 2
            assert deck[0]['questionId'] == 'q_fresh_2'

from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.db.models import TimetableSlot, User, XpLedger
from app.main import create_app


def test_t179_morning_micro_quiz_tkb_and_progressive_tier(tmp_path) -> None:
    db_file = tmp_path / 't179_micro_quiz.db'
    settings = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        local_dev_bearer_uid_fallback=True,
    )
    app = create_app(settings)
    engine = build_engine(settings)
    sf = create_session_factory(engine)

    with TestClient(app) as client:
        reg = client.post(
            '/v1/auth/register',
            json={
                'email': 't179.quiz@gmail.com',
                'password': 'SafePassword123!',
                'alias': 'T179 Quiz User',
            },
        )
        assert reg.status_code in (200, 201), reg.text
        headers = {'Authorization': f'Bearer {reg.json()["idToken"]}'}
        uid = reg.json()['uid']

        # Ensure user row exists
        assert client.get('/v1/progress/summary', headers=headers).status_code == 200

        today_wd = datetime.now(timezone.utc).isoweekday()
        with sf() as db:
            u = db.query(User).filter(User.auth_subject == uid).one()
            db.add(
                TimetableSlot(
                    user_id=u.id,
                    weekday=today_wd,
                    subject_code='VAT_LY',
                    topic_id='dong_dien',
                    position=0,
                )
            )
            db.commit()

        # Tier 1 (xp=0, streak=0): VAT_LY formula quiz from today's timetable
        q1_res = client.get('/v1/morning/micro-quiz', headers=headers)
        assert q1_res.status_code == 200, q1_res.text
        q1 = q1_res.json()
        assert q1['subjectCode'] == 'VAT_LY'
        assert q1['fromTimetable'] is True
        assert q1['tier'] == 1
        assert len(q1['options']) == 4
        assert q1['completedToday'] is False

        # Wrong answer -> hint without XP penalty
        wrong = client.post(
            '/v1/morning/micro-quiz/submit',
            headers=headers,
            json={'questionId': q1['questionId'], 'selectedIndex': 0},
        )
        assert wrong.status_code == 200
        assert wrong.json()['correct'] is False
        assert wrong.json()['xpDelta'] == 0
        assert wrong.json()['hintVi']

        # Right answer (index 1 for Ampe) -> +5 XP idempotently
        right = client.post(
            '/v1/morning/micro-quiz/submit',
            headers=headers,
            json={'questionId': q1['questionId'], 'selectedIndex': 1},
        )
        assert right.status_code == 200
        assert right.json()['correct'] is True
        assert right.json()['xpDelta'] == 5
        assert right.json()['completedToday'] is True

        # Re-submitting same day -> 0 extra XP
        dup = client.post(
            '/v1/morning/micro-quiz/submit',
            headers=headers,
            json={'questionId': q1['questionId'], 'selectedIndex': 1},
        )
        assert dup.status_code == 200
        assert dup.json()['xpDelta'] == 0

        # Boost EXP >= 120 and streak >= 3 -> Tier 2 unlocks
        with sf() as db:
            u = db.query(User).filter(User.auth_subject == uid).one()
            now_utc = datetime.now(timezone.utc)
            for days_ago in (1, 2, 3):
                db.add(
                    XpLedger(
                        user_id=u.id,
                        source_type='alarm_session',
                        source_id=f't179_d{days_ago}',
                        reason='challenge_correct',
                        delta=40,
                        created_at=now_utc - timedelta(days=days_ago),
                    )
                )
            db.commit()

        q2_res = client.get('/v1/morning/micro-quiz', headers=headers)
        assert q2_res.status_code == 200
        assert q2_res.json()['tier'] == 2
    engine.dispose()

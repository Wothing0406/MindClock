from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path
import sys
import uuid

from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker

IOS_API_ROOT = Path(__file__).resolve().parents[1]
CORE_API_ROOT = Path(__file__).resolve().parents[2] / 'api'
if str(IOS_API_ROOT) not in sys.path:
    sys.path.insert(0, str(IOS_API_ROOT))

from app.config import IosWebApiSettings
from app.db import Base, EvolvingFirestoreDoc, User, XpLedger
from app.realtime import RealtimeHub
from app.repositories.challenge_repository import ChallengeRepository
from app.schemas import FocusShiftAnswerItem, FocusShiftStartBody, FocusShiftSubmitBody
from app.security import clean_student_text
from app.services.challenge_service import ChallengeService, grade_question_submission


def test_t218_latex_repair_and_non_leaking_tf4() -> None:
    broken = 'Bước 1: $n =\nrac{17,8}{890} = 0,02 \text{ kmol}$. $m_{\text{NaOH}} = 0,06\times 40$'
    cleaned = clean_student_text(broken)
    assert '\\frac{17,8}{890}' in cleaned
    assert '\\text{ kmol}' in cleaned
    assert '\\text{NaOH}' in cleaned
    assert '\\times' in cleaned

    tf_q = {
        'questionFormat': 'true_false',
        'statements': [
            {'key': 'a', 'textVi': 'A', 'isTrue': True},
            {'key': 'b', 'textVi': 'B', 'isTrue': False},
            {'key': 'c', 'textVi': 'C', 'isTrue': True},
            {'key': 'd', 'textVi': 'D', 'isTrue': True},
        ],
    }
    ok, msg = grade_question_submission(tf_q, true_false_choices=[True, True, True, True])
    assert ok is False
    assert '3/4' in msg
    assert 'ý b' not in msg.lower()


def test_t218_format_rotation_and_tf4_per_statement_explanation(tmp_path: Path) -> None:
    engine = create_engine(f'sqlite:///{tmp_path / "t218.db"}', future=True)
    Base.metadata.create_all(bind=engine)
    SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False)
    with SessionLocal() as db:
        for i in range(4):
            db.add(
                EvolvingFirestoreDoc(
                    collection_name='generated_questions',
                    doc_id=f'tf_hoa_{i}',
                    subject='HOA_HOC',
                    grade='12',
                    topic='este_lipid',
                    status='ACTIVE',
                    payload_json={
                        'questionFormat': 'TRUE_FALSE',
                        'stem': f'Đun nóng tristearin mẫu {i}.',
                        'statements': [
                            {'key': 'a', 'textVi': 'Chất béo no', 'isTrue': True},
                            {'key': 'b', 'textVi': 'Tạo glycerol', 'isTrue': True},
                            {'key': 'c', 'textVi': 'Không tan trong nước', 'isTrue': True},
                            {'key': 'd', 'textVi': 'Tác dụng NaOH tỉ lệ 1:1', 'isTrue': False},
                        ],
                        'solution': {'stepByStepVi': ['Bước 1: Kiểm tra phản ứng xà phòng hóa.']},
                    },
                )
            )
        db.commit()

        repo = ChallengeRepository(db)
        deck = repo.load_challenge_deck(
            subject_codes=['HOA_HOC'],
            grade_band='Lớp 12',
            limit=3,
            rotation_seed=0,
        )
        formats = [q['questionFormat'] for q in deck]
        assert len(set(formats)) == 3
        assert set(formats) == {'multiple_choice', 'short_answer', 'true_false'}

        tf_item = next(q for q in deck if q['questionFormat'] == 'true_false')
        assert 'a) Đúng' in tf_item['explanationVi']
        assert 'd) Sai' in tf_item['explanationVi']


async def _run_focus_shift_streak_check(tmp_path: Path) -> None:
    engine = create_engine(f'sqlite:///{tmp_path / "t218_shift.db"}', future=True)
    Base.metadata.create_all(bind=engine)
    SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False)
    with SessionLocal() as db:
        u = User(
            id=str(uuid.uuid4()),
            auth_subject='uid_t218',
            alias='HS T218',
            grade_band='Lớp 12',
            selected_subjects_json=['HOA_HOC'],
            time_zone='Asia/Ho_Chi_Minh',
        )
        db.add(u)
        db.commit()

        svc = ChallengeService(db, IosWebApiSettings(), RealtimeHub())
        shift = await svc.start_focus_shift(
            u,
            FocusShiftStartBody(subjectCode='HOA_HOC', topicId='este_lipid', plannedMinutes=25),
        )
        checkout = svc.open_focus_shift_checkout(u, shift['shiftId'])
        ans_items: list[FocusShiftAnswerItem] = []
        for q in checkout['questions']:
            full_q = svc.repo.find_question_by_id(q['questionId'])
            assert full_q is not None
            fmt = full_q['questionFormat']
            if fmt == 'multiple_choice':
                ans_items.append(
                    FocusShiftAnswerItem(
                        questionId=q['questionId'],
                        chosenOptionIndex=int(full_q.get('correctIndex') or 0),
                    )
                )
            elif fmt == 'true_false':
                ans_items.append(
                    FocusShiftAnswerItem(
                        questionId=q['questionId'],
                        trueFalseChoices=[bool(s['isTrue']) for s in full_q['statements']],
                    )
                )
            else:
                ans_items.append(
                    FocusShiftAnswerItem(
                        questionId=q['questionId'],
                        shortAnswerText=str(full_q.get('shortAnswerCanonical') or ''),
                    )
                )

        res = await svc.submit_focus_shift_checkout(
            u,
            shift['shiftId'],
            FocusShiftSubmitBody(answers=ans_items, elapsedSeconds=20),
        )
        assert res['awardedMinutes'] > 0
        xp_row = db.scalar(
            select(XpLedger).where(
                XpLedger.user_id == u.id,
                XpLedger.reason == 'focus_shift_completed',
            )
        )
        assert xp_row is not None
        assert xp_row.delta == 15


def test_t218_focus_shift_awards_streak_xp(tmp_path: Path) -> None:
    import asyncio
    import importlib.util

    asyncio.run(_run_focus_shift_streak_check(tmp_path))
    prog_path = CORE_API_ROOT / 'app' / 'services' / 'progression.py'
    spec = importlib.util.spec_from_file_location('core_api_progression', prog_path)
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)

    assert 'focus_shift_completed' in mod.STREAK_XP_REASONS
    now = datetime(2026, 12, 28, 14, 0, tzinfo=timezone.utc)
    snap = mod.build_streak_snapshot(
        xp_events=[(now, 'focus_shift_completed', 15)],
        report_dates=[],
        time_zone='Asia/Ho_Chi_Minh',
        now=now,
    )
    assert snap['streak'] == 1
    assert snap['todayCompleted'] is True

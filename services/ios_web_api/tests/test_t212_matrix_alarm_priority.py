from __future__ import annotations

import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.config import IosWebApiSettings
from app.db import (
    Base,
    CommitmentGroup,
    CommitmentGroupMember,
    EvolvingFirestoreDoc,
    ExamMatrix,
    ExamMatrixCell,
    User,
)
from app.realtime import RealtimeHub
from app.services.challenge_service import ChallengeService


def _make_session():
    engine = create_engine('sqlite:///:memory:', future=True)
    Base.metadata.create_all(engine)
    return sessionmaker(bind=engine, expire_on_commit=False)()


def test_wake_challenge_prioritizes_active_personal_and_group_matrix_with_isolation():
    db = _make_session()
    cfg = IosWebApiSettings(database_url='sqlite:///:memory:')
    hub = RealtimeHub()

    user_a = User(
        id='user_a',
        auth_subject='sub_a',
        alias='An',
        grade_band='Lớp 12',
        selected_subjects_json=['TOAN'],
    )
    user_b = User(
        id='user_b',
        auth_subject='sub_b',
        alias='Bình',
        grade_band='Lớp 12',
        selected_subjects_json=['TOAN'],
    )
    user_out = User(
        id='user_out',
        auth_subject='sub_out',
        alias='Người lạ',
        grade_band='Lớp 12',
        selected_subjects_json=['TOAN'],
    )
    db.add_all([user_a, user_b, user_out])

    grp = CommitmentGroup(
        id='grp_1',
        owner_id='user_b',
        group_code='GRP123',
        name='Nhóm Lý 12',
    )
    db.add(grp)
    db.add(CommitmentGroupMember(group_id='grp_1', user_id='user_b', status='active'))

    # Newer non-matrix question (would normally win sort by updated_at desc)
    db.add(
        EvolvingFirestoreDoc(
            id='doc_other',
            collection_name='generated_questions',
            doc_id='q_other_topic',
            subject='TOAN',
            grade='Lớp 12',
            topic='xac_suat_co_dieu_kien',
            status='ACTIVE',
            payload_json={
                'questionFormat': 'MULTIPLE_CHOICE',
                'stem': 'Câu xác suất không nằm trong ma trận.',
                'options': ['1', '2', '3', '4'],
                'correctIndex': 0,
            },
        )
    )
    # Matching matrix topic question (inserted earlier)
    db.add(
        EvolvingFirestoreDoc(
            id='doc_matrix',
            collection_name='generated_questions',
            doc_id='q_matrix_topic',
            subject='TOAN',
            grade='Lớp 12',
            topic='nguyen_ham_tich_phan',
            status='ACTIVE',
            payload_json={
                'questionFormat': 'MULTIPLE_CHOICE',
                'stem': 'Câu nguyên hàm đúng trọng tâm ma trận.',
                'options': ['A', 'B', 'C', 'D'],
                'correctIndex': 1,
            },
        )
    )
    # Personal active matrix for user_a with broken cell vs unbroken cell
    m_personal = ExamMatrix(
        id='mtx_a',
        owner_user_id='user_a',
        scope='personal',
        subject_code='TOAN',
        grade_level='Lớp 12',
        title_vi='Đề cương Toán giữa kỳ',
        status='active',
    )
    db.add(m_personal)
    db.add_all([
        ExamMatrixCell(
            id='cell_done',
            matrix_id='mtx_a',
            order_index=0,
            topic_id='xac_suat_co_dieu_kien',
            topic_title_vi='Xác suất đã phá giáp',
            weight_points=2.0,
            user_confirmed=True,
            armor_hp=30,
            armor_remaining=0,
        ),
        ExamMatrixCell(
            id='cell_left',
            matrix_id='mtx_a',
            order_index=1,
            topic_id='nguyen_ham_tich_phan',
            topic_title_vi='Nguyên hàm - Tích phân',
            weight_points=1.5,
            user_confirmed=True,
            armor_hp=30,
            armor_remaining=25,
        ),
    ])

    # Group active matrix for user_b (user_out is NOT a member)
    m_group = ExamMatrix(
        id='mtx_grp',
        owner_user_id='user_b',
        group_id='grp_1',
        scope='group',
        subject_code='TOAN',
        grade_level='Lớp 12',
        title_vi='Ma trận nhóm Toán 12',
        status='active',
    )
    db.add(m_group)
    db.add(
        ExamMatrixCell(
            id='cell_grp',
            matrix_id='mtx_grp',
            order_index=0,
            topic_id='nguyen_ham_tich_phan',
            topic_title_vi='Nguyên hàm nhóm',
            weight_points=3.0,
            user_confirmed=True,
            armor_hp=40,
            armor_remaining=40,
        )
    )
    db.commit()

    svc = ChallengeService(db, cfg, hub)

    # 1. user_a gets personal matrix priority (unbroken cell first)
    res_a = svc.get_wake_challenge(user_a, alarm_id='a1', subject_code='TOAN')
    assert res_a['question']['questionId'] == 'q_matrix_topic'
    assert res_a['activeMatrix']['matrixId'] == 'mtx_a'
    assert res_a['activeMatrix']['scope'] == 'personal'

    # 2. user_b gets group matrix priority
    res_b = svc.get_wake_challenge(user_b, alarm_id='b1', subject_code='TOAN')
    assert res_b['question']['questionId'] == 'q_matrix_topic'
    assert res_b['activeMatrix']['matrixId'] == 'mtx_grp'
    assert res_b['activeMatrix']['scope'] == 'group'

    # 3. user_out does NOT leak group or personal matrix; falls back cleanly
    res_out = svc.get_wake_challenge(user_out, alarm_id='o1', subject_code='TOAN')
    assert 'activeMatrix' not in res_out
    assert res_out['question']['questionId'] in ('q_other_topic', 'q_matrix_topic')

    # 4. Auto-damage matrix armor on correct morning wake completion (12 HP)
    comp = svc.repo.record_completed_challenge_atomic(
        user_id=user_a.id,
        alarm_id='a1',
        local_date='2026-12-28',
        time_zone='Asia/Ho_Chi_Minh',
        question={
            'questionId': 'q_matrix_topic',
            'subjectCode': 'TOAN',
            'topicId': 'nguyen_ham_tich_phan',
        },
        client_attempt_id='att_a1',
    )
    db.commit()
    armor = comp['matrixArmorUpdated']
    assert armor is not None
    assert armor['matrixId'] == 'mtx_a'
    assert armor['cellId'] == 'cell_left'
    assert armor['damageDealt'] == 12
    assert armor['armorRemaining'] == 13

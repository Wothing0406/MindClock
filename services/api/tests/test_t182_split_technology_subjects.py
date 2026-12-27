from __future__ import annotations

from app.config import Settings
from app.db.base import build_engine, create_session_factory
from app.db.models import Base
from app.services.curriculum_catalog_service import get_subject_chapters
from app.services.eduskills_adapter import SUBJECT_PEDAGOGY_RULES_VI, normalize_subject_code
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.question_generator import (
    SUBJECT_LABELS_VI,
    canonical_subject_code,
    generate_exam_or_practice_set,
)


def test_t182_split_technology_subjects_full_pipeline(tmp_path) -> None:
    # 1. Alias & label separation
    assert normalize_subject_code('TECHNOLOGY_IND') == 'CONG_NGHE_CN'
    assert normalize_subject_code('CONG_NGHE_CN') == 'CONG_NGHE_CN'
    assert normalize_subject_code('TECHNOLOGY_AGRI') == 'CONG_NGHE_NN'
    assert normalize_subject_code('CONG_NGHE_NN') == 'CONG_NGHE_NN'
    # Legacy fallback safety
    assert normalize_subject_code('CONG_NGHE') == 'CONG_NGHE_CN'
    assert canonical_subject_code('TECHNOLOGY_AGRI') == 'CONG_NGHE_NN'

    assert SUBJECT_LABELS_VI['CONG_NGHE_CN'] == 'Công nghệ (Công nghiệp)'
    assert SUBJECT_LABELS_VI['CONG_NGHE_NN'] == 'Công nghệ (Nông nghiệp)'
    assert '3 pha' in SUBJECT_PEDAGOGY_RULES_VI['CONG_NGHE_CN']
    assert 'pH đất trồng' in SUBJECT_PEDAGOGY_RULES_VI['CONG_NGHE_NN']

    # 2. Separate curriculum topics across Grade 10/11/12
    for grade in ('Lớp 10', 'Lớp 11', 'Lớp 12'):
        cn_topics = get_subject_chapters(grade, 'CONG_NGHE_CN')
        nn_topics = get_subject_chapters(grade, 'CONG_NGHE_NN')
        assert len(cn_topics) >= 2
        assert len(nn_topics) >= 2
        assert {t['topicId'] for t in cn_topics}.isdisjoint({t['topicId'] for t in nn_topics})

    # 3. Domain-accurate fallback questions never mix CN vs NN
    db_file = tmp_path / 't182_tech_split.db'
    cfg = Settings(
        app_env='test',
        database_url=f'sqlite:///{db_file}',
        gemini_mock_mode=True,
    )
    eng = build_engine(cfg)
    Base.metadata.create_all(bind=eng)
    sf = create_session_factory(eng)
    try:
        with sf() as db:
            store = FirestoreBankStore(db, settings=cfg)
            cn_bundle = generate_exam_or_practice_set(
                store, subject='CONG_NGHE_CN', grade='Lớp 12', prefer_live_gemini=False, settings=cfg
            )
            nn_bundle = generate_exam_or_practice_set(
                store, subject='CONG_NGHE_NN', grade='Lớp 12', prefer_live_gemini=False, settings=cfg
            )
            assert cn_bundle['subject'] == 'CONG_NGHE_CN'
            assert cn_bundle['subjectLabelVi'] == 'Công nghệ (Công nghiệp)'
            assert [q['questionFormat'] for q in cn_bundle['questions']] == ['MULTIPLE_CHOICE', 'TRUE_FALSE']
            assert '3 pha' in cn_bundle['questions'][0]['stem']
            assert 'chỉ số có giá trị ban đầu' not in cn_bundle['questions'][0]['stem']
            assert '3 pha' in (cn_bundle['questions'][1]['contextPassageVi'] + cn_bundle['questions'][1]['stem'])

            assert nn_bundle['subject'] == 'CONG_NGHE_NN'
            assert nn_bundle['subjectLabelVi'] == 'Công nghệ (Nông nghiệp)'
            assert [q['questionFormat'] for q in nn_bundle['questions']] == ['MULTIPLE_CHOICE', 'TRUE_FALSE']
            assert 'pH' in nn_bundle['questions'][0]['stem'] or 'đất' in nn_bundle['questions'][0]['stem'].lower()
            assert 'thủy sản' in (nn_bundle['questions'][1]['contextPassageVi'] + nn_bundle['questions'][1]['stem']).lower()
    finally:
        eng.dispose()


def test_t178_gdkt_pl_maps_to_own_pedagogy_rule() -> None:
    assert normalize_subject_code('GDKT_PL') == 'GDKT_PL'
    assert normalize_subject_code('GDCD') == 'GDKT_PL'
    assert 'GDKT_PL' in SUBJECT_PEDAGOGY_RULES_VI
    assert 'quy phạm pháp luật' in SUBJECT_PEDAGOGY_RULES_VI['GDKT_PL']
    assert SUBJECT_PEDAGOGY_RULES_VI['GDKT_PL'] != SUBJECT_PEDAGOGY_RULES_VI['TOAN']

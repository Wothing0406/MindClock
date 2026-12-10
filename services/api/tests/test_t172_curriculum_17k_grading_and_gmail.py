from __future__ import annotations

from datetime import date
from email.message import EmailMessage
import json
from pathlib import Path
from unittest.mock import MagicMock, patch

from app.config import Settings
from app.routes.auth import _format_sender_address, _normalize_smtp_password, _send_smtp_message
from app.services.curriculum_catalog_service import (
    build_baseline_pacing_matrix,
    resolve_slot_directive_for_topic,
)
from app.services.question_generator import (
    FORMAT_TRUE_FALSE,
    generate_exam_or_practice_set,
    grade_and_explain_submission,
    sanitize_student_ui_text,
    split_explanation_into_lines,
)
from app.services.vnhsge_corpus_analyzer import (
    ensure_distilled_vnhsge_templates_seeded,
)


class _MemoryStore:
    def __init__(self) -> None:
        self._cols: dict[str, dict[str, dict]] = {}

    def get_document(self, collection: str, doc_id: str) -> dict | None:
        doc = self._cols.get(collection, {}).get(doc_id)
        return dict(doc) if doc is not None else None

    def set_document(self, collection: str, doc_id: str, data: dict, merge: bool = True) -> dict:
        col = self._cols.setdefault(collection, {})
        if merge and doc_id in col:
            merged = dict(col[doc_id])
            merged.update(data)
            col[doc_id] = merged
        else:
            col[doc_id] = dict(data)
        return dict(col[doc_id])

    def list_documents(self, collection: str, limit: int | None = None) -> list[dict]:
        items = [dict(v) for v in self._cols.get(collection, {}).values()]
        return items[:limit] if limit is not None else items

    def query_documents(self, collection: str, filters: dict | None = None, limit: int | None = None, **kwargs) -> list[dict]:
        items = self.list_documents(collection)
        if filters:
            items = [
                d for d in items
                if all(d.get(k) == v for k, v in filters.items())
            ]
        return items[:limit] if limit is not None else items

    def count_documents(self, collection: str) -> int:
        return len(self._cols.get(collection, {}))


def _mock_settings() -> Settings:
    return Settings(
        app_env='test',
        gemini_mock_mode=True,
        gemini_api_key='',
    )


def test_hk1_and_week14_never_leak_hk2_topics_or_wrong_grade() -> None:
    store = _MemoryStore()
    settings = _mock_settings()

    # 1. Toán Lớp 12 ở Học kì 1: không được rò Nguyên hàm - Tích phân hoặc Xác suất có điều kiện (HK2)
    hk2_math12_forbidden = {'nguyen_ham_tich_phan', 'xac_suat_co_dieu_kien', 'phuong_trinh_mp_dt_mc_oxyz'}
    bundle_math12 = generate_exam_or_practice_set(
        store,
        settings=settings,
        subject='TOAN',
        grade='Lớp 12',
        question_count=12,
        pacing_scope='hk1',
        school_week_override=14,
        prefer_live_gemini=False,
    )
    assert len(bundle_math12['questions']) == 12
    math12_topics = {str(q.get('topic') or q.get('topicId')) for q in bundle_math12['questions']}
    assert math12_topics.isdisjoint(hk2_math12_forbidden), f'Leaked HK2 Math 12 topics: {math12_topics}'
    # Khái quát đa chương: đề 12 câu phải phủ ít nhất 2 chuyên đề HK1 khác nhau
    assert len(math12_topics) >= 2

    # 2. Vật lí Lớp 12 ở tuần 14 (auto -> HK1): không rò Từ trường hay Vật lí hạt nhân (HK2)
    hk2_phys12_forbidden = {'tu_truong_cam_ung', 'vat_ly_hat_nhan'}
    bundle_phys12 = generate_exam_or_practice_set(
        store,
        settings=settings,
        subject='VAT_LY',
        grade='Lớp 12',
        question_count=12,
        pacing_scope='auto',
        school_week_override=14,
        prefer_live_gemini=False,
    )
    phys12_topics = {str(q.get('topic') or q.get('topicId')) for q in bundle_phys12['questions']}
    assert phys12_topics.isdisjoint(hk2_phys12_forbidden), f'Leaked HK2 Physics 12 topics: {phys12_topics}'

    # 3. Toán Lớp 10 ở HK1: không được rò chuyên đề Oxyz hay Tích phân của Lớp 12
    bundle_math10 = generate_exam_or_practice_set(
        store,
        settings=settings,
        subject='TOAN',
        grade='Lớp 10',
        question_count=6,
        pacing_scope='hk1',
        school_week_override=12,
        prefer_live_gemini=False,
    )
    for q in bundle_math10['questions']:
        stem_low = str(q.get('stem') or q.get('stemVi') or '').lower()
        assert 'oxyz' not in stem_low
        assert str(q.get('topic') or q.get('topicId')) not in {'vecto_khong_gian_oxyz', 'nguyen_ham_tich_phan'}

    # 4. Directive theo môn/chương không rò đạo hàm sang Lịch sử
    hist_directive, _ = resolve_slot_directive_for_topic(
        subject_code='LICH_SU',
        grade='12',
        topic_id='cach_mang_thang_tam_1945',
        slot_index=0,
    )
    assert 'Oxyz' not in hist_directive and 'đạo hàm' not in hist_directive.lower()


def test_pacing_matrix_week15_does_not_cross_into_semester2() -> None:
    matrix = build_baseline_pacing_matrix(15, pacing_scope='auto')
    toan12 = matrix['12']['TOAN']
    eligible_ids = {
        t['topicId'] for t in (toan12['currentTopics'] + toan12['studiedTopics'])
    }
    assert 'nguyen_ham_tich_phan' not in eligible_ids
    assert 'xac_suat_co_dieu_kien' not in eligible_ids


def test_17k_distilled_patterns_seeded_non_verbatim_and_clean_keys() -> None:
    bp_path = Path(__file__).resolve().parents[1] / 'app' / 'data' / 'vnhsge_blueprint_index.json'
    bp = json.loads(bp_path.read_text(encoding='utf-8'))
    hoa_topics = (bp.get('subjects') or {}).get('HOA_HOC', {}).get('topics', {})
    assert ' dan_xuat_hydrocarbon' not in hoa_topics
    assert 'dan_xuat_hydrocarbon' in hoa_topics

    store = _MemoryStore()
    seeded_count = ensure_distilled_vnhsge_templates_seeded(store)
    assert seeded_count >= 90
    templates = store.list_documents('vnhsge_templates')
    assert len(templates) >= 90
    for tpl in templates[:20]:
        assert tpl.get('neverServeVerbatim') is True
        assert 'rawStem' not in tpl
        assert str(tpl.get('structuralSkeletonVi') or '').strip() != ''


def test_multiline_step_splitting_and_part2_grading_no_pipe_gluing() -> None:
    glued = (
        'Bước 1: Lập biểu thức thể tích V = πR²h.,Bước 2: Tính đạo hàm V\'(h) trên khoảng (0; 6).,'
        'Bước 3: Giải V\'(h) = 0 được h = 4.'
    )
    lines = split_explanation_into_lines(glued)
    assert len(lines) == 3
    assert lines[0].startswith('Bước 1:')
    assert lines[1].startswith('Bước 2:')
    assert lines[2].startswith('Bước 3:')

    preserved = sanitize_student_ui_text('Bước 1: Tính đạo hàm.\nBước 2: Kết luận cực trị.')
    assert '\n' in preserved

    tf_doc = {
        'questionId': 'q_tf_multiline_check',
        'subject': 'TOAN',
        'grade': '12',
        'topicId': 'ung_dung_dao_ham',
        'topicTitleVi': 'Ứng dụng đạo hàm',
        'questionFormat': FORMAT_TRUE_FALSE,
        'stemVi': 'Cho hàm số y = x³ - 3x + 1.',
        'statements': [
            {'key': 'a', 'label': 'a', 'statementVi': 'y\' = 3x² - 3.', 'isTrue': True, 'explanationVi': 'Đạo hàm đúng là 3x² - 3.'},
            {'key': 'b', 'label': 'b', 'statementVi': 'Hàm đạt cực đại tại x = 1.', 'isTrue': False, 'explanationVi': 'Tại x = 1 hàm đạt cực tiểu.'},
            {'key': 'c', 'label': 'c', 'statementVi': 'Giá trị cực đại bằng 3.', 'isTrue': True, 'explanationVi': 'y(-1) = -1 + 3 + 1 = 3.'},
            {'key': 'd', 'label': 'd', 'statementVi': 'Đồ thị cắt trục tung tại (0; 1).', 'isTrue': True, 'explanationVi': 'Thay x = 0 được y = 1.'},
        ],
        'solution': {
            'coreMethodVi': 'Khảo sát dấu đạo hàm.',
            'stepByStepVi': ['Bước 1: Tính y\' = 3x² - 3.', 'Bước 2: Lập bảng biến thiên.'],
        },
    }
    store = _MemoryStore()
    graded = grade_and_explain_submission(
        store,
        question_doc=tf_doc,
        true_false_choices=[True, True, False, True],
        settings=_mock_settings(),
    )
    assert graded['earnedPoints'] == 0.25  # đúng 2/4 ý (a, d) -> 0.25 điểm
    assert ' | ' not in graded['whereWentWrongVi']
    assert '\n' in graded['whereWentWrongVi']
    assert ' | ' not in graded['explanationVi']
    assert '\n' in graded['explanationVi']


def test_gmail_smtp_password_normalization_and_ssl_vs_starttls() -> None:
    assert _normalize_smtp_password('smtp.gmail.com', 'abcd efgh ijkl mnop') == 'abcdefghijklmnop'
    assert _format_sender_address('', 'mindclock@gmail.com') == 'MindClock <mindclock@gmail.com>'

    msg = EmailMessage()
    msg['Subject'] = 'Test'
    msg['From'] = 'MindClock <mindclock@gmail.com>'
    msg['To'] = 'hocsinh@gmail.com'
    msg.set_content('123456')

    with patch('app.routes.auth.smtplib.SMTP_SSL') as mock_ssl:
        client_ssl = MagicMock()
        mock_ssl.return_value.__enter__.return_value = client_ssl
        _send_smtp_message(
            smtp_host='smtp.gmail.com',
            smtp_port=465,
            smtp_user='mindclock@gmail.com',
            smtp_password='abcd efgh ijkl mnop',
            msg=msg,
        )
        client_ssl.login.assert_called_once_with('mindclock@gmail.com', 'abcdefghijklmnop')
        client_ssl.send_message.assert_called_once()

    with patch('app.routes.auth.smtplib.SMTP') as mock_starttls:
        client_tls = MagicMock()
        mock_starttls.return_value.__enter__.return_value = client_tls
        _send_smtp_message(
            smtp_host='smtp.gmail.com',
            smtp_port=587,
            smtp_user='mindclock@gmail.com',
            smtp_password='abcd efgh ijkl mnop',
            msg=msg,
        )
        client_tls.starttls.assert_called_once()
        client_tls.login.assert_called_once_with('mindclock@gmail.com', 'abcdefghijklmnop')
        client_tls.send_message.assert_called_once()


def test_t175_grade10_fallback_never_leaks_oxyz_or_grade12() -> None:
    from app.services.question_generator import (
        FORMAT_SHORT_ANSWER,
        _build_verified_qd764_fallback_item,
    )

    item = _build_verified_qd764_fallback_item(
        subject='TOAN',
        grade='Lớp 10',
        topic='ham_so_10',
        topic_title_vi='Hàm số bậc hai',
        q_format=FORMAT_SHORT_ANSWER,
        pacing_state='CURRENT_CLASSROOM',
        score_band='6.5-8.0',
        exam_year=2026,
        real_context_vi='quỹ đạo ném bóng',
    )
    stem = str(item.get('stem', ''))
    assert 'Oxyz' not in stem
    assert 'cấp số cộng' not in stem.lower()

    from fastapi.testclient import TestClient
    from app.main import app

    with TestClient(app) as client:
        ver_res = client.get('/v1/app-version')
        assert ver_res.status_code == 200
        ver_data = ver_res.json().get('data') or ver_res.json()
        assert ver_data.get('webBuildId') == '2026.12.10-t175'
        assert int(ver_data.get('androidVersionCode', 0)) >= 2

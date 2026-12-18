from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.db.base import Base, build_engine, create_session_factory
from app.main import create_app
from app.services.question_generator import (
    infer_question_diagram_spec,
    sanitize_student_question_doc,
    sanitize_student_ui_text,
)


def _make_test_client(tmp_path: Path) -> TestClient:
    cfg = Settings(
        _env_file=None,
        app_env='test',
        database_url=f'sqlite+pysqlite:///{tmp_path / "t151_api.db"}',
        allow_dev_bearer=True,
        local_dev_bearer_uid_fallback=True,
        gemini_mock_mode=True,
        gemini_api_key=SecretStr(''),
        jwt_secret_key='t151-secret-key-for-testing-only-32bytes!',
    )
    app = create_app(cfg)
    engine = build_engine(cfg)
    Base.metadata.create_all(bind=engine)
    return TestClient(app)


def test_t151_sanitize_student_question_doc_strips_all_jargon_and_blind_figure_refs() -> None:
    dirty_cached_doc = {
        'questionId': 'gq_legacy_cached_oxyz_01',
        'subject': 'TOAN',
        'grade': '12',
        'topic': 'vecto_khong_gian',
        'topicTitleVi': (
            'Chuyên đề: Vectơ và hệ trục tọa độ trong không gian Oxyz '
            '(Thông hiểu – Vận dụng (7,0 – 8,5 điểm · Bám sát bài đang học trên lớp)) · '
            'Nguồn: Gemini AI Thời Gian Thực (gemini-flash-lite-latest) · '
            'Khuôn mẫu VNHSGE-TOAN-G12-VECTO_KHONG_GIAN'
        ),
        'difficultyLabelVi': 'Thông hiểu – Vận dụng (chuẩn QĐ 764)',
        'examPart': 1,
        'examPartLabelVi': 'PHẦN 1 · MULTIPLE_CHOICE',
        'questionFormat': 'MULTIPLE_CHOICE',
        'scopeBadgeVi': 'Môn Toán · Nguồn: Gemini AI Thời Gian Thực · QĐ 764/QĐ-BGDĐT',
        'sourceLabelVi': 'Nguồn: Gemini AI Thời Gian Thực',
        'stem': (
            'Trong không gian Oxyz như hình vẽ bên, cho điểm A(2; -1; 3). '
            'Hình chiếu vuông góc của A lên mặt phẳng (Oxy) có tọa độ là:'
        ),
        'options': ['M(2; -1; 0)', 'N(0; 0; 3)', 'P(2; 0; 3)', 'Q(0; -1; 3)'],
        'correctIndex': 0,
    }
    cleaned = sanitize_student_question_doc(dirty_cached_doc)

    forbidden = [
        'Gemini',
        'gemini-flash',
        'VNHSGE',
        '764',
        'MULTIPLE_CHOICE',
        'Khuôn mẫu',
        'Nguồn:',
        'Thông hiểu',
        'Vận dụng',
    ]
    visible_concat = ' | '.join(
        [
            str(cleaned.get('examPartLabelVi', '')),
            str(cleaned.get('topicTitleVi', '')),
            str(cleaned.get('difficultyLabelVi', '')),
            str(cleaned.get('scopeBadgeVi', '')),
            str(cleaned.get('sourceLabelVi', '')),
        ]
    )
    for token in forbidden:
        assert token not in visible_concat, f'Forbidden token {token!r} leaked in {visible_concat!r}'

    assert 'như hình vẽ bên' not in cleaned['stem'].lower()
    assert 'như hình minh họa bên dưới' in cleaned['stem'].lower()
    assert isinstance(cleaned.get('diagramSpec'), dict)
    assert cleaned['diagramSpec']['kind'] == 'space_oxyz'

    # Khi bài toán chữ không có hình minh họa -> phải gỡ hẳn cụm "như hình vẽ bên" mù
    blind_no_fig = sanitize_student_question_doc(
        {
            'questionId': 'gq_blind_ref_02',
            'subject': 'LICH_SU',
            'grade': '12',
            'topic': 'cach_mang_thang_tam',
            'topicTitleVi': 'Cách mạng tháng Tám 1945',
            'examPart': 1,
            'questionFormat': 'MULTIPLE_CHOICE',
            'stem': 'Sự kiện lịch sử năm 1945 như hình vẽ bên có ý nghĩa nào sau đây?',
            'options': ['A', 'B', 'C', 'D'],
            'correctIndex': 0,
        }
    )
    assert blind_no_fig['diagramSpec'] is None
    assert 'như hình vẽ bên' not in blind_no_fig['stem'].lower()


def test_t151_infer_diagram_specs_across_stem_types() -> None:
    s1 = infer_question_diagram_spec(
        {
            'subject': 'TOAN',
            'topic': 'khao_sat_ham_so',
            'stem': 'Cho hàm số y = x³ - 3x + 2 có bảng biến thiên trên đoạn [-2; 2].',
        }
    )
    assert s1 is not None and s1['kind'] == 'variation_table'
    assert s1['params']['x1'] == '-1'
    assert s1['params']['x2'] == '1'

    # Khi đề chỉ nêu y = f(x) mà không cho công thức hay cực trị cụ thể -> không tự bịa số liệu bảng biến thiên
    assert (
        infer_question_diagram_spec(
            {
                'subject': 'TOAN',
                'topic': 'khao_sat_ham_so',
                'stem': 'Cho hàm số y = f(x) có bảng biến thiên trên đoạn [-2; 2].',
            }
        )
        is None
    )

    s2 = infer_question_diagram_spec(
        {
            'subject': 'TOAN',
            'topic': 'khao_sat_ham_so',
            'stem': 'Đồ thị hàm số y = (2x - 1)/(x + 1) có tiệm cận ngang là:',
        }
    )
    assert s2 is not None and s2['kind'] == 'function_graph'

    s3 = infer_question_diagram_spec(
        {
            'subject': 'VAT_LY',
            'topic': 'mach_dien_xoay_chieu',
            'stem': 'Đặt điện áp xoay chiều vào hai đầu đoạn mạch RLC nối tiếp.',
        }
    )
    assert s3 is not None and s3['kind'] == 'wave_circuit'

    s4 = infer_question_diagram_spec(
        {
            'subject': 'DIA_LY',
            'topic': 'kinh_te_vung',
            'stem': 'Căn cứ vào biểu đồ sản lượng xuất khẩu qua các năm 2021: 312; 2022: 371; 2023: 355 (tỷ USD), nhận xét nào đúng?',
        }
    )
    assert s4 is not None and s4['kind'] == 'bar_chart'
    assert len(s4['params']['bars']) == 3


def test_t151_generate_practice_supports_12_and_22_question_3part_exams_cleanly(
    tmp_path: Path,
) -> None:
    client = _make_test_client(tmp_path)

    res_22 = client.post(
        '/v1/exams/generate-practice',
        json={
            'subjectCode': 'TOAN',
            'gradeLevel': 'Lớp 12',
            'playerLevel': 4,
            'questionCount': 22,
            'adaptiveMode': 'transition',
            'timedExam': False,
            'includeSolutionForPractice': True,
        },
    )
    assert res_22.status_code == 200, res_22.text
    body = res_22.json()
    qs = body['questions']
    assert len(qs) == 22

    part_counts = {1: 0, 2: 0, 3: 0}
    for q in qs:
        part_counts[int(q['examPart'])] = part_counts.get(int(q['examPart']), 0) + 1
        header_blob = f"{q.get('examPartLabelVi', '')} | {q.get('topicTitleVi', '')} | {q.get('sourceLabelVi', '')}"
        for bad in ('Gemini', 'VNHSGE', '764', 'MULTIPLE_CHOICE', 'TRUE_FALSE', 'SHORT_ANSWER', 'Nguồn:', 'Khuôn mẫu'):
            assert bad not in header_blob

    assert part_counts == {1: 12, 2: 4, 3: 6}
    assert sanitize_student_ui_text(body.get('scopeBadgeVi', '')) == body.get('scopeBadgeVi', '')

from __future__ import annotations

from app.services.diagram_spec_service import (
    infer_question_diagram_spec,
    validate_latex_delimiters,
)


def test_t187_latex_delimiters_and_verified_diagrams() -> None:
    # TC-1: Unbalanced $, braces, and broken \t tab escape in LaTeX
    ok, _ = validate_latex_delimiters(r'Tính $U_d = 380\text{ V}$ và $U_p = U_d / \sqrt{3}$.')
    assert ok is True
    bad_dollar, _ = validate_latex_delimiters('Giá trị $x^2 + 1 = 5 không đóng')
    assert bad_dollar is False
    bad_brace, _ = validate_latex_delimiters(r'Phân số $\frac{1}{2$')
    assert bad_brace is False
    bad_tab, _ = validate_latex_delimiters('Kết quả $380\text{ V}$')
    assert bad_tab is False

    # TC-2: CONG_NGHE_CN three_phase_circuit (star Y)
    spec_cn = infer_question_diagram_spec(
        {
            'subject': 'CONG_NGHE_CN',
            'stem': 'Một tải điện 3 pha đối xứng nối sao có điện áp dây U_d = 380 V. Tính điện áp pha.',
        }
    )
    assert spec_cn is not None
    assert spec_cn['kind'] == 'three_phase_circuit'
    assert spec_cn['params']['connection'] == 'star'
    assert '380' in spec_cn['params']['lineVoltageTex']

    # TC-3: CONG_NGHE_NN ph_scale_bar (pH = 4,2 acid soil)
    spec_nn = infer_question_diagram_spec(
        {
            'subject': 'CONG_NGHE_NN',
            'stem': 'Mẫu đất trồng lúa có pH = 4,2. Cần bón vôi nông nghiệp để cải tạo độ chua như thế nào?',
        }
    )
    assert spec_nn is not None
    assert spec_nn['kind'] == 'ph_scale_bar'
    assert spec_nn['params']['phValue'] == 4.2
    assert spec_nn['params']['zoneLabelVi'] == 'Chua'

    # TC-4: Plain text question -> no spurious diagram
    spec_none = infer_question_diagram_spec(
        {
            'subject': 'TOAN',
            'stem': 'Tính giá trị của biểu thức 2 + 3 * 4.',
        }
    )
    assert spec_none is None

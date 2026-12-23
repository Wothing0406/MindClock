from app.services.cafe_npc_catalog import CAFE_NPC_BY_ID
from app.services.npc_dialogue_enhancer import build_smart_npc_reply


def reply_for(question: str) -> str:
    return build_smart_npc_reply(
        npc=CAFE_NPC_BY_ID['thay-kien-toan'],
        question_text=question,
        grade_level='Lớp 12',
        subject_code='TOAN',
    ).reply_text_vi


def test_box_vertex_question_uses_box_vectors() -> None:
    reply = reply_for("Quy tắc tìm đỉnh C' hình hộp Oxyz nhanh nhất?")
    assert 'AB' in reply and 'AD' in reply
    assert 'pháp tuyến' not in reply


def test_plane_question_keeps_normal_vector_guidance() -> None:
    assert 'pháp tuyến' in reply_for('Lập phương trình mặt phẳng Oxyz cần chú ý gì?')


def test_general_coordinate_question_is_not_assumed_to_be_a_plane() -> None:
    assert 'pháp tuyến' not in reply_for('Tìm tọa độ điểm M trong Oxyz')


def test_other_box_vertex_does_not_get_c_prime_formula() -> None:
    reply = reply_for("Tìm tọa độ đỉnh B' của hình hộp ABCD.A'B'C'D' khi biết đỉnh C'")
    assert "AC' = AB + AD + AA'" not in reply
    assert 'đỉnh cần tìm' in reply


def test_box_without_named_target_asks_for_details() -> None:
    reply = reply_for('Quy tắc tìm đỉnh hình hộp khi biết ba điểm?')
    assert "AC' = AB + AD + AA'" not in reply
    assert 'đỉnh cần tìm' in reply


def test_box_and_plane_asks_which_one_is_requested() -> None:
    reply = reply_for("Tìm đỉnh B' của hình hộp khi biết mặt phẳng chứa đáy")
    assert 'đại lượng cần tìm' in reply
    assert "AC' = AB + AD + AA'" not in reply


def test_named_c_prime_supports_unicode_prime() -> None:
    reply = reply_for('Quy tắc tìm tọa độ đỉnh C′ hình hộp là gì?')
    assert "vectơ AC' = AB + AD + AA'" in reply

from app.services.cafe_npc_catalog import CAFE_NPC_BY_ID
from app.services.npc_dialogue_enhancer import build_smart_npc_reply


def ask(npc_id: str, question: str, subject: str | None = None):
    return build_smart_npc_reply(
        npc=CAFE_NPC_BY_ID[npc_id],
        question_text=question,
        grade_level='Lớp 12',
        subject_code=subject,
    )


def test_math_table_is_not_mistaken_for_it() -> None:
    reply = ask('thay-kien-toan', 'Tìm cực trị bằng bảng biến thiên').reply_text_vi
    assert "Tính y'" in reply
    assert 'Tin học' not in reply


def test_physics_plane_is_not_mistaken_for_math_and_reply_is_complete() -> None:
    answer = ask('anh-hai-ly', 'Từ thông qua mặt phẳng khung dây như thế nào?')
    assert 'Cảm ứng điện từ' in answer.reply_text_vi
    assert '90° - góc đó!' in answer.reply_text_vi
    assert 'điểm đi qua' not in answer.reply_text_vi
    assert answer.follow_up_hint_vi.endswith('góc bao nhiêu độ vậy em?')


def test_matching_table_topic_still_works_for_it_and_geography() -> None:
    it_reply = ask('anh-khoa-it', 'Thiết kế bảng HTML').reply_text_vi
    geography_reply = ask('co-ha-dia', 'Chọn biểu đồ từ bảng số liệu cơ cấu').reply_text_vi
    assert 'Tin học' in it_reply
    assert 'biểu đồ Địa lí' in geography_reply


def test_sql_table_is_not_mistaken_for_html_formatting() -> None:
    reply = ask('anh-khoa-it', 'Trong SQL làm sao tạo bảng có khóa chính?').reply_text_vi
    assert 'Khóa chính' in reply
    assert 'đường viền' not in reply


def test_general_electrical_heating_is_not_assumed_to_be_ideal_gas() -> None:
    reply = ask('anh-hai-ly', 'Dòng điện làm tăng nhiệt độ dây dẫn như thế nào?').reply_text_vi
    assert 'Khí lý tưởng' not in reply
    assert 'Cảm ứng điện từ' not in reply


def test_general_integral_is_not_assumed_to_be_a_motion_problem() -> None:
    reply = ask('thay-kien-toan', 'Tính tích phân của hàm số f(x) = x²?').reply_text_vi
    assert 'nguyên hàm' in reply
    assert 'quãng đường' not in reply


def test_npc_specialty_cannot_be_overridden_by_client_subject() -> None:
    reply = ask('anh-hai-ly', 'Từ thông qua mặt phẳng khung dây?', 'TOAN').reply_text_vi
    assert 'Cảm ứng điện từ' in reply
    assert 'điểm đi qua' not in reply


def test_general_npc_uses_chosen_subject_or_asks_for_context() -> None:
    chosen = ask('linh-ban-hoc', 'Tính cực trị bằng bảng biến thiên', 'TOAN').reply_text_vi
    unspecified = ask('linh-ban-hoc', 'Tính cực trị bằng bảng biến thiên').reply_text_vi
    assert "Tính y'" in chosen
    assert 'Tin học' not in unspecified
    assert 'xác định dữ kiện' in unspecified


def test_long_question_excerpt_is_marked_and_guidance_finishes() -> None:
    question = 'Giải thích ' + 'điều này ' * 20
    reply = ask('anh-hai-ly', question).reply_text_vi
    assert '…' in reply
    assert reply.endswith('chi phối hiện tượng.')

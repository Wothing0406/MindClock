from app.services.npc_speech_text import build_vietsub_segments, synthesis_text_if_complete


def test_guest_speech_limit_keeps_text_complete() -> None:
    assert synthesis_text_if_complete('x' * 280, max_chars=280) == 'x' * 280
    assert synthesis_text_if_complete('x' * 281, max_chars=280) is None
    assert synthesis_text_if_complete('  xin chào  ', max_chars=280) == 'xin chào'
    assert synthesis_text_if_complete('   ', max_chars=280) is None


def test_authenticated_speech_limit_keeps_text_complete() -> None:
    assert synthesis_text_if_complete('x' * 800, max_chars=800) == 'x' * 800
    assert synthesis_text_if_complete('x' * 801, max_chars=800) is None


def test_segments_cover_full_reply_not_the_two_line_preview() -> None:
    reply = ('Đây là một câu giải thích đầy đủ về bài học. ' * 8).strip()
    segments = build_vietsub_segments(reply, ['Bản tóm tắt khác nội dung.'])
    assert len(segments) > 2
    assert ' '.join(segment['textVi'] for segment in segments) == reply
    assert segments[0]['startMs'] == 0
    assert all(segment['endMs'] > segment['startMs'] for segment in segments)
    assert all(first['endMs'] == second['startMs'] for first, second in zip(segments, segments[1:]))


def test_segments_do_not_truncate_long_unbroken_terms() -> None:
    reply = 'Tên ' + 'x' * 100 + ' kết thúc.'
    segments = build_vietsub_segments(reply, [])
    assert ' '.join(segment['textVi'] for segment in segments) == reply

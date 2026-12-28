# Tests — T218

| AC | Test Case | Kết quả |
|---|---|---|
| AC-1 | Hóa học (tristearin đun nóng 17,8 kg) không vẽ `heating_curve` Vật lí | PASS (`t218AlarmFlowLatexDiagram.test.tsx`) |
| AC-2 | Phục hồi `$n =\nrac{17,8}{890} = 0,02 ext{ kmol}$` & `0,06imes40` sạch KaTeX, `.mc-math-inline` không scrollbar | PASS (`t218AlarmFlowLatexDiagram.test.tsx`, `test_t218_alarm_flow_and_latex.py`) |
| AC-3 | Đúng/Sai sai báo số ý đúng/sai không lộ chữ cái `a/b/c/d`; xong hiện giải thích từng ý qua `StepExplanationList` | PASS (`t218AlarmFlowLatexDiagram.test.tsx`, `test_t218_alarm_flow_and_latex.py`) |
| AC-4 | `load_challenge_deck` trả đủ 3 dạng (trắc nghiệm / trả lời ngắn / đúng-sai) | PASS (`test_t218_alarm_flow_and_latex.py`, `test_t153`, `test_t212`) |
| AC-5 | Hoàn thành câu theo đúng buổi (`sáng/trưa/chiều/tối`) + WS heartbeat 25s + token mới khi reconnect | PASS (`test_t153`, `t218AlarmFlowLatexDiagram.test.tsx`) |
| AC-6 | Popup báo thức khóa toàn màn hình không nút bỏ qua; giải xong bấm `Vào bàn học` sang `CafeGameScreen` mang đúng `HOA_HOC` + bộ chọn môn trực tiếp | PASS (`t218AlarmFlowLatexDiagram.test.tsx`) |
| AC-7 | `submit_focus_shift_checkout` ghi `XpLedger(focus_shift_completed)` + `build_streak_snapshot` cộng chuỗi | PASS (`test_t218_alarm_flow_and_latex.py`) |
| Full Suite | Web `tsc -b` + Vitest `16/16` (`46/46`) + `vite build` (2.75s); Backend `ios_web_api` pytest `13/13` | PASS (2026-12-28) |

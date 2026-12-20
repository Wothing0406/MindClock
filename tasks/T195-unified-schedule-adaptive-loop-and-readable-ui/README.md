# T195 — Unified TKB Sáng/Chiều, G10–12 + Ôn nền, Physics/Chem Diagrams & Readability

**Trạng thái:** `done`

## Mục tiêu
Khắc phục triệt để các vấn đề thực tế từ ảnh TKB **Trường THPT Trần Quí Cáp (12/20)** và phản hồi UX:
1. Giữ nguyên `position` `1..5` (Sáng `S1..S5`) và `6..10` (Chiều `C1..C5`) trong `PUT /v1/timetable`, hiển thị đúng giờ & buổi Sáng/Chiều/Tối trên khung đầu trang và bản xem trước OCR.
2. Thêm bộ lọc **`Lớp 10 | Lớp 11 | Lớp 12 | Ôn nền 10–11`** + thời lượng linh hoạt `[15, 25, 30, 45, 60, 90, 120]` trong `FocusShiftScreen`.
3. Thêm 2 sơ đồ trực quan Lý/Hóa trong `QuestionDiagramCard`: **`harmonic_wave`** (đồ thị dao động/sóng sin) và **`chem_reaction_card`** (phương trình hóa học kèm điều kiện/thuận nghịch).
4. Tăng độ rõ & cỡ chữ cơ bản (`body: 16px`, `--ink-muted: #42506a`, `.btn-compact`, `.field-label`, `.brand-sub`).
5. Thêm bộ nhớ vòng lặp thích ứng trong ca học (`session_weak_topics`, `session_mid_check_resolved`) ở Godot `cafe_state.gd` & `cafe_main_controller.gd`.

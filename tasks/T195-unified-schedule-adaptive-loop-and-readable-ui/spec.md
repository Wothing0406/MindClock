# Spec — T195
- AC1: `PUT /v1/timetable` giữ `position` `1..5` (Sáng S1–S5) và `6..10` (Chiều C1–C5), chỉ tịnh tiến khi trùng vị trí cùng ngày.
- AC2: Khung đầu trang `Hôm nay · Sáng / Chiều / Tối` và preview OCR xếp đúng tiết `C1..C5` vào buổi **Chiều** kèm giờ thực (`07:00–11:15`, `13:00–17:15`).
- AC3: `FocusShiftScreen` có bộ chọn `Lớp 10`, `Lớp 11`, `Lớp 12`, `Ôn nền 10–11` lấy từ `/v1/catalog/curriculum`.
- AC4: `QuestionDiagramCard` vẽ được `harmonic_wave` và `chem_reaction_card`.
- AC5: Nâng cỡ chữ & độ tương phản dễ đọc hơn trên Web PWA.
- AC6: Godot `cafe_state.gd` & `cafe_main_controller.gd` theo dõi chủ đề sai & số lượt gỡ giữa ca.

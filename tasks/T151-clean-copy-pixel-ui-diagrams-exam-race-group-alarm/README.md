# T151 — Dọn Sạch 100% Từ Kỹ Thuật, Minh Họa Hình Học/Đồ Thị, Đua Đề 12–22 Câu, Chuông Nhóm Giữ Chuỗi & Đồng Bộ UI Pixel Art

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết trọn vẹn 5 vấn đề thực tế trên App & Game:
  1. **Xoá 100% từ ngữ kỹ thuật, tên công nghệ & tên chuẩn trên toàn bộ UI** (`Gemini`, `VNHSGE`, `QĐ 764`, `Khuôn mẫu`, `Nguồn:`, `MULTIPLE_CHOICE`, `TRUE_FALSE`, `SHORT_ANSWER`, `Thông hiểu/Vận dụng`, `TTS`, `Giọng AI`, `Mastery`, `DELTA`), kể cả lọc sạch dữ liệu cache cũ trong PostgreSQL.
  2. **Hỗ trợ Hình Minh Họa trực quan cho bài toán/khoa học (`QuestionDiagramCard`):** vẽ vector sắc nét Hệ trục/Đồ thị hàm số, Không gian `Oxyz`, Bảng biến thiên, Sóng/Mạch điện và Biểu đồ cột; cấm tuyệt đối câu hỏi tham chiếu "hình vẽ bên" mù.
  3. **Mở rộng quy mô đề 3 phần (`12 câu Đua Tốc Độ` & `22 câu Đủ 3 Phần`) + Đua Thời Gian & Điểm Số:** bổ sung bộ chọn số câu thực chiến, thanh nhịp độ đua thời gian/điểm thang `10,0` và Bảng Xếp Hạng Đua Đề ngay sau khi nộp bài.
  4. **Chuông Hẹn Giờ Học Nhóm & Quy tắc Giữ Chuỗi Nhóm chặt chẽ:** đặt chuông hẹn giờ nhóm thật trên máy (`AlarmSchedulerService`) từ màn Nhóm, hiển thị trạng thái điểm danh vào bàn, bảng đua điểm ca học của thành viên và điều kiện cộng Chuỗi Nhóm (`>= 2` thành viên cùng hoàn thành ca hẹn) tách bạch công bằng với Chuỗi Cá Nhân.
  5. **Đồng bộ thẩm mỹ Pixel Art ấm sáng 100% trong Quán Cafe 2D (`cafe_main_controller.gd`):** thay toàn bộ khung tối đen bo tròn hiện đại (`#101A30`, `corner_radius = 14`) ở khung chat, mic, hotbar, modal sang khung gỗ & giấy kem Pixel Art góc vuông nổi khối (`corner_radius = 2`, viền kép pixel gỗ `#5A3921`, nút lún cạnh đáy).
- **Nguồn yêu cầu:** Yêu cầu trực tiếp kèm ảnh chụp màn hình từ Long (`2026-12-08 17:34`).
- **Chủ sở hữu/reviewer:** AI Coding Agent / Long.
- **Phạm vi file dự kiến:**
  - `services/api/app/services/question_generator.py`, `services/api/app/routes/v1.py`, `services/api/app/services/vnhsge_dynamic_backup.py`
  - `app/lib/ui/core/widgets/question_diagram_card.dart` (mới)
  - `app/lib/domain/services/diagnostic_question_bank.dart`
  - `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`
  - `app/lib/ui/features/cafe/views/cafe_npc_dialogue_sheet.dart`
  - `app/lib/ui/features/community/views/commitment_group_screen.dart`
  - `game_godot/scripts/cafe_main_controller.gd`, `game_godot/scripts/cafe_state.gd`
  - `app/test/t149_practice_transition_and_npc_tts_test.dart`, `app/test/t151_clean_ui_diagram_race_and_group_alarm_test.dart`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T145`, `T148`, `T149`, `T150`
- **Source refs đã đọc:** `AGENTS.md §3–5`, `.agents/skills/vietnamese-education-copy/SKILL.md`, `.agents/skills/frontend-design/SKILL.md`, `question_generator.py`, `diagnostic_practice_sheet.dart`, `cafe_main_controller.gd`, `commitment_group_screen.dart`.
- **Điểm tiếp tục:** Triển khai tuần tự 5 hạng mục, kiểm thử tự động, rebuild Godot WebGL2 + Live Docker API + Release APK và push `origin/main`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định nguyên nhân gốc từ ảnh chụp màn hình (`generated_questions` DB cache + Godot/Flutter headers + dark modern StyleBox).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

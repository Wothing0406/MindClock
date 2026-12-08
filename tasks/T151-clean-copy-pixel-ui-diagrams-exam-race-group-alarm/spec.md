# Spec T151 — Hệ Thống MindClock Sạch Từ Kỹ Thuật, Minh Họa Trực Quan, Đua Đề Thực Chiến, Chuông Nhóm & Pixel UI Đồng Bộ

## 1. Quy tắc ngôn ngữ hiển thị (Zero-Jargon Student Copy)
- Cấm xuất hiện trên mọi màn hình người học (Flutter & Godot & API payload hiển thị): `Gemini`, `VNHSGE`, `QĐ 764`, `764/QĐ`, `Khuôn mẫu`, `Nguồn:`, `MULTIPLE_CHOICE`, `TRUE_FALSE`, `SHORT_ANSWER`, `TTS`, `Giọng AI`, `Thông hiểu`, `Nhận biết`, `Vận dụng`, `Mastery`, `DELTA`.
- Backend `sanitize_student_question_labels()` tự động làm sạch mọi bản ghi trước khi trả về client (kể cả câu lấy từ cache `generated_questions` cũ).
- Nhãn phần thi chuẩn hóa gọn tự nhiên:
  - `Phần 1 · Chọn 1 đáp án`
  - `Phần 2 · Đúng / Sai 4 ý`
  - `Phần 3 · Điền đáp số`

## 2. Hình minh họa trực quan cho bài tập cần hình (`QuestionDiagramCard`)
- Cấm sinh câu hỏi có cụm *"như hình vẽ" / "hình bên"* mà không có dữ liệu hình.
- Bổ sung `diagramKind` & `QuestionDiagramCard` vẽ vector trực tiếp sắc nét (không vỡ hình, chạy cả offline):
  - `function_graph`: Hệ trục tọa độ $Oxy$ & đồ thị hàm số bậc 3 / tiệm cận.
  - `space_oxyz`: Hệ trục không gian $Oxyz$ và mặt phẳng/vectơ minh họa.
  - `variation_table`: Bảng biến thiên ($x$, $y'$, chiều biến thiên $y$).
  - `wave_or_circuit` / `bar_chart`: Đồ thị dao động điều hòa hoặc biểu đồ cột số liệu.

## 3. Đề 3 Phần Đủ Số Lượng Câu & Đua Thời Gian + Điểm Số
- Trên bảng Luyện đề có 3 mức quy mô rõ ràng: `Khởi động (3–6 câu)`, `Đua tốc độ (12 câu · 15p)`, `Đề đủ 3 phần (22 câu · 45p)` (gồm Phần 1 + Phần 2 Đúng/Sai 4 ý + Phần 3 Điền đáp số).
- Thanh Đua Nhịp Độ trực tiếp khi làm bài (Đồng hồ, tốc độ trung bình `giây/câu`, mốc điểm dẫn đầu bàn học) + **Bảng Xếp Hạng Đua Đề** sau khi hoàn thành (xếp hạng theo Điểm thang 10 & Thời gian hoàn thành).

## 4. Hẹn Giờ Học Nhóm → Chuông Bắt Buộc Vào Bàn & Logic Giữ Chuỗi Nhóm / Cá Nhân
- Trên `CommitmentGroupScreen`: thành viên/trưởng nhóm chốt **Giờ Hẹn Học Chung** (VD `20:00`) + môn học, bấm **Bật chuông hẹn nhóm** sẽ lập lịch báo thức thật qua `AlarmSchedulerService` (`id: group_study_<groupId>`).
- Khi chuông reo -> giải câu mở bàn -> điểm danh có mặt vào bàn nhóm.
- **Chuỗi Cá Nhân:** cộng khi cá nhân hoàn thành ca hẹn của mình.
- **Chuỗi Nhóm:** chỉ cộng khi `>= 2` thành viên cùng điểm danh đúng khung giờ hẹn và hoàn thành bài chốt ca (hiển thị rõ trạng thái từng thành viên & bảng đua điểm trong nhóm).

## 5. Giao Diện Pixel Art Sáng Ấm 100% Trong Quán Cafe 2D
- Thay bảng màu tối hiện đại (`#101A30`, `#1C2944`, `corner_radius = 14`) trong `cafe_main_controller.gd` bằng bảng màu **Cozy Pixel Wood & Cream** (`#EAD6B8`, `#FAF1E0`, viền gỗ `#5C3A21`, chữ nâu mực `#2F1B0E`), góc vuông pixel (`corner_radius = 2`), viền nổi cạnh đáy `4px` đồng bộ cho cả Khung Chat, Nút Mic, Hotbar, Bảng Đồng Hồ Solo, Hộp thoại NPC và Bảng Đề.

## Acceptance Criteria
- **AC-T151-01:** Không còn chuỗi `MULTIPLE_CHOICE`, `Gemini`, `VNHSGE`, `Khuôn mẫu`, `Nguồn:`, `QĐ 764`, `Giọng AI`, `TTS` trên UI câu hỏi/hội thoại ở cả Backend response, Flutter và Godot.
- **AC-T151-02:** Câu hỏi thuộc chuyên đề Đồ thị / Oxyz / Dao động / Bảng số liệu hiển thị `QuestionDiagramCard` trực quan rõ nét.
- **AC-T151-03:** Luyện đề cho chọn `12 câu` hoặc `22 câu` đủ 3 phần và hiển thị Bảng Xếp Hạng Đua Điểm & Thời Gian.
- **AC-T151-04:** Màn Nhóm Học Tập cho phép bật Chuông Hẹn Giờ Nhóm local và hiển thị rõ trạng thái điểm danh + quy tắc Chuỗi Nhóm vs Chuỗi Cá Nhân.
- **AC-T151-05:** Toàn bộ UI Godot (`chat_bar`, `btn_mic`, `bottom_hotbar`, `focus_room_panel`, `npc_modal`, `quiz_modal`) dùng Pixel Art frame ấm sáng (`corner_radius <= 2`), pass `build_godot_cafe.py`, `pytest`, `flutter analyze`, `flutter test`, rebuild Live Docker API & Release APK.

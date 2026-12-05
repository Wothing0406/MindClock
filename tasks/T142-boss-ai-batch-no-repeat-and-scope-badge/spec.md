# Đặc tả — T142

## Acceptance Criteria
- **AC-01 (Diệt tận gốc lặp 2 câu & Không fallback mảng 2 câu cố định):**
  - Toàn bộ chế độ Đánh Boss (Flutter Canvas `_buildBossCombatDock`, Flutter RPG Dialog `CafeRpgBattleAndTeamPvpDialog`, Godot `live_boss_dock` + `quiz_modal`) không còn lặp vòng `cursor % 2` trên 2 câu cứng.
  - Duy trì danh sách `askedQuestionIds`; khi chuyển câu tiếp theo luôn loại bỏ toàn bộ câu có ID nằm trong `askedQuestionIds`. Khi kiểm tra liên tiếp `>= 5` câu trong 1 trận Boss, 100% `questionId` và nội dung câu hỏi phải khác nhau.
- **AC-02 (Prefetch ngầm Batch 10 câu khi kho `< 3` câu & AI generation):**
  - Backend `/v1/exams/generate`, `/v1/exams/generate-practice`, `/v1/bosses/encounter` hỗ trợ `questionCount` (lên tới 10), `excludeQuestionIds` và `mcqOnly` (tuỳ chọn cho nút A/B/C/D), ưu tiên Live Gemini AI + bộ sinh động VNHSGE không trùng ID đã hỏi.
  - Khi số câu chưa hỏi trong trận Boss còn `< 3`, client (cả Flutter lẫn Godot) tự động gọi ngầm API lấy thêm batch 10 câu (gửi kèm `excludeQuestionIds`) và nạp bổ sung mà không làm khựng trận; khi offline/test nội bộ sử dụng bộ tổng hợp động 10 câu biến thiên tham số (tuyệt đối không fallback 2 câu cố định).
- **AC-03 (Badge phạm vi trên Header trận Boss):**
  - Mỗi câu hỏi đều mang trường `scopeBadgeVi` theo chuẩn `<Môn> <Lớp> • Chương <Tên chương/chuyên đề> • Mức: <Cấp độ>` (VD: `Hóa 12 • Chương Pin điện - Điện phân • Mức: Vận dụng`) và hiển thị nổi bật ngay trên thanh header trận Đánh Boss.
- **AC-04 (Chọn nhanh Môn học trước khi vào phòng):**
  - Người chơi có thể chọn nhanh **Môn học** ngay tại màn trước khi vào phòng (modal setup phòng học ở Flutter, phòng chờ Tổ đội `CafeRpgBattleAndTeamPvpDialog` trước khi nhấn Vào Chiến Đấu, và `raid_lobby_modal` ở Godot trước khi nhấn Xuất Trận) và kích hoạt nạp batch câu hỏi AI đúng môn đã chọn.

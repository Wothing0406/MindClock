# T142 — Sửa Lỗi Lặp 2 Câu Hỏi Đánh Boss, Nối Batch AI 10 Câu Có `askedQuestionIds` Prefetch, Badge Phạm Vi Header & Chọn Nhanh Môn Học Trước Khi Vào Phòng

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Diệt tận gốc lỗi lặp 2 câu hỏi ở chế độ Đánh Boss:**
     - Gỡ bỏ cơ chế fallback lặp mảng 2 câu cứng (`boss.questions[cursor % 2]` ở Flutter và pool lặp cố định ở Godot) trong cả trận Boss & Đấu nhóm.
     - Duy trì `askedQuestionIds` (`Set<String>`) suốt trận đấu Boss: mỗi lần chuyển câu tiếp theo bắt buộc lọc bỏ mọi ID đã hỏi; khi số câu chưa hỏi còn `< 3`, tự động gọi ngầm API (`/v1/exams/generate-practice` / `/v1/bosses/encounter`) sinh thêm batch **10 câu mới** (truyền `questionCount: 10`, `excludeQuestionIds: askedQuestionIds`) và ghép vào pool ngay lập tức; khi mất mạng/offline dùng bộ tổng hợp tham số động tạo batch 10 câu có ID duy nhất khác nhau theo từng lượt.
  2. **Hiển thị rõ tiêu chí câu hỏi & Chọn nhanh Môn học:**
     - Ngay trên thanh header của trận Đánh Boss (Flutter `_buildBossCombatDock`, `CafeRpgBattleAndTeamPvpDialog` và Godot `live_boss_top_hud` / `live_boss_dock`), hiển thị badge phạm vi súc tích dạng `<Môn> <Lớp> • Chương <Chuyên đề> • Mức: <Cấp độ>` (VD: `Hóa 12 • Chương Pin điện - Điện phân • Mức: Vận dụng`).
     - Cho phép chọn nhanh **Môn học** trước khi vào phòng chiến đấu Boss (Flutter `CafeRpgBattleAndTeamPvpDialog` & pre-room setup, Godot `raid_lobby_modal` + `boss_hud`).
  3. **AI sinh batch câu hỏi Boss thực tế (`questionCount=10`, `excludeQuestionIds`):**
     - Mở rộng backend `/v1/exams/generate`, `/v1/exams/generate-practice`, `/v1/bosses/encounter` hỗ trợ `questionCount` (mặc định giữ nguyên QĐ 764, cho phép `1..10`), `excludeQuestionIds`, `mcqOnly` (nếu client chiến đấu 4 đáp án A/B/C/D) và trả kèm `scopeBadgeVi`, sinh nhanh từ Live Gemini + kho VNHSGE đa dạng không trùng lặp.
- **Source refs:** `services/api/app/schemas.py`, `services/api/app/routes/v1.py`, `services/api/app/services/question_generator.py`, `services/api/app/services/boss_arena_service.py`, `app/lib/domain/cafe/boss_question_pool.dart`, `app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart`, `app/lib/ui/features/cafe/views/cafe_playable_canvas.dart`, `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`.
- **Điểm tiếp tục:** Xem `handoff.md`.

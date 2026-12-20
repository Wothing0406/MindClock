# Plan — T194 Product Reset & Full Audit

1. [x] Kiểm toán song song 4 mảng codebase (Web UX/Alarm/Social, Godot 2D/Hitbox/NPC, Backend Gemini/Topics, LaTeX/Font) + probe Gemini live + kiểm tra live `mindclock.online/v1/health` và `robots.txt`.
2. [x] Backend (`services/api/app/`):
   - Sửa `gemini_service.py`: lọc `thought: true`, log HTTP >= 400 excerpt, ưu tiên `gemini-3.5-flash-lite` trước `gemini-3-flash-preview`, bỏ `gemini-flash-latest` hay timeout, khóa cứng `npc.subject_code`, rút gọn thoại NPC (`maxOutputTokens: 650`, clip `190`/`85`).
   - Sửa `question_generator.py`: tăng timeout `20s`/`28s`, đổi `thinkingLevel` sang `low`, log lý do HTTP/validation/anti-triviality, gọi `validate_latex_delimiters()`, xóa code chết `batch_profile_block`.
   - Sửa `ai_system_prompts.py` & `npc_dialogue_enhancer.py`: rút gọn thoại NPC 1–2 câu, thêm `DGNL`, dặn Gemini xuất `$...$` LaTeX chuẩn.
   - Sửa `diagram_spec_service.py`: mở rộng `validate_latex_delimiters()` bắt `\r`, `\n`, `\v`, `\t`.
   - Sửa `daily_pick_service.py`: trả `hasSchedule: false` khi chưa có báo thức, TKB hay ma trận.
   - Sửa `profile_showcase_service.py`: dùng streak thật + danh hiệu đã trang bị trên BXH tuần.
   - Sửa `v1.py`: `aiGenerated: False` cho `/v1/challenges/next` tất định + thêm `GET /v1/catalog/curriculum` (12 môn × lớp 10–12).
3. [x] Godot 4.3 (`game_godot/`):
   - Gắn font MIT `KaTeX_Main-Regular.ttf` + `KaTeX_AMS-Regular.ttf` làm `fallbacks` xóa ô vuông `□`; thay `✓`/`✗`/`♪` bằng chữ an toàn.
   - Khóa cứng 1 NPC = 1 môn (ẩn `mentor_switch_row`), gọn header thoại, `clip_contents = true` cho portrait (`scale = 0.84`), rút gọn thoại dự phòng.
   - Mở rộng Boss roster đủ 12 môn, tách độc lập `active_boss_subject` và `burn_subject`, highlight nút môn Boss, nâng chiều cao `live_boss_dock` (`anchor_top = 0.47`).
   - Thêm collider nội thất `cafe-main` & `solo-study-room`, căn chỉnh `_add_prop`, thu gọn tap hitbox NPC (`52px`).
   - Pomodoro 25/5 đánh dấu `BREAK_READY` sau 00:00 + NPC bước tới hỏi; Học chuyên sâu có kiểm tra đột xuất ngẫu nhiên 35%–65% ca.
   - Đọc `subjectCode` + `initialZone` từ `hostPayload`.
4. [x] Web PWA (`apps/ios-pwa/src/`):
   - De-bloat `CafeGameScreen` (chỉ giữ `Phòng học 2D` + `Giao hữu 1v1`, bỏ `Bàn Đốt Giờ`, `Phòng Bạn Bè`, thanh 3 bước thừa); gắn build ID vào `/godot-cafe/index.html?v=...`.
   - Xóa thẻ `MindClock AI` rời trong `StudyRoomsAndPvpPanel` và 2 tab rời `Trợ giảng từng bước`/`Cố vấn Quán Cafe` trong `AiPracticeAndTutorScreen`.
   - Sửa `z-index: 9000` cho `WebAlarmRingerModal`, khóa toàn màn hình `z-index: 9100` cho `WakeChallengeScreen` khi `fromRingingAlarm`, sửa lớp `mc-modal-backdrop`/`mc-modal-card` -> `modal-backdrop`/`modal-sheet`.
   - Ngừng ghi đúp lịch học nhà `19:30` vào `PUT /v1/timetable`.
   - Tải danh mục chủ đề từ `/v1/catalog/curriculum` + tôn trọng `hasSchedule: false`.
   - Sửa 4 lỗi lệch trường API ở BXH tuần, Huy hiệu, Hạng mùa, `lbOptIn`.
   - Bọc `<MathText>`, nâng cấp `mathChemFormatter.ts`, sửa `?room=` deep link, sửa `compareBuildIds` numeric & chờ xoá cache.
5. [x] Flutter (`app/lib/`): nâng cấp `math_formula_text.dart` (`pH`, ASCII `alpha`, subscript tiếng Việt `V_trụ`), pass `flutter analyze`.
6. [x] Godot WebGL2 export xong (`GODOT_HEADLESS_TEST_PASS`, `43.49 MB` / gzip `16.41 MB`) -> ghi kết quả cuối & báo cáo (KHÔNG deploy VPS).

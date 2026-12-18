# Spec — T176

## Source Refs
- `AGENTS.md`: §1 UI Copywriting (cấm từ kỹ thuật), §2 No Fake Features / Dead UI, §3 bất biến chấm bài 3 trạng thái & không lộ dữ liệu, §4 quy trình task/test/deploy.
- `docs/02-engineering/03-du-lieu-sql.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `docs/04-game/01-pvp-gdd.md`.

## Acceptance Criteria
- **AC1 (AI Thinking, Short-Text Grading & Diagram Extraction):**
  - `GeminiService.grade_short_text_answer()` kiểm tra `self._settings.has_gemini_key`, gọi `_generate_with_fast_fallback(...)` với `thinkingConfig: {'thinkingLevel': 'medium'}` và bước suy luận nháp `_reasoningScratchpad` (strip khỏi kết quả trả về), không còn lỗi `AttributeError`.
  - `_generate_with_fast_fallback`, `provide_study_help`, và `ask_cafe_npc` hỗ trợ `thinkingLevel: 'medium'` cho các bài toán/khoa học nhiều bước và tự nâng `maxOutputTokens >= 2400` khi bật `medium` để JSON không bị cụt.
  - `infer_question_diagram_spec()` nhận diện đúng bảng biến thiên tổng quát `y = f(x)` trên đoạn `[a; b]`, hàm bậc ba đầy đủ `ax³ + bx² + cx + d`, và mạch điện xoay chiều `RLC` (`wave_circuit`), hiển thị chuẩn trên cả Web `QuestionDiagramCard.tsx` và Flutter; `test_t151_clean_labels_diagrams_and_22q.py` pass 100%.
- **AC2 (100% Alembic ↔ ORM Parity, Full Backup & Account Deletion):**
  - `test_alembic_upgrade_empty_db_and_schema_parity` trong `test_migrations_and_data_invariants.py` đạt `diffs == []` (`0` sai lệch) nhờ căn chỉnh `models.py` + migration `0018_sync_orm_indexes.py` an toàn trên cả SQLite và PostgreSQL.
  - `ORDERED_TABLE_NAMES` trong `services/api/app/db/backup.py` bao phủ 100% các bảng của `Base.metadata.sorted_tables` theo đúng thứ tự khóa ngoại; `DELETE /v1/me` xóa sạch `EmailOtpCode` và các bảng ví/nhóm/bounty/handoff của người dùng.
- **AC3 (API Security, Economy/Bounty Locks, CORS & Rate Limiting):**
  - Khi `app_env == 'production'`, không bao giờ trả `instantVerifyCode` hay `devPreviewCode` trong HTTP response ở cả `services/api` lẫn `services/ios_web_api`; đăng nhập Google OAuth trên tài khoản mật khẩu chưa xác minh email sẽ vô hiệu mật khẩu cũ và đánh dấu đã xác minh.
  - `POST /api/v1/shortcuts/icloud-link` kiểm tra định dạng URL `https://www.icloud.com/shortcuts/...` và chặn tài khoản học sinh thường ghi đè cấu hình toàn hệ thống trên `production`.
  - `rescue_bounty` dùng `.with_for_update()` và bắt buộc có đáp án chuẩn không rỗng; `earn_wallet_reward` đồng bộ thưởng vượt thử thách lớn với Godot; CORS `production` không mở `allow_credentials` cho `*.trycloudflare.com` / `*.workers.dev`; `ios_web_api` có security headers + rate-limit cho `/api/v1/auth/*` và `services/api` dọn các bucket hết hạn trong `rate_buckets`.
- **AC4 (Godot Gameplay Unblock & Clean Web UI):**
  - `_on_external_action_requested` xử lý `"dodge"` gọi `dodge_or_shield_boss_aoe()`; mở `boss_battle` trực tiếp khởi tạo `"solo", 1` (`IN_BATTLE`) để vòng đỏ cảnh báo kích hoạt thật và không sinh bóng ma ở ghế trống; `apply_host_json` áp dụng `fpsLimit` vào `Engine.max_fps`; nhả ducking BGM khi TTS kết thúc; sạch hoàn toàn nhãn `HP/MP/CRIT/EXP` trong `cafe_state.gd` & `cafe_main_controller.gd`; export sạch qua `scripts/build_godot_cafe.py`.
  - `StudyRoomsAndPvpPanel.tsx` hiển thị đúng dạng câu hỏi từ `curQ.questionFormat` và loại bỏ nút `Bật mic` / `Bật camera` chưa có luồng WebRTC thật.

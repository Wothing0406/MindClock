# Handoff — T176

- **Trạng thái:** `done`
- **Ngày hoàn thành:** 2026-12-18
- **Môi trường đã kiểm chứng:** Local Windows (Python 3.13, Node/Vite 6, Godot 4.3 headless) + Production VPS `quang@100.127.204.9` (Docker Python 3.11, PostgreSQL 16, Redis 7, Nginx, Cloudflared `https://mindclock.online`).

## Tóm tắt thay đổi chính
1. **AI Thinking, Chấm tự luận ngắn & Hình vẽ LaTeX (`gemini_service.py`, `diagram_spec_service.py`, `QuestionDiagramCard.tsx`):**
   - Sửa lỗi gọi nhầm `_generate_with_fallback` gây `AttributeError` âm thầm trong `grade_short_text_answer()`, kích hoạt `thinkingConfig: {'thinkingLevel': 'medium'}` + `maxOutputTokens >= 2400` + trường nháp tự kiểm chứng `_reasoningScratchpad` (tự động loại bỏ khỏi payload trả về client) cho chấm tự luận ngắn, trợ giảng Socratic và cố vấn Quán Cafe ở các môn tự nhiên.
   - Tự động gỡ `thinkingLevel` khi fallback sang model đời 2.5 để tránh lỗi `400 InvalidArgument`.
   - Mở rộng `infer_question_diagram_spec` giải đầy đủ cực trị hàm bậc ba tổng quát `y = ax³ + bx² + cx + d` và sinh sơ đồ mạch xoay chiều $R - L - C$ nối tiếp (`wave_circuit`) đồng bộ trên cả Flutter và Web (`QuestionDiagramCard.tsx`).
2. **Đồng bộ 100% Schema ORM ↔ Alembic ↔ PostgreSQL 16 & Sao lưu (`models.py`, `backup.py`, `routes/v1.py`):**
   - Dọn 32 chênh lệch chỉ mục đơn lẻ dư thừa trong `models.py` để khớp tuyệt đối `0` diff với chuỗi Alembic `0001`–`0017` trên cả SQLite và PostgreSQL 16 thực tế (`LIVE_PG_DIFFS_WITH_MODELS: 0 []`).
   - Bổ sung đủ 44/44 bảng theo thứ tự phụ thuộc khóa ngoại vào `ORDERED_TABLE_NAMES` trong `backup.py` và xóa sạch `EmailOtpCode`, `WebAuthHandoff`, `FocusShiftSession`, `GroupStudySchedule`, `GroupMistakeBounty`, `IosAlarmSyncState`, `WalletLedger`, `UserWallet` trong `DELETE /v1/me`.
3. **Gia cố Bảo mật Auth, Hũ Kèo, Ví xu & CORS/Rate-Limit (`routes/auth.py`, `auth_service.py`, `routers.py`, `commitment_group_service.py`, `wallet_service.py`, `main.py`):**
   - Cấm tuyệt đối trả `instantVerifyCode` hoặc `devPreviewCode` khi `APP_ENV=production`.
   - Vô hiệu mật khẩu đăng ký trước nhưng chưa xác thực email khi chủ hộp thư thật đăng nhập qua Google OAuth (chặn tấn công pre-hijack tài khoản).
   - Giới hạn `POST /api/v1/shortcuts/icloud-link` cho quản trị viên `@mindclock.online` và kiểm tra tiền tố `https://www.icloud.com/shortcuts/`.
   - Khóa dòng `with_for_update()` và chặn đáp án chuẩn rỗng ở `rescue_bounty`; đồng bộ mức thưởng Xu vượt ải (`25 + clamp(stage, 0, 10) * 4`) giữa Godot và PostgreSQL; thu hẹp CORS production về `mindclock.online`, bổ sung rate-limit + security headers cho `ios_web_api` và tự tỉa khóa hết hạn trong `rate_buckets`.
4. **Sửa kẹt Gameplay Godot & Dọn UI giả trên Web (`cafe_main_controller.gd`, `cafe_state.gd`, `StudyRoomsAndPvpPanel.tsx`):**
   - Nối action `"dodge"` từ Web vào `dodge_or_shield_boss_aoe()`, chuyển `boss_battle` mở trực tiếp sang `setup_raid_lobby("solo", 1, ...)` để `raid_status = "IN_BATTLE"` kích hoạt vòng đỏ thật và không vẽ bóng nhân vật ở ghế trống.
   - Tự nhả ducking nhạc nền (`-10 dB`) khi cố vấn nói xong, áp dụng `fpsLimit` vào `Engine.max_fps`, đính `token` khi mở WebSocket `/v1/cafe/ws/` và Việt hóa sạch các nhãn `HP/MP/CRIT/EXP`.
   - Gỡ hai nút `Bật mic`/`Bật camera` chưa nối luồng WebRTC thật và sửa nhãn loại câu hỏi theo `curQ.questionFormat` trong `StudyRoomsAndPvpPanel.tsx`.

## Bằng chứng kiểm thử & vận hành thực tế (2026-12-18)
- `pytest` (`services/api`): `test_migrations_and_data_invariants.py` (`4 passed, 1 skipped`), `test_t151` (`3 passed`), `test_t170` (`5 passed`), `test_t172` (`6 passed`), `test_t176` (`4 passed`).
- `pytest` (`services/ios_web_api`): `7 passed`.
- Web (`apps/ios-pwa`): `tsc -b && vite build` (`0` lỗi), `vitest` (`5 files, 22 passed`).
- Godot 4.3: `scripts/build_godot_cafe.py` -> `GODOT_HEADLESS_TEST_PASS`, xuất gói WebGL2 `43.41 MB`.
- Production VPS (`100.127.204.9` / `https://mindclock.online`): `6/6` container `Up (healthy)`, `LIVE_PG_DIFFS_WITH_MODELS: 0 []`, `PWA=200 GODOT_PCK=200 BFF=200 API=200 APK=200`, CORS từ chối `Origin: https://evil.trycloudflare.com` và chỉ cho phép `https://mindclock.online`.

## Rủi ro còn lại & Điểm tiếp tục chính xác
- **Rủi ro còn lại:** Để hộp thư `hotro@mindclock.online` nhận/gửi thư ổn định 100% không vào spam trên mọi nhà mạng, chủ tên miền cần hoàn tất trỏ đủ 3 bản ghi DNS còn thiếu của Oxmail (`CNAME mail -> mail.oxmail.vn`, `MX @ -> gw.oxmail.vn`, `TXT default._domainkey`) trên Cloudflare DNS; nếu sau này nâng cấp phòng học nhóm lên đàm thoại âm thanh trực tiếp thì cần triển khai WebRTC/LiveKit thật kèm xin quyền trình duyệt trước khi mở lại nút mic.
- **Nhánh & Commit GitHub:** Nhánh `main`, commit code `5edbb02` đã push và xác minh trên `origin/main`.
- **Điểm tiếp tục chính xác:** Kiểm thử thực địa trên thiết bị thật (iPhone Safari/PWA & Android APK `0.2.0+2`) hoặc mở task tiếp theo cho WebRTC âm thanh phòng học nhóm / tách chunk Vite dynamic import để tối ưu tốc độ tải lần đầu trên mạng di động.

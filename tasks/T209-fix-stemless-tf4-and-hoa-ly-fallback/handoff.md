# Bàn giao nhiệm vụ — T209

- **Trạng thái cuối:** `done`
- **Thay đổi:** `services/ios_web_api/app/repositories/challenge_repository.py`, `services/api/app/services/vnhsge_dynamic_backup.py`, `apps/ios-pwa/src/components/AiPracticeAndTutorScreen.tsx`, `services/ios_web_api/tests/test_t153_ios_web_bff.py`, `services/api/tests/test_hoa_ly_science_verifier.py`.
- **Prod VPS `100.127.204.9`:** `DELETE 38` (`remaining_bad = 0`); `api`, `ios-web-api`, `ios-pwa` đều `healthy`; HTTP `200` trên `/health`, `/v1/health`, `/api/v1/health`, `/`, `/godot-cafe/index.html`, `/godot-cafe/index.pck.gz`.
- **Chưa kiểm / Lưu ý:** `https://mindclock.online` bật Cloudflare Turnstile nên automated browser không vào được màn đăng nhập/luyện đề; 1 test cũ ngoài phạm vi ở `test_t169_parity_avatar_email_and_icons.py:223` lệch `webBuildId`.

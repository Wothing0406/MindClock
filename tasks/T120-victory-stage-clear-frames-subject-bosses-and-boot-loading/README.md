# T120 — Khung Chiến thắng, Vượt ải, Random Boss theo Môn-NPC & Luồng Khởi động / Loading Vào Trận

- **Trạng thái:** `done`
- **Mục tiêu:** Hoàn thiện bộ khung **Chiến thắng (`victory-banner-frame`)**, **Vượt ải (`stage-clear-frame`)**, **Thất bại/Thử lại (`defeat-banner-frame`)**, **Huy hiệu VS (`match-vs-crest`)**, màn **Khởi động Engine + Asset Preloader**, màn **VS Match Loading**, hệ thống **Random Boss theo từng môn & Trọng tài NPC**, và vòng lặp **Vượt ải 1..N** trên cả Web và Flutter.
- **Nguồn yêu cầu:** Yêu cầu người dùng (`2026-12-04`).
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Phạm vi file dự kiến:**
  - `tasks/T120-victory-stage-clear-frames-subject-bosses-and-boot-loading/*`
  - `scripts/slice_t119_cafe_assets.py`
  - `app/assets/cafe_v2/ui/{victory-banner-frame,stage-clear-frame,defeat-banner-frame,match-vs-crest}.png`
  - `services/api/app/web/{index.html,portal.css,portal.js}`
  - `app/lib/domain/cafe/cafe_playable_roster.dart`, `app/lib/ui/features/arena/view_models/solo_arena_view_model.dart`, `app/lib/ui/features/arena/views/arena_screen.dart`
  - `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** Kế thừa `T105`, `T113`, `T116`, `T118`, `T119`.
- **Source refs đã đọc:** `AGENTS.md §1, §3, §4, §5`, `app/lib/domain/cafe/cafe_playable_roster.dart`, `app/lib/ui/features/arena/views/arena_screen.dart`, `app/lib/ui/features/arena/view_models/solo_arena_view_model.dart`, `services/api/app/web/{index.html,portal.css,portal.js}`.
- **Điểm tiếp tục:** Đã hoàn tất, build Docker live và đẩy lên `origin/main` (chi tiết commit xem `handoff.md`).

## Cổng trước coding

- [x] Đã đọc code hiện tại của Web Game (`portal.js`, `index.html`) và Flutter Arena (`arena_screen.dart`, `solo_arena_view_model.dart`, `cafe_playable_roster.dart`).
- [x] Xác nhận ràng buộc kiến trúc `AGENTS.md §1, §5`: giữ nền tảng Flutter Canvas + HTML5 2D Canvas (không nhúng runtime Unity ngoài chuẩn) và hiện thực hóa đầy đủ trải nghiệm Boot Preloader, VS Loading, Random Boss theo môn-NPC và Vượt ải.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ (`AC1`–`AC5`).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có kết quả thực tế.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) đã cập nhật.
- [x] `handoff.md` có SHA commit và điểm tiếp tục.

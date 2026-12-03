# T119 — Tạo full asset còn thiếu: Item quán Cafe/Đấu trường, Khung Menu Order & Huy hiệu Hồ sơ

- **Trạng thái:** `done`
- **Mục tiêu:** Tạo đầy đủ toàn bộ asset pixel-art 16-bit gốc còn thiếu cho Quán Cafe & Đấu trường: bộ **Khung UI / Menu Order / Hộp Thoại / HUD Boss**, bộ **16 Item Menu Order quán Cafe & Đấu trường**, và thay thế **6 Huy hiệu Hồ sơ placeholder (`~320B`)** bằng huy hiệu pixel-art thật, tích hợp lên Khung Menu Order Web & Pubspec Flutter.
- **Nguồn yêu cầu:** Yêu cầu người dùng `tạo full asset còn thiếu item khung menu order` (`2026-12-04`).
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Phạm vi file dự kiến:**
  - `tasks/T119-complete-cafe-items-order-menu-frames-and-ui-assets/*`
  - `app/assets/cafe_v2/{ui,items,badges}/*.png`
  - `assets/cafe_v2/ui/{dialogue_runtime,runtime}/**` & `assets/cafe_v2/badges/runtime/**`
  - `scripts/slice_t119_cafe_assets.py`
  - `app/pubspec.yaml`, `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`
  - `services/api/app/web/{index.html,portal.css,portal.js}`
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** Kế thừa `T112`, `T113`, `T116`, `T118`.
- **Source refs đã đọc:** `AGENTS.md §3, §4`, `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`, `scripts/build_game_assets.py`, `app/pubspec.yaml`, `services/api/app/web/{index.html,portal.css,portal.js}`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`, `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`.
- **Điểm tiếp tục:** Đã hoàn tất, build Docker live và đẩy lên `origin/main` (chi tiết commit xem `handoff.md`).

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại (`app/assets/cafe_v2`, `assets/cafe_v2`, `portal.js`, `index.html`, `pubspec.yaml`).
- [x] Đã rà soát để **không** sinh lại 16 item, 5 map và 11 nhân vật đã có ảnh pixel-art thật, tập trung đúng phần thiếu: Item Menu Order & Đấu trường, Khung Menu Order & UI Frames, và 6 Badge placeholder `~320B`.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ (`AC1`–`AC5`).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường thực tế.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) đã cập nhật.
- [x] `handoff.md` nêu cách kiểm tra, SHA commit và điểm tiếp tục rõ ràng.

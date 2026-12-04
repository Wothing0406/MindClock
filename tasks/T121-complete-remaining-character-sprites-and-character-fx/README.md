# T121 — Hoàn thiện 8 Nhân vật 16-frame còn thiếu & Bộ Hiệu ứng Nhân vật (FX) Rõ nét

- **Trạng thái:** `done`
- **Mục tiêu:** Theo quy trình `/generate2dsprite`: nâng cấp đủ **8 nhân vật placeholder ~600B** lên **16 frame pixel-art thật** (`128` PNG RGBA `112x112`), tạo bộ **24 Hiệu ứng nhân vật FX (`app/assets/cafe_v2/fx/`)**, và tích hợp animation `idle/walk/sit/cast/cheer` + sprite FX (`slash_teal`, `counter_amber`, `heal_emerald`, `victory_burst`, `focus_halo`, `walk_dust`) + 8 NPC môn học thật vào Web & Flutter.
- **Nguồn yêu cầu:** Yêu cầu người dùng `thiếu asset về nhân vật hiệu uwngs nhân vật rõ /generate2dsprite` (`2026-12-04`).
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Phạm vi file dự kiến:**
  - `tasks/T121-complete-remaining-character-sprites-and-character-fx/*`
  - `app/assets/cafe_v2/characters/{ms-vy-anh,chi-trang-hoa,anh-nam-sinh,bac-minh-su,co-ha-dia,coach-an-dgnl,khoi-chuyen-sinh,bao-thach-thuc}/*.png`
  - `app/assets/cafe_v2/fx/{slash_teal,counter_amber,heal_emerald,victory_burst,focus_halo,walk_dust}/fx-0..3.png`
  - `scripts/slice_t121_sprites_and_fx.py`
  - `app/pubspec.yaml`, `app/lib/domain/cafe/cafe_playable_roster.dart`, `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`
  - `services/api/app/web/{index.html,portal.js}`, `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** Kế thừa `T105`, `T119`, `T120`.
- **Source refs đã đọc:** `.agents/skills/generate2dsprite/SKILL.md`, `AGENTS.md §3, §4`, `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`, `services/api/app/web/portal.js`, `app/lib/domain/cafe/cafe_playable_roster.dart`.
- **Điểm tiếp tục:** Đã hoàn tất, build Docker live và đẩy lên `origin/main` (chi tiết commit xem `handoff.md`).

## Cổng trước coding

- [x] Đã chạy `forge_doctor.py --host-tools image_gen` theo `/generate2dsprite`.
- [x] Đã kiểm kê 19 thư mục nhân vật (`8` thư mục chỉ có 1 placeholder ~600B) và `app/assets/cafe_v2/fx/` (chưa tồn tại).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ (`AC1`–`AC4`).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có kết quả thực tế.
- [x] Docs chuẩn (`docs/00-start/01-hien-trang.md`) đã cập nhật.
- [x] `handoff.md` có SHA commit và điểm tiếp tục.

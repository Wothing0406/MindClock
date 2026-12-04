# T123 — Hoàn thiện Đầy đủ 8 Nhân vật Còn thiếu (16 Frame `idle/walk/sit/talk/cast/cheer`, Engine Bundles & Playable Roster Web/Flutter)

- **Trạng thái:** `done`
- **Mục tiêu:** Đảm bảo cả 8 nhân vật (`ms-vy-anh`, `chi-trang-hoa`, `anh-nam-sinh`, `bac-minh-su`, `co-ha-dia`, `coach-an-dgnl`, `khoi-chuyen-sinh`, `bao-thach-thuc`) có đủ **16 frame chuẩn** (`idle-0..3`, `walk-0..3`, `sit-0..1`, `talk-0..1`, `cast-0..1`, `cheer-0..1`), đầy đủ bundle `generate2dsprite` (`frames_src`, `approved`, `animations`, `engine_export`) và được tích hợp đầy đủ làm nhân vật chọn/điều khiển & NPC tương tác trên cả **Web** và **Flutter**.
- **Nguồn yêu cầu:** User (`2026-12-04`): `"ms-vy-anh, chi-trang-hoa, anh-nam-sinh, bac-minh-su, co-ha-dia, coach-an-dgnl, khoi-chuyen-sinh, bao-thach-thuc — đủ idle-0..3, walk-0..3, sit-0..1, talk-0..1, cast-0..1, cheer-0..1 tạo cho đầy đủ nhân vật đi"`.
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Phạm vi file dự kiến:**
  - `tasks/T123-complete-8-characters-assets-clips-and-roster/*`
  - `scripts/build_t123_char_bundles.py`
  - `assets/cafe_v2/characters/{ms-vy-anh,chi-trang-hoa,anh-nam-sinh,bac-minh-su,co-ha-dia,coach-an-dgnl,khoi-chuyen-sinh,bao-thach-thuc}/*`
  - `assets/cafe_v2/manifest.json`
  - `services/api/app/web/{index.html,portal.css,portal.js}`
  - `app/lib/domain/cafe/cafe_playable_roster.dart`
  - `app/test/t105_lobby_roster_cafe_assets_and_combat_fx_test.dart`
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** Kế thừa `T121`, `T122`.
- **Source refs đã đọc:** `.agents/skills/generate2dsprite/SKILL.md`, `scripts/slice_t121_sprites_and_fx.py`, `services/api/app/web/{index.html,portal.js}`, `app/lib/domain/cafe/{cafe_playable_roster.dart,cafe_map_spec.dart}`, `assets/cafe_v2/manifest.json`.
- **Điểm tiếp tục:** Xây dựng bundle clip + export engine cho 8 nhân vật rồi tích hợp đầy đủ 8 nhân vật vào Hero Picker + Bản đồ + Roleplay trên Web và Flutter.

## Cổng trước coding

- [x] Đã kiểm tra thực tế cả `app/assets/cafe_v2/characters/*` (`128` PNG 16-frame thật) và thiếu hụt ở `assets/cafe_v2/characters/*` + thiếu tích hợp playable/NPC trên Web & Flutter.
- [x] `spec.md`, `plan.md`, `tests.md` đã có tiêu chí rõ ràng.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có kết quả thực tế.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` có SHA commit và điểm tiếp tục.

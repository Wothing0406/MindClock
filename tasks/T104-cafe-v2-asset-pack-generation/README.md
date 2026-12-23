# T104 — Tạo & Đóng gói Bộ 24 Asset Ảnh Chuẩn cho Cafe V2 (`PROMPTS_T101_ASSET_PACK`)

- **Trạng thái:** `blocked`
- **Mục tiêu:** Tạo đủ 25/25 ảnh nguồn từ `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md` (4 map, 5 nhân vật/boss làm lại 4×4 có chuyển động thật, 11 NPC thiếu 4×4, 1 sheet item 4×2, 2 sheet danh hiệu/rank 4×2, 2 sheet FX 4×2 nền đen), kiểm tra trực quan từng ảnh, gom thành 1 thư mục tên chuẩn (`cafe_v2_t101_bundle`), cắt RGBA `112×112` + `build_animation_clips.py` + `export_engine.py` và nạp vào `assets/cafe_v2/`.
- **Nguồn yêu cầu:** Yêu cầu người dùng (03/12/2026): chạy lần lượt `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`, gộp thành 1 folder ảnh tên chuẩn để gửi và tạo file task lưu tiến trình.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `tasks/T104-cafe-v2-asset-pack-generation/*` (hồ sơ tiến trình)
  - Thư mục staging artifact: `C:\Users\QuangDev\.gemini\antigravity\brain\4b2d6f3f-b3b3-4983-bdb6-893e5be6b699\cafe_v2_t101_bundle\`
  - Đích tích hợp sau khi đủ 24/24 ảnh & kiểm tra cắt RGBA: `assets/cafe_v2/maps/*/source/`, `assets/cafe_v2/characters/*/source/`, `assets/cafe_v2/items/source/`, `assets/cafe_v2/badges/`, `assets/cafe_v2/fx/`
- **Liên quan:** `T099`, `T101`.
- **Source refs đã đọc:** `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md` (dòng 1–194), `assets/cafe_v2/maps/solo-study-room/solo-study-room-layout.json`, `app/lib/domain/cafe/cafe_map_spec.dart` (dòng 290–385), `assets/cafe_v2/characters/an-nhien/source/master.png`, `assets/cafe_v2/characters/gia-huy/source/master.png`, `assets/cafe_v2/maps/cafe-main/source/concept-layout.png`, `tasks/T101-cafe-tap-walk-npc-personas-and-asking-flow/handoff.md`.
- **Điểm tiếp tục:** Đã nâng từ `3/24` lên **`12/25` ảnh xong & đã cắt RGBA + export nạp vào `assets/cafe_v2/`** (`1.1`–`1.4` 4/4 Map; `2.1`–`2.5` 5/5 Nhân vật chính & Boss; `3.1` Thầy Kiên, `3.2` Ông Hòa, `3.4` Anh Hải Lý). Các mục còn lại (`3.3`, `3.5`–`3.11`, `4.1`, `5.1`–`5.2`, `6.1`–`6.2`) gặp **`HTTP 503 No capacity`** trên model `gemini-3.1-flash-image` vào lúc 00:00 (04/12/2026); chạy tiếp tuần tự từ **`3.3 ms-vy-anh`** → `3.5`–`3.11` → `4.1` → `5.1`–`5.2` → `6.1`–`6.2` khi server nhả tải rồi dùng `cut_cafe_v2.py` cắt & gộp tiếp.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và kiểm kê toàn bộ 24 prompt trong `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`.
- [x] Đã xác định cấu trúc tên file chuẩn trong `assets/cafe_v2/` (`maps/<slug>/source/concept-layout.*`, `characters/<slug>/source/master.*`, `items/source/`, `badges/`, `fx/`) và lỗi preview `an-nhien` cũ (đứng đơ 16f + vòng tròn dưới chân).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [ ] Acceptance trong `spec.md` đạt (`12/25` đã xong, cắt RGBA + export nạp `assets/cafe_v2/`; `13/25` còn lại gặp `HTTP 503 No capacity` ở server ảnh).
- [ ] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có kết quả kiểm tra trực quan thực tế cho `1.1`–`1.4`, `2.1`–`2.5`, `3.1`, `3.2`, `3.4` & pipeline cắt RGBA.
- [x] `assets/cafe_v2/manifest.json` đã cập nhật cho các map/nhân vật/boss vừa cắt & export.
- [x] `handoff.md` nêu rõ trạng thái `blocked`, `12/25` ảnh đã gộp + nạp `assets/cafe_v2/` và điểm tiếp tục chính xác.

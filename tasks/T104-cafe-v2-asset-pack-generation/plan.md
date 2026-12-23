# Kế hoạch thực hiện T104

## Điểm bắt đầu

- Đã có tài liệu prompt chuẩn `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md` (24 mục: `1.1`–`6.2`) và style ref `assets/cafe_v2/maps/cafe-main/source/concept-layout.png`.
- Đã hoàn thành và kiểm tra trực quan 3 map đầu tiên (`1.1 solo-study-room`, `1.2 group-study-room`, `1.3 boss-arena`).
- Đang tạm dừng tại `3.3 ms-vy-anh` và `12` mục còn lại (`3.5`–`3.11`, `4.1`, `5.1`–`5.2`, `6.1`–`6.2`) do server `gemini-3.1-flash-image` trả `HTTP 503 No capacity` lúc 00:00 ngày 04/12/2026.

## Bảng theo dõi từng asset (25 mục tổng; 12/25 xong + cắt RGBA + export)

| ID | Nhóm & Slug chuẩn | File đích chuẩn khi gộp | Trạng thái | Ghi chú / file hiện có |
| --- | --- | --- | --- | --- |
| 1.1 | `maps/solo-study-room` | `maps/solo-study-room/source/concept-layout.png` | [x] | Đã tạo, gộp `cafe_v2_t101_bundle` & chuyển PNG vào `assets/cafe_v2/` |
| 1.2 | `maps/group-study-room` | `maps/group-study-room/source/concept-layout.png` | [x] | Đã tạo, gộp `cafe_v2_t101_bundle` & chuyển PNG vào `assets/cafe_v2/` |
| 1.3 | `maps/boss-arena` | `maps/boss-arena/source/concept-layout.png` | [x] | Đã tạo, gộp `cafe_v2_t101_bundle` & chuyển PNG vào `assets/cafe_v2/` |
| 1.4 | `maps/challenge-sanctuary` | `maps/challenge-sanctuary/source/concept-layout.png` | [x] | Đã tạo (`challenge_sanctuary_map_v2_1796316707861.jpg`), gộp & nạp `assets/cafe_v2/` |
| 2.1 | `characters/an-nhien` | `characters/an-nhien/source/master.png` | [x] | 4×4 mới bỏ vòng chân, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 2.2 | `characters/minh-barista` | `characters/minh-barista/source/master.png` | [x] | 4×4 mới, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 2.3 | `characters/boss-dao-ham` | `characters/boss-dao-ham/source/master.png` | [x] | 4×4 mới, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 2.4 | `characters/boss-ngu-phap` | `characters/boss-ngu-phap/source/master.png` | [x] | 4×4 thay codeart, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 2.5 | `characters/boss-phan-ung` | `characters/boss-phan-ung/source/master.png` | [x] | 4×4 thay codeart, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 3.1 | `characters/thay-kien-toan` | `characters/thay-kien-toan/source/master.png` | [x] | 4×4 mới, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 3.2 | `characters/ong-hoa-ngu-van` | `characters/ong-hoa-ngu-van/source/master.png` | [x] | 4×4 mới, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 3.3 | `characters/ms-vy-anh` | `characters/ms-vy-anh/source/master.png` | [ ] | **Đang dừng tại đây** — `HTTP 503 No capacity` |
| 3.4 | `characters/anh-hai-ly` | `characters/anh-hai-ly/source/master.png` | [x] | 4×4 mới, đã cắt `112×112` RGBA 16f + `export_engine` pass |
| 3.5 | `characters/chi-trang-hoa` | `characters/chi-trang-hoa/source/master.png` | [ ] | Gặp `HTTP 503 No capacity`, chờ chạy lại |
| 3.6 | `characters/anh-nam-sinh` | `characters/anh-nam-sinh/source/master.png` | [ ] | Chưa tạo (hiện dùng `rigs/runtime/anh-nam-sinh`) |
| 3.7 | `characters/bac-minh-su` | `characters/bac-minh-su/source/master.png` | [ ] | Chưa tạo (hiện dùng `rigs/runtime/bac-minh-su`) |
| 3.8 | `characters/co-ha-dia` | `characters/co-ha-dia/source/master.png` | [ ] | Chưa tạo (hiện dùng `rigs/runtime/co-ha-dia`) |
| 3.9 | `characters/coach-an-dgnl` | `characters/coach-an-dgnl/source/master.png` | [ ] | Chưa tạo (hiện dùng `rigs/runtime/coach-an-dgnl`) |
| 3.10 | `characters/khoi-chuyen-sinh` | `characters/khoi-chuyen-sinh/source/master.png` | [ ] | Chưa tạo (hiện dùng `rigs/runtime/khoi-chuyen-sinh`) |
| 3.11 | `characters/bao-thach-thuc` | `characters/bao-thach-thuc/source/master.png` | [ ] | Chưa tạo (hiện dùng `rigs/runtime/bao-thach-thuc`) |
| 4.1 | `items/arena-challenge-items-4x2` | `items/source/arena-challenge-items-4x2.png` | [ ] | Gặp `HTTP 503 No capacity`, chờ chạy lại |
| 5.1 | `badges/rank-tiers-4x2` | `badges/source/rank-tiers-4x2.png` | [ ] | Chưa tạo (hiện có `badges/runtime` codeart) |
| 5.2 | `badges/profile-achievement-badges-4x2` | `badges/source/profile-achievement-badges-4x2.png` | [ ] | Chưa tạo (hiện có `badges/achievements_runtime` codeart) |
| 6.1 | `fx/fx-cafe-emotions-4x2` | `fx/source/fx-cafe-emotions-4x2.png` | [ ] | Chưa tạo |
| 6.2 | `fx/fx-combat-combo-4x2` | `fx/source/fx-combat-combo-4x2.png` | [ ] | Chưa tạo (hiện có `fx/runtime` codeart) |

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Sinh tuần tự nhóm 1 Maps (`1.1`–`1.4`) và kiểm tra bằng `read_file` | Đủ 4 map không chữ/UI/nhân vật | [x] |
| 2 | Sinh & kiểm tra nhóm 2 (`2.1`–`2.5` Nhân vật chính & Boss) | Đủ 5/5 sheet 4×4 nền `#FFFFFF`, không vòng chân | [x] |
| 3 | Cắt RGBA `112×112` + `build_animation_clips.py` + `export_engine.py` & nạp các map/nhân vật xong vào `assets/cafe_v2/` + `manifest.json` | 8 nhân vật/boss vừa sinh (`2.1`–`2.5`, `3.1`, `3.2`, `3.4`) đạt `export_engine` `pass`, 0 warnings | [x] |
| 4 | Sinh tiếp tuần tự NPC còn thiếu (`3.3`, `3.5`–`3.11`) + nhóm 4–6 (`4.1`, `5.1`–`5.2`, `6.1`–`6.2`) rồi cắt vào `assets/cafe_v2/` & `cafe_v2_t101_bundle` | Lưới 4×4 / 4×2 sạch nền `#FFFFFF` / `#000000`, `cut_cafe_v2.py` pass 25/25 | [ ] (3/11 NPC nhóm 3 xong; kẹt `503 No capacity`) |

## Rủi ro và đường lui

- **Rủi ro quá tải / hết quota tạo ảnh (`HTTP 503` / `HTTP 429`):** Luôn gọi tối đa 1 subagent `image-generator` mỗi lượt; khi gặp `429` thì dừng, gộp ngay phần đã có và lưu chính xác điểm dừng ở `T104` để nối tiếp mà không mất ảnh hay sinh trùng.
- **Đường lui:** User có thể tự tạo các mục `1.4`–`6.2` bằng prompt trong `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md` ở công cụ ngoài rồi gửi vào chat để gộp chung vào `cafe_v2_t101_bundle`.

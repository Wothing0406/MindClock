# Đặc tả nhiệm vụ T104

## Vấn đề và kết quả mong muốn

- **Hiện trạng:** Trong `assets/cafe_v2/`, mới có `cafe-main` là map pixel chuẩn và `gia-huy` có sprite sheet 16 frame hoàn chỉnh; các map `solo-study-room`, `group-study-room`, `boss-arena`, `challenge-sanctuary` còn ở dạng tile/code thô; `an-nhien` (đã xác nhận qua ảnh diagnostic 16 frame từ người dùng) và `minh-barista`, 3 Boss cũ bị đứng đơ lặp pose hoặc dính vòng tròn dưới chân; 11 NPC mới, bộ item đấu trường/thử thách, huy hiệu rank/thành tựu và 2 sheet FX còn thiếu ảnh nguồn thật.
- **Kết quả mong muốn:** Sinh đủ 24/24 ảnh đúng style 16-bit SNES/GBA MindClock Study Cafe theo `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`, kiểm tra trực quan từng ảnh (đúng nền `#FFFFFF` / `#000000`, không chữ/lưới/vòng dưới chân, 4×4 chuyển động thật), rồi gộp vào 1 thư mục với tên chuẩn cả dạng cây `cafe_v2` và dạng phẳng `flat/` để bàn giao cho người dùng và sẵn sàng cắt RGBA.

## Phạm vi

- **Trong phạm vi:**
  - Sinh tuần tự từng ảnh theo 24 mục (`1.1`–`6.2`) trong `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`.
  - Kiểm tra trực quan từng ảnh đã sinh bằng mắt (`read_file`).
  - Gom toàn bộ ảnh đạt vào 1 thư mục staging với tên file chuẩn (`cafe_v2_t101_bundle` với cấu trúc `maps/<slug>/source/`, `characters/<slug>/source/`, `items/source/`, `badges/`, `fx/` + `flat/`).
  - Lưu hồ sơ tiến trình ở `tasks/T104-cafe-v2-asset-pack-generation/`.
- **Ngoài phạm vi:**
  - Chưa chỉnh sửa code Dart/FastAPI hoặc chạy script cắt RGBA ghi đè `assets/cafe_v2/` trước khi người dùng duyệt đủ bộ ảnh (theo ranh giới nhánh hỏi đáp và kiểm soát asset).
  - Không dùng hoặc copy asset thô bên thứ ba không rõ bản quyền vào `assets/cafe_v2/`.
- **Dữ liệu/role/quyền liên quan:** Không thay đổi auth/DB/quyền người dùng. Không đưa ảnh cá nhân hoặc secret vào commit.
- **Tài liệu chuẩn:** `AGENTS.md §3–4`, `assets/cafe_v2/PROMPTS_T101_ASSET_PACK.md`, `docs/02-engineering/16-logic-di-chuyen-va-tinh-cach-14-npc-cafe.md`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Khi sinh map nhóm 1 (`1.1`–`1.4`) | Ảnh 16:9 (hoặc 3:2/16:9 hợp lệ cho map) đúng style gỗ ấm / twilight / bình minh của MindClock, không có nhân vật, không chữ, không UI | TC-01 |
| AC-02 | Khi sinh nhân vật/Boss nhóm 2–3 (`2.1`–`2.5`, `3.1`–`3.11`) | Lưới 4×4 vuông `1:1`, nền `#FFFFFF`, không đường lưới, không chữ, không vòng tròn dưới chân; 4 hàng là 4 nhóm chuyển động rõ khác nhau | TC-02 |
| AC-03 | Khi sinh item/huy hiệu/FX nhóm 4–6 (`4.1`, `5.1`–`5.2`, `6.1`–`6.2`) | Lưới 4×2 `16:9`, nhóm 4–5 nền `#FFFFFF`, nhóm 6 nền `#000000`, icon/frame tách rời có lề cắt | TC-03 |
| AC-04 | Khi gộp vào thư mục tên chuẩn (`cafe_v2_t101_bundle`) | Mỗi ảnh có bản copy đúng cấu trúc đường dẫn `cafe_v2` (`maps/<slug>/source/concept-layout.*`, `characters/<slug>/source/master.*`, ...) và bản `flat/` đánh số theo ID prompt | TC-04 |
| AC-05 | Nếu tool tạo ảnh gặp `HTTP 503` hoặc `HTTP 429 RESOURCE_EXHAUSTED` | Dừng tạo mới ngay tại mục bị chặn, bảo toàn các ảnh đã đạt trong folder gộp, ghi rõ lỗi và điểm tiếp tục trong `tasks/T104-.../` | TC-05 |

## Hợp đồng và trường hợp biên

- Không đổi API/schema/UI runtime trong task sinh asset staging này.
- Rủi ro `HTTP 503` khi gọi nhiều agent tạo ảnh song song: bắt buộc gọi tuần tự **1 `image-generator` mỗi lượt**.
- Rủi ro `HTTP 429 RESOURCE_EXHAUSTED`: không lặp vô hạn, chuyển trạng thái task sang `blocked` và ghi mốc reset quota.

## Quyết định/mâu thuẫn

- **Quyết định đặt thư mục gộp tại artifact directory hiện tại (`cafe_v2_t101_bundle`) trước khi đưa vào `assets/cafe_v2/`:** Tránh nạp nửa vời hoặc ghi đè file runtime đang chạy khi bộ ảnh mới đạt `3/24`; giữ bản gốc đặt tên theo `cafe_v2` (`concept-layout`, `master`) kèm thư mục `flat/` để người dùng kiểm tra nhanh.

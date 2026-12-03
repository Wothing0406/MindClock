# Spec T119 — Full Asset Item, Khung Menu Order, UI Frames & Badges

## Bối cảnh kiểm tra thực tế
Sau bước kiểm kê ngày `04/12/2026`:
- `app/assets/cafe_v2/items/` đã có 16 item pixel-art thật (`39KB–71KB`), 5 map và 11 nhân vật 16-frame đã có ảnh thật.
- Các phần thực sự còn thiếu hoặc đang dùng ảnh placeholder code (`< 400B`):
  1. **Khung UI & Khung Menu Order:** Chưa có `app/assets/cafe_v2/ui/` (chưa có khung bảng Menu Order quán Cafe, khung thẻ Order, khung thoại RPG, khung HUD Boss); toàn bộ 40 frame UI dưới `assets/cafe_v2/ui/{dialogue_runtime,runtime}/` hiện là placeholder `177B–345B`.
  2. **Item Menu Order Quán Cafe & Thử thách Đấu trường:** Thiếu các món Order đặc trưng của Quán Cafe học tập (`ca-phe-sua-da`, `tra-dao-cam-sa`, `soda-viet-quat`, `banh-mi-cafe`, `tiramisu-cup`, `combo-morning-tray`, `order-receipt-ticket`, `barista-service-bell`) và bộ 8 thẻ/item Đấu trường từ `PROMPTS_T101_ASSET_PACK.md §4.1` (`morning-alarm-clock`, `logic-quiz-card`, `cyan-defense-rune`, `mindcoin-double-stack`, `duel-challenge-ticket`, `hint-feather-quill`, `bronze-challenge-scroll`, `sunrise-elixir-cup`).
  3. **6 Huy hiệu Hồ sơ (`app/assets/cafe_v2/badges/*.png`):** Hiện cả 6 file `tan_binh.png`, `tho_san_binh_minh.png`, `hoc_ba_chuyen_sau.png`, `chien_than_ngat_quang.png`, `cao_thu_giai_de.png`, `huyen_thoai_hoc_ba.png` đều là ảnh placeholder `313B–349B`.

## Tiêu chí nghiệm thu (AC)
- **AC1 — Đủ bộ Khung Menu Order & UI Frames thật:** Tạo và tách nền RGBA sạch các khung `app/assets/cafe_v2/ui/{menu-order-board-frame.png,dialogue-box-frame.png,boss-hud-frame.png,order-card-frame.png}` và cập nhật các frame placeholder tương ứng trong `assets/cafe_v2/ui/{dialogue_runtime,runtime}/` (`> 2KB`, nền trong suốt, không viền trắng).
- **AC2 — Đủ Item Menu Order & Thử thách còn thiếu:** Bổ sung đủ 16 item mới (8 món Cafe Order + 8 item Đấu trường) dạng PNG RGBA trong suốt `128x128` vào `app/assets/cafe_v2/items/` (`> 2KB/file`, không text chữ đè lên icon).
- **AC3 — Nâng cấp 6 Huy hiệu Hồ sơ thật:** Thay thế đủ 6 badge PNG trong `app/assets/cafe_v2/badges/` (và đồng bộ sang `assets/cafe_v2/badges/` nếu tồn tại) bằng huy hiệu pixel-art RGBA sạch `128x128` (`> 2KB/file`).
- **AC4 — Tích hợp Khung Menu Order & Item vào Web + App:**
  - `app/pubspec.yaml` khai báo `- assets/cafe_v2/ui/`.
  - Web Cửa hàng / Menu Order (`#shop-dialog` trong `index.html`, `portal.css`, `portal.js`) hiển thị **Khung Menu Order** thật cùng các món Order quán Cafe & Buff mới (có thể mua, dùng, bán hoàn 60% Xu).
  - Không làm vỡ luồng Auth, Study Session, Boss AI, Phòng học hoặc các test hiện có.
- **AC5 — Kiểm chứng & Phát hành:** `pytest` backend, `flutter analyze`, `flutter test`, script kiểm tra docs/task (`check_docs_links.py`, `check_task_records.py`), rebuild Docker `api` và kiểm tra HTTP `200 OK` thật trên `https://api.ieltsoasis.site/cafe-assets/...`.

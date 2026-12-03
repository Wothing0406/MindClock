# Lộ trình Hoàn thiện Game MindClock V2: Chọn Nhân vật Lobby · Thử thách Boss · Đấu Rank Thi đua · Hiệu ứng Chiêu thức

Tài liệu này gom toàn bộ kiểm kê thật trong repo, bộ **Content/Idea** cho đấu Boss, Đấu Rank thi đua nhau và hiệu ứng chiêu thức, đồng thời chia thành 3 lát dọc sạch (`T105` → `T107`) nối tiếp `T104`.

---

## 1. Kiểm kê Nhân vật, NPC, Boss, Item & Danh hiệu hiện có

| Nhóm | Đã có bản ảnh thật (`assets/cafe_v2/`, cắt `112×112` RGBA) | Đang có bản `rigs`/`codeart` hoặc legacy (`assets/game/`) | Còn thiếu ảnh nguồn trong `T104` |
| --- | --- | --- | --- |
| **Nhân vật chọn ở Lobby** | **6 vai chuẩn bị nạp app:** `an-nhien`, `gia-huy`, `linh-ban-hoc`, `anh-khoa-it`, `ong-hoa-ngu-van`, `thay-kien-toan` (cộng `minh-barista`, `anh-hai-ly`) | `6 preset` trang phục trong `rigs/user_customization_catalog.json` (`user_f_teal/rose/amber`, `user_m_teal/navy/crimson`); bản cũ `ArenaScreen` vẫn dùng 3 tướng `ha_nhan`, `tuyet_dinh`, `han_boi_phap` | Nối đủ UI Lobby cho 6+ nhân vật & mở khóa 6 preset bằng `Xu Cafe` |
| **14 NPC Cafe (4 dịch vụ + 10 môn)** | `minh-barista`, `linh-ban-hoc`, `anh-khoa-it`, `thay-kien-toan`, `ong-hoa-ngu-van`, `anh-hai-ly` (`6/14`) | `rigs/runtime/` 29f cho 8 NPC còn lại + 6 khách quán (`patrons/`) | `8 NPC` (`3.3 ms-vy-anh`, `3.5 chi-trang-hoa`..`3.11 bao-thach-thuc`) |
| **3 Boss Học Tập** | **Đủ `3/3`:** `boss-dao-ham` (Toán), `boss-ngu-phap` (Anh/Văn), `boss-phan-ung` (KHTN) | — | Nối engine & UI Boss Raid |
| **5 Maps** | **Đủ `5/5` ảnh nguồn:** `cafe-main`, `solo-study-room`, `group-study-room`, `boss-arena`, `challenge-sanctuary` | Tiled `.tmj` & `map-bundle.json` cho 4 map đầu | Map bundle cho `challenge-sanctuary` |
| **24 Items** | **16 món RGBA:** 8 đồ uống/buff (`battle-cold-brew`, `battle-matcha`, `xu-cafe-coin`...) + 8 món Cafe (`bac-xiu-bribe`, `milk-tea-group-pot`...) | — | `4.1 arena-challenge-items-4x2` (8 thẻ/vật phẩm đấu trường) |
| **Huy hiệu Rank & Thành tựu** | — | `7` bậc Rank chữ trong `ArenaCosmeticCatalog` (`Sơ Học`→`Bình Minh`); `6` crest `codeart` (`badges/runtime`); `8` thành tựu `codeart` (`badges/achievements_runtime`) | `5.1 rank-tiers-4x2`, `5.2 profile-achievement-badges-4x2` |
| **Hiệu ứng Chiêu (FX)** | — | `2` FX `codeart` (`boss_counter_amber`, `team_combo_teal`); `_Projectile` + `_HitSpark` cơ bản ở `ArenaStageWidget` | `6.1 fx-cafe-emotions-4x2`, `6.2 fx-combat-combo-4x2` & nâng cấp đường đạn + nổ va chạm |

---

## 2. Full Content & Idea Bộ 6 Nhân vật Chọn Vào Lobby

Mỗi học sinh khi bước vào Quán Cafe / Đấu Trường chọn **1 Nhân vật Đại diện** (miễn phí mở sẵn không bán sức mạnh; khác nhau ở phong cách chiêu thức & hiệu ứng bắn ra, sát thương chuẩn vẫn bám vào độ chính xác & tốc độ giải câu theo `AGENTS.md §3`):

| Mã ID | Tên & Vai trò | Câu thoại Lobby (`<= 44` ký tự) | Chiêu 1 (`1 Khí`) | Chiêu 2 (`2 Khí` Tuyệt chiêu) | Hiệu ứng bắn chiêu (`Projectile & FX`) |
| --- | --- | --- | --- | --- | --- |
| `an-nhien` | **An Nhiên** · Nữ sinh Chuẩn mực | *"Mở vở nháp nào, mình cùng giữ nhịp!"* | **Sơ Đồ Tư Duy** (Bắn tia Teal chuẩn) | **Khoảnh Khắc Aha!** (Cột sáng Ngọc + Khiên) | Đạn **Ngọc Teal** bay cung parabol kèm 3 vệt sáng sao & vòng nổ lục bảo |
| `gia-huy` | **Gia Huy** · Nam sinh Tốc độ | *"Chốt nhanh 25 phút rồi vào đấu nhé!"* | **Bút Máy Tốc Ký** (Phi tiêu Cam Bình Minh) | **Bứt Phá 25p** (Chùm tia xung kích 3 vệt) | Đạn **Nắng Cam (`sunrise`)** vệt chớp nhanh & nổ vòng tia chớp vàng |
| `linh-ban-hoc` | **Linh Bạn Học** · Hỗ trợ Gánh nhóm | *"Cậu cứ giải câu khó, khiên để tớ lo!"* | **Nhắc Nhở Ngắt Quãng** (Sóng âm Thanh Hà) | **Hộ Thân Trà Sữa** (Hồi Giáp + Bắn cầu vồng) | Đạn **Bạc Hà & Kem** uốn sóng kèm khiên bọt trà sữa bảo vệ |
| `anh-khoa-it` | **Anh Khoa IT** · Logic & Thuật toán | *"Trace điều kiện biên trước rồi bấm Gửi!"* | **Trace O(n)** (Lưỡi cắt Dữ liệu Cyan) | **Brute-Force Smash** (Ma trận điểm ảnh nổ) | Đạn **Khối Matrix Cyan** xoay góc kèm mảnh vỡ pixel vuông khi trúng |
| `ong-hoa-ngu-van` | **Ông Hòa Hoài Cổ** · Nghị luận & Văn | *"Chậm lại một nhịp để thấu lớp nghĩa sâu."* | **Bút Lông Tỉa Ý** (Vòng mực Vàng cổ điển) | **Áng Văn Trấn Đàn** (Làn sóng Thư pháp lớn) | Đạn **Vệt Mực Hoàng Kim** uốn cong như nét bút kèm hoa văn sóng nổ |
| `thay-kien-toan` | **Thầy Kiên Toán** · Giải tích Chuẩn xác | *"Đặt ĐKXĐ trước đã rồi thầy trò mình chốt!"* | **Xét Dấu Biến Thiên** (Mũi tên Tọa độ) | **Cực Trị Parabol** (Chùm Parabol rọi thẳng) | Đạn **Parabol Xanh-Vàng** bay đúng đường cong toán học & chớp chữ `Δ!` |

---

## 3. Thiết kế 3 Boss Học Tập & Đấu Rank Thi Đua Với Nhau

### A. Chế độ Thử Thách Boss Học Tập (`Boss Raid — Solo & Co-op 2–4 bạn`)
1. **Hộ Vệ Đạo Hàm (`boss-dao-ham` — Toán THPT):**
   - *4 nấc câu hỏi:* Nhận biết bảng đạo hàm → Thông hiểu cực trị → Vận dụng đơn điệu chứa tham số → Vận dụng cao tiếp tuyến/tối ưu.
   - *Chiêu Boss:* **Cực Trị Khóa Chân** (khóa 1 làn đứng trong 1 lượt), **Laze Parabol** (tụ 2 khí rồi quét thẳng 1 làn, báo trước đỏ 1 lượt để người chơi bấm `Né chiêu`), **Quá Tải Đạo Hàm** (tăng giáp khi người chơi sai rõ).
2. **Kiến Trúc Sư Ngữ Pháp (`boss-ngu-phap` — Tiếng Anh & Ngữ văn):**
   - *4 nấc câu hỏi:* Thì động từ & từ loại → Liên từ/mệnh đề quan hệ → Đọc hiểu suy luận / biện pháp tu từ → Viết lại câu & nghị luận ngắn.
   - *Chiêu Boss:* **Lưỡi Liềm Mực Vàng** (chém diện rộng), **Bão Mực Đỏ** (hút 1 điểm Khí lực).
3. **Hạch Phản Ứng (`boss-phan-ung` — Lý · Hóa · Sinh):**
   - *4 nấc câu hỏi:* Công thức SI / bảng tuần hoàn → Cân bằng phương trình / mạch điện → Bảo toàn e / động lực học → Tổng hợp thí nghiệm.
   - *Chiêu Boss:* **Tia Ngọc Lục Bảo** (đòn độc hóa xuyên một phần giáp), **Nổ Tinh Thể Hổ Phách** (chiêu tụ nộ lớn).
4. **Quy tắc Đồ uống Trận Đấu (`items/runtime`):** Trước trận Boss hoặc Đấu Rank được mang tối đa **1 món** mua bằng `Xu Cafe` kiếm từ học thật:
   - `Cold Brew Tốc Độ`: `+3 giây` đồng hồ mỗi lượt (hiển thị công khai trên HUD).
   - `Matcha Tập Trung`: `+10%` sát thương Combo chuẩn (clamp giới hạn server).

### B. Chế độ Đấu Rank & Thi Đua Bạn Bè / Lớp Học
- **Mùa Rank Học Bá (7 bậc chuẩn `ArenaCosmeticCatalog.rankTiers`):**
  1. `Sơ Học` (0+) → 2. `Đồng Hành` (120+) → 3. `Khám Phá` (260+) → 4. `Tinh Hoa` (450+) → 5. `Kiên Triển` (700+) → 6. `Minh Triết` (1000+) → 7. `Bình Minh` (1400+).
- **Ghép cặp công bằng (`AGENTS.md §3`):**
  - Cùng **Khối lớp (`10/11/12/ĐGNL`)** + cùng **Môn thi đấu** + cùng bậc Elo; **không bao giờ dùng giờ dậy hay thông tin trường/email để xếp hạng**.
  - Cả hai bên nhận **chung 1 đề + 1 rubric** chốt ở FastAPI server (`/v1/pvp/*`).
- **Thi đua nhóm bạn & Đấu Đội 2v2 (*Học Nhóm × Contrarian*):**
  - Khi đấu 2v2 hoặc Co-op Boss, mỗi thành viên chọn câu phù hợp sức mình; ai đạt `>= 80%` ở lượt nguy cấp được quyền bật **Gánh đồng đội / Khiên Cứu Đội** kích hoạt **Combo Toàn Màn Hình**.

---

## 4. Lộ trình Chia Task Dọc Sạch (`T105` → `T107`)

1. **`T105` — Lobby Chọn 6 Nhân vật MindClock, Nạp Asset `cafe_v2` Vào App & Nâng cấp Hiệu ứng Bắn Chiêu (`đang làm ngay`)**:
   - Đóng gói asset an toàn đã cắt (`11` nhân vật/boss RGBA, `5` maps PNG, `16` items, `6` rank crests) vào `app/assets/cafe_v2/` + `app/pubspec.yaml`.
   - Thêm [`CafePlayableRoster`](file:///c:/Users/QuangDev/Downloads/Projects/web/MindClock/app/lib/domain/cafe/cafe_playable_roster.dart) với **6 nhân vật chọn vào Lobby** ngay trên `CafeHubScreen` & `CafeGameSettingsPanel`, render map & avatar sprite thật trên `CafePlayableStageCard`, nối cổng **Khôi Chuyển Sinh / Đấu Trường** từ Cafe sang `ArenaScreen`.
   - Nâng cấp `_Projectile` & `_HitSpark` trong `ArenaStageWidget` thành đường đạn parabol có vệt sáng 3 hạt + tia nổ 8 hướng + **số sát thương/hồi máu nổi (`-28`, `+15`)**.
2. **`T106` — Chế độ Thử thách 3 Boss Học Tập (`Solo & Co-op`) + Đồ uống Trận Đấu & Animation Walk 4×4 Cafe (`planned`)**:
   - Engine đánh Boss 4 nấc độ khó khớp môn/lớp, thanh khiên nhóm, combo toàn màn hình & tiêu thụ đồ uống Cold Brew/Matcha.
3. **`T107` — Đấu Rank Mùa Giải 1v1/2v2, BXH Thi Đua Liên Lớp & Shop Skin/Danh hiệu (`planned`)**:
   - Kết nối PostgreSQL `/v1/pvp/*` + `/v1/leaderboard/weekly` cho BXH 7 bậc thật, mở khóa 6 preset trang phục (`user_f_*`, `user_m_*`) & 8 huy hiệu thành tựu bằng `Xu Cafe`.

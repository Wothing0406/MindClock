# Đặc tả T116 — Google OAuth Live, Real 16-Frame Sprites, No Debug Boxes, Roleplay Actions, Room Hub & Study Timer Config

## Acceptance Criteria
- **AC-01 (Google OAuth Live):** `GET https://api.ieltsoasis.site/v1/auth/providers` trả `googleEnabled: true` với đúng `googleClientId` đã nạp trong `services/api/.env`.
- **AC-02 (100% Sprite Thật & Không Khung Xanh Thô):** Mọi nhân vật playable & NPC trên cả 4 map chỉ dùng asset thật >= 16 frame (`>= 5 KB`), không còn `khoi-chuyen-sinh` / `ms-vy-anh` / `bao-thach-thuc`; cổng chuyển map vẽ vòng sáng RPG trên sàn ở lối đi thoáng (không đè lên bàn), không vẽ hộp vuông `#14b8a6` thô.
- **AC-03 (Roleplay, Chọn Nhân Vật, Chỉnh Giờ/Môn & Hub Phòng Học):**
  - Có dải chọn nhanh 6 nhân vật bằng ảnh avatar thật (`#hero-picker-strip`).
  - Có bộ chọn **Môn học** (`#study-subject-select`) và **Thời lượng học** (`#study-minutes-select`: 15/25/45/60 phút) nối thẳng `POST /v1/study/sessions`.
  - Khung thoại NPC có cụm nút **Hành động Roleplay** (`#vietsub-roleplay-actions`) theo đúng vai từng NPC (Mở Shop Mua/Bán, Mở Hub Phòng học, Đấu Boss theo môn).
  - Có **Hub Phòng học (`#room-hub-dialog`)** mở ngay trên Game Topbar cho phép tạo phòng mới (`POST /v1/study-rooms`) và tham gia phòng công khai/mã mời rồi vào `group-study-room`.

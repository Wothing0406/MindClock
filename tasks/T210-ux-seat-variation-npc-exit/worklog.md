# Nhật ký — T210

- **2026-12-28:**
  1. Kiểm `sit-0.png` thấy sprite KHÔNG có ghế đẩu kèm theo → đặt nhân vật ngồi ở `Vector2(640, 366)` đúng giữa ghế gỗ phòng Solo (`t210_solo_seat.png` xác nhận bằng `read_file`).
  2. Sửa `variation_table`: `y_hi = r2 + 22`, `y_lo = r3 - 22`, nhãn `-7` / `+15` → `−2` tách sạch khỏi đường viền đáy (`t210_variation_table.png` xác nhận bằng `read_file`).
  3. Bổ sung hướng dẫn Toán 12 offline cho `_local_smart_npc_reply()`.
  4. Thêm nút `Thoát game` (`CafeGameScreen.tsx` + `App.tsx`) và 1 dòng giải thích dễ hiểu dưới `Ưu tiên ôn ý yếu` (`WellbeingAndReviewPanel.tsx`).
  5. Kiểm live VPS `/api/v1/auth/providers`: `googleEnabled: true`, `GOOGLE_OAUTH_CLIENT_ID` dài 72 ký tự (đã set & code xong cả BE lẫn FE; chỉ cần kiểm tra Authorized JS Origin `https://mindclock.online` trong Google Cloud Console).
  6. Export WebGL2 + gzip (`index.pck.gz` 11,328,535 B), upload & rebuild `ios-pwa` trên VPS.

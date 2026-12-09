# Hướng dẫn Tự Host MindClock 24/7 trên Laptop Phụ

## 1. Chuẩn bị trên Laptop phụ (1 lần duy nhất)
1. Cài **Docker Desktop** (bật chế độ *Start Docker Desktop when you sign in to your computer*) và tắt chế độ tự ngủ khi cắm sạc của Windows (*Settings -> Power & sleep -> Never*).
2. Clone repo `MindClock` về laptop phụ, tạo file cấu hình biến môi trường:
   ```powershell
   Copy-Item deploy\selfhost\.env.example deploy\selfhost\.env
   notepad deploy\selfhost\.env
   ```
   Điền `POSTGRES_PASSWORD`, `GEMINI_API_KEY` (và `CLOUDFLARED_TUNNEL_TOKEN` nếu muốn dùng qua 4G ngoài mạng nhà).

## 2. Khởi chạy 1 lệnh
- **Chạy qua mạng LAN / Wi-Fi trong nhà (nhanh nhất, độ trễ < 5ms):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File deploy\selfhost\start_selfhost_windows.ps1
  ```
- **Chạy kèm Cloudflare Tunnel ra tên miền công khai (`https://mindclock.yourdomain.com`):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File deploy\selfhost\start_selfhost_windows.ps1 -WithTunnel
  ```

## 3. Nối Điện thoại Android vào Laptop phụ
1. Mở app **MindClock** -> tab **`Hồ sơ`** -> nút **`☰` (`Menu & Cài đặt`)**.
2. Tại mục **`Máy chủ Tự Host (Laptop phụ 24/7)`**, nhập địa chỉ LAN được in trên màn hình (ví dụ `http://192.168.1.50:8000`) hoặc tên miền Cloudflare (`https://mindclock.yourdomain.com`) -> bấm **`Lưu`**.
3. Kể cả khi laptop phụ tạm tắt máy hoặc mất điện, **Báo thức Sáng Chính**, **Báo thức Phụ**, **Chấm bài 1 nút** và **Game Cafe Godot 4** trên điện thoại vẫn hoạt động 100% offline không bao giờ bị kẹt hay hiện lỗi tiếng Anh Cloudflare.

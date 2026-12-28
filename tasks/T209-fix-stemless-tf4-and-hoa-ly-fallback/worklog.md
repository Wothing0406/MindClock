# Nhật ký làm việc — T209

- **2026-12-28:** Truy ra 2 root cause + 1 lỗi phụ:
  1. `vnhsge_dynamic_backup.py:3186` thiếu mẫu `TRUE_FALSE` riêng cho `HOA_HOC`/`VAT_LY` → 38/381 câu trong prod DB rơi vào `"cân bằng hệ thống có tổng đầu vào..."`.
  2. `challenge_repository.py:468` làm rơi `contextPassageVi` → chỉ còn `"Xét tính Đúng / Sai của 4 mệnh đề sau:"`.
  3. `AiPracticeAndTutorScreen.tsx:183` `toDiagramQuestion` chỉ lấy `q.stem`.
- Bổ sung mẫu Hóa 12 (`carb_ag`, `este_tf`), Lý 12 (`gas_boyle_tf`, `heat_tf`) tự đủ số liệu trong `stem`; sửa `replace('.', ',')` chỉ áp dụng trên số (bắt được lỗi dấu phẩy cuối câu khi verify trong `selfhost-api-1`).
- Dọn đúng 38 dòng rác khỏi prod Postgres, rebuild `api` + `ios-web-api` + `ios-pwa`, xác nhận HTTP `200` nội bộ.
- `chrome-devtools` MCP báo `list_pages is not enabled`; chạy `browser` subagent mở `https://mindclock.online` gặp Cloudflare Turnstile (`HTTP 403`) nên dừng đúng quy tắc.

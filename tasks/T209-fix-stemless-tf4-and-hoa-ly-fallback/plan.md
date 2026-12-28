# Kế hoạch thực hiện — T209

| Bước | Việc làm | Trạng thái |
| --- | --- | --- |
| 1 | Sửa `challenge_repository.py`, `vnhsge_dynamic_backup.py`, `AiPracticeAndTutorScreen.tsx` | [x] |
| 2 | Thêm test cho AC-01 & AC-02, chạy `pytest` (api + ios_web_api) & `vitest` + `vite build` | [x] |
| 3 | Sửa lỗi dấu phẩy cuối câu khi `.replace('.', ',')` trong `vnhsge_dynamic_backup.py` | [x] |
| 4 | Xóa 38 dòng rác trong prod Postgres, deploy `api`, `ios-web-api`, `ios-pwa` & verify HTTP `200` | [x] |
| 5 | Kiểm thử browser (`https://mindclock.online` gặp Cloudflare Turnstile HTTP `403`, không vượt bot check), commit & push `T209` | [x] |

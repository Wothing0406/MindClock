# Kế hoạch thực hiện T116

| Bước | Việc làm và file dự kiến | Trạng thái |
| --- | --- | --- |
| 1 | Tạo task T116, nạp `GOOGLE_OAUTH_CLIENT_ID` vào `services/api/.env` | [x] |
| 2 | Cập nhật `index.html` & `portal.css` (dải chọn nhân vật avatar thật, chỉnh môn/thời lượng bộ đếm giờ, nút hành động roleplay trong khung thoại, modal Hub Phòng học `#room-hub-dialog`) | [x] |
| 3 | Cập nhật `portal.js` (thay sạch sprite giả bằng sprite 16-frame thật, bỏ khung vuông xanh debug thay bằng vòng sáng RPG, nối roleplay actions, timer config, room hub create/join & dynamic Boss sprite theo môn) | [x] |
| 4 | Cập nhật test `test_t109_web_portal_and_auth_sync.py`, chạy `node --check` + collider/sprite audit + `pytest`, rebuild Docker & verify live `https://api.ieltsoasis.site` (`googleEnabled=true`) + git push | [x] |

# Nhật ký thực hiện — T191

| Vòng/ngày | Bước và bằng chứng | Giả thuyết nguyên nhân | Thay đổi | Test chạy lại | Kết luận/bước tiếp |
| --- | --- | --- | --- | --- | --- |
| 1 / 2026-12-19 | Phát hiện lệch version (`t175` / `t177` / `v15`) và thiếu backup-before-update. | Chưa có `minWebBuildId` và pre-update snapshot. | Thống nhất `2026.12.19-t191`, `sw.js` `v16`, thêm `backup-snapshot`, modal force update, `daily_pick_service.py`. | Backend `3 passed in 8.33s`; Web fail 1 assertion cũ `v15` trong `t173ProductionReliability.test.tsx`. | Cập nhật test sang `v16`. |
| 2 / 2026-12-19 | Sửa test `t173` sang `v16`, re-run & deploy VPS `e2390ae`. | — | Push `e2390ae` & rebuild `api`, `ios-web-api`, `ios-pwa` trên VPS. | Web `11/11 (33 tests)`, `0 findings`; live VPS `2026.12.19-t191` & `v16`. | Đóng `T191`. |

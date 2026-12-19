# Kế hoạch triển khai — T191

1. Thêm `daily_pick_service.py` cho đề cử môn Cá nhân & đồng thuận Nhóm.
2. Cập nhật `/v1/health`, `/v1/app-version`, thêm `POST /v1/app-version/backup-snapshot`, `GET /v1/schedule/daily-pick`, `GET /v1/groups/{group_id}/daily-subject` trong `services/api/app/routes/v1.py`.
3. Đồng bộ `/api/v1/health` và `/api/v1/app-version` trong `services/ios_web_api/app/routers.py`.
4. Nâng cấp `apps/ios-pwa/src/lib/updateChecker.ts`, `App.tsx` (modal force update sao lưu trước khi reload), `vite.config.ts`, `sw.js` (`v16`), và gắn strip `Gợi ý hôm nay` + `Đổi môn` trong `FocusShiftScreen.tsx`.
5. Chạy test pytest + Web PWA build/vitest/legacy-scan, commit/push `origin/main` và deploy live VPS `100.127.204.9`.

# Nhật ký làm việc — T162

- `2026-12-09`: Rà soát chéo toàn bộ luồng Auth giữa App Android và Web iOS + cấu hình Docker Self-Host; phát hiện 4 điểm cần khóa kín trước khi chuyển sang máy chủ thật (thiếu chọn môn/nhập lại mật khẩu/cầu nối Firebase trên Web iOS; `docker-compose.selfhost.yml` chưa có `ios-web-api` & `ios-pwa`; thứ tự đợi migration `api` -> `ios-web-api`; thiếu `.env.selfhost.example` & script preflight).
- `2026-12-09`: Hoàn tất nâng cấp `AuthScreen.tsx` + `services/ios_web_api` đồng bộ 100% với App Android và khóa kín bộ `deploy/selfhost/docker-compose.selfhost.yml` + `.env.selfhost.example` + `scripts/check_hosting_readiness.py` (`HOSTING_READINESS_OK`).

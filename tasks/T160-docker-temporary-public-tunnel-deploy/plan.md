# Kế hoạch thực hiện — T160

- [x] Khởi tạo hồ sơ `tasks/T160-docker-temporary-public-tunnel-deploy/`.
- [x] Cập nhật `services/ios_web_api/app/main.py`, `routers.py`, `alarm_group_service.py` để hỗ trợ dynamic `public_base_url` theo request origin và CORS regex `https://.*\.trycloudflare\.com` + bổ sung unit test xác nhận (`4/4 passed`).
- [x] Cập nhật `apps/ios-pwa/nginx.conf` (chuyển tiếp `X-Forwarded-Proto` chuẩn từ tunnel, thêm route `/download`, `/download/` & `/health`) và thêm service `temp-tunnel` vào `services/api/docker-compose.yml` + script `scripts/get_temp_docker_url.py`.
- [x] Build & chạy `docker compose -f services/api/docker-compose.yml up -d --build ios-web-api ios-pwa temp-tunnel`, lấy link `https://corpus-suddenly-cons-patrol.trycloudflare.com` và kiểm thử live end-to-end `5/5` endpoint `200 OK`.
- [x] Cập nhật `docs/00-start/01-hien-trang.md`, kiểm tra `check_task_records.py` và push lên `origin/main`.

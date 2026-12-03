# Kế hoạch thực hiện T111

## Điểm bắt đầu

- Đã audit Apple HIG cho app: score `80/100` (`error` trên `night` = `2.96:1`, `ChoiceChip` `32pt`, `TextScaler.noScaling`, chưa có `HapticFeedback`).
- Docker `api-api-1` + `api-tunnel-1` + `api-postgres-1` đang chạy tại `https://api.ieltsoasis.site`, nhưng container `api-api-1` đang giữ image cũ (chưa có `web_portal.py` mới và chưa mount `cafe_v2`).

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo task T111 + sinh 2 banner gốc bằng `image-generator` (`hero-banner.png`, `download-banner.png`) | Có 2 ảnh 16:9 sạch trong `services/api/app/web/assets/` | [x] |
| 2 | Vá iOS HIG & sync URL trong `app/` (`mindclock_theme.dart`, `mindclock_pressable.dart`, `arena_screen.dart`, `alarm_config_screen.dart`, `app.dart`) + `hig_checker.py` & `flutter test` | `hig_checker` >= 90/100, `flutter analyze` & `flutter test` xanh | [x] |
| 3 | Nâng cấp Web Showcase & Server Download (`services/api/app/web/{index.html,portal.css,portal.js}`, `docs/download/index.html`, `web_portal.py`) đồng bộ `/v1/me`, `/v1/progress/summary`, `/v1/study/sessions*`, `/v1/auth/refresh`, hỗ trợ `GET`+`HEAD`, Apple Safari meta tags & banner | Test `pytest` (bao gồm production gate & web portal sync) xanh | [x] |
| 4 | Sửa `services/api/Dockerfile` + `docker-compose.yml` + tài liệu/template `cristianoaredes/mcp-apple-store` (`docs/05-future/01-ios.md`, `.mcp.apple-store.example.json`) | Docker image chứa đủ web assets & mount `cafe_v2` sạch | [x] |
| 5 | Rebuild Docker Compose, đồng bộ APK mới nếu build xong, test live trên `http://127.0.0.1:8000` và `https://api.ieltsoasis.site` (iOS & Android flow) + commit/push | `curl` live `https://api.ieltsoasis.site` trả 200 toàn bộ route, DB sync roundtrip xanh, git pushed | [x] |

## Rủi ro và đường lui

- Nếu rebuild APK Release trên Windows gặp thiếu keystore, cập nhật `dist/apk/mindclock-android.apk` chỉ từ bản build chạy hợp lệ hoặc giữ APK release CI từ GitHub Releases (`Wothing0406/MindClock`) và ghi rõ trong `handoff.md`.
- Nếu cần rollback container: giữ PostgreSQL volume `mindclock_pgdata` không đổi, không chạy migration phá hủy.

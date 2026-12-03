# Đặc tả nhiệm vụ T111

## Vấn đề và kết quả mong muốn

1. **Domain & Hosting cũ (`https://api.ieltsoasis.site`):** Hiện `api-api-1` chạy container build cũ nên `GET /` trả bản prototype cũ, `GET /play` và `/cafe-assets/*` trả `404`, `HEAD` trên `/` trả `405`, và `docker-compose.yml`/`Dockerfile` chưa đưa `app/assets/cafe_v2` & `assets/cafe_v2/audio` vào container.
2. **Web Showcase & Server Download:** Trang `services/api/app/web/index.html` và `docs/download/index.html` còn thuật ngữ kỹ thuật nội bộ (`PostgreSQL JWT`, `ExportOptions.plist`, `GitHub Actions`), chưa có banner thiết kế riêng nổi bật, và Web Portal mới chỉ gọi `/v1/auth/*` + `/v1/study-rooms/public` chưa đồng bộ thật `/v1/me`, `/v1/progress/summary` (XP/level/chuỗi ngày), và lưu phiên học `/v1/study/sessions*` vào PostgreSQL dùng chung với app Android & iOS.
3. **Apple HIG & iOS Sync:** Theo audit `/apple-hig-expert` + `/ios-review`, app iOS còn 2 vi phạm đo được bằng `hig_checker.py` (`error` `#B23A48` trên nền `night` `#101A30` chỉ đạt `2.96:1`, và chip chọn cao `32pt` sát nhau), khóa `TextScaler.noScaling` chặn Dynamic Type ở Arena dial, thiếu `HapticFeedback`, và `resolveDefaultApiBaseUri()` mặc định `127.0.0.1` trong bản release thay vì `https://api.ieltsoasis.site`.
4. **Apple Store MCP (`cristianoaredes/mcp-apple-store`):** Cần mẫu cấu hình `.mcp.example.json` / tài liệu tích hợp chuẩn App Store Connect & StoreKit 2 API để nối ngay khi có khóa `.p8` (không giả mạo key/token).

## Phạm vi

- **Trong phạm vi:** Flutter iOS/Android UX + default release API URL; Web Portal + Banner Art + DB sync JS + `/download`; `Dockerfile`, `docker-compose.yml`, `web_portal.py`; tài liệu Apple Store MCP (`docs/05-future/01-ios.md`); kiểm thử thật trên `pytest`, `flutter test`, `hig_checker.py`, và live HTTP + DB roundtrip trên `https://api.ieltsoasis.site`.
- **Ngoài phạm vi:** Ký `.ipa` đẩy TestFlight thật (cần 6 Apple Developer Secrets của chủ tài khoản trên GitHub Actions / macOS); sửa `T104` WIP assets chưa đóng gói.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Chạy `hig_checker.py` cho cặp màu & touch target đã sửa trên app Flutter | Đạt `>= 90/100` (fix `nightError >= 4.5:1`, bỏ `TextScaler.noScaling`, thêm `HapticFeedback`, đảm bảo `ChoiceChip` spacing/padding thoải mái) | TC-01 |
| AC-02 | Build release (`kReleaseMode`) khi không truyền `MINDCLOCK_API_BASE_URL` | `resolveDefaultApiBaseUri()` dùng `https://api.ieltsoasis.site` (Android/iOS thật đồng bộ thẳng PostgreSQL production), giữ `127.0.0.1` / `10.0.2.2` ở debug | TC-02 |
| AC-03 | Truy cập `/`, `/play`, `/download`, `/web/assets/*`, `/cafe-assets/*`, `/cafe-audio/*` qua `GET` và `HEAD` | Trả `200 OK` (hoặc `307` ở `/play`), không chứa jargon kỹ thuật lộ thiên, có banner key-art riêng & chuẩn iOS Safari | TC-03 |
| AC-04 | Đăng ký / Đăng nhập trên Web Portal và hoàn thành phiên học tập trung | Đồng bộ `/v1/me`, `/v1/progress/summary`, `/v1/study/sessions` + `/finish`, `/v1/study-rooms/public` lên cùng PostgreSQL DB dùng cho app Android & iOS | TC-04 |
| AC-05 | Rebuild & restart Docker Compose + test trực tiếp qua domain `https://api.ieltsoasis.site` | `GET /v1/health`, `/`, `/download`, `/web/assets/hero-banner.png`, `/cafe-assets/maps/cafe-main.png`, `/download/mindclock-android.apk`, và luồng auth+profile+rooms đều `200 OK` | TC-05 |

## Hợp đồng và trường hợp biên

- Giữ cổng `/demo` và `/product` tắt (`404`) trong `APP_ENV=production` theo `test_t088_release_gates.py`.
- Refresh token hết hạn trên Web Portal tự gọi `POST /v1/auth/refresh` trước khi kết luận hết phiên.
- Tài khoản test tạo trong kiểm thử live trên domain thật phải dùng email test rõ ràng hoặc xóa sạch bằng `DELETE /v1/me` sau khi test xong.

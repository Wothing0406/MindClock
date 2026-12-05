# Bàn giao — T145

- **Trạng thái:** `done`
- **Ngày hoàn tất:** `2026-12-05`
- **Thay đổi chính:**
  1. Dọn sạch toàn bộ thuật ngữ kỹ thuật & nhãn khoe công nghệ (`Gemini AI`, `VNHSGE`, `QĐ 764`, `Kho Backup Khuôn Mẫu`, `16-Bit`, `AI Vision`, `Fallback`, `Cache`, `Dự phòng cục bộ`, `Thời gian thực`, `Elo`, `FastAPI`, `HTTP ...`) khỏi giao diện hiển thị trên Flutter (`app/lib/`), Godot 4.3 (`game_godot/scripts/`), Web (`services/api/app/web/`) và thông báo từ Backend (`services/api/app/`).
  2. Rút gọn badge phạm vi header trận Boss thành `Hóa 12 • Pin điện & Điện phân` (bỏ `• Chương ... • Mức: ...`), gỡ hiển thị `Nguồn đề:` / `Gemini AI` trên UI, rút gọn placeholder mục tiêu (`Làm xong 10 câu Hóa, Ôn chương 2`) và chuẩn hóa thông báo lỗi sang tiếng Việt tự nhiên (`Mạng hơi chập chờn, thử lại nhé!`).
  3. Cập nhật test assertions liên quan trên Flutter, Godot headless & Pytest; rebuild live container `api-api-1` và build release APK (`dist/apk/mindclock-release.apk`, `89,786,951` bytes, SHA256 `F687A70CF3682AB9CFFD731209D61CF6D642F496BC6A84051EDB604F7E488741`).
- **Kiểm chứng:**
  - `flutter analyze --no-pub`: `0 issues` · `flutter test` (12 suite T097..T142 + OCR/Focus/Community/Onboarding): `38/38 passed`
  - `node --check services/api/app/web/portal.js`: PASS · `pytest` (`T132`, `T135`, `T136`, `T138`, `T140`, `T142`): `14/14 passed`
  - `python scripts/build_godot_cafe.py`: `GODOT_HEADLESS_TEST_PASS` + WebGL2 `43.33 MB`
  - Live API `http://127.0.0.1:8000/v1/exams/generate-practice`: `scopeBadgeVi: Hóa 12 • Hợp chất chứa Nitrogen`
  - `python scripts/check_docs_links.py` & `python scripts/check_task_records.py`: PASS (`1122 Markdown files`, `Task records OK`)
- **Rủi ro / lưu ý nhỏ:** Một số test di sản cũ không thuộc `T145` trong full `pytest`/`flutter test` toàn repo trước đó có lỗi cấu trúc cũ (`Lớp 9`, `gemini-3.8`, `t067` timeout ở môi trường local, `t099`/`t095`/`t080` cũ); toàn bộ test liên quan `T145` đều pass 100% sau sửa đổi cuối. Phần cấu hình nâng cao trong `app_settings_screen.dart` vẫn giữ chữ `"Máy chủ Tự Host"` vì dành riêng cho developer tự cấu hình endpoint LAN/Tunnel.
- **Branch / Commit:** `main` · `a41440cdfe421c483bad97106b8b00f5bb67aa98` (`a41440c`)
- **Điểm tiếp tục:** Đã xong trọn vẹn `T145`; task kế tiếp có thể rà tiếp copy ở phần cài đặt nâng cao nếu muốn đổi nhãn developer.

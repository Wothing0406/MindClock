# Kiểm thử — T161

- **Ngày & Môi trường:** `2026-12-09`, Windows 11, Flutter Stable, Vitest 2.1.9, Docker Desktop.

| Mã TC | Đối chiếu AC | Lệnh / Bước kiểm tra | Kết quả mong đợi | Kết quả thực tế |
| --- | --- | --- | --- | --- |
| TC1 | AC1, AC2, AC4 | `flutter analyze --no-pub` & `flutter test --no-pub --no-test-assets test/t161_study_schedule_alarm_ringing_test.dart test/t129_student_overhaul_and_godot_test.dart test/guest_flow_widget_test.dart` | Đặt lịch hẹn giờ học & thêm từ Lịch tuần tạo đúng `AlarmConfig` (`isExtraChallenge: true`), không ghi đè báo thức sáng chính, `0` lỗi/cảnh báo | **PASS** (`No issues found!`, `6/6 tests passed`) |
| TC2 | AC3, AC4 | `npm test -- --run` & `npm run build` trong `apps/ios-pwa` | Thẻ `Lịch hẹn giờ học (Reo chuông)` hiển thị, `0` thuật ngữ kỹ thuật cấm, build sạch | **PASS** (`5/5 tests passed`, `vite build` sạch lỗi) |
| TC3 | AC3, AC4 | `docker compose -f services/api/docker-compose.yml up -d --build --no-deps ios-pwa` & `python scripts/get_temp_docker_url.py --verify` + `flutter build apk --release --no-pub` | Link tạm Docker `200 OK` trên đủ `5/5` endpoint, xuất Release APK mới thành công | **PASS** (`TEMP_DOCKER_URL=https://corpus-suddenly-cons-patrol.trycloudflare.com` `5/5` `200 OK`; APK `90,774,926` bytes, SHA256 `53A39CDD6A63323D78B33043A811CA39626EA202E9D92BEDCC561AB10EABD1C7`) |

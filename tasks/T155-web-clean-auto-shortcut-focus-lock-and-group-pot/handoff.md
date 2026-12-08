# Bàn giao nhiệm vụ — T155

- **Trạng thái cuối:** `done`
- **Đã hoàn thành:**
  1. Clean Web PWA (`apps/ios-pwa`, `services/ios_web_api`) theo `poteto/how` (`Subtract Before You Add`, `/blast-radius`, `/no-comments`, tách `QuestionFields.tsx` & `safeStorageWrite`, đẩy validation ra ranh giới API/Schema, 100% ngôn ngữ tự nhiên `0` từ kỹ thuật).
  2. Tự động hóa Phím tắt iPhone 2 chiều (`callbackUrl` `/?shortcutConfirmed=1&alarmId=...`), mở nhanh `shortcuts://create-shortcut`, xuất lịch chuông dự phòng `.ics` (`VALARM`) và Trung tâm Thông báo Web/PWA (`Notification.requestPermission` + `sw.js` + WebSocket).
  3. **Lát 1 (Chống giờ ảo + Khóa xao nhãng):** Chọn Môn & Chuyên đề đầu ca → Khóa chat khi đồng hồ chạy → Chốt Ca 3 câu trong 90 giây mới trả đủ Phút Học Thật & Xu đồng bộ trên PostgreSQL, iPhone/Web PWA, Android Flutter và Godot 4.3 Cafe.
  4. **Lát 2 (Cộng đồng gắn kết thật):** Hũ Kèo `20 Xu` trong luồng Nhận kèo hẹn học nhóm + Bảng Cứu Bồ Lỗi Sai (`+15 Xu`) ngay trong thẻ Nhóm học chung đồng bộ trên cả Web và Android (`CommitmentGroupScreen`), triệt tiêu N+1 query.
- **Kiểm thử & Môi trường (`2026-12-08`, Windows 11 + Docker PostgreSQL 16 / Redis 7):**
  - `pytest services/ios_web_api/tests`: **`4/4 passed`** · `pytest services/api/tests` (`test_t155*`, `test_commitment_groups_and_pet`, `test_t084*`): **`7/7 passed`**.
  - `vitest run` (`apps/ios-pwa`): **`5/5 passed`** · `npm run build` (`tsc -b && vite build`): **PASS**.
  - `python -u scripts/build_godot_cafe.py`: **`GODOT_HEADLESS_TEST_PASS`** + WebGL2 `43.39 MB`.
  - `flutter analyze --no-pub`: **`No issues found!`** · `flutter test`: **`185/185 passed`**.
  - `dist/apk/mindclock-release.apk`: `87,098,605` bytes (`SHA256: 51EF9AFEC108D73621E914D9A27B50AE2A58BCF2577B3CFCBD5A90A03C89650F`).
- **Rủi ro còn lại:** Trên iOS Safari thường (chưa Thêm ra Màn hình chính), Apple giới hạn Web Push nền nên ứng dụng hiển thị rõ hướng dẫn Thêm ra Màn hình chính và cung cấp tệp lịch chuông `.ics` (`VALARM`) dự phòng.
- **Nhánh & Commit trên `origin/main`:** `main` — commit `f011871` (`f0118713431a85839335cea86cf299a5ffe09d5d`).
- **Điểm tiếp tục chính xác:** Đã bàn giao trọn vẹn cùng `T156`; có thể kiểm thử thực địa trên iPhone Safari/PWA (`https://mindclock.ieltsoasis.site`) và máy Android thật (`dist/apk/mindclock-release.apk`).

# T155 — Clean Web PWA (`/poteto-mode`), Tự Động Hóa Phím Tắt & Thông Báo Rõ + Lát 1 (Chống Giờ Ảo & Khóa Xao Nhãng) + Lát 2 (Hũ Kèo 20 Xu & Bảng Cứu Bồ +15 Xu)

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Clean Web (`apps/ios-pwa`, `services/ios_web_api`) theo `poteto/how`:** Áp dụng `Subtract Before You Add`, `/blast-radius`, `/no-comments`, tách helper dùng chung (`QuestionFields.tsx`, `safeStorageWrite`), xóa inline style trùng lặp, đẩy kiểm tra dữ liệu ra boundary API/Schema, không còn từ kỹ thuật/văn mẫu trên UI.
  2. **Luồng tự động nối Phím tắt iPhone & Thông báo rõ ràng:** Tự động nhúng `callbackUrl` xác nhận 2 chiều vào payload `shortcuts://run-shortcut` (`?shortcutConfirmed=1&alarmId=...`), bổ sung mở nhanh `shortcuts://create-shortcut` + xuất tệp lịch chuông dự phòng `.ics` (`VALARM`) 1 chạm khi chưa cài Phím tắt, kết hợp Trung tâm Thông báo Web/PWA (`Notification.requestPermission` + Service Worker `sw.js` `showNotification` + WebSocket banner tức thì) với 4 trạng thái quyền rõ ràng.
  3. **Lát 1 — Chống giờ ảo + Khóa xao nhãng (đồng bộ Backend PostgreSQL, Android Flutter, Godot Cafe & iPhone PWA):** Bắt buộc **Chọn Môn & Chuyên đề đầu ca** → **Khóa khung chat khi đồng hồ chạy** → **Chốt Ca 3 câu trong 90 giây** (`>= 2/3` câu đúng nhận 100% Xu & Phút Học Thật; `1/3` nhận 50%; bỏ cuộc/`0/3`/quá `90s` nhận `0` phút & `0` Xu).
  4. **Lát 2 — Cộng đồng gắn kết thật (đồng bộ Backend PostgreSQL, Android `CommitmentGroupScreen` & iPhone PWA):** Tích hợp **Hũ Kèo 20 Xu** vào luồng tạo/nhận kèo hẹn học nhóm (góp `20 Xu` vào hũ chung, hoàn kèo + thưởng khi hoàn thành đúng ngày) và **Bảng Cứu Bồ Lỗi Sai (`+15 Xu`)** ngay trong thẻ Nhóm học chung (đăng câu sai thật, bạn cùng nhóm giải đúng + viết lời giải ngắn nhận `+15 Xu` ACID chống bấm trùng & cấm tự cứu bài mình).
- **Nguồn yêu cầu:** Yêu cầu trực tiếp của người dùng ngày `2026-12-08`.
- **Phạm vi file đã cập nhật:**
  - `services/api/alembic/versions/0016_focus_shifts_pot_and_bounties.py`, `services/api/app/db/models.py`, `services/api/app/services/commitment_group_service.py`, `services/api/app/routes/v1.py`, `services/api/app/schemas.py`, `services/api/tests/test_t155_android_group_pot_and_bounties.py`
  - `services/ios_web_api/app/**`, `services/ios_web_api/tests/test_t155_focus_lock_pot_and_bounties.py`
  - `apps/ios-pwa/public/sw.js`, `apps/ios-pwa/src/**`
  - `app/lib/domain/models/commitment_group_models.dart`, `app/lib/domain/services/community_repository.dart`, `app/lib/data/repositories/remote_community_repository.dart`, `app/lib/data/debug/debug_fixture_community_repository.dart`, `app/lib/ui/features/community/views/commitment_group_screen.dart`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`, `app/test/t155_focus_lock_pot_and_bounty_test.dart`, `app/test/t128_burn_clock_cafe_game_loop_test.dart`
  - `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T151`, `T152`, `T153`, `T154`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan, `AGENTS.md`, `poteto/how` và chạy `/blast-radius` trên `apps/ios-pwa`, `services/ios_web_api`, `services/api`, `app/lib`, `game_godot`.
- [x] Đã chốt `[Phân tích & Mở rộng]` (Luồng dữ liệu thật, 4 trạng thái UI, Điểm mù/Rủi ro).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả thực tế, ngày/môi trường.
- [x] Docs chuẩn cập nhật & `check_task_records.py` / `check_docs_links.py` PASS.
- [x] `handoff.md` ghi SHA đã push lên `origin/main`.

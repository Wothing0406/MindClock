# T130 — Chặng 1: Báo thức Kỷ luật thép (02:00 · Chống tắt app 10s · Đổi đề 2 lần), Khóa cứng Lớp 10–12 & Ví chung Xu/Sao (Trần 1 Vé Phá Chuông)

- **Trạng thái:** `done`
- **Mục tiêu:** Hiện thực hóa trọn vẹn **Chặng 1/3** đã chốt qua `/grill-me`:
  1. **Chống tắt app lậu & Đếm ngược `02:00` (Kỷ luật thép kiểu Alarmy):** Khi bấm `Mở câu hỏi`, `AlarmRingService` dừng nhạc/rung nhưng giữ trạng thái canh gác + đặt `AlarmManager.setAlarmClock` -> `AlarmFireReceiver`; nếu người dùng **vuốt tắt app khỏi Recents (`onTaskRemoved`) chuông nổ lại ngay sau `10 giây`**, hoặc nếu hết **`02:00`** chưa giải xong chuông nổ lại ngay lập tức.
  2. **Không Skip miễn phí — Đổi đề cùng lớp (`2/2`) & Phá chuông bằng Tài nguyên tích lũy:** Bỏ mọi nút Skip miễn phí; bí đề được bấm **`Đổi câu khác cùng lớp` (tối đa 2 lần/sáng, không trùng câu cũ)**, hoặc tiêu **`1 Vé Phá Chuông`** trong túi (hoặc trừ trực tiếp **`100 Xu`** nếu chưa mua vé sẵn) để tắt chuông mà không giải (`0 Streak · 0 EXP` hôm đó).
  3. **Khóa cứng `gradeLevel` (`Lớp 10` / `Lớp 11` / `Lớp 12`):** Truyền bắt buộc `grade` lên `GET /v1/challenges/next`, đồng bộ vào `users.grade_band` & `subject_memories`, tách ngân hàng câu hỏi theo đúng khối lớp trên cả FastAPI và Flutter offline bank — hồ sơ `Lớp 12` tuyệt đối không bao giờ nhận câu `Lớp 11` (`cấp số cộng`).
  4. **Ví Tiền tệ Chung Server-Authoritative (`Xu` + `Sao`, Không VIP, Không Ads, Trần `1 Vé Phá Chuông`):** Bảng `user_wallets` + `wallet_ledgers` trên FastAPI và đồng bộ hai chiều với `CafeEconomyState` (dậy giải đúng Báo thức Chính `+30 Xu` + `+5 Sao` mốc Chuỗi `7/14/30`, Đốt giờ `+15..40 Xu`, thắng Boss `+25 Xu`; mua `Vé Phá Chuông` giá `100 Xu` / `2 Sao` **giới hạn tối đa `1/1` vé trong túi** và `Khiên Giữ Chuỗi` `150 Xu` / `3 Sao`).
- **Nguồn yêu cầu:** Kết quả phỏng vấn `/grill-me` 6 câu hỏi với người dùng ngày `04/12/2026`.
- **Chủ sở hữu/reviewer:** AI Engineer & Product Owner.
- **Phạm vi file dự kiến:**
  - Docs & Task: `tasks/T130-iron-alarm-grade-lock-and-shared-wallet/*`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `docs/00-start/01-hien-trang.md`
  - Android Kotlin: `app/android/app/src/main/kotlin/com/mindclock/app/{AlarmRingService.kt,AlarmFireReceiver.kt,AlarmRingActivity.kt,AlarmBridgeHandler.kt}`, `app/android/app/src/test/kotlin/com/mindclock/app/*`
  - Backend FastAPI: `services/api/app/db/{models.py,seed.py}`, `services/api/app/services/{subject_memory_service.py,wallet_service.py}`, `services/api/app/routes/v1.py`, `services/api/app/schemas.py`, `services/api/tests/test_t130_iron_alarm_grade_and_wallet.py`
  - Flutter App & Godot Sync: `app/lib/domain/models/cafe_pact_quest_models.dart`, `app/lib/domain/game/solo_training_question_bank.dart`, `app/lib/data/repositories/remote_personal_flow_repository.dart`, `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `app/lib/ui/features/guest_shell/views/{today_screen.dart,morning_question_popup_dialog.dart,mindclock_shell_screen.dart}`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`, `app/test/t130_iron_alarm_grade_and_wallet_test.dart`
- **Liên quan:** Kế thừa `T129`, mở đường trực tiếp cho `T131` (Chặng 2: Lobby Godot Multiplayer + Mic) và `T132` (Chặng 3: NPC AI khung asset + Vietsub + Voice).
- **Source refs đã đọc:** `AGENTS.md §1–§5`, `.agents/skills/mindclock-android-native/SKILL.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `ponytail/SKILL.md`, `vietnamese-dev/SKILL.md`.
- **Điểm tiếp tục:** Đã hoàn tất `T130`, chuyển sang Chặng 2 (`T131`: Sảnh Chờ Godot Chọn Nhân vật, Kênh Quán WebSocket & Mic Bàn học).

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ phần chưa đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

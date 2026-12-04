# T129 — Tối giản Báo thức Chính giữ Chuỗi + Báo thức Phụ 2s, Lịch tuần Up ảnh/file TKB, Chấm bài 1 nút THPT GDPT 2018, Game Cafe Godot 4 Toàn màn hình & Bộ Self-Host Laptop Phụ

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết triệt để trải nghiệm rườm rà khiến học sinh bỏ app sau 3 phút: (1) Tách rõ **1 Báo thức Sáng Chính** (duy nhất giữ Chuỗi Streak + cộng EXP + cộng Xu khi giải xong câu sáng, bỏ nút bypass `Dừng khẩn cấp` trên thử thách sáng, tạm im 60s khi đang nhập đáp án) và **Báo thức Phụ không giới hạn** (tạo 2 giây, tắt 1 chạm, không Streak); (2) Bỏ hẳn cơ chế cày Streak ảo từ To-do/Daily Report, rút gọn Lịch tuần `T2..CN` thành nhập nhanh 1 dòng + **Up ảnh / Up file TKB tự bóc lịch**; (3) Sửa dứt điểm kẹt chấm bài thành **1 nút `Nộp đáp án` duy nhất** (online qua server tự host + tự động chấm local ngay khi offline, chặn rò rỉ chuỗi lỗi tiếng Anh Cloudflare `530`), nâng cấp bộ câu hỏi AI & ngân hàng dự phòng lên chuẩn **GDPT 2018 (thi THPT 2025+ & ĐGNL)**; (4) Xây dựng **Game Cafe 2D bằng Godot 4 thực thụ** (`game_godot/`) chạy **100% toàn màn hình** trên Tab `Game Cafe` (không còn thẻ form Flutter bên dưới), đồng bộ Đồng hồ Đốt giờ, Xu, Quầy Minh Barista, NPC AI và Sân Boss; (5) Bật `uses-material-design: true` sửa lỗi mất font icon Android APK và đóng gói trọn bộ **Self-Host 1 lệnh cho laptop phụ** (`deploy/selfhost/`) kèm tuỳ chỉnh URL Server trong `Menu & Cài đặt`.
- **Nguồn yêu cầu:** Phản hồi thực tế trên điện thoại kèm 8 ảnh chụp màn hình và 3 lựa chọn kiến trúc chốt qua `ask_question` (`A1`, `A2`, `A3`); `04/12/2026`.
- **Chủ sở hữu/reviewer:** AI Engineer & Product Owner.
- **Phạm vi file dự kiến:**
  - Hồ sơ & Tài liệu chuẩn: `tasks/T129-godot4-game-real-alarm-streak-and-selfhost/*`, `docs/00-start/01-hien-trang.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `.gitignore`
  - Engine Game Godot 4: `game_godot/project.godot`, `game_godot/export_presets.cfg`, `game_godot/scenes/*`, `game_godot/scripts/*`, `game_godot/tests/test_cafe_headless.gd`, `scripts/build_godot_cafe.py`
  - Android Native & Flutter App: `app/pubspec.yaml`, `app/android/app/src/main/kotlin/com/mindclock/app/*`, `app/lib/data/services/personal_api_client.dart`, `app/lib/ui/features/guest_shell/*`, `app/lib/ui/features/personal_flow/*`, `app/lib/ui/features/cafe/*`, `app/lib/domain/arena/solo_training_question_bank.dart`, `app/test/*`
  - Backend FastAPI & Self-Host: `services/api/app/main.py`, `services/api/app/routes/v1.py`, `services/api/app/services/gemini_service.py`, `services/api/tests/*`, `deploy/selfhost/*`
- **Liên quan:** Kế thừa trực tiếp `T128-clean-architecture-burn-clock-cafe-game`, `T127`, `T126`.
- **Source refs đã đọc:** `AGENTS.md §1–§5`, `docs/00-start/01-hien-trang.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/02-engineering/02-bao-thuc-android.md`, `.agents/skills/mindclock-android-native/SKILL.md`, `godot-gdscript/SKILL.md`, `godot-ui-control/SKILL.md`, `godot-export/SKILL.md`, `ponytail/SKILL.md`, `vietnamese-dev/SKILL.md`.
- **Điểm tiếp tục:** Đã hoàn tất toàn bộ 6 bước `T129`; tiếp theo cài đặt `dist/apk/mindclock-release.apk` lên thiết bị Android vật lý và khởi chạy `deploy/selfhost/start_selfhost_windows.ps1` trên laptop phụ 24/7.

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

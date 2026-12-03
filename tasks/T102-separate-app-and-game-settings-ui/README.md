# T102 — Phân tách rõ Setting Ứng dụng (App & Báo thức) và Setting Game (Quán Cafe 2D) trên tab Tôi & Quán Cafe

- **Trạng thái:** `done`
- **Mục tiêu:** Chia tách rõ ràng **Cài đặt Ứng dụng (App & Báo thức)** với **Cài đặt Game (Quán Cafe 2D & Đấu trường)** trên `MeGuestScreen` (kèm bộ lọc nhanh `Tất cả` / `Cài đặt App & Báo thức` / `Cài đặt Game Cafe`) và cho phép mở trực tiếp Sheet **Cài đặt Game** (3 bus Âm lượng + Preset + Mute + Đồ họa/FPS/Nhân vật) ngay tại `CafeHubScreen` mà không lẫn với Setting App.
- **Nguồn yêu cầu:** Yêu cầu người dùng (03/12/2026): nâng cấp UI setting trên tab `Tôi` + `Quán Cafe` chia rõ setting cho game riêng, setting cho app riêng biệt rõ ràng.
- **Chủ sở hữu/reviewer:** MindClock Team
- **Phạm vi file dự kiến:**
  - `app/lib/ui/features/cafe/views/cafe_game_settings_panel.dart`
  - `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`
  - `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`
  - `app/test/t102_separate_app_and_game_settings_test.dart`
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T099` (Cafe 3-bus audio & `CafeGraphicsSettings`).
- **Source refs đã đọc:** `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`, `app/lib/domain/models/guest_workspace.dart`.
- **Điểm tiếp tục:** Tiếp tục `T103` (Thoại AI Realtime Zero-Delay & Retro Typewriter Vietsub chiếu từ từ).

## Cổng trước coding

- [x] Đã đọc `MeGuestScreen`, `CafeHubScreen` và test `T099`.
- [x] Bảo toàn toàn bộ `ValueKey` cũ (`me-gfx-*`, `me-fps-*`, `me-bgm-volume-slider`, ...) để không làm vỡ test `T096`/`T099`.
- [x] `spec.md`, `plan.md`, `tests.md` đã điền đủ.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` ghi lệnh/kết quả thực.
- [x] `handoff.md` ghi rõ SHA & điểm tiếp tục.

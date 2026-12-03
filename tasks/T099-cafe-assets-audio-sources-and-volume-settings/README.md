# T099 — Hoàn thiện Asset Quán Cafe v2, Nguồn Âm Thanh Chuẩn & Cài Đặt Âm Lượng Rõ Ràng

- **Trạng thái:** `in_progress`
- **Mục tiêu:**
  1. Hoàn tất các asset còn thiếu trong `assets/cafe_v2/`: cắt & export bộ sprite chuyển động chuẩn (`frames_src`, `animations`, `engine_export`) cho **Gia Huy** (`gia-huy`) khớp 100% chuẩn `An Nhiên`; tạo thêm sheet & cắt bộ **8 vật phẩm Quán Cafe mới** (`milk-tea-group-pot`, `bac-xiu-bribe`, `quiz-clipboard-60`, `team-rescue-ticket`, `blueberry-muffin`, `lofi-headphones`, `study-candle`, `golden-fountain-pen`); hoàn thiện **bộ Props/Nội thất Quán Cafe & nhân vật NPC bổ sung** khi model ảnh hồi capacity + `assets/cafe_v2/manifest.json`.
  2. Tổng hợp tài liệu nguồn nhạc nền & SFX uy tín, hợp pháp thương mại (`Kenney.nl CC0`, `OpenGameArt CC0`, `Pixabay Content License`, nhạc gốc tự tổng hợp) kèm quy tắc mix bus/ducking (`-18 LUFS`, `gain^2`) trong `assets/cafe_v2/audio/AUDIO_CREDITS.md` và `docs/02-engineering/15-nguon-am-thanh-va-luat-mix-audio.md`.
  3. Nâng cấp `CafeGraphicsSettings`, tab `Tôi` (`MeGuestScreen`) và tab `Quán Cafe` (`CafeHubScreen`) cho phép chỉnh rõ ràng âm lượng **Nhạc nền (BGM)**, **Hiệu ứng (SFX)**, **Thoại & Chime NPC**, bật/tắt **Mute 1 chạm** (tách biệt hoàn toàn khỏi chuông báo thức OS) và lưu bền vững qua khởi động lại.
- **Nguồn yêu cầu:** Yêu cầu người dùng hiện tại (`2026-12-03`).
- **Source refs đã đọc:** `.agents/skills/audio-design/SKILL.md`, `assets/cafe_v2/manifest.json`, `assets/cafe_v2/audio/manifest.json`, `app/lib/domain/models/guest_workspace.dart`, `app/lib/ui/features/guest_shell/views/me_guest_screen.dart`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`.

## Cổng trước coding

- [x] Đã kiểm kê toàn bộ `assets/cafe_v2/` hiện có và đọc `audio-design/SKILL.md`.
- [x] Đã khóa phạm vi `T099` không làm hỏng các test `T096` / `T097` / `T098`.
- [x] Có `spec.md`, `plan.md`, `tests.md` trước khi sửa code Flutter.

## Cổng kết thúc

- [ ] Acceptance đạt, `flutter analyze` sạch và `flutter test` xanh 100%.
- [ ] `check_docs_links.py`, `check_task_records.py` xanh.
- [ ] Push nhánh lên `origin/main` (chỉ stage các file Flutter/docs/task của `T099`, giữ nguyên `assets/cafe_v2/` WIP hoặc theo quy ước repo).

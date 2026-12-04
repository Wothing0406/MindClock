# Spec T122 — Engine Game 2D Thực thụ (Tilemap Y-Sort, Physics/Cam, NPC A* FSM, Real-Time Boss Hazards & Fullscreen HUD)

## Tiêu chí nghiệm thu (AC)
- **AC1 — Kho Prop Foreground & Fullscreen RPG HUD:**
  - Copy đủ 8 prop RGBA (`63KB–117KB`) từ `assets/cafe_v2/props/runtime_ortho/*/prop.png` sang `app/assets/cafe_v2/props/*.png` và khai báo `- assets/cafe_v2/props/` trong `app/pubspec.yaml`.
  - Web `#play-cafe`: Canvas mở rộng 100% bề ngang chính (bỏ cột sidebar `280px` bóp sân chơi), có In-Canvas RPG HUD (Avatar + HP + Xu + Stage + Timer + nút Hành động & Toàn màn hình `#btn-fullscreen-game`) và ngăn chọn nhanh có thể thu gọn, vẫn giữ nguyên 100% ID điều khiển D-pad/Sliders cho accessibility & mobile.
- **AC2 — Layer Prop Y-Sort Che Khuất & Món Order Trên Bàn:**
  - Web & Flutter render các Prop tiền cảnh (`round-study-table`, `monstera-pot`, `retro-jukebox`, `espresso-machine`...) theo thứ tự `footY` để nhân vật đi phía sau bị che khuất tự nhiên và đi phía trước nổi lên trên.
  - Khi người chơi dùng/uống đồ từ Quầy Barista (`state.servedDrinkId`) và ngồi bàn `[F]`, ly/bánh thật xuất hiện trên mặt bàn với hiệu ứng hơi ấm.
- **AC3 — Vật lý Quán tính + RPG Camera Follow & NPC AI (FSM + Grid A\*):**
  - Chuyển động `WASD`/Touch dùng gia tốc/ma sát mượt (`vx, vy`) + Follow-Cam (`1.22x` có nút bật/tắt `Cam RPG`, fallback `1.0x` dưới `prefers-reduced-motion`).
  - NPC chạy `idle -> patrol -> sit_study -> greet` trên lưới A\* 30×17 tránh chướng ngại (`findPathAStar`), nhận diện người chơi có hysteresis (`enter 90px / exit 128px`), quay mặt & hiện emote chào khi lại gần.
- **AC4 — Đấu Boss Thời Gian Thực (Vùng Nguy Hiểm Né Đòn, Hit-Stop & White Flash):**
  - Khi đang đấu Boss (`state.bossActive`), Boss di chuyển trên đài và tạo **vùng cảnh báo đỏ đếm ngược (`hazardZones`)** để người chơi né bằng `WASD`/chạm (né thành công cộng `+5 ATK Phản công`; trúng đòn nổ `counter_amber` `-12 HP`).
  - Đánh trúng Boss kích hoạt **Hit-Stop (`65ms`)**, **White Hit-Flash** trên sprite Boss, đạn phép, **`slash_teal` FX** và số sát thương bay; bảng câu hỏi Boss gọn gàng không che kín sàn đấu.
  - Flutter `CafePlayableStageCard`: ẩn hộp debug `cafe-collision-status` khỏi bản phát hành (`if (kDebugMode)`), kích hoạt animation `idle-0..3` và Y-sort prop trên sân Quán Cafe.
- **AC5 — Kiểm chứng & Phát hành:** Pass `node --check`, `pytest`, `flutter analyze`, `flutter test`, `check_docs_links.py`, `check_task_records.py`, rebuild Docker `api` và verify live `https://api.ieltsoasis.site`.

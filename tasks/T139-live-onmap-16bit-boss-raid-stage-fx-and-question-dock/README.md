# T139 — Sân Khấu Đánh Boss 16-Bit Trực Tiếp Trên Bản Đồ (`Live On-Map Boss Raid`), Hiệu Ứng Lao Chém / Đạn Chưởng / Vòng Đập Đất AoE / Phản Đòn Văng Lùi & Thanh Giải Đề QĐ 764 Gọn Dưới Đáy Màn Hình

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết triệt để góp ý trực quan của người dùng (kèm ảnh đối chiếu `T138` vs MMORPG pixel 16-bit):
  1. **Xóa bỏ hộp thoại kín màn hình che khuất sân đấu khi đánh Boss:** Mở rộng **70% diện tích màn hình (`y = 66..482`)** hiển thị trực tiếp **Sân Đấu 2D Pixel** với **Đại Boss Khổng Lồ 16-Bit** sừng sững giữa vòng lửa dung nham isometric và **Tổ đội 1–4 nhân vật** bao quanh trên sàn đấu (có thanh HP/MP mini trên đầu từng nhân vật).
  2. **Hiệu ứng Chiến đấu & Cơ chế Boss Đánh Trúng Trực Quan:**
     - **Khi giải Đúng:** Nhân vật người chơi **lao tới vung chém (`slash_teal`) + phóng tia chưởng năng lượng**, các đồng đội trong Party đồng loạt bắn đạn liên kích từ 2 cánh vào Boss; Boss nháy sáng, `trauma camera shake`, nảy số sát thương lớn **`PHÁ CHIÊU + CRIT 1.5x! -118 HP (COMBO x1)`** ngay trên thân Boss!
     - **Cơ chế Boss Tấn Công (Vòng Đỏ AoE Đập Đất + Phản Đòn Khi Giải Sai):** Boss hiện **Vòng Cảnh Báo Đỏ AoE (`VÙNG ĐỎ BOSS ĐẬP ĐẤT % — NÉ RA!`)** dưới chân người chơi trên sàn đấu — người chơi có thể **di chuyển Joystick / bấm `Lướt Né / Khiên Đỡ Vòng Đỏ`** (`0 HP`) hoặc **giải đúng câu hỏi kịp lúc để Phá Chiêu**. Nếu đứng trong vòng đỏ đến `100%` hoặc trả lời sai câu hỏi, Đại Boss chồm xuống sàn phóng cầu lửa đỏ + nổ `counter_amber`, hất văng nhân vật, nháy đỏ trừ HP và gãy `Combo = 0`!
  3. **Thanh Giải Đề Chiến Đấu Gọn Dưới Đáy (`Bottom Battle Question Dock`, `y = 482..713`):** Đặt gọn câu hỏi chuẩn QĐ 764 (đủ cả 3 định dạng: `A/B/C/D` lưới `2×2`, `Đúng/Sai 4 ý a,b,c,d` lưới `2×2`, `Trả lời ngắn`) ở khung bán trong suốt phía dưới màn hình (có nút `Mở rộng đề` nếu gặp đoạn tư liệu dài).
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `05/12/2026` kèm 2 ảnh đối chiếu.
- **Phạm vi file thực tế:**
  - `app/assets/cafe_v2/bosses/titan-raid-boss.png`, `game_godot/assets/cafe_v2/bosses/titan-raid-boss.png`, `app/pubspec.yaml`
  - `game_godot/scripts/live_boss_raid_stage.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`
  - `app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart`, `app/test/t138_rpg_battle_team_pvp_and_persona_test.dart`
  - `docs/00-start/01-hien-trang.md`, `docs/04-game/01-pvp-gdd.md`
- **Liên quan:** Kế thừa và nâng cấp trực quan trực tiếp cho `T138`.
- **Source refs đã đọc:** `AGENTS.md §2–5`, `docs/04-game/01-pvp-gdd.md`, `.agents/skills/create-game-assets/SKILL.md`, `.agents/skills/game-feel/SKILL.md`, `.agents/plugins/godot-mcp/skills/godot-mcp/SKILL.md`.
- **Điểm tiếp tục:** Đã hoàn thành toàn bộ AC; xem `handoff.md` để nghiệm thu trên thiết bị Android thật.

## Cổng trước coding

- [x] Đã phân tích đối chiếu 2 ảnh người dùng gửi (`quiz_modal` che sân đấu vs MMORPG 16-bit thấy trọn Đại Boss & Tổ đội).
- [x] Đã thiết kế cơ chế kết hợp **Giải đề = Tung đòn / Phá chiêu Boss** và **Di chuyển / Khiên đỡ vòng AoE + Phản đòn trực quan trên bản đồ**.
- [x] `spec.md`, `plan.md`, `tests.md` đầy đủ.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

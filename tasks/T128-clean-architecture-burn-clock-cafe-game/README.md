# T128 — Tái cấu trúc Sạch 3 Trụ Cột (`Báo thức` · `Game Cafe Đốt Giờ` · `Hồ sơ`), Xóa UI Cũ Trùng lặp & Kiểm chứng Ảnh Render Thật

- **Trạng thái:** `done`
- **Mục tiêu (theo chốt kiến trúc của User `2026-12-04`):**
  1. **Xóa hẳn các màn UI cũ trùng lặp gây phình to & đứt gãy trải nghiệm (giữ nguyên 100% file asset):**
     - Đã xóa 7 file UI cũ (`study_space_screen.dart`, `arena_screen.dart`, `arena_stage_widget.dart`, `arena_lobby_panel.dart`, `arena_pvp_lobby.dart`, `arena_sprite_stage.dart`, `arena_skill_hand.dart` — tổng **7.820 dòng**).
     - Đã xóa toàn bộ 14 chip chữ NPC, 4 nút chữ D-pad và biến đồng hồ giả `int _roomSecondsLeft` bên dưới `CafePlayableStageCard`.
  2. **Hợp nhất về 1 Đồng Hồ Đốt Giờ Thật Duy Nhất (`StudyFocusViewModel`) làm lõi trong `Game Cafe`:**
     - Cấu trúc 3 tab rõ việc: **`[Báo thức]` · `[Game Cafe]` · `[Hồ sơ]`** (tách riêng **`Menu & Cài đặt`**).
     - Trong **Game Cafe**: đọc/ghi trực tiếp `StudyFocusViewModel` (bền vững khi đổi tab / xoay `16:9`) + thưởng **Xu Cafe thật** vào `GuestWorkspaceViewModel` khi ngồi bàn đốt giờ (`15/25/45/60p`) -> dùng Xu gọi nước tại **Quầy Minh Barista** và đấu **Sân Boss** ngay trong thế giới 2D.
  3. **Kiểm chứng bằng Ảnh Chụp Màn Hình Render Thật (`390×844` dọc & `844×390` ngang `16:9`):**
     - Kết xuất và tự soi trực quan 2 vòng toàn bộ 8 màn hình thật (`t128_01..08`), sửa dứt điểm thanh khu vực 1 hàng, lọc nhãn NPC chống chồng đè, đặt nhân vật ngồi đúng ghế bàn học/bàn tròn/vòng ma pháp Boss và xuất `dist/apk/mindclock-release.apk`.
- **Nguồn yêu cầu:** User (`2026-12-04`).
- **Chủ sở hữu/reviewer:** AI + QuangDev.
- **Source refs đã đọc:** `ponytail/SKILL.md`, `mindclock_shell_screen.dart`, `study_focus_view_model.dart`, `guest_workspace_view_model.dart`, `cafe_hub_screen.dart`, `cafe_playable_canvas.dart`, `today_screen.dart`, `me_guest_screen.dart`, `app_settings_screen.dart`.

## Cổng trước coding

- [x] Đã chốt kiến trúc 2 câu hỏi trực tiếp với User qua `ask_question`.
- [x] Đã grep toàn bộ callers trong `app/lib` và `app/test` của `StudySpaceScreen` và `ArenaScreen`.
- [x] `spec.md`, `plan.md`, `tests.md` có đủ AC ↔ TC mapping.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đủ.
- [x] Đã chụp và kiểm tra trực quan bộ 8 ảnh PNG render thật (`390×844` & `844×390`).
- [x] `tests.md` ghi kết quả thật (`flutter analyze` 0 issues, `flutter test` 16 suite xanh 100%, `app-release.apk` `69,629,847` bytes).
- [x] Docs chuẩn & `handoff.md` cập nhật kèm SHA push `origin/main`.

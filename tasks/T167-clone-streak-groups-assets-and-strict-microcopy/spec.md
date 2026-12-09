# Đặc tả kỹ thuật & Tiêu chí nghiệm thu — T167

## 1. Phạm vi & Nguồn đối chiếu (`source_refs`)
- `AGENTS.md` (Mục `UI, Copywriting & Engineering Rules` & `§3 Bất biến sản phẩm và dữ liệu`).
- `app/lib/ui/core/widgets/mindclock_streak_badge.dart` (`MindClockStreakFlameBanner`).
- `app/lib/ui/core/widgets/mam_pet_view.dart` (`MamPetView` 4 giai đoạn + trạng thái cảm xúc).
- `app/lib/ui/features/community/views/commitment_group_screen.dart` & `floating_mini_pet_overlay.dart`.
- `app/lib/ui/features/study_focus/views/study_community_sheet.dart` (`StudyCommunityHub` & `MeetStudyRoomGrid`).
- `app/lib/ui/features/guest_shell/views/today_screen.dart`, `day_schedule_timeline_card.dart` & `me_guest_screen.dart`.
- `services/api/app/routes/v1.py` & `services/api/app/services/commitment_group_service.py` (`/v1/commitment-groups/*`, `/v1/study-rooms/*`).

## 2. Tiêu chí nghiệm thu (Acceptance Criteria)
- **AC1 (Đồng bộ 1:1 Hệ thống Giữ Chuỗi & Nhóm Học Tập `/v1/commitment-groups/*`):**
  - Thẻ `StreakFlameBanner` hiển thị ngọn lửa giữ chuỗi, bậc danh hiệu chuỗi (`0 → 1 → 3 → 7 → 14 → 30` ngày), thanh tiến độ mốc kế tiếp, số Khiên bảo lưu và nút `Mua Khiên`.
  - Nút nổi `FloatingMiniPetOverlay` kéo thả được trên Tab `Báo thức`, hiện cả khi chưa vào nhóm, có hộp xem nhanh thú cưng Mầm và thu gọn về mép phải.
  - Màn `CommitmentGroupsModal` kết nối trực tiếp `/v1/commitment-groups/me`, hỗ trợ đủ: tạo nhóm, xin vào nhóm bằng mã + trưởng nhóm `Duyệt` / `Từ chối` `pendingRequests`, mời bạn bè 2 chiều, `Mời ra` thành viên, `Đặt nhóm chính`, `Báo bận` (`myBusyQuotaUsed/myBusyQuotaLimit`), `Rời nhóm` (thành viên) vs `Giải tán nhóm` (trưởng nhóm), chip giờ hẹn nhanh `19:30..21:00` + Hũ Kèo 20 Xu + `Bật chuông nhóm` + `Làm đề nhóm` + `Bảng Cứu Bồ` + thẻ `Quy tắc chuỗi`.
- **AC2 (Đồng bộ 1:1 Phòng Học Bạn Bè/AI, Lịch Tuần & Asset Minh Họa Gốc):**
  - Toàn bộ ảnh gốc `pet-mam/*.webp`, `avatars/avatar_*.png`, `mindclock-ai/*.webp`, `badges/*.png` & `rank/*.svg` từ App Android hiển thị thật trên Web.
  - Phòng học có bộ lọc Môn / Khối / `Còn chỗ` / Tìm phòng, sức chứa `2..8`, lưới bàn học đêm `#1C2944` với `MindClock AI` (có nhãn `AI`), bấm thẻ bạn xem Hồ sơ công khai, quyền chủ phòng (`Mời ra`, `Bật AI` / `Tắt AI`, `Xóa phòng`), lời mời kết bạn đã gửi có `Thu hồi`, Lịch tuần hỗ trợ dán nhiều dòng / nhập tệp `.txt/.csv/.json`, và Hồ sơ có nút `Hồ sơ công khai`.
- **AC3 (Chuẩn Microcopy 2–4 Từ, Không Subtitle Thừa, Không Từ Kỹ Thuật Cấm):**
  - Mọi nhãn nút bấm hành động trên toàn bộ Web chỉ từ **2–4 từ** ngắn gọn, trực diện; xóa sạch khối giới thiệu quảng cáo trên `AuthScreen` và các dòng phụ đề giải thích dài dưới tiêu đề; `0` từ kỹ thuật bị cấm trên giao diện.
- **AC4 (Kiểm thử, Deploy VPS & Đồng bộ Git):**
  - `pytest`, `vitest` (kèm bài test tự động quét độ dài nhãn nút & từ kỹ thuật cấm), `tsc -b && vite build`, `check_hosting_readiness.py`, `check_task_records.py` đều PASS; deploy live lên `quang@100.127.204.9` (`sw.js` `v10`) healthy 6/6 container và push commit `T167` lên `origin/main`.

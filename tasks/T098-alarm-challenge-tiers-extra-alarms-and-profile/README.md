# T098 — 2 chế độ thử thách báo thức, EXP theo độ khó, chuông ngoài giờ dậy & tối giản setup Profile

- **Trạng thái:** `in_progress`
- **Mục tiêu:**
  1. Cho người dùng chọn trực tiếp **2 chế độ thử thách** khi đặt báo thức (`1 câu hỏi ngắn` `basic` vs `1 đề ngắn chuẩn >= 70%` `advanced`), truyền `difficulty` từ `AlarmConfig` tới `/v1/challenges/next` thay vì cứng mặc định.
  2. Tính **EXP theo độ khó thực tế** ở backend (`basic = 10 XP`, `difficulty == 2 = 15 XP`, `mini_quiz` / `difficulty >= 3 = 20 XP`) để độ khó càng cao lên Cấp & Hạng mùa (`Đồng -> Bạc -> Vàng -> Bạch Kim -> Học Bá`) & Danh hiệu càng nhanh, đồng thời thêm mốc tiếp theo rõ ràng.
  3. Hỗ trợ **nhiều báo thức thử thách ngoài giờ dậy** (`isExtraChallenge` / prefix `extra:`): chuông sáng chính giữ chuỗi ngày `1 lần/ngày`, còn chuông nhắc học ngoài giờ dậy vẫn mở được câu thử thách khi reo và nhận XP rèn luyện (giới hạn an toàn tối đa 2 chuông phụ có thưởng XP/ngày), không làm lạm phát `streak`.
  4. **Tối giản setup & làm rõ luật mất chuỗi/báo thức ở Profile:** Khi đặt báo thức phụ trong ngày, gập gọn phần vòng ngủ & tính giờ đi đường thành mục tuỳ chọn (3 chạm đặt xong chuông); trên tab `Tôi` thêm tóm tắt ngắn gọn luồng ra/vào, bảng EXP theo độ khó, mốc danh hiệu kế tiếp và cam kết **mất chuỗi chỉ đặt `streak = 0`, giữ nguyên EXP/Cấp/Hạng/`bestStreak`**.
- **Nguồn yêu cầu:** Yêu cầu người dùng hiện tại (`2026-12-03`, kèm `/ponytail`).
- **Chủ sở hữu/reviewer:** Backend API + Flutter Alarm/Profile Agent.
- **Phạm vi file dự kiến:**
  - `services/api/app/routes/v1.py`, `services/api/app/services/profile_showcase_service.py`
  - `services/api/tests/test_t098_difficulty_xp_and_extra_alarms.py` (mới)
  - `app/lib/domain/models/alarm_config.dart`, `app/lib/ui/features/personal_flow/view_models/personal_flow_view_model.dart`, `app/lib/ui/features/guest_shell/view_models/guest_workspace_view_model.dart`
  - `app/lib/ui/features/guest_shell/views/{alarm_config_screen.dart,mindclock_shell_screen.dart,me_guest_screen.dart}`
  - `app/test/t098_alarm_tiers_extra_and_profile_test.dart` (mới)
- **Source refs đã đọc:** `AGENTS.md §2–4`, `services/api/app/routes/v1.py §868-1384`, `services/api/app/services/progression.py`, `services/api/app/services/profile_showcase_service.py`, `services/api/app/services/subject_memory_service.py §650-726`, `app/lib/domain/models/alarm_config.dart`, `app/lib/ui/features/guest_shell/views/{alarm_config_screen.dart,alarm_ring_screen.dart,today_screen.dart,me_guest_screen.dart,mindclock_shell_screen.dart}`, `app/test/t095_clean_copy_normal_alarm_and_daily_cap_test.dart`, `services/api/tests/test_t095_single_daily_alarm_cap.py`.
- **Điểm tiếp tục:** Triển khai backend trước → Flutter model/UI → kiểm thử `pytest` + `flutter test` → cập nhật docs & push.

## Cổng trước coding

- [x] Đã đọc code backend/Flutter hiện hành và các test hợp đồng `T062`, `T080`, `T095`.
- [x] Khóa phạm vi tối giản theo `/ponytail` trong `plan.md`, không sửa migration DB hay phá test `T095`.
- [x] `spec.md`, `plan.md`, `tests.md` có AC ↔ TC rõ ràng.

## Cổng kết thúc

- [ ] Acceptance trong `spec.md` đạt và có bằng chứng chạy thực tế.
- [ ] `plan.md` đánh dấu hoàn thành đầy đủ.
- [ ] `tests.md` ghi lệnh và kết quả `pytest` + `flutter analyze` + `flutter test`.
- [ ] `docs/00-start/01-hien-trang.md` được cập nhật.
- [ ] `handoff.md` ghi rõ giới hạn, SHA commit và trạng thái push `origin/main`.

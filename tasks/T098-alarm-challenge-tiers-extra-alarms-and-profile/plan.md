# Kế hoạch thực hiện T098 (/ponytail — tối giản, đúng trọng tâm)

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Tạo hồ sơ `T098` và kiểm tra toàn bộ callers bị ảnh hưởng (`AlarmConfig`, `PersonalFlowViewModel`, `v1.py`, `T095`) | Danh sách file rõ, giữ nguyên invariants cũ | [x] |
| 2 | Backend (`services/api/app/routes/v1.py`, `profile_showcase_service.py`): hàm tính XP `10/15/20` theo độ khó + hỗ trợ `alarmId` prefix `extra:` (nhận XP tối đa 2 chuông phụ/ngày, giữ streak 1 lần/ngày) + test `test_t098_difficulty_xp_and_extra_alarms.py` | `pytest` toàn repo xanh (kể cả `test_t095`, `test_gemini_regen`) | [x] |
| 3 | Flutter (`alarm_config.dart`, `guest_workspace_view_model.dart`, `personal_flow_view_model.dart`, `alarm_config_screen.dart`, `mindclock_shell_screen.dart`): 2 chip `1 câu ngắn` vs `1 đề ngắn >= 70%`, chip `Chuông ngoài giờ dậy`, thu gọn giờ ngủ khi tạo chuông ngoài | Lưu/mở câu hỏi đúng `difficulty`, giữ nguyên `T080`/`T095` | [x] |
| 4 | Profile (`me_guest_screen.dart`): hiển thị mốc Hạng kế tiếp + thẻ ngắn `Cách tính EXP, Chuỗi & Báo thức` + nút mở hồ sơ/TKB ở `320dp` | Widget test `T098` pass ở `320dp` | [x] |
| 5 | Chạy `pytest`, `flutter analyze --no-pub`, `flutter test --no-pub -j 1`, `check_docs_links.py`, `check_task_records.py`, cập nhật docs/handoff, commit & push | Toàn bộ cổng xanh | [x] |

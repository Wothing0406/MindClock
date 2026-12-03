# Kế hoạch và kết quả kiểm thử T100

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Lấy đề Chốt sổ 3 câu cho 5 môn cốt lõi x Lớp 10/11/12 (`math`, `literature`, `english`, `physics`, `chemistry`) và test `wrapPixelLines44` | Mọi câu trả về khớp đúng `subjectCode` & `gradeBand`; mọi dòng thoại pixel `<= 44` ký tự | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-02 | AC-02 | Chạy luồng Chốt sổ 60%: đạt `3/3` và nhánh `< 60%` (`0/3`) rồi mời Bạc Xỉu `5 Xu` | Nhánh đạt cộng `+15 Xu`, cảm xúc `proud`; nhánh hụt trừ `5 Xu` đổi cảm xúc `relieved` | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-03 | AC-03 | Bật Cầu cứu 5p nghỉ: trả lời sai kiểm tra câu càm ràm xoay vòng -> mời Bánh `3 Xu` | Hiển thị `nagging` với tối đa 3 câu (`<= 44` ký tự/dòng), trả `3 Xu` dừng càm ràm ngay (`relieved`) | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-04 | AC-04 | Mở Quỹ Trà Sữa bàn học (`2 Xu`), mô phỏng 1 bạn `< 60%` và user đạt `100% >= 80%` bấm Gánh đồng đội | Giải đúng câu gỡ bảo toàn Quỹ Trà Sữa + thưởng thêm `+6 Xu`, cảm xúc `heroic_save`, claim được Quest tuần `weekly_milk_tea_hero` (`+25 Xu`) | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-05 | AC-05 | Ghi nhận báo thức hoàn thành + chăm vào phòng học + Claim Quest & JSON round-trip + rollover ngày mới | Cộng `+15 Xu` dậy đúng giờ và `+8 Xu` phòng học idempotent; Claim Quest tăng Xu & persist JSON | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |
| TC-06 | AC-06 | Render `CafeHubScreen` & `CafeQuestAndPactPanel` ở `320x760` trong `WidgetTester` | Không overflow (`takeException() == null`), tương tác mượt ở 320dp | `flutter test --no-pub -j 1` (Windows, `03/12/2026`) | **PASS** (03/12/2026) |

## Cổng theo rủi ro

- `flutter analyze --no-pub`: **0 issues** (`No issues found!`, `03/12/2026`).
- Toàn bộ Flutter test suite (`flutter test --no-pub -j 1`): **224/224 passed, 0 failed** (gồm `test/study_room_modes_and_exp_test.dart` sau khi sửa scroll reset).
- `python scripts/check_docs_links.py`: **PASS local links in 848 Markdown files**; `python scripts/check_task_records.py`: **Task records OK**.
- Chưa test chạy thực tế trên thiết bị Android vật lý.

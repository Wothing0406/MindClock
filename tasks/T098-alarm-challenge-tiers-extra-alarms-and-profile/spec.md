# Đặc tả nhiệm vụ T098 — 2 chế độ thử thách, EXP theo độ khó, báo thức ngoài & Profile gọn

## Vấn đề và kết quả mong muốn

1. Backend `/v1/challenges/next` đã hỗ trợ `basic` (`mcq` 1 câu ngắn) và `advanced` (`mini_quiz` đề ngắn `>= 70%`), nhưng UI `AlarmConfigScreen` chưa có lựa chọn cho user và mọi đáp án đúng vẫn bị hardcode `+10 XP` trên backend.
2. Chuông thử thách ngoài giờ dậy sáng bị khóa hoàn toàn khi báo thức sáng đã xong trong ngày (`alreadyCompletedToday`), và `AlarmConfigScreen` đang bắt mở cả vòng tròn giờ ngủ + giờ đi đường kể cả với chuông nhắc học ban ngày.
3. Người dùng chưa nhìn nhanh được ở Profile (`Tôi`): độ khó tăng EXP/danh hiệu ra sao, mất chuỗi bị gì (hay không mất EXP/Cấp), và báo thức sáng vs báo thức ngoài hoạt động thế nào.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | User chọn `1 câu hỏi ngắn (basic)` hoặc `1 đề ngắn >= 70% (advanced)` trên `AlarmConfigScreen` và lưu | `AlarmConfig` lưu `challengeStyle` (`quickQuestion` / `miniQuiz`) + `isExtraChallenge`; khi chuông reo, `PersonalFlowViewModel` truyền `difficulty` tương ứng lên `/v1/challenges/next` | TC-01 (Flutter) & TC-02 (pytest) |
| AC-02 | User giải đúng ở `/v1/sessions/{id}/answers` | `difficulty <= 1` (`mcq`/`short_text`) → `+10 XP`; `difficulty == 2` → `+15 XP`; `mini_quiz` hoặc `difficulty >= 3` → `+20 XP`; vẫn giữ idempotency và `ai_regen` `difficulty=1` `== 10 XP` | TC-02 (pytest) |
| AC-03 | User đã xong chuông sáng, sau đó reo **báo thức ngoài giờ dậy có thử thách** (`isExtraChallenge = true`, prefix `extra:`) | Màn chuông vẫn hiện nút `Mở câu hỏi` (`ring-open-question`); hoàn thành giải câu nhận XP rèn luyện (tối đa 2 chuông phụ/ngày), nhưng `completedSessions` & `streak` ngày vẫn không bị cộng trùng 2 ngày | TC-02 (pytest) & TC-03 (Flutter) |
| AC-04 | Đặt báo thức phụ mới khi đã có sẵn báo thức sáng | Gợi ý giờ ngủ/đi đường tự thu gọn (có nút mở khi cần), user chỉ cần chọn Giờ + Chế độ + Lưu; `Primary alarm` vẫn giữ vòng ngủ mở mặc định cho `T080`/`T095` | TC-04 (Flutter) |
| AC-05 | Mở tab `Tôi` (`MeGuestScreen`) | Hiện mốc Hạng kế tiếp còn thiếu bao nhiêu XP, luồng chỉnh hồ sơ/chuông và thẻ tóm tắt 3 dòng: EXP theo độ khó, mất chuỗi (`streak = 0`, giữ nguyên EXP/Cấp/Hạng/`bestStreak`), báo thức sáng vs chuông ngoài; không overflow ở `320dp` | TC-05 (Flutter) |

## Quyết định kỹ thuật (/ponytail)

- Dùng prefix `extra:` trên `alarm_id` của `AlarmSession` để phân biệt chuông ngoài giờ dậy với chuông sáng chính, **không thêm cột/migration DB mới**, bảo toàn `test_t095_single_daily_alarm_cap.py` và `t095_clean_copy_normal_alarm_and_daily_cap_test.dart`.

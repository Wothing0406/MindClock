# Worklog — T195
- Phát hiện gốc rễ khi đối chiếu ảnh TKB **Trường THPT Trần Quí Cáp (12/20)**: `ai_system_prompts.py` đã trả `position 1..5 = S1..S5`, `6..10 = C1..C5`, nhưng `PUT /v1/timetable` ghi đè lại `position = 0,1,2...` và `TodayDashboardScreen.tsx` đổ toàn bộ `todaySchool` vào `buckets[0]` (`Sáng`).

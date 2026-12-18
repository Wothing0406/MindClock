# Handoff — T178

- **Trạng thái:** `done`
- **Ngày hoàn thành:** 2026-12-18
- **Môi trường đã kiểm chứng:** Local Windows (Python 3.13 `.venv`, Node/Vite 6 + Vitest 2.1.9, Flutter `analyze`, `modern-web-guidance`).

## Tóm tắt thay đổi chính
1. **Bảo mật Backend (`services/api/app/routes/v1.py`):**
   - Thêm `POST /v1/streak/recover-quest/start` cấp `questToken` ký HS256 gắn với 3 câu ngân hàng và xác minh đủ 3 đáp án đúng trong `POST /v1/streak/recover` (`mode == 'quest'`) trước khi ghi `XpLedger`.
   - Thêm xác thực Bearer/query `token` cho WebSocket `/v1/cafe/ws/{channel_id}` (đóng mã `4401` khi thiếu hoặc sai token, gán `user_id` từ `verified_uid`).
2. **Đồng bộ Cứu Chuỗi Web & Android (`apps/ios-pwa/` + `app/`):**
   - Web `TodayDashboardScreen.tsx` + `apiClient.ts`: nút `Cày 3 câu cứu` mở modal làm thật 3 câu và nộp `questToken` + `answers`.
   - Android `today_screen.dart`, `personal_flow_models.dart`, `remote_personal_flow_repository.dart`, `personal_flow_view_model.dart`: truyền đủ `lostStreakDays`, `onRecoverWithShield`, `onRecoverWithQuest` vào `MindClockStreakFlameBanner`.
3. **Chuẩn hóa Web Hiện Đại (`modern-web-guidance` 0 findings):**
   - `AiPracticeAndTutorScreen.tsx`: thêm guard `!e.nativeEvent.isComposing && e.nativeEvent.keyCode !== 229` cho bộ gõ tiếng Việt IME.
   - `SettingsModal.tsx`: thêm `autoComplete="current-password"` / `"new-password"`.
   - `AuthScreen.tsx`: thay `innerHTML = ''` bằng `replaceChildren()`.
   - `TodayDashboardScreen.tsx` + `tsconfig.json`: dùng `allAlarms.toSorted(...)` với `ES2023`.
4. **Sửa sư phạm `GDKT_PL` & Khép kín Hồ sơ AI:**
   - `eduskills_adapter.py`: ánh xạ `GDKT_PL` (và alias `GDCD`/`KTPL`) về quy tắc Kinh tế & Pháp luật thay vì rơi nhầm sang Toán.
   - `question_generator.py`, `morning_deck_service.py`, `TodayFocusRoadmapCard.tsx`: tiêm `errors[].misconceptionVi` và `npcAskedTopics` vào prompt Gemini QD764, nối `synthesize_subject_learning_profile` vào bộ đề sáng và hiển thị `weakTopics` ở bước 3 lộ trình.

## Rủi ro còn lại & Điểm tiếp tục chính xác
- **Điểm tiếp tục chính xác:** Triển khai tiếp **Đợt 2 (`T179` — P1)** (Web Push VAPID, Realtime phòng học, Async AI + Vision `uncertain`, Godot Cafe responsive mobile, VPS Ops) sau khi người dùng xác nhận sinh VAPID key.

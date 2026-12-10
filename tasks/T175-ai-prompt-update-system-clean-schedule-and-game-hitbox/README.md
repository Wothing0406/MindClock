# T175 — Chuẩn hóa Prompt AI & Lọc chương trình, Hệ thống cập nhật nền Web/Android, Tối giản Lịch học 1-2 chạm & Sửa Hitbox/Logic Game

- **Trạng thái:** `verifying`
- **Owner:** AI Agent
- **Created:** 2026-12-10
- **Roadmap Slice:** R1 / AI Question Reliability, App/PWA Background Auto-Update, 1-Tap Personal Schedule & Game Hitbox/Logic Fix

## Mục tiêu
1. Làm sạch triệt để râu ria kỹ thuật trên câu hỏi/UI, nâng cấp Prompt Gemini theo cơ chế CoVe giải nháp-tự kiểm chứng, sửa bug toán học/lọc chương trình và chấm Trả lời ngắn (`dict` ở `ios_web_api`, fallback nhảy cóc sang HK2/Toán Oxyz, `verify_and_reconcile` tự đổi sai đáp án).
2. Xây dựng hệ thống cập nhật nền và kiểm tra phiên bản rõ ràng cho cả Web PWA (`/api/v1/app-version`, Nginx `no-cache` cho `index.html`, SW `SKIP_WAITING` + poll tự cập nhật/banner) lẫn Android App (`/v1/app-version`, bump `0.2.0+2`, xóa fallback `ieltsoasis.site` cứng, nút tải APK cập nhật khi lỗi ở bản cũ).
3. Rút gọn luồng tạo lịch học cá nhân & TKB trên Web (`TodayDashboardScreen`, `AlarmEditorModal`, `OnboardingPlanModal`) và Android (`DayScheduleTimelineCard`, `TimetableProfileScreen`, `TodayScreen`) xuống 1–2 chạm, dứt điểm nhân bản sang thẻ Báo thức phụ.
4. Sửa toàn diện hitbox và logic game trong Godot (`game_godot`: `Area2D` layers, kích thước collider prop thực tế, ellipse AoE khớp 100% visual, sửa cooldown/clamp Dodge, sửa mất đáp án `SHORT_ANSWER` Part III, ngừng thưởng Boss khi thua `DEFEAT` hay luyện tập 0 câu đúng, fix ảnh chân dung `idle-0.png` và `peer_actor` scale, xóa nhãn `HP/MP/CRIT/AoE/Lv./EXP`) và trên Web PWA (`CafeGameScreen` postMessage + nút Né đòn, `StudyRoomsAndPvpPanel` `tfDraft` null, `FocusShiftScreen` auto-submit hết giờ).

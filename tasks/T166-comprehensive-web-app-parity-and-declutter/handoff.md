# Bàn giao nhiệm vụ — T166

- **Trạng thái cuối:** `done`
- **Tóm tắt thay đổi:**
  - **Kiến trúc 3 Tab chuẩn App & Dọn sạch UI thừa (`apps/ios-pwa/src/App.tsx`, `TodayDashboardScreen.tsx`, xóa `AlarmsAndGroupsScreen.tsx` & `TodayHeroAndTimetableCard.tsx`):** Đưa điều hướng về đúng 3 Tab (`Báo thức` · `Game Cafe` · `Hồ sơ`), tối giản thanh đỉnh, xóa 4 chỗ lặp nút tải APK/cài Màn hình chính, xóa 3 danh sách báo thức trùng nhau và xóa hộp chat giả `deskMessages`.
  - **Báo thức 2 chế độ, Onboarding Kế hoạch học & Giải câu sáng (`services/ios_web_api/app/*`, `OnboardingPlanModal.tsx`, `AlarmEditorModal.tsx`, `WebAlarmRingerModal.tsx`, `WakeChallengeScreen.tsx`, `MathInputKeypad.tsx`, `AvatarBadgeView.tsx`):** Hỗ trợ chế độ Chỉ đặt báo thức trên máy, Onboarding chọn 6 Avatar vector / Khối / 10 Môn / Kế hoạch học có xác nhận, Tạo & Sửa báo thức 2 chế độ (`Sáng Chính` vs `Báo thức phụ` có Tắt 1 chạm & Hoãn 5 phút), gợi ý giờ ngủ 7g30p–9g, cảnh mở màn 8 giây, bàn phím Toán, đổi câu tối đa 2 lần và dùng thật `Vé Phá Chuông` / `100 Xu`.
  - **Luyện đề 10 môn, Quán Cafe 2D bridge, Phòng học, Giao hữu 1v1, Nhóm giữ chuỗi & Hồ sơ/Cài đặt (`AiPracticeAndTutorScreen.tsx`, `CafeGameScreen.tsx`, `StudyRoomsAndPvpPanel.tsx`, `CommitmentGroupsModal.tsx`, `ProfileScreen.tsx`, `apiClient.ts`, `catalog.ts`):** Đủ 10 môn THPT (`3/12/22` câu, Thi bấm giờ + chống khoanh vội `< 2,5s`, Làm lại câu sai), sửa lỗi `adaptiveMode: 'transition'`, `recentTurns.contentVi` và `mc_ios_session_v1` `idToken` cho Godot Cafe; mở Phòng học bạn bè/AI (`/v1/study-rooms/*`), Đấu giao hữu 1v1/2v2 (`/v1/rpg/team-pvp/matches`), Nhóm giữ chuỗi (`Mầm Sáng`, Báo bận hôm nay, nhật ký dậy sáng, chọn câu Cứu bồ), Kết bạn (`/v1/friends/*`), trang bị Danh hiệu/Huy hiệu, BXH 10 môn có công tắc quyền riêng tư, Đổi mật khẩu và Xóa tài khoản trực tuyến 2 bước (`DELETE /v1/me`).
- **Kiểm thử & Môi trường (`2026-12-09`, Windows 11 + Linux VPS Ubuntu 24.04 `100.127.204.9`):**
  - `pytest services/ios_web_api/tests -v`: `5/5 passed`
  - `vitest run` (`apps/ios-pwa`): `4/4 passed` (`0` từ kỹ thuật cấm)
  - `npm run build` (`apps/ios-pwa`): `tsc -b && vite build` thành công (`3.06s`)
  - Live VPS `100.127.204.9` & Cloudflare Edge HTTPS (`sw.js` `mindclock-ios-shell-v9`, `/api/v1/health`, `/v1/health`): `200 OK`
- **Rủi ro & Lưu ý:** Không còn chênh lệch kiến trúc điều hướng hay đứt cầu nối token giữa Web và App Android; nhớ tắt Bot Fight Mode trên Cloudflare Dashboard `mindclock.online` nếu mở bằng trình duyệt nhúng trong Zalo.
- **Git / Remote:** Đã commit và push lên nhánh `origin/main` tại commit `8b41036` (`8b4103601ed03c22731730c87aae1f5a4a8ae313`).
- **Điểm tiếp tục chính xác:** Toàn bộ bản Web trên `https://mindclock.online` đã gọn sạch theo đúng khung 3 Tab của App Android và kết nối trọn vẹn toàn bộ luồng tính năng học tập, báo thức, cộng đồng và Quán Cafe 2D.

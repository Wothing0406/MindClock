# Đặc tả kỹ thuật & Tiêu chí nghiệm thu — T166

## 1. Phạm vi & Kiến trúc
- **Backend (`services/ios_web_api`):**
  - Mở rộng `AlarmUpsertBody` và `AlarmAndGroupService` lưu/trả đầy đủ `challengeMode` (`'short_review' | 'mini_quiz' | 'normal'`), `snoozeMinutes` (`5 | null`), `subjectCode` trên bảng `alarms` dùng chung với Android App.
  - Bổ sung `POST /api/v1/auth/password/change` cho phép đổi mật khẩu khi đang đăng nhập (kiểm tra mật khẩu hiện tại + độ mạnh mật khẩu mới).
  - Đồng bộ màu `manifest.webmanifest` (`#F7F7F2` / `#126F73`).
- **Web App (`apps/ios-pwa`):**
  - Gom từ 5 tab rời rạc về đúng **3 Tab chuẩn App** (`Báo thức` | `Game Cafe` | `Hồ sơ`) + các modal/màn toàn diện (`OnboardingPlanModal`, `AlarmEditorModal`, `DiagnosticAndTutorModal`, `CommitmentGroupsModal`, `CommunityFriendsModal`, `SettingsModal`).
  - Xóa bỏ toàn bộ giao diện lặp lại (thanh đỉnh 5 nút phụ, 4 hộp tải APK/cài đặt trùng nhau, 3 danh sách báo thức chồng chéo, hộp chat local giả trong ca học).
  - Đấu nối đầy đủ toàn bộ hệ sinh thái endpoint `/v1/*` và `/api/v1/*` (Onboarding & Kế hoạch học, Báo thức 2 chế độ + Sửa báo thức + Vé Phá Chuông, Luyện đề 10 môn + Chống khoanh bừa + Sửa lỗi, Godot Cafe token bridge + Kênh quán + Phòng học bạn bè/AI + Giao hữu 1v1, Nhóm giữ chuỗi + Mầm Sáng + Báo bận + Bảng tin dậy sáng, Tìm/Kết bạn, Đổi Danh hiệu/Huy hiệu, Nhật ký tiến độ, BXH 10 môn có công tắc quyền riêng tư, Cài đặt & Xóa tài khoản).
  - Bổ sung proxy `/v1` và `/download` vào `apps/ios-pwa/vite.config.ts` để môi trường dev local hoạt động đồng nhất với Nginx production.

## 2. Tiêu chí nghiệm thu (Acceptance Criteria)
- **AC1 (Sạch giao diện dư thừa & Chuẩn cấu trúc 3 Tab):** Thanh đỉnh chỉ còn thông tin người học + ví + chuông thông báo; điều hướng chính gồm đúng 3 Tab (`Báo thức`, `Game Cafe`, `Hồ sơ`); không còn 2–3 danh sách báo thức hay 4 hộp tải APK lặp lại; không có hộp chat giả hay số liệu ảo; `0` từ ngữ kỹ thuật bị cấm trên UI.
- **AC2 (Toàn diện Báo thức, Onboarding Kế hoạch & Giải câu sáng):** Hỗ trợ chế độ Chỉ đặt báo thức trên máy, Onboarding chọn Avatar/Khối/10 Môn/Kế hoạch học có xác nhận, Sửa báo thức đã tạo, tách rõ chế độ Thử thách vs Báo thức phụ (Tắt 1 chạm + Hoãn 5 phút), cảnh mở màn câu sáng, bàn phím ký hiệu Toán, giới hạn đổi câu `2` lần, và dùng thật `Vé Phá Chuông` / `100 Xu`.
- **AC3 (Toàn diện Học tập, Quán Cafe 2D, Phòng Học, Giao Hữu 1v1, Nhóm & Hồ Sơ):** Godot Cafe nhận đúng `idToken` (`mc_ios_session_v1`) và cài đặt âm thanh/nhân vật; Luyện đề đủ 10 môn (`adaptiveMode: 'transition'`), Trợ giảng gửi chuẩn `contentVi`, Phòng học `/v1/study-rooms/*`, Giao hữu 1v1 `/v1/pvp/*`, Nhóm giữ chuỗi (Mầm Sáng, Báo bận, Bảng tin dậy sáng, Cứu bồ chọn câu), Kết bạn `/v1/friends/*`, Đổi Danh hiệu/Huy hiệu, BXH 10 môn có opt-in và Cài đặt (Đổi mật khẩu, Xóa tài khoản) hoạt động đầy đủ.
- **AC4 (Kiểm thử & Production Live):** `pytest`, `vitest`, `tsc -b && vite build`, `check_hosting_readiness.py` đều PASS; deploy live lên VPS `100.127.204.9` (`https://mindclock.online`) healthy 6/6 container.

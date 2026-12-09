# Nhật ký làm việc — T165

- `2026-12-09`: Phân tích log thực tế từ VPS `100.127.204.9` và ảnh chụp màn hình của người dùng: xác định 2 nguyên nhân gây câu báo lỗi `"Chưa thực hiện được thao tác này. Bạn thử lại sau ít giây nhé."` tại `apps/ios-pwa/src/lib/apiClient.ts:85`:
  1. `apiClient.ts` cũ bắt buộc `body.success === true` cho mọi phản hồi nên hễ gọi sang Core API `/v1/*` (`services/api` trả JSON trực tiếp hoặc `{detail}`) là ném lỗi giả.
  2. Cloudflare Bot Fight Mode trên zone `mindclock.online` đôi khi trả `403 text/html` (`Just a moment...`) cho request `POST` XHR (ghi nhận trên Zalo in-app browser & Firefox), khiến `res.json()` trả `null` và rơi xuống chuỗi lỗi mặc định.
- `2026-12-09`: Kiểm tra thực tế `GEMINI_API_KEY` trên VPS: xác nhận model `gemini-3-flash-preview` và `gemini-3.5-flash-lite` đang hoạt động `HTTP 200 OK`.
- `2026-12-09`: Triển khai đồng bộ Backend & Android App:
  - Mở rộng `apiClient.ts` đọc song song `/api/v1/*` và `/v1/*`, nhận diện `CF_BROWSER_CHECK` với nút `Tải lại trang` 1 chạm.
  - Bổ sung `_try_firebase_password_signin` vào `POST /v1/auth/login` (`services/api/app/routes/auth.py`) và nâng cấp `FirebaseAuthGateway` (`app/lib/data/services/firebase_auth_gateway.dart`) ưu tiên xác thực + refresh `HS256` JWT trực tiếp trên PostgreSQL backend (`https://mindclock.online/v1/auth/*`).
- `2026-12-09`: Hoàn thiện giao diện, âm thanh & tính năng AI trên Web (`apps/ios-pwa`):
  - Thay toàn bộ icon bằng vector gốc `MindClockBrandMark` (`icon-192.svg`, `icon-512.svg`, `MindClockLogo.tsx`), hệ màu `MindClockTheme` Light/Dark + vi tương tác `design-taste-frontend`.
  - Xây dựng bộ trộn âm thanh WebAudio decibel (`slider^2`) + 4 bus + tự động ducking `-12 dB` khi phát giọng đọc trợ giảng (`soundEngine.ts`).
  - Bổ sung `TodayLiveHeroCard` + `WeeklyTimetableCard` (kèm quét ảnh TKB), tab `Luyện đề` (`AiPracticeAndTutorScreen.tsx`: Luyện đề 3 phần có đồng hồ đốt giờ thật + chấm ảnh vở + Sổ tay lỗi sai, Trợ giảng từng bước + Nghe giảng, 6 Cố vấn Quán Cafe) và mở rộng `ProfileScreen.tsx` (Bậc mùa giải, tem sưu tầm, Bảng xếp hạng tuần).
- `2026-12-09`: Chạy kiểm thử (`pytest` `4/4`, `vitest` `7/7`, `vite build`, `flutter analyze` `0` lỗi, `flutter test` `4/4`), đóng gói `mindclock-android.apk` (`90,873,226` bytes), deploy lên VPS `100.127.204.9` (6/6 container healthy) và xác minh live HTTPS `200 OK`.

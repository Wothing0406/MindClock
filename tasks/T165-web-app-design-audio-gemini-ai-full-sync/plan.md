# Kế hoạch thực hiện — T165

- [x] Khởi tạo hồ sơ `tasks/T165-web-app-design-audio-gemini-ai-full-sync/`.
- [x] Sửa `services/api` (CORS regex, cầu nối Firebase login trong `/v1/auth/login`), `app/lib/data/services/firebase_auth_gateway.dart` (ưu tiên backend PostgreSQL + refresh HS256 JWT) và `apps/ios-pwa/src/lib/apiClient.ts` (hỗ trợ song song `/api/v1/*` & `/v1/*` Gemini/Wallet/Timetable/Profile endpoints + thông báo lỗi rõ ràng).
- [x] Đồng bộ 1:1 Logo `MindClockBrandMark` (`icon-192.svg`, `icon-512.svg`, `MindClockLogo.tsx`), hệ màu `MindClockTheme` Sáng/Tối + vi tương tác `design-taste-frontend` (`styles.css`), và bộ trộn âm thanh decibel + ducking `audio-design` (`soundEngine.ts`).
- [x] Xây dựng & kết nối đầy đủ các tính năng đồng bộ App trên Web: Hero Đồng hồ sống + Chuỗi/Ví/Vé + Lịch tuần & quét ảnh TKB, Không gian Luyện đề 3 phần đếm giờ đốt giờ thật + Trợ giảng từng bước (kèm đọc giọng nói ducking `-12 dB`) + 6 Cố vấn Quán Cafe + Hồ sơ bậc mùa giải & Bảng xếp hạng tuần.
- [x] Chạy kiểm thử tự động (`pytest`, `vitest`, `vite build`, `flutter analyze`, `flutter test`), đóng gói lại `mindclock-android.apk`, deploy lên VPS `100.127.204.9` và xác minh live HTTPS.

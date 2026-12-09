# T165 — Đồng Bộ 100% Giao Diện, Logo, Hiệu Ứng (`design-taste-frontend`), Bộ Trộn Âm Thanh (`audio-design`) & Tính Năng AI Gemini Giữa Web Và App Android + Triệt Tiêu Lỗi Thao Tác API Trên `mindclock.online`

- **Trạng thái:** `done`
- **Mục tiêu:**
  1. **Xử lý triệt để lỗi `"Chưa thực hiện được thao tác này. Bạn thử lại sau ít giây nhé."` & Đồng bộ Auth/Gemini 2 chiều Web ↔ App (`apiClient.ts`, `firebase_auth_gateway.dart`, `services/api`, `services/ios_web_api`):**
     - Mở rộng `apiClient.ts` đọc chuẩn cả 2 định dạng phản hồi (`/api/v1/*` envelope `{success, data, error}` lẫn `/v1/*` JSON trực tiếp / `{detail}` từ Core Gemini API) và nhận diện rõ trường hợp trình duyệt cần làm mới phiên bảo mật tên miền (`403 text/html`) thay vì báo lỗi chung chung.
     - Bổ sung cầu nối `_try_firebase_password_signin` trên `POST /v1/auth/login` (`services/api`) và ưu tiên xác thực/refresh trực tiếp qua PostgreSQL backend (`https://mindclock.online/v1/auth/*`) trong `FirebaseAuthGateway` trên App Android để cùng 1 tài khoản đồng bộ tức thì Ví Xu, Chuỗi, Báo thức, Thời khóa biểu và Lịch sử AI giữa Web và App.
  2. **Đồng bộ 100% Logo gốc `MindClockBrandMark`, Hệ màu `MindClockTheme` (Sáng ấm & Chế độ tối), Vi tương tác (`design-taste-frontend`) & Bộ trộn âm thanh (`audio-design`):**
     - Thay icon đồng hồ xanh lá tạm trên Web bằng đúng vector `MindClockBrandMark` gốc của App (`#101A30` Night, vòng `#126F73` Teal, chấm bình minh `#F4B95F`, kim + góc trang sách gập `#F7F7F2`) kèm chuyển động kim & nhịp sáng tinh tế.
     - Đưa toàn bộ bảng màu `MindClockTheme` (`#F7F7F2` / `#1B2741` / `#126F73` / `#F4B95F` và Dark Mode `#101A30` / `#1C2944` / `#1FA6A0`), hiệu ứng chuyển cảnh `mc-enter`, nhấn nút xúc giác và bộ trộn âm thanh WebAudio chuẩn decibel (`gain = slider^2`, phân luồng bus `Ambience`, `UI`, `SFX`, `Voice`, tự động ducking `-12 dB` khi phát giọng đọc trợ giảng).
  3. **Clone 100% tính năng học tập & AI từ App sang Web (`Hôm nay`, `Luyện đề & Trợ giảng`, `Ca học`, `Quán Cafe`, `Hồ sơ`):**
     - Đồng hồ thời gian thực `HH:MM:SS`, Chuỗi ngày + Ví Xu + Thẻ Bảo Lưu Chuỗi + Vé Phá Chuông (`/v1/wallet`), Lịch tuần & Thời khóa biểu 7 ngày (`/v1/timetable` + đọc ảnh TKB `/v1/timetable/parse-image`).
     - Không gian **Luyện đề 3 phần** (`/v1/exams/generate`, `/v1/exams/grade`) có đồng hồ đốt giờ thật, hình vẽ trực quan + KaTeX, chấm ảnh bài làm viết tay, Sổ tay lỗi sai; **Trợ giảng hỏi bài từng bước** (`/v1/study/help` + đọc giọng nói `/v1/study/sessions/*/speech`) và **Hỏi nhanh 6 Cố vấn Quán Cafe** (`/v1/cafe/npc/ask`) — sạch 100% từ ngữ kỹ thuật trên giao diện.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `2026-12-09` kèm ảnh chụp màn hình đăng nhập `mindclock.online`.
- **Liên quan:** `T157`, `T158`, `T159`, `T162`, `T164`.

# Đặc tả — T140

## Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 (Kết nối Sống Gemini AI & Không Lộ Key Client):**
  - Backend cấu hình `GEMINI_API_KEY` trong `.env` (gitignored, `0%` lưu key trong APK/repo), gọi thật `gemini-3-flash-preview` / `gemini-3.5-flash-lite` để trả lời câu hỏi tự nhiên của học sinh tại NPC (`Ms Vy Anh`, `Thầy Kiên Toán`...) và sinh bộ đề QĐ 764 mới theo yêu cầu (`/v1/exams/generate` & `/v1/exams/generate-practice`).
  - `GodotCafePlatformView.kt` cung cấp cầu nối `postBackendJson` qua `HttpURLConnection` native Android và `config.py` mở `https://cafe.mindclock.local` trong `cors_allow_origins` để triệt tiêu hoàn toàn lỗi `HTTP 400 Disallowed CORS origin`.
- **AC-02 (Đa Chuyên Đề Đúng Trình Độ + Kho Backup Chuyển Thể `VNHSGE` Có Nguồn Rõ Ràng):**
  - Gỡ bỏ hoàn toàn việc khóa cứng vào câu cố định `ABCD.A'B'C'D' A(1; 0; 1)`.
  - Hai lần mở đề liên tiếp (cả Online Gemini lẫn Backup Offline) sinh ra **các câu hỏi & chuyên đề khác nhau** (Khảo sát hàm số, Nguyên hàm – Tích phân, Xác suất Bayes, Mẫu số liệu ghép nhóm, Mũ – Lôgarit, Vectơ Oxyz, Vật lí nhiệt, Khí lý tưởng, Từ trường, Ester, Điện hóa, Di truyền, Lịch sử, Địa lí, Tin học, Tiếng Anh...) đúng khối lớp (`10 / 11 / 12`) và bậc độ khó (`Nhận biết -> Vận dụng cao`), kèm huy hiệu nguồn đề rõ ràng (`Gemini AI` hoặc `Backup Khuôn Mẫu VNHSGE 17.054 câu`, tuân thủ `neverServeVerbatim` của `AGENTS.md §3`).
- **AC-03 (Sảnh Quán Thoáng Rộng vs Phòng Học Solo Riêng Tư + Học Ngắt Quãng / Học Chuyên Sâu):**
  - `Sảnh Quán (Lobby)` dọn bỏ bàn đốt giờ và vật trang trí thừa giữa sàn, tinh gọn thanh điều hướng, chỉ dành cho giao lưu nhiều người & gặp Minh Barista / Cố vấn.
  - `Phòng Solo (1 mình)` tách biệt hoàn toàn với Lobby: ẩn 100% remote peers, ẩn thanh chat chung, và có bộ chọn rõ ràng giữa **Học Ngắt Quãng (`Pomodoro 25p học · 5p nghỉ` + ôn tập ngắt quãng đa chương)** và **Học Chuyên Sâu (`Deep Work 45p / 60p / 90p` + chọn chuyên đề sâu + đề vận dụng cao)**.

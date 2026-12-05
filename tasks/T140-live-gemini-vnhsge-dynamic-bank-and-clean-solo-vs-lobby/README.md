# T140 — Nối Sống Gemini AI Thực Tế (Native CORS-Free Bridge), Đa Chuyên Đề + Kho Khuôn Mẫu Backup `VNHSGE` (`17.054` Mẫu), Dọn Thoáng Sảnh Lobby & Tách Biệt Phòng Học Solo (`Học Ngắt Quãng` vs `Học Chuyên Sâu`)

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết triệt để 5 vấn đề cốt lõi người dùng phản hồi từ thực tế sử dụng (`05/12/2026`):
  1. **Sửa đứt kết nối Gemini AI thực tế (`HTTP 400 Disallowed CORS origin` + `401` guest):** Bổ sung cầu nối HTTP native `MindClockNative.postBackendJson` trong `GodotCafePlatformView.kt` vượt qua rào cản CORS của Android WebView (`https://cafe.mindclock.local`), cập nhật `cors_allow_origins` & key Gemini thực tế (`gemini-3-flash-preview` / `gemini-3.5-flash-lite` / `gemini-flash-lite-latest`) trên backend local `.env` (gitignored, không lộ key xuống client theo `AGENTS.md §3`), kèm đường sinh đề song song `/v1/exams/generate-practice` & `/v1/cafe/npc/ask-guest`.
  2. **Xóa bỏ câu cố định `ABCD.A'B'C'D' A(1;0;1)` & Mở rộng Đa Chuyên Đề đúng trình độ Khối 10/11/12:** Mỗi lần mở đề hoặc bấm `Sinh Đề Mới` sẽ sinh câu hỏi mới hoàn toàn trải rộng toàn bộ các chương (Khảo sát hàm số, Nguyên hàm – Tích phân, Xác suất Bayes, Thống kê ghép nhóm, Mũ – Lôgarit, Hàm bậc hai, Vectơ Oxyz, Nhiệt học, Khí lý tưởng, Ester, Đảo ngữ Tiếng Anh...) và trộn ngẫu nhiên vị trí phương án đúng A/B/C/D.
  3. **Kho Backup từ Nguồn `VNHSGE` (`17.054` câu / 9 môn) có gắn nhãn Nguồn rõ ràng:** Trích xuất siêu dữ liệu khuôn mẫu chuyển thể (`0%` sao chép nguyên văn câu/đáp án gốc theo `AGENTS.md §3`) kết hợp bộ giải toán học động (`Dynamic Parametric Solver`) để ngay cả khi mất mạng vẫn có hàng nghìn biến thể có ghi rõ nguồn khuôn mẫu & chuyên đề.
  4. **Dọn sạch đồ thừa ở `Sảnh Quán (Lobby)`:** Bỏ các vật thể/bàn học đốt giờ và các prop thừa đè nền gây chật chội ở Sảnh Quán, trả lại không gian thoáng rộng thoải mái đúng chất sảnh giao lưu.
  5. **Tách biệt rõ `Phòng Học Solo (1 mình)` với `Sảnh Quán (Lobby)` & Chia 2 chế độ `Học Ngắt Quãng` vs `Học Chuyên Sâu`:** Vào Phòng Solo sẽ ẩn hoàn toàn người chơi khác (`0` remote peers), ẩn chat chung & nút Mic; cho phép chọn rõ **Học Ngắt Quãng (`Pomodoro 25p học / 5p nghỉ` + đề ôn trộn ngắt quãng)** hoặc **Học Chuyên Sâu (`Deep Work 45p / 60p / 90p` khóa 1 chuyên đề + đề vận dụng sâu)**.
- **Source refs:** `AGENTS.md §2–5`, `data/sources/registry.json`, `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `docs/02-engineering/05-ngan-hang-cau-hoi.md`, `.agents/skills/mindclock-android-native/SKILL.md`.
- **Điểm tiếp tục:** Đã hoàn tất toàn bộ `T140` — sẵn sàng kiểm thử trên máy Android thật hoặc SSH cập nhật `GEMINI_API_KEY` + `docker compose up -d --build api` trên VPS `api.ieltsoasis.site`.

## Cổng trước coding

- [x] Đã tái hiện & chứng minh bằng HTTP thực tế nguyên nhân lỗi `CORS 400` trên `https://cafe.mindclock.local` và lỗi lặp câu tĩnh `ABCD.A'B'C'D'`.
- [x] Đã kiểm chứng `HTTP 200` trên `gemini-3-flash-preview`, `gemini-3.5-flash-lite` và `gemini-flash-lite-latest` với Gemini API.
- [x] `spec.md`, `plan.md`, `tests.md` đầy đủ.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

# Spec T168

## 1. Mục tiêu & Tiêu chí nghiệm thu (AC)
- **AC1 — Xóa 100% ngôn ngữ lập trình & nhãn kỹ thuật trên UI (App + Web + Game):**
  - Không còn tên ngôn ngữ lập trình, thẻ mã nguồn hay cú pháp kỹ thuật (`HTML`, `HTML5`, `CSS`, `CSS3`, `SQL`, `Python`, `C++`, `JavaScript`, `<table>`, `<tr>`, `<th>`, `border-collapse`, `Primary Key`, `JOIN`, `ON`, `WHERE`, `O(n log n)`, `TLE`, `Trace O(n)`, `Brute-Force`, `Anh Khoa IT`, `Mở URL`, `.apk`, `http://`, `URL`) hiển thị trên giao diện người học ở App Android, Web PWA và Godot 2D Cafe.
  - Chuyên đề & câu hỏi môn Tin học THPT chuyển sang ngôn ngữ tư duy dữ liệu, bảng tra cứu điểm thi, khóa định danh, sắp xếp & chia đôi danh sách bằng tiếng Việt tự nhiên.
  - Ẩn ô nhập địa chỉ máy chủ nội bộ của lập trình viên trên màn Cài đặt học sinh (`kDebugMode`).
- **AC2 — Đồng bộ 100% định dạng LaTeX Toán / Lý / Hóa / Sinh trên App, Web và Game:**
  - Đồng bộ bộ chuẩn hóa công thức trên cả 3 nền tảng (`MathFormulaText` Flutter, `mathChemFormatter.ts` KaTeX Web, `CafeStateModel.format_math_chem_vi` Godot): hỗ trợ `căn(...)` → `\sqrt{...}` / `√(...)`, `log2(...)` → `\log_{2}(...)` / `log₂(...)`, `floor(...)` → `\lfloor...\rfloor`, phân số `[...] / (...)`, vectơ, công thức hóa học (`C2H5OH`, `CH3COOC6H5`, `H2O`, ion), chiều mạch Sinh học `3'→5'`, tập hợp `ℝ/ℤ/ℕ`.
  - Bọc `<MathText />` / `MathFormulaText` cho toàn bộ đáp án chấm bài (`correctAnswerDisplayVi`), mệnh đề Đúng/Sai, phương án trắc nghiệm và lời giải.
- **AC3 — Chuẩn hóa Phòng thi chống gian lận tự động (0 nhập tay lý do):**
  - Xóa bỏ hoàn toàn ô bắt học sinh gõ tay công thức / lý do khi bấm nhanh (`fastGuessWarning` + `reasoningNote` trên Web; `_buildAntiGuessingCheckpointCard` + `_checkpointNoteCtrl` trên App Android).
  - Thay bằng cơ chế **Phòng thi chuẩn tự động**:
    1. Khóa đọc đề tự động `2,0 giây` đầu mỗi câu mới trong chế độ thi bấm giờ (chống bấm nhầm/khoanh mù liên hoàn mà không bắt gõ chữ).
    2. Tự động đếm số lần rời màn hình (`visibilitychange`/`blur` trên Web, `AppLifecycleState` trên Android), khóa sao chép đề khi đang thi bấm giờ, tự nộp bài khi hết giờ đếm ngược.
    3. Backend `evaluate_submission_anti_guessing` chấm độ tin cậy hoàn toàn từ tín hiệu thời gian & rời màn hình tự động, không bắt buộc `reasoning_note`.
- **AC4 — Bộ khởi tạo tự động (`src`) & Liên kết 1 chạm tới TẤT CẢ phím tắt rõ ràng:**
  - Tạo module `services/ios_web_api/app/services/shortcut_bundle_service.py` + `apps/ios-pwa/src/lib/shortcutCatalog.ts` và `ShortcutHubCard.tsx`:
    - Tự động sinh danh mục đầy đủ **5 phím tắt MindClock** (`Đặt chuông báo thức`, `Mở câu hỏi sáng`, `Vào bàn đốt giờ`, `Vào phòng thi`, `Mở nhóm giữ chuỗi`) kèm tệp `.shortcut` tải cài trực tiếp (`GET /api/v1/shortcuts/file/{shortcut_key}.shortcut`), lịch chuông tự động `webcal://` (`GET /api/v1/shortcuts/alarms-feed.ics`), và liên kết mở thẳng từng màn (`?action=start-challenge|start-focus|start-exam|open-group`).
    - Khai báo `shortcuts` chuẩn trong `manifest.webmanifest` (nhấn giữ biểu tượng màn hình chính mở thẳng 4 lối tắt chính).
    - Nâng cấp mục **Lối tắt của bạn** trên App Android (`AppSettingsScreen`) để mở 1 chạm tới đầy đủ các màn cốt lõi tương ứng.

## 2. Nguồn tham chiếu
- `AGENTS.md` (§1 UI Copywriting, §2 Anti-Hallucination, §3 Deep Thinking & Bất biến sản phẩm, §4 Quy trình task)
- `docs/01-product/03-he-thiet-ke.md`, `docs/01-product/09-giac-ngu-va-bao-thuc.md`, `docs/03-quality/01-ke-hoach-kiem-thu.md`

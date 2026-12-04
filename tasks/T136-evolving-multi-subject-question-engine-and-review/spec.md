# Đặc tả yêu cầu — T136

## 1. Bối cảnh & Mục tiêu
Xây dựng kiến trúc ngân hàng câu hỏi **tự tiến hóa theo từng năm học (`2026, 2027, 2028...`)** cho MindClock, tuân thủ chuẩn cấu trúc đề thi Tốt nghiệp THPT theo **QĐ 764/QĐ-BGDĐT**, tự động nâng cấp độ khó với chuyên đề cũ, tự động đào thải câu hỏi quá dễ (`ARCHIVED_EASY`), và cung cấp màn **Chữa đề chi tiết & Sửa cách làm từng bước** sau khi học sinh làm bài xong.

## 2. Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 (`scripts/ingest_vnhsge.py` — Reference Knowledge Bank):**
  - Tự động đọc kho `data/research/raw/vnhsge` (hoặc clone từ `https://github.com/Xdao85/VNHSGE` nếu chưa có) cho đầy đủ các môn THPT (`Toán`, `Vật lí`, `Hóa học`, `Sinh học`, `Lịch sử`, `Địa lí`, `GDKT&PL`, `Tiếng Anh`, `Ngữ văn`).
  - Chuẩn hóa và lưu vào collection `vnhsge_templates` theo `subject`, `grade`, `topic` với cờ `neverServeVerbatim = True` (ẩn nguyên văn câu cũ, chỉ trích xuất khuôn mẫu kiến thức, công thức, từ khóa khái niệm và bẫy sai phổ biến làm tư liệu nền cho AI).

- **AC-02 (`scripts/sync_curriculum_and_blueprint.py` — Dynamic Year, Daily Pacing & Yearly Blueprint):**
  - Tính động `target_exam_year = year + 1` nếu `month >= 9`, ngược lại `year`; tính động `school_week` từ mốc khai giảng `05/09`.
  - Job hàng ngày (`00:00`): gọi `gemini-3.5-flash` kèm Google Search Grounding (`tools=[{"google_search": {}}]`) cập nhật phân phối chương trình thực tế của cả **3 khối 10, 11, 12** cho tất cả môn THPT vào `curriculum_pacing/latest` (`studiedTopics`, `currentTopics`, `upcomingTopics`).
  - Job xu hướng theo năm: cập nhật cấu trúc đề minh họa Bộ GD&ĐT và bối cảnh số liệu thực tế năm hiện tại vào `exam_blueprints/{target_exam_year}`.

- **AC-03 (`services/question_generator.py` — Chuẩn QĐ 764/QĐ-BGDĐT & Phân Hóa Độ Khó Thông Minh):**
  - **Toán & KHTN/CN (`VAT_LY`, `HOA_HOC`, `SINH_HOC`, `TIN_HOC`, `CONG_NGHE`):** Đủ 3 phần `MULTIPLE_CHOICE`, `TRUE_FALSE` (1 đề dẫn + 4 mệnh đề `a,b,c,d`), `SHORT_ANSWER` (**tối đa 4 ký tự** gồm chữ số, `-`, `,` + quy tắc làm tròn rõ ràng).
  - **KHXH (`LICH_SU`, `DIA_LY`, `GDKT_PL`):** Chỉ gồm đúng **2 phần** `MULTIPLE_CHOICE` và `TRUE_FALSE` (bắt buộc có `contextPassageVi` là đoạn tư liệu/bảng số liệu/tình huống dẫn nhập; không sinh `SHORT_ANSWER`).
  - **Tiếng Anh (`TIENG_ANH`):** Chỉ gồm `MULTIPLE_CHOICE` chuẩn đề mới (đọc hiểu, sắp xếp hội thoại/đoạn văn `a-b-c-d-e`, điền khuyết thông báo/tờ rơi).
  - Đối chiếu `curriculum_pacing/latest`: chủ đề `CURRENT_STUDYING` sinh ở mức `7.0–8.5 điểm`; chủ đề `REVIEW_STUDIED` (ôn tập cũ) bắt buộc nâng lên `8.5–9.5+ điểm` lồng ghép bối cảnh thực tế năm hiện tại.

- **AC-04 (`services/quality_feedback_loop.py` — Vòng Lặp Đào Thải Câu Quá Dễ):**
  - Lưu mỗi câu trong `generated_questions` với `examYear`, `attemptCount`, `correctCount`, `status` (`ACTIVE` | `ARCHIVED_EASY`).
  - Cập nhật `attemptCount`, `correctCount` sau mỗi lượt làm bài; hàm/cron quét câu có `attemptCount >= 20` và `correctCount / attemptCount > 0.85` tự động chuyển sang `status = "ARCHIVED_EASY"`.
  - Khi sinh câu mới cùng chủ đề, truy vấn tối đa `2` câu `ARCHIVED_EASY` gần nhất đưa vào prompt làm `negative_examples` kèm đúng chỉ thị nâng chiều sâu tư duy và độ bẫy.

- **AC-05 (Xem Chữa Đề, Điểm Sai & Hướng Dẫn Sửa Cách Làm Sau Khi Làm Xong):**
  - Sau khi hoàn thành bài làm trên App Flutter (`DiagnosticPracticeSheet`) và Game Godot 4.3 (`quiz_modal` / `victory_modal`), học sinh xem được **Bảng Chữa Đề Chi Tiết** gồm: tổng điểm quy đổi, từng câu Đúng/Sai, đối chiếu `Bài làm của bạn` vs `Đáp án chuẩn`, `Điểm sai cốt lõi`, `Lời giải & Cách làm từng bước (Bước 1 → 2 → 3)` và nút `Làm lại riêng các câu sai` để sửa dứt điểm.

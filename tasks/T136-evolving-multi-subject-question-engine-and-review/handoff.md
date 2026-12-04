# Bàn giao nhiệm vụ — T136

- **Trạng thái cuối:** `done`
- **Tóm tắt thay đổi chính:**
  1. **Pipeline `scripts/ingest_vnhsge.py` (`vnhsge_templates`):** Nạp & chuyển thể kho nghiên cứu `VNHSGE` cho đầy đủ 9 môn THPT (`TOAN`, `VAT_LY`, `HOA_HOC`, `SINH_HOC`, `LICH_SU`, `DIA_LY`, `GDKT_PL`, `TIENG_ANH`, `NGU_VAN`) thành khuôn mẫu kiến thức tham khảo (`neverServeVerbatim = True`, ẩn số liệu `<NUM>`, xóa phương án A/B/C/D gốc). Khóa chặt `allow read, write: if false;` phía client trong `firestore.rules` (tác giả: `firestore-rules-author`) và bổ sung `firestore.indexes.json` + Dual-Store `FirestoreBankStore` (`0014_evolving_question_bank_and_feedback.py`).
  2. **Service `scripts/sync_curriculum_and_blueprint.py` (`curriculum_pacing/latest` & `exam_blueprints/{target_exam_year}`):** Tính động năm học & năm thi mục tiêu (`2026-12-05 -> 2027`, `Tuần 13`), gọi `gemini-3.5-flash` bật Google Search Grounding (`tools=[{"google_search": {}}]`, kèm fallback GDPT 2018 35 tuần khi quota `HTTP 429`) cập nhật đủ 3 khối `10, 11, 12` cho tất cả các môn.
  3. **Engine `services/question_generator.py` & `services/api/app/services/question_generator.py`:** Tuân thủ chuẩn QĐ 764/QĐ-BGDĐT theo 4 nhóm môn (`SHORT_ANSWER` tối đa 4 ký tự gồm `-` và `,` cho Toán/KHTN/Tin/Công nghệ; đúng 2 phần có `contextPassageVi` cho Sử/Địa/GDKT&PL; `MULTIPLE_CHOICE` dạng mới cho Tiếng Anh), nâng chủ đề đã học lên `8,5–9,5+ điểm`.
  4. **Feedback Loop `services/quality_feedback_loop.py` & API `/v1/exams/*`:** Lưu `examYear`, `attemptCount`, `correctCount`, `status`; tự động chuyển câu có `attemptCount >= 20` và `correctCount / attemptCount > 0.85` sang `ARCHIVED_EASY` và tiêm tối đa `2` mẫu vào `negative_examples` khi sinh đề tiếp theo.
  5. **Bảng Chữa Đề Chi Tiết (Flutter & Godot 4.3):** Hiển thị kết quả quy đổi thang 10, đối chiếu `Bài làm của bạn` vs `Đáp án chuẩn`, `Điểm sai cốt lõi`, `Lời giải & Cách làm từng bước`, `Cách sửa tư duy` và nút **`Giải lại riêng các câu vừa sai`**.
- **Bằng chứng kiểm thử (`05/12/2026`, Windows 11 / Python 3.12 / Flutter / Godot 4.3 / JDK 21):**
  - `.\services\api\.venv\Scripts\python.exe -m pytest services/api/tests/test_t13*.py -q` -> **`19 passed`**.
  - CLI `ingest_vnhsge.py --limit-per-subject 40` -> **`350` templates** đủ 9 môn; CLI `sync_curriculum_and_blueprint.py --mode all` -> **`targetExamYear=2027`, `schoolWeek=13`, khối `10, 11, 12`**.
  - `python scripts/build_godot_cafe.py` -> **`GODOT_HEADLESS_TEST_PASS`** + WebGL2 `43.13 MB` + 2 ảnh OpenGL3 (`t136_01_post_exam_solution_review.png`, `t136_02_history_qd764_source_passage.png`).
  - `flutter analyze --no-pub` -> **`0 issues`**; `flutter test --no-pub --concurrency=1` (`t130..t136`) -> **`10/10 PASS`**.
  - `.\gradlew.bat :app:testDebugUnitTest --no-daemon` -> **`BUILD SUCCESSFUL`**.
  - `dist/apk/mindclock-release.apk` -> `88,979,650` bytes (`84.9 MB`), SHA256 `35AA165D2BDCC8A07348068965AE00A9265CC4BA789B9B1016B858941304EDD8`.
  - `python scripts/check_docs_links.py` & `python scripts/check_task_records.py` -> **`PASS`**.
- **Rủi ro & Giới hạn trung thực:**
  - Dự án Firebase `mindclock` hiện chưa tạo Cloud Firestore instance (`firestore:databases:list -> []`). Hệ thống đang lưu qua bảng SQLAlchemy `evolving_firestore_docs` (chạy 100% trên PostgreSQL/SQLite) và sẽ tự động đồng bộ song song lên Cloud Firestore ngay khi tạo DB và bật `FIRESTORE_SYNC_ENABLED=true`.
  - Trên môi trường local hiện tại, Gemini Search Grounding trả `HTTP 429` (giới hạn quota tầng miễn phí), nên script đã tự kích hoạt fallback khung chuẩn 35 tuần GDPT 2018; trên VPS production với billing tier1 sẽ lấy trực tiếp `groundingChunks` từ web.
- **Điểm tiếp tục chính xác:**
  1. Người dùng xác nhận region Cloud Firestore mong muốn (khuyến nghị `asia-southeast1` Singapore) để chạy `npx -y firebase-tools@latest firestore:databases:create "(default)" --location <region> --project mindclock --non-interactive` và `firebase deploy --only firestore`.
  2. Trên VPS `api.ieltsoasis.site`: chạy `git pull`, `alembic upgrade head`, nạp `python scripts/ingest_vnhsge.py --limit-per-subject 150` và cài cron `0 0 * * *` cho `scripts/sync_curriculum_and_blueprint.py --mode daily`.
- **Git Commit & Remote:** Nhánh `main`, commit `c89d203` (đã push lên `origin/main`).

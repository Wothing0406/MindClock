# Kế hoạch triển khai — T185

1. [x] Tạo Alembic migration `0020_exam_matrices_and_vault.py` và model `ExamMatrix`, `ExamMatrixCell` trong `services/api/app/db/models.py`.
2. [x] Xây `services/api/app/services/matrix_ingestion_service.py` (parse `.docx`/`.pdf`/`.txt`/`.md`/`.csv` + 4 lớp chống bypass + `<untrusted_upload>`).
3. [x] Thêm 7 endpoint trong `services/api/app/routes/v1.py`: `POST /v1/matrices/parse`, `POST /v1/matrices/upload`, `POST /v1/matrices/{id}/confirm`, `POST /v1/matrices/{id}/share-to-group`, `GET /v1/matrices/vault`, `POST /v1/matrices/{id}/archive-and-clean`, `GET /v1/matrices/{id}/forecast`.
4. [x] Thêm UI Upload & Bảng Ma trận xác nhận trên Web PWA (`ExamMatrixVaultPanel.tsx`, tab `Ma trận` trong `AiPracticeAndTutorScreen.tsx`) không dùng từ kỹ thuật.
5. [x] Chạy test chống bypass (`422`, `413`, `415`), tách `CONG_NGHE_CN`/`CONG_NGHE_NN`, owner A/B, nhóm khác tổ hợp (`403 TRACK_MISMATCH`), forecast trung thực và `archive-and-clean`.

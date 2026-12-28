# Nhật ký — T211

- **2026-12-28:** Bổ sung `pypdf>=5.0.0`, `delete_matrix()` & `DELETE /v1/matrices/{matrix_id}` (cô lập owner/trưởng nhóm), thêm `deleteExamMatrix`, lọc theo môn, xác nhận xóa 2 bước, khung làm & chấm câu hỏi bám sát ma trận thật (`gradeAiPracticeExam` + `submitMatrixCheckpointResult`) trong `ExamMatrixVaultPanel.tsx`, nhúng trực tiếp vào `CommitmentGroupsModal.tsx`.
- Sửa 2 lỗi TypeScript (`hub.user?.gradeBand`, chuẩn hóa `statements[].key`/`textVi`).
- Test xanh: `pytest` `3/3` (`t185`/`t186`/`t189`), `tsc -b` + `vitest` `38/38` + `vite build` `4.06s`.

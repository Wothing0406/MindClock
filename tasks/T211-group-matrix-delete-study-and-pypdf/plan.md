# Kế hoạch — T211

| Bước | Việc làm | Trạng thái |
| --- | --- | --- |
| 1 | Thêm `pypdf>=5.0.0`, `delete_matrix()` & `DELETE /v1/matrices/{matrix_id}` | [x] |
| 2 | Thêm `deleteExamMatrix`, lọc môn, xác nhận xóa & làm/chấm câu hỏi checkpoint thật trong `ExamMatrixVaultPanel.tsx`, nhúng vào `CommitmentGroupsModal.tsx` | [x] |
| 3 | Bổ sung test `DELETE /v1/matrices/{id}`, chạy `pytest` (`t185`/`t186`/`t189`) & `tsc -b` + `vitest` + `vite build` | [x] |
| 4 | Deploy `api` + `ios-pwa` lên VPS `100.127.204.9`, verify `pypdf`, route `DELETE` & HTTP `200`, commit & push | [x] |

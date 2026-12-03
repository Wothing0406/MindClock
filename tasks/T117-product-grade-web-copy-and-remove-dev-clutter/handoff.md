# Bàn giao T117

- **Trạng thái cuối:** `done`
- **Commit & Remote đã xác minh:** nhánh `main`, commit `abbffaba6535db0f199f6a744efe4d68213e965b` (`origin/main` khớp `abbffab`).
- **Thay đổi chính:** Gỡ nút `[B] Hitbox`, `Dọn Cache`, khối `Tối ưu tài nguyên Web`, tọa độ thô `Vị trí (x, y)` và toàn bộ câu chữ gượng/demo (`Chơi thử ngay`, `Chế độ Khách Web`, `email rác / 10 phút`) trên `index.html`, `portal.js`, `local_auth.py`, `real_email_validator.dart`; giữ nguyên lớp chặn email tạm + DNS MX ở backend & client.
- **Kiểm chứng (`04/12/2026`):** `pytest -q` (`6 passed, 1 warning in 12.64s`), `flutter test` (`3/3 PASS`), live `https://api.ieltsoasis.site` (`googleEnabled=True`, `mailinator->422`, `NXDOMAIN->422`, cleanup `202`) PASS.
- **Điểm tiếp tục:** Kiểm tra `check_docs_links.py` & `check_task_records.py`, commit & push `origin/main`, ghi SHA vào đây.

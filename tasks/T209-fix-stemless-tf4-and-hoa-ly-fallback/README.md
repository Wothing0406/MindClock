# T209 — Sửa lỗi câu Đúng/Sai mất đề dẫn (`contextPassageVi`) & thêm mẫu Hóa/Lý thật cho `vnhsge_dynamic_backup`

- **Trạng thái:** `done`
- **Mục tiêu:** Chặn triệt để lỗi hiển thị `"Xét tính Đúng / Sai của 4 mệnh đề sau:"` mất sạch số liệu/bài toán như ảnh chụp của người dùng (`Carbohydrate` → `"Phần giá trị hữu ích thu được bằng 366 đơn vị"`).
- **File thay đổi:** `services/ios_web_api/app/repositories/challenge_repository.py`, `services/api/app/services/vnhsge_dynamic_backup.py`, `apps/ios-pwa/src/components/AiPracticeAndTutorScreen.tsx`, `services/ios_web_api/tests/test_t153_ios_web_bff.py`, `services/api/tests/test_hoa_ly_science_verifier.py`, `tasks/T209-fix-stemless-tf4-and-hoa-ly-fallback/*`.
- **Prod DB cleanup:** Đã xóa đúng **38** dòng rác/lệch môn (`34` Hóa + `4` Lý) khỏi `evolving_firestore_docs` (còn `343` dòng, `remaining_bad = 0`).

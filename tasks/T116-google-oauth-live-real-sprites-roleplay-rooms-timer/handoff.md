# Bàn giao T116

- **Trạng thái cuối:** `done`
- **Commit & Remote đã xác minh:** nhánh `main`, commit `2e5fd39921f91b91c4126b56f5e6fe147462efbe` (`origin/main` khớp `2e5fd39`).
- **Thay đổi chính:**
  - `services/api/.env` (host runtime, gitignored): nạp `GOOGLE_OAUTH_CLIENT_ID` thật và rebuild `api-api-1`.
  - `services/api/app/web/{index.html,portal.css,portal.js}`:
    - Thay toàn bộ 3 NPC sprite placeholder `~600B` (`khoi-chuyen-sinh`, `ms-vy-anh`, `bao-thach-thuc`) bằng sprite 16-frame thật (`gia-huy`, `anh-hai-ly`, `thay-kien-toan`).
    - Xóa các khung vuông xanh cyan debug của cổng chuyển map, dời cổng `Phòng Solo` ra lối đi thoáng `(266, 170)` và vẽ vòng sáng RPG trên sàn + nhãn bo tròn.
    - Thêm dải chọn nhanh 6 nhân vật bằng ảnh avatar thật (`#hero-picker-strip`), bộ chọn **Môn học** (`#study-subject-select`) & **Thời lượng** (`#study-minutes-select`: 15/25/45/60p + `#btn-timer-reset`), cụm nút **Hành động Roleplay** theo NPC (`#vietsub-roleplay-actions`) và **Hub Tạo/Vào Phòng Học** (`#room-hub-dialog` + `#btn-open-rooms-hub`).
  - `services/api/tests/test_t109_web_portal_and_auth_sync.py`: thêm assertion cho T116 và cấm `khoi-chuyen-sinh`/`bao-thach-thuc` quay lại `portal.js`.
- **Kiểm chứng (`04/12/2026`):**
  - `node --check` + Node collider/sprite audit: `AUDIT OK, errors= 0`.
  - `pytest -q`: `6 passed, 1 warning in 13.49s`.
  - Live `https://api.ieltsoasis.site`: `googleEnabled=True`, `mailinator->422`, `NXDOMAIN->422`, `/demo=404`, `/product=404`, AI NPC/Boss & DB cleanup `202` PASS.
- **Rủi ro / Giới hạn còn lại:**
  - Trên Google Cloud Console cần đảm bảo `https://api.ieltsoasis.site` nằm trong **Authorized JavaScript origins** của Web Client ID vừa nạp và thêm Gmail test vào **Test users** (nếu OAuth consent screen đang ở chế độ Testing).
  - Chưa chạy trình duyệt thật để kiểm tra trực quan canvas sau sửa và chưa viết Kotlin Credential Manager cho Android native Google Sign-In (`com.mindclock.app/google_auth`).
- **Điểm tiếp tục:** Kiểm tra `check_docs_links.py` & `check_task_records.py`, commit & push lên `origin/main` và ghi SHA vào đây.

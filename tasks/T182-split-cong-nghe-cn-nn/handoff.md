# Bàn giao nhiệm vụ — T182

- **Trạng thái cuối:** `done`
- **Đã làm:** Tách triệt để phân môn `CONG_NGHE` thành `CONG_NGHE_CN` (**Công nghệ (Công nghiệp)**) và `CONG_NGHE_NN` (**Công nghệ (Nông nghiệp)**) xuyên suốt Backend FastAPI, Alembic DB migration (`0018_split_cong_nghe_and_web_push.py`), Gemini prompts & fallback `vnhsge_dynamic_backup.py`, BFF `services/ios_web_api`, Web PWA (`apps/ios-pwa`), Android Flutter (`app/lib`), và Godot 4.3 (`game_godot/scripts/cafe_state.gd`). Giữ alias tương thích ngược an toàn chỉ ở ranh giới nhập liệu (`'CONG_NGHE'` / `'TECHNOLOGY'` -> `'CONG_NGHE_CN'`).
- **File/code/docs thay đổi:** Xem danh sách chi tiết commit `T180` + `T182` và `tasks/T182-split-cong-nghe-cn-nn/{README.md,spec.md,plan.md,tests.md,worklog.md,handoff.md}`.
- **Test đã chạy:** (chi tiết ở `tests.md`)
  - Backend API `pytest`: `8 passed` (`29.36s`).
  - BFF `ios_web_api` `pytest`: `8 passed` (`10.70s`).
  - Web PWA `tsc -b && vite build` + `vitest run --run`: `6 files / 25 passed`; `modern-web-guidance legacy-scan`: `0 findings` (`38` files).
  - Flutter `flutter analyze --no-pub`: `No issues found! (ran in 72.3s)`.
  - Godot 4.3 headless & Web export (`build_godot_cafe.py`): `GODOT_HEADLESS_TEST_PASS` & `GODOT_WEB_EXPORT_READY`.
- **Test chưa chạy/giới hạn:** Chưa chạy migration `alembic upgrade head` và Android release APK trên VPS/máy thật trong phiên làm việc này (cần môi trường VPS/PostgreSQL runtime và Android SDK).
- **Rủi ro còn lại:** Các bản ghi DB cũ mang `CONG_NGHE` / `technology` cần chạy `alembic upgrade head` khi deploy lên VPS.
- **Điểm tiếp tục chính xác:** Mở `deploy/selfhost/docker-compose.selfhost.yml` khi deploy lên VPS và chạy `alembic upgrade head` để áp dụng migration `0018_split_cong_nghe_and_web_push`.
- **Git:** nhánh `main`, commit task `d269afa141c20e782ab9a85d646a9acde9ea1857` (`d269afa`), đã xác minh push trên `origin/main`.
- **Quyết định phải xin người phụ trách:** Không có.

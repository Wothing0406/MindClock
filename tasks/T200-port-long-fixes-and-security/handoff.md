# Bàn giao nhiệm vụ — T200

- **Trạng thái cuối:** `done` (có 1 lỗi pre-existing ngoài phạm vi ghi rõ ở Rủi ro còn lại)
- **Đã làm:**
  - Port có chọn lọc các bản sửa an toàn từ `Long` (`ca388d6`, `a98beca`, `54c064c`) và `long` (`0a4cd50` đã harden) lên `main` mà không merge mù.
  - Sửa đóng gói Docker `boss_balance_config.json`: chuyển bản chuẩn vào `services/api/app/data/boss_balance_config.json`, cập nhật `boss_arena_service.py` và `scripts/build_godot_cafe.py`.
  - Sửa bug fallback subtitle mismatch trong `cafe_main_controller.gd:3598` và sửa locator `Cài đặt` lỗi thời trong `apps/ios-pwa/src/__tests__/t169.test.tsx:293` (khớp commit `4b5966f`).
  - Deploy live thành công lên VPS `dell` (`100.127.204.9`, `/home/quang/MindClock`, `api` + `ios-pwa` healthy, Alembic lên `0022_rank_ledger_quests_fsrs6 (head)`).
- **File/code/docs thay đổi:** Xem commit `1a9b2fbf3ae012fda62af816d4b3a08549f00d24` (55 files).
- **Test đã chạy:** Chi tiết tại `tests.md` — `pytest` 87/88 pass (1 pre-existing T149 corpus analyzer), `test_local_cafe_preview.py` 6/6, Godot `test_runner.tscn` + 3 test T199/NPC/font + WebGL2 export & gzip, PWA `vitest` 13/13 files (38/38 tests) + `tsc -b` + `vite build`, Flutter `analyze --no-pub` clean, `py_compile` exit 0, `check_task_records.py` OK, live VPS smoke tests (`/v1/health`, `/health`, `alembic current`, 8 Godot `Cache-Control` headers, `TIENG_ANH 40` -> `401` guest / `409 REVIEWED_EXAM_NOT_READY`, `HOA_HOC 40` -> `422`, `BOSS_CFG True 160`, `RANKED_ENABLED False`).
- **Test chưa chạy/giới hạn:** Không gọi Gemini live API (giữ quota), chưa test qua trình duyệt vượt Cloudflare managed challenge, chưa build/cài APK trên Android thật; bước `pg_dump` trước deploy lỗi quote shell nên không tạo được bản snapshot thủ công (container `selfhost-postgres-backup-1` vẫn chạy backup tự động).
- **Rủi ro còn lại:**
  - Pre-existing: `services/api/tests/test_t149_vnhsge_pipeline_and_npc_tts.py::test_t149_corpus_analyzer_raw_and_fallback_never_leak_verbatim` fail trên `HEAD` do `vnhsge_corpus_analyzer.py:525` trả `'distilled_17k_blueprint'` thay vì `'blueprint_fallback'`.
  - Chưa chạy kiểm tra `curl` public từ ngoài Cloudflare (bị Cloudflare managed challenge chặn bare `curl`).
  - `git` trên VPS `/home/quang/MindClock` không phải git repo; deploy qua tarball `scp`.
- **Điểm tiếp tục chính xác:** Nếu cần sửa test pre-existing, mở `services/api/app/services/vnhsge_corpus_analyzer.py:525` và `services/api/tests/test_t149_vnhsge_pipeline_and_npc_tts.py:149`. Nếu muốn kiểm thử live qua browser, mở `https://mindclock.online` và hard-refresh để kiểm Godot Web bundle mới.
- **Git:** Nhánh `main`, commit code `1a9b2fbf3ae012fda62af816d4b3a08549f00d24` (đã push & xác minh `git ls-remote`). Các branch từ xa `Long`/`long` giữ nguyên làm backup. Đã dọn `refs/inspect/*` local.
- **Quyết định phải xin người phụ trách:** Có muốn xóa hoặc đổi tên nhánh `Long`/`long` trên GitHub để tránh xung đột hoa/thường khi clone/fetch trên Windows hay không.

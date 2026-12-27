# T196 — Chuẩn hóa SQL Hóa–Lý + VNHSGE, Kiểm chứng Khoa học, Bench Local & 4 Hình Vector Đa nền tảng

- **Trạng thái:** `done` *(hồ sơ bổ sung truy vết đầy đủ các commit `64134bc..2eb5824` theo `AGENTS.md §4`)*
- **Mục tiêu:** Đồng bộ kho mẫu đề ẩn danh (`VNHSGE` 16.910 + `data_hoa_ly/` 17 PDF), khóa kiểm chứng tất định (`SymPy` + `science_verifier`), đo benchmark local Ollama `mindclock-hoa-ly:v2` không đụng quota MindClock, và đồng bộ 4 hình tham số hóa (`pv_diagram`, `heating_curve`, `magnetic_loop`, `electrochem_cell`) trên Backend, Godot, Web PWA và Flutter App.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `27–28/12/2026`.
- **Chủ sở hữu/reviewer:** AI Agent + User review.
- **Phạm vi file:** `scripts/ingest_vnhsge.py`, `scripts/scan_hoa_ly_to_sql.py`, `scripts/build_hoa_ly_dataset.py`, `scripts/build_hoa_ly_expanded_sft.py`, `scripts/bench_local_vs_gemini.py`, `services/api/app/services/science_verifier.py`, `services/api/app/services/diagram_spec_service.py`, `services/api/app/services/question_generator.py`, `services/api/app/data/hoa_ly_pitfall_catalog.json`, `services/api/app/data/hoa_ly_verified_fewshots.json`, `services/api/tests/test_hoa_ly_science_verifier.py`, `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `apps/ios-pwa/src/components/QuestionDiagramCard.tsx`, `apps/ios-pwa/src/__tests__/t187CalmDiagrams.test.tsx`, `app/lib/ui/core/widgets/question_diagram_card.dart`, `app/lib/ui/features/guest_shell/views/morning_question_popup_dialog.dart`, `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`, `app/lib/domain/services/diagnostic_question_bank.dart`, `.gitignore`.
- **Liên quan:** `T195-unified-schedule-adaptive-loop-and-readable-ui`, nối tiếp sang `T197`, `T198`, `T199`.
- **Source refs đã đọc:** `AGENTS.md §3–§4`, `data/sources/registry.json`, `tasks/README.md`, `docs/00-start/01-hien-trang.md`, `docs/00-start/02-lo-trinh.md`.
- **Điểm tiếp tục:** Đã push toàn bộ code tới `2eb5824` trên `origin/main`; chuyển sang `T197-godot-rank-ledger-sync-and-wave-circuit`.

## Cổng trước coding
- [x] Đã đối chiếu quy tắc bản quyền `AGENTS.md §3` & `data/sources/registry.json` (`never_serve_verbatim = 1`, gitignore `/data_hoa_ly/` và `/data/research/raw/`).
- [x] Đã ghi nhận giới hạn phần cứng thật (`RTX 3050 6GB`) & giữ nguyên quota `GEMINI_API_KEY` của MindClock.
- [x] `spec.md`, `plan.md`, `tests.md` đã bổ sung đầy đủ truy vết AC ↔ TC ↔ SHA.

## Cổng kết thúc
- [x] Toàn bộ AC trong `spec.md` đạt và có bằng chứng commit/test thật.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` ghi đủ lệnh, kết quả, ngày `27–28/12/2026`.
- [x] `handoff.md` ghi rõ giới hạn còn lại (model 3B local không phát thẳng cho học sinh; chưa chạy đối chứng Gemini API key riêng; chưa deploy VPS).

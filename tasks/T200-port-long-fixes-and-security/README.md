# T200 — Port có chọn lọc các bản sửa & bảo mật từ nhánh `Long`/`long` lên `main`

- **Trạng thái:** `done`
- **Mục tiêu:** Đưa các bản sửa chất lượng, đề Tiếng Anh đã duyệt, hiển thị Toán/Hóa, preview local, bảo mật RPG/PvP và sửa đóng gói Docker `boss_balance_config.json` lên `main` mà không gây xung đột với kiến trúc PostgreSQL/Alembic `0022` và `T196–T199` / `T201–T207`.
- **Nguồn yêu cầu:** Yêu cầu người dùng rà soát hai nhánh `Long` (`d03fce97`) và `long` (`52f4b904`), chọn lọc ý tưởng tốt, hợp nhất lên `main`, kiểm thử đầy đủ và deploy VPS nếu đủ điều kiện an toàn (2026-12-28).
- **Chủ sở hữu/reviewer:** AI Worker / QuangDev.
- **Phạm vi file dự kiến:**
  - `services/api/app/data/boss_balance_config.json` (chuyển bản chuẩn từ `game_godot/data/`)
  - `services/api/app/services/boss_arena_service.py`, `scripts/build_godot_cafe.py`
  - `services/api/app/services/question_generator.py`
  - `services/api/app/services/npc_speech_text.py`, `gemini_service.py`, `npc_dialogue_enhancer.py`
  - `services/api/app/services/vnhsge_english_drafts.py`, `reviewed_english_pool.py`, `reviewed_english_sessions.py`
  - `services/api/app/services/rpg_battle_arena_service.py`
  - `services/api/app/config.py`, `services/api/app/schemas.py`, `services/api/app/routes/v1.py`
  - `scripts/local_cafe_preview.py`, `scripts/test_local_cafe_preview.py`
  - `apps/ios-pwa/nginx.conf`, `apps/ios-pwa/src/lib/apiClient.ts`, `apps/ios-pwa/src/components/AiPracticeAndTutorScreen.tsx`, `apps/ios-pwa/src/__tests__/t169.test.tsx`, `apps/ios-pwa/src/__tests__/t202EnglishCount.test.tsx`
  - `game_godot/scripts/cafe_main_controller.gd`, `cafe_state.gd`, `cafe_vector_term.gd`, `ui/vector_arrow.svg`, `ui/fonts/DejaVuSans.ttf`, `ui/fonts/DejaVuSans-LICENSE.txt`, tests tương ứng
  - `services/api/tests/test_t199_valid_options.py`, `test_npc_*.py`, `test_t149_*.py`, `test_t202_*.py`, `test_t138_*.py`, `test_rpg_stage1_stage2.py`, `test_t200_security_and_balance.py`
  - `docs/02-engineering/04-hop-dong-api.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `docs/03-quality/04-moi-truong-chay-thu.md`
- **Liên quan:** `T196`, `T197`, `T198`, `T199` trên `main`; nguồn tham chiếu `ca388d6`, `a98beca`, `54c064c`, `0a4cd50`.
- **Source refs đã đọc:** `AGENTS.md §1–§5`, diffs `ca388d6`, `a98beca`, `54c064c`, `0a4cd50`, `apps/ios-pwa/nginx.conf`, `scripts/build_godot_cafe.py`, `services/api/app/services/boss_arena_service.py`, `apps/ios-pwa/src/__tests__/t169.test.tsx`.
- **Điểm tiếp tục:** Triển khai lần lượt theo `plan.md`, chạy đầy đủ pytest / Godot headless + WebGL2 / PWA vitest + build / Flutter analyze, sau đó commit/push `main` và kiểm tra deploy VPS `100.127.204.9`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật hoặc ghi quyết định (không merge mù `long`; loại bỏ duplicate `EvolvingFirestoreDoc` narrative/balance/journal và `NGU_VAN` `ESSAY_MODE`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ phần chưa đạt (1 fail pre-existing `test_t149_corpus_analyzer` ngoài phạm vi T200).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

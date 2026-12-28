# Kế hoạch thực hiện — T200

## Điểm bắt đầu

`main` tại `0de057b19a9c1507772dbf25ec352e7a952aedf8` (đồng bộ `origin/main`). Hai ref kiểm tra `refs/inspect/branch_upper_L` (`d03fce97`) và `refs/inspect/branch_lower_l` (`52f4b904`) đã sẵn sàng.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Chuyển chuẩn `boss_balance_config.json` vào `services/api/app/data/`, cập nhật `boss_arena_service.py` và `scripts/build_godot_cafe.py` | API đọc config nội bộ, build script sync sang Godot | [x] |
| 2 | Port `ca388d6` (negative-sign fix, `validate_displayed_mcq_options`, `422 AMBIGUOUS_OPTIONS`, Godot `has_safe_mcq_options`, `local_cafe_preview.py` + tests) | Tests backend & preview pass | [x] |
| 3 | Port `a98beca` (`npc_speech_text.py`, bỏ clips ở `gemini_service.py`/`npc_dialogue_enhancer.py`, subject-scoped `_TOPIC_GUIDES`, Oxyz box, `cafe_vector_term.gd` + `vector_arrow.svg` + `DejaVuSans.ttf` + giữ font targets `main`, starter focus colors, `nginx.conf` no-cache cho unhashed Godot Web assets) | Tests NPC/TTS/font/Oxyz pass | [x] |
| 4 | Port `54c064c` (`vnhsge_english_drafts.py`, `reviewed_english_pool.py`, `reviewed_english_sessions.py`, guards `v1.py`/`schemas.py`/`question_generator.py`, backup `contextPassageVi >= 40`, PWA `examEndsAt` + `vne1_*` + tests) | Tests T202 pass | [x] |
| 5 | Port `0a4cd50` (hardened: redaction Raid/PvP theo status, membership `_api_error(403, ...)`, `cafe_ranked_enabled=False`, accuracy-primary Team PvP scoring + `server_elapsed` strict), cập nhật `test_t138_*`, `test_rpg_stage1_stage2.py`, thêm `test_t200_security_and_balance.py` | Tests RPG/PvP/security pass | [x] |
| 6 | Cập nhật docs (`04-hop-dong-api.md`, `06-ai-va-cham-bai.md`, `04-moi-truong-chay-thu.md`) và sửa `t169.test.tsx:293` (cập nhật theo commit `4b5966f` đã bỏ nút `Cài đặt` trùng) | Docs/checks sạch | [x] |
| 7 | Chạy toàn bộ pytest, Godot headless + WebGL2 + gzip, PWA vitest + tsc + vite build, Flutter analyze, check scripts | Đã chạy; 1 lỗi pre-existing `test_t149_corpus_analyzer` ngoài phạm vi T200 | [x] |
| 8 | Commit/push `T200` lên `origin/main`, kiểm tra `git ls-remote`, deploy VPS `dell` (`100.127.204.9`) + smoke test | Push `1a9b2fb` + live VPS verified | [x] |

## Rủi ro và đường lui

- Xung đột ở `cafe_main_controller.gd` hoặc `v1.py`: ghép thủ công tối thiểu, không ghi đè thay đổi `T196–T199` / `T201–T207`.
- Nếu test hoặc SSH VPS gặp blocker: không chạm production, giữ báo cáo trung thực kèm lệnh deploy sẵn sàng.
- Không gọi Gemini live API; không xóa branch `Long`/`long` trên remote.

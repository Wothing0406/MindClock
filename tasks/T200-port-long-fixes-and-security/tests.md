# Kế hoạch và kết quả kiểm thử — T200

| ID | Liên kết AC | Kịch bản/đầu vào | Kết quả mong đợi | Cách chạy/môi trường | Kết quả thực/ngày |
| --- | --- | --- | --- | --- | --- |
| TC-01 | AC-01 | Text âm `-2.71 V`, option trùng `2.71 V`/`2,710 V`, Godot `has_safe_mcq_options` | Giữ dấu âm, API trả `422 AMBIGUOUS_OPTIONS`, Godot bỏ qua câu trùng | pytest `test_t199_valid_options.py` + Godot `test_t199_safe_options.gd` | PASS (2026-12-28) · `T199_SAFE_OPTIONS_PASS` |
| TC-02 | AC-02 | NPC reply >280/>800 ký tự, câu hỏi môn khác & hình hộp Oxyz, font Hóa/vectơ, subtitle mismatch fallback | Không cắt text, TTS trả `fallback_text_only`, Oxyz hướng dẫn đúng, Godot không lỗi font | pytest `test_npc_*.py`, `test_t149_*` + Godot `test_npc_chemistry_font.gd`, `test_npc_geometry_reply.gd` | PASS phần NPC/TTS/font/Oxyz; `NPC_CHEMISTRY_FONT_PASS`, `NPC_GEOMETRY_REPLY_PASS` (2026-12-28). Lỗi pre-existing ngoài phạm vi: `test_t149_corpus_analyzer_raw_and_fallback_never_leak_verbatim` (`distilled_17k_blueprint` != `blueprint_fallback`) |
| TC-03 | AC-03 | Kiểm tra cấu hình `apps/ios-pwa/nginx.conf` + headers live VPS sau deploy | 7 file unhashed Godot Web đều có `no-cache, must-revalidate` | inspect `nginx.conf` + `curl -sSI http://127.0.0.1:18088/godot-cafe/...` | PASS (2026-12-28) — cả 8 file (`index.html`, `index.pck`, `index.pck.gz`, `index.js`, `index.js.gz`, `index.wasm`, `index.wasm.gz`, `index.audio.worklet.js`) trả `200 OK` + `Cache-Control: no-cache, must-revalidate` |
| TC-04 | AC-04 | `TIENG_ANH > 28`, `vnhsge_draft`, reviewed sessions, PWA `examEndsAt`/`vne1_*` | `409 REVIEWED_EXAM_NOT_READY`, `422 QUESTION_NOT_APPROVED`, PWA tests xanh | pytest `test_t202_*.py` (sau fix validator `ExamGenerateRequest`: 9/9 passed) + `vitest` | PASS (2026-12-28) |
| TC-05 | AC-05 | Raid/PvP `to_wire()` khi `LOBBY`/`IN_BATTLE`/`IN_PROGRESS`, user ngoài phòng, scoring accuracy + `server_elapsed`, bot `_speed_points`, `statements[].text` | Ẩn toàn bộ đáp án, giữ `key`/`text`/`textVi`, `403 NOT_IN_ROOM`/`NOT_IN_MATCH`, client `elapsedMs` bị bỏ qua | pytest `test_rpg_stage1_stage2.py`, `test_t138_*`, `test_t200_*` (không override env) | PASS 11/11 + 3/3 `test_migration_0022_rank_sync.py` = 14/14 PASS (2026-12-28) |
| TC-06 | AC-06 | Load `boss_balance_config.json` từ `services/api/app/data/` và đối chiếu byte-for-byte với `game_godot/data/` | File tồn tại, khớp SHA-256, được đọc đúng | pytest `test_t200_*` | PASS (2026-12-28) |
| TC-07 | AC-07 | Preview bridge host/origin lạ, method lạ, health/whitelist routes | Chặn host/origin lạ, chỉ forward route cho phép | `py scripts/test_local_cafe_preview.py` | PASS 6/6 (2026-12-28) |
| TC-08 | Tích hợp | Hồi quy toàn stack + check scripts | `test_migration_0022_rank_sync.py`, `test_hoa_ly_science_verifier.py`, `test_t136_*`, Godot export + gzip, PWA vitest + tsc + vite build, `flutter analyze --no-pub`, `check_docs_links.py`, `check_task_records.py` | Local Windows | Sau fix `Settings` kwargs (vòng 4): 4 file sửa pass 14/14 không cần override env; 13 file còn lại pass 74/75 (tổng 88/89, 1 fail pre-existing `test_t149_corpus_analyzer_raw_and_fallback_never_leak_verbatim`); Godot `GODOT_HEADLESS_TEST_PASS`, `T199_SAFE_OPTIONS_PASS`, `NPC_CHEMISTRY_FONT_PASS`, `NPC_GEOMETRY_REPLY_PASS`; PWA vitest 13/13 (38/38) + `tsc -b` + `vite build` PASS; Flutter analyze `No issues found!`; `check_task_records.py` OK (2026-12-28) |

## Cổng theo rủi ro

- Auth/dữ liệu: test A/B cho Raid/PvP room/match membership, reviewed English session owner check.
- AI: giữ mock mode, không tiêu tốn `GEMINI_API_KEY`.
- Điểm/thi đấu: accuracy-primary, server elapsed strict, `cafe_ranked_enabled=False`.
- Đóng gói/deploy: `boss_balance_config.json` nằm trong `services/api/app/data/`; kiểm chứng SSH/health/alembic/headers sau deploy.

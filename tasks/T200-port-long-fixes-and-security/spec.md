# Đặc tả nhiệm vụ — T200

## Vấn đề và kết quả mong muốn

Hai nhánh từ xa `Long` (`d03fce97`) và `long` (`52f4b904`) chứa các bản sửa hữu ích (giữ dấu âm MCQ, chống cắt thoại NPC, font Hóa/vectơ, cache header Godot Web, quy trình đề Tiếng Anh 40 câu đã duyệt, che đáp án Raid/PvP, kiểm tra thành viên phòng, preview local) nhưng đồng thời bị lệch kiến trúc so với `main` (`0de057b1`) vì thêm luồng narrative/Elo/balance trùng lặp trên `EvolvingFirestoreDoc`. Nếu merge mù sẽ tạo 8 xung đột và nhân đôi nguồn sự thật với PostgreSQL/Alembic `0022`.

Sau task T200, `main` giữ nguyên kiến trúc chuẩn và tích hợp toàn bộ bản sửa an toàn + sửa lỗi đóng gói Docker `boss_balance_config.json`.

## Phạm vi

- **Trong phạm vi:**
  - `ca388d6`: sửa `sanitize_student_ui_text` giữ dấu âm, `validate_displayed_mcq_options`, `422 AMBIGUOUS_OPTIONS`, Godot `has_safe_mcq_options`, `scripts/local_cafe_preview.py` + test.
  - `a98beca`: `npc_speech_text.py`, bỏ cắt chuỗi reply/hint trong `gemini_service.py` và `npc_dialogue_enhancer.py`, scope `_TOPIC_GUIDES` theo môn + hướng dẫn hình hộp Oxyz, `cafe_vector_term.gd` + `vector_arrow.svg` + `DejaVuSans.ttf` (giữ chuỗi fallback font của `main` với `NotoSansMath-Regular.ttf` đầu tiên rồi mới nối `DejaVuSans.ttf`), màu focus chip starter.
  - `a98beca` mở rộng: `apps/ios-pwa/nginx.conf` đặt `Cache-Control: no-cache, must-revalidate` cho `index.pck`, `index.pck.gz`, `index.js`, `index.js.gz`, `index.wasm`, `index.wasm.gz`, `index.audio.worklet.js`.
  - `54c064c`: `vnhsge_english_drafts.py`, `reviewed_english_pool.py`, `reviewed_english_sessions.py`, guard `TIENG_ANH > 28` fail-closed (`409 REVIEWED_EXAM_NOT_READY`), chặn `vnhsge_draft` (`422 QUESTION_NOT_APPROVED`), PWA `examEndsAt` + `vne1_*`; cộng kiểm tra `len(cand_backup.get("contextPassageVi", "")) >= 40` cho backup `TIENG_ANH`.
  - `0a4cd50` (đã harden): `BossRaidSession.to_wire()` và `TeamPvpSession.to_wire()` che toàn bộ đáp án (`correctIndex`, `shortAnswer`, `optionDiagnosticsVi`, `statements[].isTrue`) khi `status not in {'VICTORY', 'DEFEAT'}` / `status != 'FINISHED'`; kiểm tra membership `get_raid_room_state` / `get_team_pvp_match_state` bằng `_api_error(403, 'NOT_IN_ROOM', ...)` / `'NOT_IN_MATCH'`; `cafe_ranked_enabled: bool = False`; scoring Team PvP ưu tiên độ chính xác + `min_read_ms` chỉ tin `server_elapsed`.
  - Docker packaging: đặt bản chuẩn `services/api/app/data/boss_balance_config.json`, `boss_arena_service.py` đọc từ đó, `scripts/build_godot_cafe.py` đồng bộ sang `game_godot/data/boss_balance_config.json`.
  - Sửa lỗi locator `Cài đặt` ở `apps/ios-pwa/src/__tests__/t169.test.tsx:293` nếu chỉ do lệch text/selector thật.
- **Ngoài phạm vi:**
  - `cafe_narrative.py`, `cafe_balance.py`, `game_balance_config.json`, `routes/cafe_narrative.py`, rewrite push loop `main.py`, `cafe_chapter.gd`, `cafe_journal.gd`, UI `CafeJournal`, `TIN_HOC_UNG_DUNG` bypass, `NGU_VAN` `ESSAY_MODE`, xóa branch `Long`/`long` trên GitHub.
  - Không gọi Gemini API live tốn quota.
- **Dữ liệu/role/quyền liên quan:** Kiểm tra membership phòng Raid/PvP (403 `NOT_IN_ROOM`/`NOT_IN_MATCH`), chặn draft chưa duyệt (422 `QUESTION_NOT_APPROVED`), fail-closed đề Tiếng Anh >28 câu (409/401), giữ `cafe_ranked_enabled=False`.
- **Tài liệu chuẩn:** `docs/02-engineering/04-hop-dong-api.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `docs/03-quality/04-moi-truong-chay-thu.md`.

## Yêu cầu kiểm chứng được

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-01 | Làm sạch text có số âm hoặc 4 phương án MCQ trùng/rỗng | Giữ nguyên dấu âm, từ chối trùng/rỗng bằng `422 AMBIGUOUS_OPTIONS`; Godot bỏ qua câu không an toàn | TC-01 |
| AC-02 | NPC tạo reply/hint/vietsub và TTS vượt ngưỡng 280/800 ký tự | Không cắt chữ; không sinh WAV cắt cụt (trả `fallback_text_only`); `_TOPIC_GUIDES` lọc theo môn; hướng dẫn hình hộp Oxyz đúng; font Hóa/vectơ đủ fallback | TC-02 |
| AC-03 | Phục vụ bundle Godot Web không hash qua Nginx | Trả `Cache-Control: no-cache, must-revalidate` cho `index.html`, `index.pck(.gz)`, `index.js(.gz)`, `index.wasm(.gz)`, `index.audio.worklet.js` | TC-03 |
| AC-04 | Yêu cầu đề Tiếng Anh >28 câu hoặc nộp câu `vnhsge_draft` | Fail-closed `409 REVIEWED_EXAM_NOT_READY` (hoặc `401` guest), `422 QUESTION_NOT_APPROVED` cho draft; backup `TIENG_ANH` lọc `contextPassageVi >= 40`; PWA dùng `examEndsAt` và xử lý `vne1_*` không fallback local | TC-04 |
| AC-05 | Gọi trạng thái Raid/PvP khi chưa kết thúc hoặc không thuộc phòng | Che toàn bộ đáp án (`solution`, `correctIndex`, `shortAnswer`, `optionDiagnosticsVi`, `statements[].isTrue`); trả `_api_error(403, 'NOT_IN_ROOM'|'NOT_IN_MATCH')`; scoring PvP ưu tiên accuracy, `min_read_ms` chỉ dùng `server_elapsed` | TC-05 |
| AC-06 | API chạy độc lập trong container Docker (không có `game_godot/`) | `boss_arena_service.py` đọc `services/api/app/data/boss_balance_config.json`; `build_godot_cafe.py` sync sang `game_godot/data/` | TC-06 |
| AC-07 | Bridge local `scripts/local_cafe_preview.py` | Chỉ bind loopback, chặn host/origin lạ, chỉ forward whitelist routes | TC-07 |

## Hợp đồng và trường hợp biên

- `POST /v1/exams/generate-practice`: nhận `questionCount <= 40` chỉ cho `TIENG_ANH`/`ENGLISH`; môn khác max 28; `TIENG_ANH > 28` cần `pacingScope == 'full_year'` và đủ câu đã duyệt.
- `GET /v1/cafe/raid/rooms/{id}` và `GET /v1/cafe/team-pvp/matches/{id}`: user ngoài phòng nhận `403 NOT_IN_ROOM`/`NOT_IN_MATCH` theo format lỗi chuẩn API.
- `BossRaidSession.to_wire()` khi `status not in {'VICTORY', 'DEFEAT'}` và `include_solutions=False`, cùng `TeamPvpSession.to_wire()` khi `status != 'FINISHED'`: xóa trường đáp án trên cả `LOBBY`, `IN_BATTLE`, `IN_PROGRESS`.
- `TeamPvpSession` ranked flag mặc định tắt bởi `settings.cafe_ranked_enabled = False`.

## Quyết định/mâu thuẫn

- Không dùng `min(server_elapsed, client_elapsed)` từ `0a4cd50` vì client có thể gửi số lớn hoặc 0 giả tạo; chỉ dùng `server_elapsed` đo trên server cho `min_read_ms` và `speed_points`.
- Không port `NGU_VAN` `ESSAY_MODE` vì làm hỏng trải nghiệm Boss Ngữ văn hiện tại trên `main`.
- Giữ nguyên `NotoSansMath-Regular.ttf` làm fallback đầu tiên trong `cafe_main_controller.gd`, nối thêm `DejaVuSans.ttf` sau `KaTeX_AMS-Regular.ttf`.
- Giữ nguyên `Long` và `long` trên GitHub làm bản sao lưu cho tới khi người dùng xác nhận.

# T149 — Tái Thiết Kế Toàn Diện THPT v3, Pipeline ~17k VNHSGE, Bộ Đề Chuyển & NPC TTS/Voice + Vietsub

- **Trạng thái:** `done`
- **Mục tiêu:** Hoàn thiện bộ tài liệu chiến lược 5 bước + Spec R1–R4 + Truy vết `docs/`/`tasks/`, đồng thời triển khai pipeline phân tích ~17.054 câu VNHSGE (`neverServeVerbatim = True`), tổng hợp Lỗi sai & Ưu điểm từng môn, tái cấu trúc Luyện đề thành "Bộ đề chuyển" có chống khoanh lụi/đồng hồ QĐ 764/Delta tiến bộ, và hệ thống NPC TTS/Voice thật + Vietsub chạy end-to-end qua `services/api/`, `game_godot/`, `app/`.
- **Nguồn yêu cầu:** Yêu cầu tái thiết kế toàn diện MindClock cho học sinh THPT Việt Nam (lớp 10–12, ôn thi THPT QĐ 764 & ĐGNL), `2026-12-08`.
- **Chủ sở hữu/reviewer:** Multi-Agent Team (`M1 Docs/Tasks`, `M2 FastAPI`, `M3 Godot 4.3`, `M4 Flutter/Android`, Gate 1/2 Verification).
- **Phạm vi file dự kiến:**
  - `M1`: `docs/00-start/10-tai-thiet-ke-toan-dien-thpt-v3.md`, `docs/README.md`, `docs/00-start/01-hien-trang.md`, `docs/01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md`, `docs/02-engineering/05-ngan-hang-cau-hoi.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `docs/03-quality/03-truy-vet-yeu-cau.md`, `docs/04-game/06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md`, `tasks/T149-redesign-thpt-pipeline-and-npc-voice/*`
  - `M2`: `services/api/app/services/{vnhsge_corpus_analyzer,learning_profile_service,question_generator,speech_service,gemini_service}.py`, `services/api/app/schemas.py`, `services/api/app/routes/v1.py`, `services/api/tests/{test_reply_speech,test_t149_vnhsge_pipeline_and_npc_tts,test_t149_challenger_regressions}.py`
  - `M3`: `game_godot/scripts/{cafe_state,cafe_main_controller}.gd`, `game_godot/tests/test_cafe_headless.gd` (+ export sync `scripts/build_godot_cafe.py`)
  - `M4`: `app/android/app/src/main/kotlin/com/mindclock/app/StudySpeechBridgeHandler.kt`, `app/lib/domain/{models/cafe_npc_models,models/learning_progress_models,services/diagnostic_question_bank}.dart`, `app/lib/data/repositories/remote_cafe_npc_gateway.dart`, `app/lib/ui/features/cafe/views/{godot_cafe_fullscreen_host,cafe_npc_dialogue_sheet,cafe_playable_canvas,cafe_hub_screen,cafe_landscape_game_screen}.dart`, `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`, `app/test/t149_practice_transition_and_npc_tts_test.dart`
- **Liên quan:** `T132`, `T136`, `T137`, `T142`, `T146`, `T147`, `T148`
- **Source refs đã đọc:** `AGENTS.md §1–5`, `docs/README.md`, `docs/00-start/01-hien-trang.md`, `docs/01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md`, `docs/02-engineering/05-ngan-hang-cau-hoi.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `docs/03-quality/03-truy-vet-yeu-cau.md`, `docs/04-game/06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md`, `data/sources/registry.json`, `data/research/research-manifest.json`, `services/api/app/services/cafe_npc_catalog.py`, `services/api/app/services/speech_service.py`, `app/lib/ui/features/guest_shell/views/diagnostic_practice_sheet.dart`, `.agents/skills/vietnamese-education-copy/SKILL.md`.
- **Điểm tiếp tục:** Toàn bộ cổng `M1–M4` và Gate 1/2 đã đạt; sẵn sàng commit/push theo quy trình khi hoàn tất rà diff, sau đó chạy kiểm tra thiết bị Android thật cho luồng NPC TTS/Voice (`StudySpeechBridgeHandler`) & chạy `:app:testDebugUnitTest` ngoài vùng cache `.local-sdk` đang bị khóa trên Windows.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và cập nhật quyết định (`Unity 2D URP` → `Godot 4.3`, gỡ `Dừng khẩn cấp` ở báo thức thử thách theo `T148`, khớp 1:1 bảng `voiceProfile` với `speech_service.py:31-46`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể với ánh xạ `AC-T149-01..08 ↔ TC-T149-01..08`.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt (`AC-T149-01..08` đã kiểm chứng qua `M1–M4` & Gate 1/2).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường đầy đủ cho cả `M1–M4` (kèm ghi nhận trung thực giới hạn pre-existing/môi trường).
- [x] Docs chuẩn/API/schema được cập nhật đồng bộ với hành vi mới.
- [x] `handoff.md` nêu cách kiểm tra, giới hạn còn lại và điểm tiếp tục chính xác.

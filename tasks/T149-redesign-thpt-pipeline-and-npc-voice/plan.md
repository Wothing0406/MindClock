# Kế hoạch thực hiện T149

## Điểm bắt đầu

- Code & tài liệu nền: `T148` (`done`), `T147` (`done`), `T146` (`done`), `T142` (`done`), `T137` (`done`), `T136` (`done`), `T132` (`done`).
- Môi trường kiểm chứng: `services/api/.venv/Scripts/python.exe -m pytest`, `Flutter 3.50.0 / Dart 3.14.0`, `.local-sdk/godot/Godot_v4.3-stable_win64_console.exe`, `python scripts/check_docs_links.py`, `python scripts/check_task_records.py`.

## Các bước nhỏ

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 (M1) | Soạn `docs/00-start/10-tai-thiet-ke-toan-dien-thpt-v3.md`, cập nhật `docs/README.md`, `01-hien-trang.md`, `14-...` (khớp 1:1 `voiceProfile` trong `speech_service.py`), `05-...`, `06-...`, `03-...`, `06-cafe-pixel-2d...` và tạo `tasks/T149-.../` | `check_task_records.py` & `check_docs_links.py` 0 lỗi trong `docs/` & `tasks/` | [x] |
| 2 (M2) | Triển khai `vnhsge_corpus_analyzer.py`, `learning_profile_service.py`, mở rộng `question_generator.py`, `speech_service.py`, `gemini_service.py`, `schemas.py`, `routes/v1.py`, sửa `test_reply_speech.py` & viết `test_t149_vnhsge_pipeline_and_npc_tts.py`, `test_t149_challenger_regressions.py` | `pytest` pass 100% (`46/46` targeted suite) | [x] |
| 3 (M3) | Nâng cấp `game_godot/scripts/{cafe_state,cafe_main_controller}.gd`, `test_cafe_headless.gd` (RIFF chunk WAV parser, mutual exclusion, Vietsub sync, chống blip đè TTS) + chạy `build_godot_cafe.py` | `GODOT_HEADLESS_TEST_PASS` & `GODOT_WEB_EXPORT_READY` (`43.37 MB`) | [x] |
| 4 (M4) | Sửa bridge `'wav'` + guard `850 KB` ở `StudySpeechBridgeHandler.kt` & `godot_cafe_fullscreen_host.dart`; nối `CafeNpcDialogueDialog` TTS+cleanup; tái cấu trúc `DiagnosticPracticeSheet` ("Bộ đề chuyển", đồng hồ QĐ 764, chống khoanh lụi, `effectivenessDelta`) + `t149_*.dart` | `flutter analyze --no-pub` (`0 issues`) & `flutter test` (`30/30` trên 12 suite + `3/3` unit selectable `t135..t137`) | [x] |
| 5 (Gate) | Vá Gate 1/2 (`masteryPercent`, `DELETE /v1/me` purge, `blurCount`, `guest_tts_buckets` pruning, odd-byte PCM16, odd-chunk `validate_wav`, online stripped-solution `timedExam` + `trueFalseChoices` + `_pendingFastOptionIndex`), cập nhật `01-hien-trang.md`, `tests.md`, `worklog.md`, `handoff.md` và chạy lại link/task checks | Toàn bộ `AC-T149-01..08` đạt kiểm chứng, 0 lỗi link/task | [x] |

## Rủi ro và đường lui

- **Rủi ro thiếu thư mục raw `VNHSGE` trong Docker/CI:** `vnhsge_corpus_analyzer.py` dùng fallback tất định từ `vnhsge_blueprint_index.json` + `research-manifest.json`, giữ nguyên cấu trúc schema trả về.
- **Rủi ro audio WAV lớn vượt giới hạn `1 MB` Android Binder IPC:** `godot_cafe_fullscreen_host.dart` chặn ngưỡng `850 KB` và tự động chuyển sang `'speak'` cục bộ kèm Vietsub, không crash app.
- **Rủi ro phá tương thích test Luyện đề cũ (`t133`, `t136`):** Lần chạm nhanh `< 2500ms` đầu tiên ở mode thường chỉ audit nhẹ; chỉ bật micro-checkpoint chặn khi `>= 2` lần nhanh liên tiếp hoặc ở `timed_transition`.

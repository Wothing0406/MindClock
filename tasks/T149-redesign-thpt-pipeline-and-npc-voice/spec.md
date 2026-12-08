# Đặc tả nhiệm vụ T149 — Tái Thiết Kế Toàn Diện THPT v3, Pipeline ~17k VNHSGE, Bộ Đề Chuyển & NPC TTS/Voice + Vietsub

## Vấn đề và kết quả mong muốn

- **Hiện trạng trước `T149`:**
  1. Tài liệu v2 (`14-...`, `06-...`) vẫn còn một số tham chiếu `Unity 2D URP` và `Dừng khẩn cấp` chưa đồng bộ với mã thực `Godot 4.3` (`game_godot/`) và `T148`; chưa có tài liệu chiến lược 5 bước (Chẩn đoán, 6 điểm chạm, Bản sắc MindClock, Đo hiệu quả North Star, Kiến trúc Multi-Agent, Red-Team) và chuyển trọng tâm từ báo thức 05:30 sang lịch học cá nhân/tuần/nhóm + Cafe 2D sáng sủa + Đấu trường hậu phiên.
  2. Chưa có runtime analyzer cho ~17.054 câu `VNHSGE` (`local_research_only`, `neverServeVerbatim=True`) và chưa tổng hợp cả **Lỗi sai lẫn Ưu điểm từng môn** từ lịch sử học + lịch sử hỏi NPC (`/v1/cafe/npc/ask`) để sinh **"Bộ đề chuyển"** trên `DiagnosticPracticeSheet` có đồng hồ QĐ 764, chống khoanh lụi (`elapsedMs < 2500ms`) và đo `effectivenessDelta`.
  3. Hệ thống NPC TTS/Voice gặp lỗi bridge Android (`'wavBase64'` vs `'wav'`), `ask-guest` trả `audioWavBase64: None`, `speech_service` dùng cứng `'Kore'` thay vì profile riêng từng NPC, Godot phát tiếng blip đè giọng thật và chưa giải mã chuẩn RIFF subchunk trên Web/Desktop, Flutter `CafeNpcDialogueDialog` chưa bật `includeAudio: true` và chưa tự dọn tiếng khi `dispose()`.
- **Kết quả mong muốn sau `T149`:**
  - Học sinh THPT nhìn vào MindClock biết ngay **học được gì** (lấp lỗ hổng + giữ ưu điểm + nâng điểm QĐ 764) và **làm gì** (lịch tuần/nhóm → 1 câu làm nóng → Cafe 2D chống xao nhãng + hỏi 10+ NPC Voice/Vietsub → Bộ đề chuyển hoặc Đấu trường Boss/Solo ELO), đồng thời thấy rõ `effectivenessDelta` thực tế.

## Phạm vi

- **Trong phạm vi (`M1–M4`):**
  - `M1`: Bộ tài liệu chiến lược 5 bước (`docs/00-start/10-tai-thiet-ke-toan-dien-thpt-v3.md`), cập nhật `docs/README.md`, `01-hien-trang.md`, `14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md`, `05-ngan-hang-cau-hoi.md`, `06-ai-va-cham-bai.md`, `03-truy-vet-yeu-cau.md`, `06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md` và thư mục `tasks/T149-redesign-thpt-pipeline-and-npc-voice/`.
  - `M2`: `vnhsge_corpus_analyzer.py`, `learning_profile_service.py`, mở rộng `question_generator.py`, `speech_service.py`, `gemini_service.py`, `schemas.py`, `routes/v1.py`, `pytest` (`test_t149_*`, `test_reply_speech.py`).
  - `M3`: `cafe_state.gd`, `cafe_main_controller.gd`, `test_cafe_headless.gd` + export sync `scripts/build_godot_cafe.py`.
  - `M4`: `StudySpeechBridgeHandler.kt`, `godot_cafe_fullscreen_host.dart`, `cafe_npc_models.dart`, `remote_cafe_npc_gateway.dart`, `cafe_npc_dialogue_sheet.dart`, `learning_progress_models.dart`, `diagnostic_question_bank.dart`, `diagnostic_practice_sheet.dart`, `t149_practice_transition_and_npc_tts_test.dart`.
- **Ngoài phạm vi:** Không dựng web client thay Flutter Android; không bật Ranked PvP production trước cổng cân bằng/2–4 máy thật; không phát tán raw corpus `VNHSGE` ra client.
- **Dữ liệu/role/quyền liên quan:** `GET /v1/learning/subject-profile` bắt buộc JWT xác minh `User.id` (owner isolation); `user_learning_profiles` ghim `doc_id = f"{user_id}_{subject_code}"` (`<= 75` ký tự); `ask-guest` giới hạn TTS `<= 280` ký tự + rate-limit IP.
- **Tài liệu chuẩn:** `AGENTS.md §2–5`, `docs/00-start/10-tai-thiet-ke-toan-dien-thpt-v3.md`, `docs/01-product/14-tai-cau-truc-cafe-2d-va-popup-bao-thuc.md`, `docs/02-engineering/05-ngan-hang-cau-hoi.md`, `docs/02-engineering/06-ai-va-cham-bai.md`, `docs/04-game/06-cafe-pixel-2d-boss-pvp-va-unity-gdd.md`, `docs/03-quality/03-truy-vet-yeu-cau.md`.

## Yêu cầu kiểm chứng được (`AC-T149-01..08 ↔ TC-T149-01..08`)

| ID | Điều kiện | Hành vi hệ thống phải làm | Bằng chứng/test |
| --- | --- | --- | --- |
| AC-T149-01 | Kiểm tra bộ tài liệu chiến lược & đồng bộ `docs/` / `tasks/` (`R1–R4`) | `10-tai-thiet-ke-toan-dien-thpt-v3.md` có đủ 5 bước, 6 điểm chạm, 3 cơ chế, kịch bản 60s lớp 12, Core Loop, Bản sắc, 7 Bất biến, North Star Metric, Multi-Agent Data Contract, Red-Team 3 exploits; `14-...` & `06-...` đồng bộ `Godot 4.3` & `T148`; mọi link & hồ sơ task hợp lệ | TC-T149-01 |
| AC-T149-02 | Gọi `analyze_vnhsge_corpus` / `GET /v1/exams/corpus-insights` (có raw local hoặc fallback không có raw) | Chuẩn hóa phân bố chủ đề/độ khó/diagram/từ khóa khái niệm từ ~17.054 mục VNHSGE (tự chứa trong `services/api/`), giữ `neverServeVerbatim = true` và tuyệt đối không lộ `Question`/`Choice`/`Explanation` nguyên văn | TC-T149-02 |
| AC-T149-03 | Học sinh hỏi NPC (`/v1/cafe/npc/ask`) và làm bài luyện đề (`grade-and-review`) | `learning_profile_service` ghi nhận cả `weakTopics`, `strongTopics`, `npcAskedTopics` vào `user_learning_profiles` (`{uuid}_{subject_code}` <= 96 ký tự) và trả qua `GET /v1/learning/subject-profile` đúng owner từ JWT | TC-T149-03 |
| AC-T149-04 | Sinh Bộ đề chuyển (`POST /v1/exams/generate` hoặc `/v1/exams/generate-practice` với `adaptiveMode="transition"`) | Hợp nhất `learning_profile` (~60% `weakTopics`+`npcAskedTopics`, ~40% `strongTopics`+tuần hiện tại) và `corpus-insights`; trả `transitionExamMeta` chuẩn QĐ 764 (90/120/50p hoặc tỷ lệ thuận), ẩn đáp án sẵn khi `timedExam=true`, giữ tương thích key cũ | TC-T149-04 |
| AC-T149-05 | Nộp bài `POST /v1/exams/grade-and-review` có `elapsedMs < 2500ms` & `blurCount` | Lần chạm nhanh đầu tiên chỉ audit nhẹ; `>= 2` lần nhanh liên tiếp hoặc ở `timed_transition` bật micro-checkpoint hỏi 1 bước công thức/lý do; backend trả `antiGuessingAudit` + `effectivenessDelta` và không trừ EXP/chuỗi hay quy chụp gian lận đơn phương | TC-T149-05 |
| AC-T149-06 | Gọi NPC chuyên môn hỏi bài (`POST /v1/cafe/npc/ask` & `ask-guest`, `includeAudio=true`) | Map `NPC_TTS_VOICE_PROFILES` vào `GEMINI_PREBUILT_VOICES`, đóng gói PCM16 sang WAV header `RIFF`, trả `vietsubSegments`, `ttsVoice`, `ttsStatus`; `ask-guest` cắt gọn TTS `<= 280` ký tự + rate-limit và fallback sạch về `fallback_text_only` khi quá quota/lỗi | TC-T149-06 |
| AC-T149-07 | Phát giọng NPC + Vietsub trong `game_godot/` (`cafe_state.gd`, `cafe_main_controller.gd`) | `parse_wav_bytes_to_stream` duyệt chuẩn RIFF subchunks (`fmt `, `data`, kể cả có `JUNK`/`LIST`); loại trừ phát kép (Web/Desktop dùng `_npc_tts_player`, Android Bridge ủy quyền hoàn toàn qua `npcSpeakVi`); không phát blip đè giọng TTS | TC-T149-07 |
| AC-T149-08 | Mở `CafeNpcDialogueDialog` & `DiagnosticPracticeSheet` trong `app/` (`Flutter + Kotlin`) | Bridge Flutter↔Kotlin dùng key `'wav'` với ngưỡng Binder IPC `<= 850 KB` (lớn hơn rơi về `'speak'`); `CafeNpcDialogueDialog` bật `includeAudio: true` và dừng giọng khi `dispose()`; `DiagnosticPracticeSheet` hỗ trợ Bộ đề chuyển bấm giờ, chống khoanh lụi tương thích `t133`/`t136`, hiển thị `effectivenessDelta` | TC-T149-08 |

## Hợp đồng và trường hợp biên

- **Offline / Timeout / Quota:** Khi TTS offline, lỗi API hoặc `/v1/cafe/npc/ask-guest` vượt ngưỡng `280` ký tự / rate-limit, luôn trả đầy đủ `replyTextVi` + `vietsubSegments` và `ttsStatus = "fallback_text_only"` (`audioWavBase64 = None`), không treo UI hay scene Godot.
- **Android Binder IPC `850 KB`:** `godot_cafe_fullscreen_host.dart` kiểm tra `wavBytes.lengthInBytes > 850 * 1024`; nếu vượt ngưỡng thì fallback về `'speak'` với `textVi` để tránh `TransactionTooLargeException`.
- **Anti-Guessing tương thích `t133`/`t136`:** Lần chạm nhanh `< 2500ms` đầu tiên ở mode thường chỉ ghi audit (`guessingAuditFlagged = true`), không chặn card phản hồi ngay; micro-checkpoint chỉ chặn khi `consecutiveFastTapCount >= 2` hoặc `examMode == 'timed_transition'`.
- **Bảo mật & Quyền riêng tư:** Không commit hoặc phục vụ nguyên văn `VNHSGE` (`neverServeVerbatim = True`), không lưu ảnh bài làm, không gửi Gemini API key tới client.

## Quyết định/mâu thuẫn

- **Đối soát engine 2D & T148:** Tài liệu v2 cũ (`14-...`, `06-...`) từng ghi `Unity 2D URP` và `Dừng khẩn cấp` ở báo thức thử thách. Quyết định trong `T149` (theo `AGENTS.md §2–3` và `T148`): cập nhật toàn bộ tài liệu v2/v3 sang **Godot 4.3 (`game_godot/`)** khớp mã thực tế và loại bỏ chỉ dẫn `Dừng khẩn cấp` miễn phí trên mode thử thách.
- **Tài liệu `02-engineering/14-kien-truc-unity-bridge-websocket-va-livekit.md` & `00-start/09-lo-trinh-tai-cau-truc-v2.md`:** Nằm ngoài danh sách file sở hữu M1, giữ nguyên đường dẫn link hiện có để tránh đứt liên kết và ghi rõ vai trò cầu nối kỹ thuật của giai đoạn v2.

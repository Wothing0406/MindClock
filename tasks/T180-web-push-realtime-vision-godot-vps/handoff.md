# Handoff — T180

- **Trạng thái:** `done`
- **Ngày hoàn thành:** 2026-12-18
- **Môi trường đã kiểm chứng:** Local Windows (`services/api` + `services/ios_web_api` pytest, Node/Vite + Vitest + `modern-web-guidance`, Godot 4.3 headless).

## Tóm tắt thay đổi chính (Đợt 2 + Đợt 3)
1. **Web Push VAPID & Resilience (`services/api/`, `apps/ios-pwa/`):**
   - `web_push_service.py`, `WebPushSubscription`, `POST/DELETE /v1/push/subscribe`, `GET /v1/push/vapid-public-key`, `sw.js` (`push`), `iosBridge.ts` (`subscribeBrowserWebPush`), `App.tsx` (`<ChunkErrorBoundary>` + `<Suspense>` skeleton).
2. **Realtime & Hạ tầng Redis / VPS (`services/ios_web_api/`, `services/api/`, `deploy/selfhost/`):**
   - `realtime.py` exponential backoff reconnect; `StudyRoomsAndPvpPanel.tsx` `navigator.share` + room feed sync; `redis_runtime.py` (`check_redis_sliding_window`, `acquire_distributed_lock`, `check_redis_health`); `/v1/health` & `/api/v1/health` kiểm tra thật DB + Redis; `FirestoreBankStore` tạo bảng 1 lần/engine; Docker `--proxy-headers` + `json-file` log rotation + `postgres-backup`.
3. **AI Vision `uncertain`, Ngữ văn Rubric, Cache NPC, Đồ thị & Kho Xã hội:**
   - `question_generator.py` (`legible: false` -> `uncertain` không tính sai, rubric Ngữ văn, biến thể Xã hội `NGU_VAN/DIA_LY/GDKT_PL/LICH_SU`), `gemini_service.py` (NPC concept cache), `diagram_spec_service.py` & `QuestionDiagramCard.tsx` (`function_graph` mũ/logarit/lượng giác + `validate_latex_delimiters`).
4. **Godot Cafe Mobile Responsive:** `cafe_main_controller.gd` sử dụng kích thước tương đối theo `get_viewport().get_visible_rect().size`.

- **Git:** nhánh `main`, commit task `d269afa141c20e782ab9a85d646a9acde9ea1857` (`d269afa`), đã xác minh push trên `origin/main`.

## Điểm tiếp tục chính xác
- Tiếp tục task `T182-split-cong-nghe-cn-nn` tách triệt để môn `CONG_NGHE` thành `CONG_NGHE_CN` và `CONG_NGHE_NN`.

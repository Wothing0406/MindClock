# T223 — Sửa P0 vòng lặp cập nhật / 405 nginx / CI R0 Gates & Cải tổ toàn diện Game Cafe + Android

- **Trạng thái:** `in_progress`
- **Mục tiêu:** (1) Dứt điểm vòng lặp `"Cần cập nhật bản mới"` & lỗi `405 Not Allowed nginx/1.27.5` trên production; (2) sửa xanh 3 job `MindClock CI (R0 Gates)`; (3) cải tổ Game Cafe (`Quán học | Săn Boss | Đấu 1v1 | Bảng vàng`) với Boss AI Hierarchical FSM + Utility Scoring (`/game-ai`), chọn Khối/Môn/Chủ đề cụ thể, cốt truyện 4 chương 4:59, nhiệm vụ Ngày/Tuần, Bảng xếp hạng Tuần/Tháng/Chuỗi/Săn Boss/Theo môn & Danh hiệu Tuần/Tháng; (4) dọn sạch UI dư thừa & đồng bộ trên Android Flutter (`0.5.0+7`), build APK Release, kiểm thử Chrome CDP góc nhìn học sinh, deploy live VPS `dell`.
- **Nguồn yêu cầu:** Yêu cầu người dùng `/swarm /boost /goal` (2027-01-02).
- **Chủ sở hữu/reviewer:** Coordinator + Swarm (`game-ai-backend-builder`, `web-cafe-builder`, `android-cafe-builder`).
- **Phạm vi file dự kiến:** `scripts/check_docs_links.py`, `apps/ios-pwa/`, `services/api/`, `services/ios_web_api/`, `app/`.
- **Liên quan:** Tiếp nối `T222` (`da89898`).
- **Source refs đã đọc:** `AGENTS.md`, `.agents/skills/game-ai/SKILL.md`, `apps/ios-pwa/nginx.conf`, `apps/ios-pwa/src/lib/updateChecker.ts`, `apps/ios-pwa/src/components/CafeGameScreen.tsx`, `.github/workflows/ci.yml`.
- **Điểm tiếp tục:** Chờ kết quả CI test local (`services/api` pytest, `flutter test`), commit & deploy hotfix P0, rồi chạy 3 nhánh song song `S1/S2/S3`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định nguyên nhân gốc vòng lặp update / `405` / CI `check_docs_links.py`.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [ ] Acceptance trong `spec.md` đạt.
- [ ] Các bước `plan.md` đã đánh dấu thật.
- [ ] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [ ] `DONE.md` và `handoff.md` đã cập nhật.

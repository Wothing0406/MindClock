# T222 — Cải tổ toàn diện đồ án MindClock: AI Neuro-Symbolic, Adaptive Model, Popup/Notification/Widget & UI đồng bộ

- **Trạng thái:** `done`
- **Mục tiêu:** Nâng cấp MindClock thành đồ án đầy đủ: (1) kiểm chứng đại số `SymPy` + `science_verifier` trong `ai_dual_pass_verifier`/`question_generator`, (2) Model học thích nghi 2 tầng (`Shifted-Logistic Elo + FSRS-6 DSR`, `export_dataset.py` JSONL, `eval_ai_quality.py`), (3) đóng `QA-007`/`QA-008`/`QA-009`, (4) chuẩn hóa Popup/Toast/Notification Center/Mini Widget/4-NPC Arbiter/Thẻ `9:16` trên Web PWA và Home Screen Widget + Mastery Card + Toast/Sheet trên Android Flutter/Kotlin, (5) kiểm chứng thật Chrome CDP + build APK `0.4.0+6` + deploy live VPS `dell`.
- **Nguồn yêu cầu:** Yêu cầu người dùng `/boost /swarm /goal` (2027-01-02).
- **Chủ sở hữu/reviewer:** Coordinator + Swarm (`ai-model-builder`, `npc-notif-builder`, `web-ux-builder`, `android-widget-builder`).
- **Phạm vi file dự kiến:** `services/api/`, `services/ios_web_api/`, `apps/ios-pwa/`, `app/`, `scripts/`, `docs/03-quality/`.
- **Liên quan:** Tiếp nối `T221` (`e23a8a4`).
- **Source refs đã đọc:** `AGENTS.md`, `.team/rules/01..05`, `.team/skills/*`, `docs/03-quality/05-bao-cao-danh-gia-he-thong-ai-va-do-an.md`.
- **Điểm tiếp tục:** Kiểm thử vật lý Android `adb` (ghim Widget màn hình chính + báo thức xuyên Doze) và chạy lượt eval Gemini API trả phí khi mở lại quota.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại.
- [x] Đã xác định mâu thuẫn/điểm chưa rõ và chốt thiết kế.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt (AC-1..AC-7).
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; phần `UNVERIFIED` ghi rõ lý do.
- [x] Docs báo cáo đồ án (`docs/03-quality/05-bao-cao-danh-gia-he-thong-ai-va-do-an.md`) và `DONE.md` đã cập nhật.
- [x] `handoff.md` nêu cách kiểm tra, SHA commit và điểm tiếp tục.

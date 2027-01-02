# Handoff — T221

- **Trạng thái:** `done`
- **Commit đã gộp trên `main`:** `36b36c7` (`S1-DEDUP-AI`), `0335dbe` (`S2-DIAGRAMS-STRICT`), `35470df` (`S3-UI-POLISH-SYNC`).
- **Tóm tắt kết quả:**
  - Chống lặp câu hỏi cửa sổ 30–50 câu, tách bạch `CONG_NGHE_CN` / `CONG_NGHE_NN`, thêm Dual-Pass verifier 6 tiêu chí QĐ 764 + `scripts/verify_ai_loop.py`.
  - Khóa cứng `subjectCode` & parse chính xác phương trình/tham số cho sơ đồ trên Web & Flutter + `scripts/verify_images.py` (`OK=698 BROKEN=0`).
  - Sửa modal cập nhật khóa cứng, dọn từ `LaTeX`, sửa `GET /v1/cafe/channels` HTTP 500 & chặn iframe Game Cafe tự lồng SPA, bổ sung hiệu ứng phản hồi (`prefers-reduced-motion`) & đạt `<36px=0`, `overflowX=False`.
- **Còn tồn đọng (P2 / `UNVERIFIED`):** `QA-007` (thẻ nổi `Mầm Sáng` chạm mép phải nút bước 2 ở scroll `y=0`), `QA-008` (1 assert phân bố ngẫu nhiên `CONG_NGHE_CN` `16/30 > 15` & `VAT_LY` `29/30`), `QA-009` (6 nút phụ `36px` so với khuyến nghị `44px`). Chưa deploy lại VPS `dell` hay rebuild APK release cho `T221`; chưa kiểm chứng live Gemini API, Godot Xvfb, và cài APK trên máy Android vật lý.
- **Điểm tiếp tục:** Xử lý 3 mục P2 trên (nếu cần), sau đó rebuild APK/deploy VPS `dell`.

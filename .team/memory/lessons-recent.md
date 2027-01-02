# Bộ nhớ bài học tầng 2 — Nhật ký rút kinh nghiệm sau từng vòng

- **Ngày / Slice:** `2027-01-02` — `[T222 / Capstone Overhaul]`
  - **Vấn đề gặp phải:** (1) Modal `createPortal` không được bọc khiến `ShareMilestoneCardModal` bị kẹp trong `transform` của `.mc-enter`; (2) test `test_t169` hardcode năm `'2026.'` gây lỗi khi sang `2027.01.02`; (3) trên mobile `390px`, nút nổi `Mầm Sáng` ở `y=0` chạm nút `"Ôn ý yếu"` và nhãn `"Chưa bật chuông"` bị cắt chữ; (4) `services/api` và `services/ios_web_api` cần dùng chung `DATABASE_URL` + `LOCAL_AUTH_JWT_SECRET` khi kiểm chứng local.
  - **Nguyên nhân gốc:** Animation `forwards` tạo containing block cho `position: fixed`; assertion version gắn cứng năm; viewport hẹp không đủ chỗ cho floating dock cạnh CTA cuối card.
  - **Cách phòng tránh lần sau:** Luôn render modal toàn màn hình qua `createPortal(..., document.body)`; kiểm tra version ID theo regex năm; ẩn floating pill trên mobile tại `scrollY <= 80` và kiểm bằng ảnh thật CDP cả `1280x800` lẫn `390x844`.
  - **Bằng chứng kiểm chứng:** `.team/t222_cdp_audit.json`, `.team/screenshots/after_t222_{desktop,mobile}_{auth,today,notifications,share916,profile}.png`, `docs/03-quality/eval_ai_quality_metrics.json`, `docs/03-quality/05-bao-cao-danh-gia-he-thong-ai-va-do-an.md`.

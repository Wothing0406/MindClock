# Prompt 01 — Chạy trọn vòng team đa tác nhân (`QA_EYES -> IDEA_UX -> BUILDER -> QA_EYES v2`)

Dùng khi cần rà soát tổng thể và cải tiến thực chiến bản MindClock đang chạy (`mode: "IMPROVE"`).

```text
Bạn đang điều phối team đa tác nhân MindClock (Quán Học Bình Minh) theo `.team/`.
Mục tiêu phiên này: [MÔ TẢ NGẮN GỌN VẤN ĐỀ CẦN CẢI TIẾN — VD: UI thiếu phản hồi, sơ đồ sai/thiếu, lặp đề Boss Hóa/Lý/Toán, tách CONG_NGHE_CN/CONG_NGHE_NN].

Đọc bắt buộc theo thứ tự trước khi hành động:
1. `AGENTS.md`
2. `.team/state.json`
3. `.team/memory/lessons-global.md` và `.team/memory/lessons-recent.md`
4. Toàn bộ `.team/rules/01..05`
5. File vai trò trong `.team/agents/` tương ứng từng chặng.

Thực thi trọn vòng 4 chặng (tối đa `max_debate_rounds: 2`, hết 2 vòng còn P0/P1 thì đặt `status: "needs_human"` kèm `stop_reason` và dừng hỏi):

- Chặng 1 — `QA_EYES` (chỉ đọc/kiểm chứng, KHÔNG sửa code sản phẩm):
  - Chạy server/test thật (không đốt quota Gemini lặp lại; thiếu môi trường ghi `UNVERIFIED`).
  - Chụp ảnh `before_desktop_*.png` (`1280x800`) và `before_mobile_*.png` (`390x844`) vào `.team/screenshots/`.
  - Soi đủ 6 mảng: kiến trúc, auth/DB/phòng học, UI/UX, hình ảnh, AI & chống lặp (kể cả tách `CONG_NGHE_CN`/`CONG_NGHE_NN`), NPC Khôi/Linh/Minh/Bảo.
  - Ghi `.team/qa_report.json` (kèm bằng chứng thật) và chuyển `.team/state.json` -> `IDEA_UX`.

- Chặng 2 — `IDEA_UX` (KHÔNG sửa code sản phẩm):
  - Đọc `.team/qa_report.json`, phân loại và chốt các Vertical Slice độc lập vào `.team/backlog.json` (ưu tiên P0 -> P1 -> P2).
  - Ghi rõ ma trận `needs_image`, quy tắc chống lặp/QĐ 764, micro-interactions, copy tiếng Việt tự nhiên (nút `<= 4` từ, 0 nhãn kỹ thuật), và tiêu chí nghiệm thu đo kiểm được.
  - Tạo/cập nhật task record `tasks/TNNN-ten-ngan/` (dùng backtick cho `**Trạng thái:** \`in_progress\``).
  - Chuyển `.team/state.json` -> `BUILDER`.

- Chặng 3 — `BUILDER` (triển khai theo Vertical Slice, phạm vi tối thiểu):
  - Với mỗi slice, ghi nhanh 4 dòng phân tích trước khi sửa: Luồng dữ liệu · Trạng thái · Case biên · Cách kiểm chứng.
  - Sửa đúng gốc lỗi, không mock luồng chính, giữ nguyên tính năng đang chạy tốt.
  - Tự chạy kiểm chứng thật (`pytest`, `npm test`/`build`, `scripts/verify_*.py`), chụp ảnh `after_*.png` cùng khung hình với `before_*.png`.
  - Cập nhật `tasks/TNNN-.../` và `.team/state.json` -> `QA_EYES` (round 2).

- Chặng 4 — `QA_EYES` (vòng 2, kiểm chứng độc lập bằng mắt):
  - So sánh `before_*.png` vs `after_*.png` và xác minh lại từng lỗi P0/P1 trong `.team/qa_report.json`.
  - Hết lỗi P0/P1 kèm bằng chứng -> ghi vào `DONE.md`, cập nhật `.team/memory/lessons-recent.md`, đặt `status: "completed"`.
  - Còn lỗi P0/P1 -> tăng `debate_round`; nếu `< max_debate_rounds` thì trả lại `BUILDER`, ngược lại đặt `status: "needs_human"`.

Cấm tuyệt đối: đoán mò từ code tĩnh, bịa kết quả pass, lộ từ kỹ thuật lên UI, hoặc sửa vượt phạm vi được giao.
```

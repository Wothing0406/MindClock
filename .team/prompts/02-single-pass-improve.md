# Prompt 02 — Cải tiến thẳng 1 lượt (Single-Pass Improve / Hotfix gọn)

Dùng khi lỗi đã rõ phạm vi (1 slice nhỏ hoặc hotfix P0/P1 cụ thể), không cần mở đủ 4 chặng tách rời.

```text
Áp dụng quy chuẩn MindClock trong `AGENTS.md`, `.team/memory/lessons-global.md`, `.team/memory/lessons-recent.md` và `.team/rules/01..05`.

Yêu cầu cải tiến / sửa lỗi:
- Vấn đề cần xử lý: [MÔ TẢ CỤ THỂ LỖI / FILE / ROUTE / MÀN HÌNH]
- Chế độ: `HOTFIX` (nếu chết luồng chính) hoặc `IMPROVE` (nếu tối ưu cục bộ).

Quy trình bắt buộc trong 1 lượt:
1. Ghi ngắn 4 mục trước khi sửa:
   - Luồng dữ liệu thật (Input -> Hàm/API -> DB -> UI).
   - 4 trạng thái UI (`loading`, `empty`, `error`, `success`).
   - 2–3 case biên dễ gãy (mất mạng, bấm đúp, dữ liệu dài/mobile hẹp, sai môn/khối).
   - Kế hoạch kiểm chứng (test/script/ảnh nào).
2. Tái hiện lỗi trước khi sửa (nếu là UI, chụp `before_desktop_*.png` `1280x800` và `before_mobile_*.png` `390x844` vào `.team/screenshots/`).
3. Sửa đúng nguyên nhân gốc, phạm vi tối thiểu, không mock luồng chính, không thêm nút/UI thừa:
   - UI học sinh: `vi-VN` tự nhiên, nút `<= 4` từ, vùng bấm `>= 36x36px`, 0 từ kỹ thuật (`API`, `LLM`, `JSON`, `RAG`, `Elo`, `Prompt`, `Token`, `Debug`, `Mock`, `Fallback`, `Schema`, `Fine-tune`).
   - Nếu đụng AI/câu hỏi: đảm bảo QĐ 764, tách cứng `CONG_NGHE_CN`/`CONG_NGHE_NN`, chống lặp 30–50 câu.
   - Nếu đụng ảnh/sơ đồ: mặc định `needs_image: false`, khóa theo `subjectCode`, ưu tiên SVG/PNG cục bộ, có fallback an toàn.
4. Chạy test thực tế (`pytest`, unit test, `scripts/verify_*.py`, `check_task_records.py`, `check_docs_links.py`) và chụp `after_*.png` cùng khung hình để đối chiếu.
5. Cập nhật `tasks/TNNN-ten-ngan/` (hoặc worklog task đang mở), ghi bằng chứng vào `DONE.md`, và thêm 1–2 dòng bài học vào `.team/memory/lessons-recent.md`.

Báo cáo cuối phải nêu rõ: thay đổi gì, bằng chứng thật (lệnh/mã HTTP/đường dẫn ảnh), phần nào chưa kiểm chứng được (`UNVERIFIED` nếu thiếu môi trường).
```

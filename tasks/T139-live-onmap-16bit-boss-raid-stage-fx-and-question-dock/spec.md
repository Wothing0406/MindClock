# Đặc tả nhiệm vụ — T139

## 1. Vấn đề cần giải quyết
Ở `T138`, khi bấm xuất trận đánh Boss, hộp thoại `quiz_modal` mở phủ kín `90%` màn hình khiến người chơi chỉ thấy bảng chữ trắc nghiệm mà **không nhìn thấy Đại Boss, không thấy đồng đội xung quanh Boss, không thấy đòn chém/chưởng hay cảnh Boss vung tay đánh trúng đội mình**.

## 2. Tiêu chí nghiệm thu (Acceptance Criteria)

- **AC-01 — Sân Khấu Đánh Boss 16-Bit Mở Trực Tiếp Trên Bản Đồ (`70%` Màn Hình Trên Không Bị Che):**
  - Khi vào trận Boss (`Solo` hoặc `Co-op 2–4`), `quiz_modal` toàn màn hình **tắt hoàn toàn**; thay bằng góc nhìn trực tiếp lên sàn đấu `boss-arena` với **Đại Boss Khổng Lồ 16-Bit (`Titan Boss`)** đứng sừng sững ở trung tâm phía trên và **1–4 nhân vật Tổ đội** dàn đội hình bán nguyệt bao quanh Boss, mỗi nhân vật có **thanh HP/MP mini trực tiếp trên đầu**.
  - Thanh đỉnh gọn (`~52px`) hiển thị Tên Boss, Thanh máu HP Boss cỡ lớn, Bộ đếm `COMBO xN` và Thanh đếm ngược đòn đánh của Boss (`Đòn Boss sau Xs`).

- **AC-02 — Hiệu Ứng Chiến Đấu Hai Chiều & Cơ Chế Boss Tấn Công / Né Đòn / Phá Chiêu:**
  - **Người chơi & Đồng đội tấn công Boss (khi giải Đúng câu hỏi):** Nhân vật lao lên tung nhát chém `slash_teal` + đạn năng lượng bay thẳng vào tâm Boss; đồng đội Co-op bắn đạn hội đồng từ 2 cánh; Boss nháy sáng giật lùi, rung chấn camera (`trauma shake`) và nảy số sát thương vàng/xanh **`CRIT 1.5x! -101 HP`** ngay trên đầu Boss.
  - **Boss tấn công Tổ đội (2 cơ chế rõ ràng):**
    1. **Đòn Phản Kích tức thì khi trả lời Sai:** Boss chồm tới đập tay tạo vòng sóng chấn động đỏ + hiệu ứng nổ `counter_amber` ngay tại vị trí các nhân vật, làm nhân vật nháy đỏ văng lùi, rung màn hình và nảy số đỏ **`-22 HP`** trên đầu từng thành viên.
    2. **Đòn Đập Đất AoE Theo Nhịp Thời Gian (`Telegraph Red Zone`):** Trong lúc suy nghĩ, dưới chân người chơi xuất hiện **Vòng Cảnh Báo Đỏ AoE** đang tụ lực. Người chơi có thể **di chuyển nhân vật bước ra khỏi vòng đỏ / bấm nút `[NÉ / ĐỠ ĐÒN]`** (giảm 75% sát thương) HOẶC **giải đúng câu hỏi trước khi vòng đỏ phát nổ để `PHÁ CHIÊU (INTERRUPT!)` làm choáng Boss**!

- **AC-03 — Thanh Giải Đề Gọn Dưới Đáy Màn Hình (`Bottom Battle Question Dock`, `~30%` Dưới):**
  - Hiển thị đầy đủ đề bài chuẩn QĐ 764 (`Phần I: lưới 2×2 A/B/C/D`, `Phần II: 4 nút Đ/S a,b,c,d`, `Phần III: ô nhập đáp số ngắn`) ngay tại thanh dock bán trong suốt cạnh dưới màn hình (có nút `[Xem rộng đề]` khi đề có bảng số liệu/đoạn văn dài) kèm dòng giải thích ngắn gọn ngay sau mỗi đòn đánh và nút mở `Bảng Chữa Đề Chi Tiết` cuối trận.

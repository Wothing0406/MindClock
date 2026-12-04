# T135 — Bộ Đề Chuẩn THPT GDPT 2018 Đủ 3 Phần (Phần I · II · III), Phân Phối Chương Trình Theo Tháng Thực Tế (Vectơ Không Gian Oxyz & Nâng Độ Khó Ôn Tập Cũ), Mã Phòng Bạn Bè & Xóa Cache Phòng

- **Trạng thái:** `done`
- **Mục tiêu:** Giải quyết trọn vẹn 5 vấn đề cốt lõi người dùng vừa phản ánh:
  1. **Đúng Tiến Độ Năm Học Thực Tế (Tháng 12: Vectơ Không Gian `Oxyz` & Mẫu Số Liệu Ghép Nhóm) + Cấm Tuyệt Đối Câu "Toán Lớp 1":**
     - Tự động ánh xạ chương trình theo tháng thực tế trong năm học THPT (`Tháng 9–10`, `Tháng 11–12`, `Tháng 1–3`, `Tháng 4–6` cho `Lớp 10 / 11 / 12`). Ở thời điểm hiện tại (**Tháng 12**), Lớp 12 ưu tiên **Vectơ trong không gian & Hệ trục tọa độ `Oxyz`** + **Các số đặc trưng mẫu số liệu ghép nhóm ($\Delta_Q, s^2, s$)**.
     - **Quy tắc ôn tập chủ đề cũ (`review_min_band = 3`):** Khi rút lại chuyên đề cũ (như Khảo sát hàm số / Tiệm cận tháng 9–10) để ôn tập, **bắt buộc nâng lên mức Vận dụng / Vận dụng cao** (tiệm cận xiên $y = ax+b$ tạo tam giác diện tích cho trước, đếm tổng tiệm cận hàm chứa căn + nghiệm kép mẫu, tối ưu hóa thực tế nhiều bước) — gỡ bỏ vĩnh viễn các câu nhẩm 1 dòng kiểu `y = (2x-1)/(x+3) -> y = 2`.
  2. **Đề Chuẩn Tốt Nghiệp THPT GDPT 2018 Đủ 3 Phần Rõ Chữ (`PHẦN I` · `PHẦN II` · `PHẦN III`):**
     - **PHẦN I (Trắc nghiệm 4 lựa chọn `A, B, C, D`):** Bài toán vận dụng nhiều bước, chẩn đoán bẫy sai riêng từng phương án.
     - **PHẦN II (Trắc nghiệm Đúng / Sai 4 mệnh đề `a), b), c), d)`):** Học sinh chọn `Đúng` hoặc `Sai` cho từng ý `a, b, c, d`, chấm chuẩn thang điểm Bộ GD&ĐT (`0.1 / 0.25 / 0.5 / 1.0đ`) và chỉ rõ ý nào bị lừa.
     - **PHẦN III (Trắc nghiệm Trả lời ngắn — Tự tính & điền đáp số):** Không có A/B/C/D để khoanh bừa; học sinh tự tính và nhập con số đáp án (hỗ trợ cả dấu `,` và `.`), Solver đối chiếu chính xác và chỉ rõ lỗi làm tròn/dấu/đơn vị.
     - Đồng bộ giao diện 3 Phần trên cả **Backend (`morning_deck_service.py`)**, **App Flutter (`DiagnosticPracticeSheet`)** và **Game Godot 4.3 (`Phòng Tập Trung` & `Thách Đấu Nhóm`)**.
  3. **Minh Bạch Nguồn `VNHSGE` (`data/research/raw/vnhsge`):** Giữ đúng ranh giới `AGENTS.md §3` (kho `VNHSGE` 17.054 câu tại `data/research/raw/vnhsge` thuộc chương trình cũ 2006 chỉ có 4 lựa chọn và chưa có quyền phát hành thương mại; dùng cấu trúc phân tích kết hợp Generator + Python Exact Solver chuẩn GDPT 2018 3 phần).
  4. **Vào Chung Đúng Phòng Đang Học Với Bạn Bè (`Mã Phòng 6 ký tự` + Auto-Teleport Đúng Khu Vực) & Xóa Cache Phòng (`Clear Room Cache`):**
     - Bổ sung bảng **`Phòng Bạn Bè & Quản Lý Cache`** ngay trên thanh đầu màn Game Cafe: **`Tạo Phòng Nhóm Riêng (Mã #MC-XXXX)`** + **`Sao chép Mã`** + **`Nhập Mã Phòng Bạn Bè -> Vào Ngay`** (tự động đưa bạn bè tới đúng `Phòng Tập Trung` / `Thách Đấu Nhóm` nơi chủ phòng đang ngồi).
     - Bổ sung nút **`Xóa Cache Phòng & Làm Mới Kết Nối`** (dọn ghost peers trên `CafeWorldHub` qua `POST /v1/cafe/rooms/{channel_id}/clear-cache`, xóa state kẹt trong Godot + `webView.clearCache(true)` trên Android `GodotCafePlatformView.kt` và kết nối lại sạch 100%).
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `05/12/2026`.
- **Điểm tiếp tục:** Triển khai `git pull` & khởi động lại container `api` trên VPS `api.ieltsoasis.site` để kích hoạt `/v1/cafe/rooms/{channel_id}/clear-cache` và đề 3 phần mới trên môi trường live.

## Cổng trước coding

- [x] Đã kiểm tra `data/sources/registry.json`, `data/research/research-manifest.json`, `cafe_world_hub.py`, `GodotCafePlatformView.kt`.
- [x] Đã xác định rõ cấu trúc 3 Phần đề THPT mới (GDPT 2018) và tiến độ tháng 12 (`Vectơ không gian & Oxyz`).
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

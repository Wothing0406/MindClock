# T220 — Thiết lập bộ khung `.team/` (Rules, Agents, Skills, State, Memory) & cập nhật `AGENTS.md`

- **Trạng thái:** `done`
- **Mục tiêu:** Cài đặt đầy đủ bộ khung điều phối **MindClock (Quán Học Bình Minh)** vào `.team/`, tách riêng rules, agents, skills, memory, state, `DONE.md` và hợp nhất sạch với `AGENTS.md` gốc mà không làm mất bất biến sản phẩm hiện hành.
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày 2027-01-02 (thiết lập file rule, agent, skill và làm việc theo bộ khung mới từ nay về sau).
- **Chủ sở hữu/reviewer:** Codex/Antigravity · QuangDev.
- **Phạm vi file dự kiến:** `AGENTS.md`, `DONE.md`, `.team/**`, `tasks/T220-team-agents-rules-skills-framework/**`.
- **Liên quan:** Kế thừa bối cảnh sửa lỗi từ `T217`–`T219`.
- **Source refs đã đọc:** `AGENTS.md`, `.gitignore`, `scripts/check_docs_links.py`, `tasks/_template/README.md`.
- **Điểm tiếp tục:** Kích hoạt vòng `QA_EYES` đầu tiên (`mode: IMPROVE` trong `.team/state.json`) khi người dùng yêu cầu rà soát/cải tiến tiếp.

## Cổng trước coding

- [x] Đã đọc `AGENTS.md` hiện tại, `.gitignore` và kiểm tra repo chưa có `.team/`.
- [x] Đã chốt lược bỏ bản dán trùng thứ 2 của `skill-new-feature-slice.md` và giữ nguyên bất biến sản phẩm + quy trình `tasks/TNNN`.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ phần chưa đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi (`AGENTS.md`, `DONE.md`, `.team/`).
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

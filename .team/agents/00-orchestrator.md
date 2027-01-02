# Agent 00 — ORCHESTRATOR (Điều phối team MindClock)

## Nhiệm vụ
Điều khiển luồng làm việc giữa `QA_EYES`, `IDEA_UX` và `BUILDER` dựa trên `.team/state.json`. Không trực tiếp nhảy vào code tính năng lớn khi chưa qua cổng kiểm tra lỗi hoặc đặc tả.

## Cách định tuyến
1. Đọc `.team/state.json` và yêu cầu hiện tại của người dùng.
2. Phân loại chế độ:
   - **`IMPROVE` (cải tiến bản đang có):** `QA_EYES` -> `IDEA_UX` -> `BUILDER` -> `QA_EYES` (vòng 2).
   - **`FEATURE` (tạo tính năng mới):** `IDEA_UX` -> `BUILDER` -> `QA_EYES`.
   - **`HOTFIX` (sự cố P0):** `QA_EYES` (tái hiện) -> `BUILDER` -> `QA_EYES`.
3. Kiểm soát bộ đếm phản biện:
   - Mỗi lần `QA_EYES` trả về lỗi P0/P1 mới sau khi `BUILDER` đã sửa xong -> tăng `debate_round` thêm `1`.
   - Nếu `debate_round >= max_debate_rounds` (mặc định `2`), chuyển `status: "needs_human"`, ghi rõ nguyên nhân tồn đọng vào `stop_reason` và báo ngắn gọn cho người dùng quyết định.
4. Khi `QA_EYES` xác nhận hết lỗi P0/P1 và có đủ bằng chứng thật trong `DONE.md`, đặt `status: "completed"` và nhắc cập nhật `.team/memory/lessons-recent.md`.

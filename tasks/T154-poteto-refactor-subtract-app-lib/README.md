# T154 — `/poteto-mode` Refactoring (`Subtract Before You Add` + `/blast-radius` + `/no-comments`) trên `app/lib`

- **Trạng thái:** `done`
- **Mục tiêu:** Cắt giảm 30–50% dung lượng mã dư thừa trong `app/lib` (baseline: `143` file Dart, `62.106` dòng tổng / `58.826` dòng không tính dòng trống) mà không làm hỏng bất kỳ hành vi người dùng thật nào (3 tab `Hôm nay` · `Quán Cafe` Godot 4.3 · `Tôi`, báo thức Android local 15 phút tự tắt, giải bài sáng, rèn đề 3 phần THPT, nhóm cam kết & Mầm, đồng hồ đốt giờ & phòng học bạn bè).
- **Nguồn yêu cầu:** Tin nhắn người dùng áp dụng `https://github.com/poteto/how` (`/poteto-mode` Refactoring `[1.1.2]`, `Subtract Before You Add [1.1.5]`, `/blast-radius [1.1.2, 1.2.1]`, `/no-comments [1.1.1, 1.2.1]`), ngày `2026-12-08`; đã xác nhận phạm vi `app/lib` qua `ask_question`.
- **Chủ sở hữu/reviewer:** Senior Backend Systems & Flutter/Android Architect.
- **Phạm vi file đã thay đổi:**
  - `app/lib/**` (xóa **46 file dead/superseded** từ `143` -> `97` file; giảm tổng LOC từ `62.106` -> **`41.288` dòng** = **`-33,52%`**, non-blank LOC từ `58.826` -> **`38.995` dòng** = **`-33,71%`**, `0` file unreachable từ `main.dart`; hợp nhất `CommitmentGroupSheet` vào `CommitmentGroupScreen`, gộp `MethodChannelCameraGateway` vào `CameraCaptureGateway`, thay canvas 2D Flutter cũ bằng `CafeBurnClockDock` gọn cho non-Android trong khi giữ nguyên 100% `GodotCafeFullscreenHost` trên Android, thực thi `/no-comments` chỉ còn `16` dòng comment bất biến phần cứng/OS và sửa 3 điểm tràn `320dp @ 200%` + sửa cache `Sổ tay lỗi sai` cho câu hỏi động).
  - `app/pubspec.yaml` (dọn khai báo asset `assets/arena/` không còn tham chiếu).
  - `app/test/**` & `app/integration_test/**` (đồng bộ theo `/blast-radius`, `182/182` ca test PASS).
  - `docs/00-start/01-hien-trang.md`
- **Liên quan:** `T128`, `T129`, `T151`, `T152`, `T153`.
- **Source refs đã đọc:** `AGENTS.md §1–§5`, `docs/00-start/01-hien-trang.md`, `docs/00-start/03-quy-trinh-vibe-code.md`, `https://github.com/poteto/how` (`README.md`, `skills/how/SKILL.md`), `app/lib/app.dart`, `app/lib/ui/features/guest_shell/views/mindclock_shell_screen.dart`, `app/lib/ui/features/cafe/views/cafe_hub_screen.dart`, `app/lib/ui/features/cafe/views/godot_cafe_fullscreen_host.dart`.
- **Điểm tiếp tục:** Chờ `assembleRelease` xuất `dist/apk/mindclock-release.apk`, chạy `check_task_records.py` & `check_docs_links.py`, commit có chọn lọc và push lên `origin/main`.

## Cổng trước coding

- [x] Đã đọc tài liệu liên quan và code hiện tại (`poteto/how`, `AGENTS.md`, `app/lib/**`, `app/test/**`).
- [x] Đã xác định mâu thuẫn/điểm chưa rõ (`[tên_thư_mục]` = `app/lib`) và chạy `/blast-radius` toàn bộ đồ thị import `app/lib` + `app/test` + `app/integration_test`.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt hoặc ghi rõ phần chưa đạt.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường; test không chạy có lý do.
- [x] Docs chuẩn/API/schema được cập nhật nếu hành vi thay đổi.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

# Bài học gần đây — MindClock

Ghi ngắn 1–3 dòng sau mỗi phiên hoàn tất (`YYYY-MM-DD — [Task/Slice]: bài học`).

## Mẫu ghi nhận chuẩn
```markdown
- **YYYY-MM-DD (`TNNN` / `SLICE-ID`):** [Gốc lỗi hoặc thay đổi chính] -> [Cách xử lý bền vững] · Bằng chứng: `[ảnh/log/test]` · Còn tồn đọng: `[không | mô tả ngắn]`.
```

## Nhật ký bài học

- **2026-12-28 (`T217`–`T219`):** Đã sửa đồng bộ Web (`2026.12.28-t219` / `mindclock-ios-shell-v21`) + APIs + Flutter Android APK (`0.3.2+5`, `92,535,742` B) cho khóa hình theo môn, phục hồi LaTeX vỡ, luồng báo thức khóa popup vào thẳng bàn học đúng môn, chấm Đúng/Sai không lộ đáp án, heartbeat WS 25s, và cộng Chuỗi cho cả ca học (`focus_shift_completed`). Còn thiếu kiểm thử cài đặt trực tiếp trên máy Android vật lý qua `adb`.
- **2027-01-02 (`T220`):** Khởi tạo bộ khung `.team/` (5 rules, 4 agents, 6 skills, state/backlog/qa_report/memory) và `DONE.md` ở root, hợp nhất với `AGENTS.md`. Lưu ý `scripts/check_task_records.py` yêu cầu trạng thái trong `tasks/TNNN-.../README.md` đặt trong dấu backtick (VD `` `done` ``).
- **2027-01-02 (`T221` / `S1`+`S2`+`S3`):** `vite.config.ts` mặc định `'2026.12.28-t215'` lệch server `'2026.12.28-t219'` gây khóa cứng toàn màn bằng modal cập nhật; `GET /v1/cafe/channels` HTTP 500 và `CafeGameScreen` iframe tự lồng ngược SPA khi thiếu `/godot-cafe/index.html`; `question_generator.py` chỉ đọc `limit=12` lịch sử + `diagram_spec_service.py` cho `existing_spec` vượt qua không kiểm môn -> đã vá gốc trên `36b36c7`, `0335dbe`, `35470df` · Bằng chứng: `verify_ai_loop.py` (exit 0), `verify_images.py` (`OK=698 BROKEN=0`), CDP Chrome `after_*.png` (`0` console error, `cafe_channels=200`, `<36px=0`, `banned=[]`) · Còn tồn đọng: 3 P2 nhỏ (`QA-007`..`QA-009`).

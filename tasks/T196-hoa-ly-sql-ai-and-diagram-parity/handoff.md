# Bàn giao nhiệm vụ — T196

- **Trạng thái cuối:** `done` (backfill đầy đủ bằng chứng cho chuỗi commit `eeab288..2eb5824`).
- **Đã làm:** hợp nhất kho mẫu đề VNHSGE + 17 PDF Hóa–Lý vào SQLite nghiên cứu gitignored; tạo `science_verifier.py`, pitfall catalog, 111 verified fewshots/SFT; chạy 3 vòng bench local Ollama (`RTX 3050 6GB`, 0 tốn quota MindClock); đồng bộ 4 hình vector tham số hóa (`pv_diagram`, `heating_curve`, `magnetic_loop`, `electrochem_cell`) trên Backend, Godot, Web PWA và Flutter App (luyện đề + popup báo thức sáng).
- **Test đã chạy:** `pytest` `14/14`; Godot headless + WebGL2 export + 4 ảnh GPU RTX 3050; Web `vitest` `8/8` + `vite build`; Flutter `flutter analyze` sạch lỗi; `check_task_records.py` OK. Xem `tests.md`.
- **Giới hạn / Chưa chạy:** chưa chạy đối chứng Gemini API bằng key riêng; model local 3B không đủ an toàn sư phạm để phát thẳng cho học sinh; chưa kiểm Flutter widget trên máy Android thật; chưa deploy VPS.
- **Git:** nhánh `main`, chuỗi commit `eeab288`, `236db4e`, `b352123`, `e13b7cc`, `0ebff43`, `2eb5824` (đã xác minh trên `origin/main`).
- **Điểm tiếp tục chính xác:** chuyển sang `tasks/T197-godot-rank-ledger-sync-and-wave-circuit/`.

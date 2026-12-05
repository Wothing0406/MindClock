# Kế hoạch thực hiện — T145

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Quét toàn bộ chuỗi UI hiển thị trên Flutter (`app/lib/`), Godot (`game_godot/scripts/`), Web (`services/api/app/web/`) và API messages (`services/api/app/`) | Danh sách đầy đủ chuỗi cần chuẩn hóa | [x] |
| 2 | Sửa câu chữ UI trên API (`question_generator.py`, `gemini_service.py`, `vnhsge_dynamic_backup.py`, `rpg_battle_arena_service.py`, `npc_persona_engine.py`, `v1.py`) và Web (`index.html`, `portal.js`) | API/Web sạch từ kỹ thuật, badge gọn | [x] |
| 3 | Sửa câu chữ UI trên Flutter (`cafe_*`, `diagnostic_*`, `timetable_*`, `study_*`, `personal_flow*`, `data/services/*`) & Godot (`cafe_state.gd`, `cafe_main_controller.gd`) | Flutter/Godot sạch từ kỹ thuật, giọng điệu tự nhiên | [x] |
| 4 | Cập nhật assertions trong test bị ảnh hưởng (`t097`, `t132`, `t140`, `t141`, `t142`, `timetable_ocr*`, `test_cafe_headless.gd`, `pytest`), chạy toàn bộ tests, rebuild container `api-api-1` & APK release, push `origin/main` | Test pass 100%, docs & remote đồng bộ | [x] |

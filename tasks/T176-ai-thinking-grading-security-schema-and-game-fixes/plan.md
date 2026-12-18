# Plan — T176

- [x] **Lát 1 (AI Thinking, Short-Text Grading, Diagrams & DB Schema/Backup):** Sửa `gemini_service.py`, `diagram_spec_service.py`, `QuestionDiagramCard.tsx`, đồng bộ 100% chỉ mục `models.py` với Alembic `0001`–`0017` (`0` diff), cập nhật đủ 44 bảng vào `backup.py` & xóa sạch dữ liệu liên quan trong `DELETE /v1/me` (`routes/v1.py`).
- [x] **Lát 2 (API Security, Auth, Bounty/Wallet & Rate-Limit/CORS):** Sửa `services/api/app/routes/auth.py`, `services/api/app/main.py`, `commitment_group_service.py`, `wallet_service.py`, `services/ios_web_api/app/services/auth_service.py`, `routers.py`, `services/ios_web_api/app/main.py`.
- [x] **Lát 3 (Godot Gameplay & Clean Web UI):** Sửa `game_godot/scripts/cafe_main_controller.gd`, `game_godot/scripts/cafe_state.gd`, chạy `scripts/build_godot_cafe.py`, sửa `apps/ios-pwa/src/components/StudyRoomsAndPvpPanel.tsx`.
- [x] **Lát 4 (Verification, VPS Deploy & Git Push):** Chạy đầy đủ `pytest` (`services/api` + `services/ios_web_api`), `vitest` + `tsc && vite build`, `godot --headless`, triển khai lên VPS `100.127.204.9`, xác minh live endpoints, cập nhật hồ sơ `T176` và push `origin/main`.

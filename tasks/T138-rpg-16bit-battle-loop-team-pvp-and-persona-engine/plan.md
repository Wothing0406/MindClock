# Kế hoạch thực hiện — T138

| Bước | Việc làm và file dự kiến | Điều kiện xong | Trạng thái |
| --- | --- | --- | --- |
| 1 | Khởi tạo hồ sơ `T138` (`README.md`, `spec.md`, `plan.md`, `tests.md`, `worklog.md`, `handoff.md`) với AC ↔ TC đầy đủ | `check_task_records.py` hợp lệ | [x] |
| 2 | Xây dựng `npc_persona_engine.py` (4 nhóm tính cách + 5 ngữ cảnh động cho Chủ quán, Giao nhiệm vụ, Cố vấn & 10 Boss) và `rpg_battle_arena_service.py` + routes `/v1/rpg/raids/*`, `/v1/rpg/team-pvp/*`, nâng cấp `/v1/cafe/npc/ask` & `/v1/cafe/npc/dynamic-lines` | `pytest` cho Raid Co-op 2–4 (HP/MP/Combo/Crit/Counter), Team PvP 1v1/2v2/3v3 & Persona Engine PASS | [x] |
| 3 | Nâng cấp Godot 4.3 (`game_godot/scripts/cafe_state.gd`, `cafe_main_controller.gd`, `test_cafe_headless.gd`): Phòng Tổ Đội Săn Boss (1–4 người, Ready), Màn Chiến Đấu RPG 16-Bit (Thanh HP Boss, HP/MP từng thành viên, Combo, số sát thương Crit/Phản đòn, Trauma Shake), Phòng Đấu Nhóm `1v1/2v2/3v3` và Hội thoại NPC theo ngữ cảnh | `GODOT_HEADLESS_TEST_PASS` + WebGL2 export thành công | [x] |
| 4 | Đồng bộ Flutter (`cafe_playable_roster.dart`, `cafe_in_game_overlays.dart`, `cafe_npc_gateway.dart`, `remote_cafe_npc_gateway.dart`) & Web Portal (`portal.js`) với Co-op Raid, Team PvP 1v1/2v2/3v3 và `playerContext` của Persona Engine | `flutter analyze` `0 issues`, `flutter test` & `node --check portal.js` PASS | [x] |
| 5 | Chụp ảnh OpenGL 3.3 xác minh trực quan Màn Chiến Đấu Boss 16-Bit + Đấu Nhóm 2v2/3v3 + Thoại NPC Persona, chạy Gradle `:app:testDebugUnitTest`, đóng gói `dist/apk/mindclock-release.apk`, cập nhật docs và push `origin/main` | Toàn bộ test xanh, ảnh rõ nét, commit SHA ghi trong `handoff.md` | [x] |

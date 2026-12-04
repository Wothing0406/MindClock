# Nhật ký làm việc — T138

## 05/12/2026 — Khởi tạo nhiệm vụ `T138`
- Đọc `docs/04-game/01-pvp-gdd.md`, `docs/01-product/08-phong-hoc-ai-va-ban-be.md`, `godot-mcp`, `dialogue-systems`, `game-feel`, `vietnamese-education-copy` và kiểm tra `schemas.py` (`extra='forbid'`), `cafe_npc_catalog.py`, `npc_dialogue_enhancer.py`, `cafe_main_controller.gd`.
- Thiết kế kiến trúc tách bạch 2 dịch vụ backend mới (`npc_persona_engine.py` & `rpg_battle_arena_service.py`) để giữ code sạch, dễ kiểm thử đơn vị và đồng bộ xuyên suốt Godot 4.3, Flutter và Web Portal.

## 05/12/2026 — Triển khai, Gỡ lỗi vòng lặp kiểm thử & Chụp ảnh xác minh 16-Bit RPG
- Đồng bộ 1:1 danh sách `bossId` của 10 Boss THPT trong `npc_persona_engine.py` với `THPT_SUBJECT_BOSS_ROSTER` và sửa tham số `principal.user` của `compute_user_streak_days` trong `routes/v1.py` -> toàn bộ `test_t138_rpg_battle_team_pvp_and_persona.py` + `test_t13*.py` đạt **`26 passed`**.
- Xác minh trực tiếp trên Live `gemini-3-flash-preview`: `Bảo Thách Thức` phản hồi đúng tính cách `GRUFF_WARMHEART` và ghi nhận chiến công vừa hạ Boss Cấp 5.
- Giữ chữ ký gốc `CafeNpcGateway.askNpc` và mở rộng `playerContext` qua `CafeSubjectAskGateway.askNpcWithSubject` + đổi `Row` sang `Wrap` trên `CafeRpgBattleAndTeamPvpDialog` -> `flutter analyze --no-pub` đạt **`0 issues`** và `t138_rpg_battle_team_pvp_and_persona_test.dart` đạt **`2/2 PASS`**.
- Chụp và rà soát trực quan 4 ảnh OpenGL 3.3 `1280x720` (`t138_01..04.png`): sửa chiều rộng nút xuất trận trong `raid_lobby_modal`, xóa mọi emoji hệ thống theo `AGENTS.md §3` và xác nhận lời thoại `Anh Hải Lý` hiển thị trọn vẹn, sắc nét.

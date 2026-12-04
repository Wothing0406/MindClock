# T138 — Nâng Cấp Battle Loop 16-Bit RPG (Boss Raid Co-op 2–4 & Solo), Đấu Đối Kháng & Đấu Nhóm Thời Gian Thực (`1v1 / 2v2 / 3v3`) và Hệ Thống Tính Cách NPC Sống Động (`Persona Engine`)

- **Trạng thái:** `done`
- **Mục tiêu:** Đưa trải nghiệm chiến đấu và thế giới NPC của MindClock lên chuẩn game nhập vai 16-bit có chiều sâu:
  1. **Luồng Trận Đánh Boss Chuẩn Game RPG (Co-op 2–4 & Solo):** Chọn môn/Boss -> Tạo phòng / Mời tổ đội (`#RAID-XXXX`) -> Sẵn sàng (`Ready`) -> Màn hình chiến đấu 16-bit với Thanh HP Boss, Thanh HP & Năng lượng (`MP`) từng thành viên, Bộ đếm `Combo`, sát thương chí mạng (`Crit` khi giải đúng & nhanh), Tuyệt kỹ Tổ đội (`100 MP`) và đòn phản kích của Boss khi trả lời sai.
  2. **Chế độ Thách Thức & Đấu Nhóm (`1v1 / 2v2 / 3v3` Giao hữu thời gian thực):** Hai đội cùng giải chung một bộ đề QĐ 764 thời gian thực; tổng điểm chính xác + điểm tốc độ hoàn thành hợp lệ quyết định đội thắng và chia thưởng EXP / Xu / Vật phẩm quán.
  3. **Hệ thống Tính Cách NPC Sống Động (`Persona Engine`):** 4 nhóm tính cách rõ nét (`Vui vẻ nhiệt huyết`, `Bộc trực nóng tính ngoài miệng nhưng tốt bụng`, `Trầm tĩnh uyên bác`, `Nghiêm khắc kiểu sư phụ`) cho Chủ quán, Người giao nhiệm vụ, Cố vấn và 10 Boss môn học; lời thoại biến thiên linh hoạt theo ngữ cảnh (`thắng chuỗi dài`, `làm sai liên tục`, `bỏ bê học tập nhiều ngày`, `vừa đánh bại Boss khó`).
- **Nguồn yêu cầu:** Yêu cầu người dùng ngày `05/12/2026`.
- **Chủ sở hữu/reviewer:** Gameplay Systems + Backend Realtime + AI Persona + Flutter/Godot Client.
- **Phạm vi file dự kiến:**
  - `services/api/app/services/npc_persona_engine.py` (mới)
  - `services/api/app/services/rpg_battle_arena_service.py` (mới — Co-op Raid Party 1..4 & Team PvP 1v1/2v2/3v3 server-authoritative)
  - `services/api/app/services/cafe_npc_catalog.py`, `services/api/app/services/npc_dialogue_enhancer.py`, `services/api/app/services/gemini_service.py`, `services/api/app/services/boss_arena_service.py`
  - `services/api/app/schemas.py`, `services/api/app/routes/v1.py`, `services/api/app/web/portal.js`
  - `game_godot/scripts/cafe_state.gd`, `game_godot/scripts/cafe_main_controller.gd`, `game_godot/tests/test_cafe_headless.gd`
  - `app/lib/domain/cafe/cafe_playable_roster.dart`, `app/lib/ui/features/cafe/views/cafe_in_game_overlays.dart`, `app/lib/domain/services/cafe_npc_gateway.dart`, `app/lib/data/repositories/remote_cafe_npc_gateway.dart`
  - `services/api/tests/test_t138_rpg_battle_team_pvp_and_persona.py`, `app/test/t138_rpg_battle_team_pvp_and_persona_test.dart`
- **Liên quan:** Kế thừa `T131`, `T135`, `T136`, `T137`.
- **Source refs đã đọc:** `AGENTS.md §2–5`, `docs/04-game/01-pvp-gdd.md` (server chốt HP/điểm, giao hữu trước ranked, không bán sức mạnh), `docs/01-product/08-phong-hoc-ai-va-ban-be.md` (không chửi/xúc phạm người học), `.agents/plugins/godot-mcp/skills/godot-mcp/SKILL.md`, `.agents/skills/game-feel/SKILL.md`, `.agents/skills/vietnamese-education-copy/SKILL.md`.
- **Điểm tiếp tục:** Bước 2 trong `plan.md`.

## Cổng trước coding

- [x] Đã đọc tài liệu GDD, quy tắc an toàn ngôn ngữ NPC và skills liên quan.
- [x] Đã rà soát schema `extra='forbid'` trên `schemas.py` và cấu trúc HUD của `game_godot/`.
- [x] `spec.md`, `plan.md`, `tests.md` có nội dung cụ thể.

## Cổng kết thúc

- [x] Acceptance trong `spec.md` đạt đầy đủ.
- [x] Các bước `plan.md` đã đánh dấu thật.
- [x] `tests.md` có lệnh, kết quả, ngày/môi trường.
- [x] Docs chuẩn/API/schema được cập nhật.
- [x] `handoff.md` nêu cách kiểm tra và điểm tiếp tục.

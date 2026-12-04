---
name: godot-mcp
description: Author, inspect, test and export MindClock's Godot 4.3 2D RPG project (`game_godot/`) using Godot MCP (`addons/godot_ai` + `addons/godot_omni`, 59 domain handlers) and Direct Editor Scene Placement rules.
---

# Godot MCP — MindClock Game Cafe (`game_godot/`)

## 1. Engine & Addon Contract
- **Godot Version:** Godot **4.1–4.8+** (project uses Godot **4.3-stable** at `.local-sdk/godot/Godot_v4.3-stable_win64.exe`; Note: Godot 3.6.x cannot load `Godot-MCP v5` because `plugin.gd` enforces `MIN_GODOT_MAJOR := 4, MIN_GODOT_MINOR := 1`).
- **Installed Addons in `game_godot/addons/`:**
  - `res://addons/godot_ai/plugin.cfg` (`Godot MCP Core`)
  - `res://addons/godot_omni/plugin.cfg` (`Godot MCP Omni`)
- **Export Safety:** `addons/godot_ai/export/mcp_export_plugin.gd` (`GodotAIStripAutoload`) automatically strips `_mcp_game_helper` from Web/Android `.pck` builds while excluding `addons/godot_ai/*` and `addons/godot_omni/*` in `export_presets.cfg`.

## 2. Direct Scene & Resource Authoring Rules (from Godot-MCP Handlers)
1. **Real `.tscn` & `.tres` Assets:** Author scenes directly in `game_godot/scenes/*.tscn` and `SpriteFrames` in `game_godot/resources/characters/*.tres` (with `StaticBody2D`, `CollisionShape2D`, `CharacterBody2D`, `Area2D`, `Camera2D`, `YSort` / `y_sort_enabled = true`, and `CanvasLayer` UI) so every node is visible and editable in the Godot 4 Editor Dock.
2. **Character Rigging (`character_handler.gd` & `sprite_handler.gd`):**
   - `CharacterBody2D` (`motion_mode = MOTION_MODE_FLOATING` for top-down RPG) + `CollisionShape2D` (`CircleShape2D` foot collider) + `AnimatedSprite2D` (`idle`, `walk`, `sit`, `talk`, `cast`, `cheer` from `assets/cafe_v2/characters/<slug>/`).
3. **Headless Verification & WebGL Export:**
   - Run `$env:GODOT_AI_ALLOW_HEADLESS="1"; .local-sdk/godot/Godot_v4.3-stable_win64_console.exe --headless --path game_godot -s res://tests/test_cafe_headless.gd` and verify `0 SCRIPT ERROR`.
   - Export HTML5 WebGL (`threads=false`) via `python scripts/build_godot_cafe.py`.

extends Node

## Kiểm thử Headless tự động dự án Godot 4.3 `game_godot/` (`T131` + `T132` + `T133`).

func _ready() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	var state_node: Node = get_node_or_null("/root/CafeState")
	if state_node == null:
		printerr("FAIL: Autoload CafeState missing")
		get_tree().quit(1)
		return

	if not ResourceLoader.exists("res://resources/characters/an-nhien.tres") or not ResourceLoader.exists("res://resources/clocks/alarm_teal.tres"):
		printerr("FAIL: Character or Pixel Clock SpriteFrames .tres missing")
		get_tree().quit(1)
		return

	var main_packed: PackedScene = load("res://scenes/main_game.tscn")
	if main_packed == null:
		printerr("FAIL: main_game.tscn could not be loaded")
		get_tree().quit(1)
		return

	var game: Node = main_packed.instantiate()
	add_child(game)

	await get_tree().physics_frame
	await get_tree().physics_frame

	# 1. Mới vào game mở Sảnh Chờ, 0 bot giả offline, Mic mặc định TẮT
	var lobby: Control = game.get("lobby_modal") as Control
	if lobby == null or not lobby.visible:
		printerr("FAIL: Startup lobby_modal must be visible first")
		get_tree().quit(1)
		return
	if not (state_node.get("remote_peers") as Dictionary).is_empty():
		printerr("FAIL: Online-first CafeState must not seed fake offline peer bots")
		get_tree().quit(1)
		return

	game.call("enter_cafe_from_lobby", "gia-huy", "channel_02")
	await get_tree().process_frame
	if lobby.visible or str(state_node.get("hero_id")) != "gia-huy":
		printerr("FAIL: enter_cafe_from_lobby did not apply hero or hide lobby")
		get_tree().quit(1)
		return

	# 2. Quầy Nước 1 chạm ngay trên thanh đỉnh (btn_quick_shop) + chữ lớn
	var btn_shop: Button = game.get("btn_quick_shop") as Button
	if btn_shop == null or not btn_shop.text.contains("Quầy Nước"):
		printerr("FAIL: 1-tap Quầy Nước button missing on top bar")
		get_tree().quit(1)
		return
	game.call("_open_menu_modal")
	var menu_m: PanelContainer = game.get("menu_modal") as PanelContainer
	if menu_m == null or not menu_m.visible:
		printerr("FAIL: Quầy Nước modal did not open in 1 tap")
		get_tree().quit(1)
		return
	var ordered: bool = bool(state_node.call("order_menu_item", "tra-dao-cam-sa"))
	if not ordered:
		printerr("FAIL: 1-tap drink purchase failed")
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# 3. NPC sống động + khung vẽ thật dialogue-box-frame.png + chip chủ đề 1 chạm
	game.call("switch_zone", "cafe-main")
	await get_tree().process_frame
	var npcs: Array = game.get("spawned_npcs")
	var vy_npc: Node2D = null
	for n in npcs:
		if str(n.get("npc_slug")) == "ms-vy-anh":
			vy_npc = n
			break
	if vy_npc == null:
		printerr("FAIL: Ms Vy Anh NPC missing in cafe-main")
		get_tree().quit(1)
		return
	var player: CharacterBody2D = game.get_node("YSortWorld/ActorsLayer/Player") as CharacterBody2D
	vy_npc.call("set_highlighted", true, player.global_position)
	if str(vy_npc.get("active_ambient_text")).is_empty():
		printerr("FAIL: Living NPC did not emit ambient speech bubble")
		get_tree().quit(1)
		return
	game.call("_interact_with_npc", vy_npc)
	var npc_modal: PanelContainer = game.get("npc_modal") as PanelContainer
	if not npc_modal.visible or not (npc_modal.get_theme_stylebox("panel") is StyleBoxTexture):
		printerr("FAIL: npc_modal did not bind real dialogue-box-frame.png StyleBoxTexture")
		get_tree().quit(1)
		return
	game.call("_on_npc_starter_chip_pressed", 0)
	game.call("reveal_full_vietsub")
	var speech_lbl: Label = game.get("lbl_npc_speech") as Label
	if not speech_lbl.text.contains("Hardly"):
		printerr("FAIL: Starter chip did not produce smart Inversion reply")
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# 4. Vào Phòng Tập Trung -> hiện Đồng hồ Pixel lớn trên mặt bàn + Bảng 3 bước rõ ràng
	game.call("switch_zone", "solo-study-room")
	await get_tree().process_frame
	var focus_panel: PanelContainer = game.get("focus_room_panel") as PanelContainer
	var desk_clk: AnimatedSprite2D = game.get("desk_clock_sprite") as AnimatedSprite2D
	if focus_panel == null or not focus_panel.visible or desk_clk == null or desk_clk.scale.x < 0.8 or desk_clk.z_index < 1:
		printerr("FAIL: Focus room did not display large Pixel Clock and 3-step panel")
		get_tree().quit(1)
		return
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Ôn Tiệm cận")

	# 5. Chốt 3 câu kiểm tra có Chẩn đoán lỗi sai (câu 1 chọn phương án bẫy sai -> hiện giải thích lỗi sai; câu 2 & 3 chọn đúng -> nhận +Xu!)
	var coins_before: int = int(state_node.get("coins"))
	game.call("open_diagnostic_quiz_session", "focus_check", "TOAN")
	var q_modal: PanelContainer = game.get("quiz_modal") as PanelContainer
	if q_modal == null or not q_modal.visible:
		printerr("FAIL: Diagnostic quiz modal did not open")
		get_tree().quit(1)
		return
	game.call("_submit_diagnostic_choice", 1) # Chọn phương án nhiễu để kiểm tra chẩn đoán lỗi sai
	var diag_lbl: Label = game.get("_lbl_quiz_diag") as Label
	if not diag_lbl.text.contains("PHÁT HIỆN CHỖ NHẦM"):
		printerr("FAIL: Wrong option did not show specific misconception diagnosis: %s" % diag_lbl.text)
		get_tree().quit(1)
		return
	game.call("_advance_diagnostic_quiz")
	game.call("_submit_diagnostic_choice", 0)
	game.call("_advance_diagnostic_quiz")
	game.call("_submit_diagnostic_choice", 0)
	game.call("_advance_diagnostic_quiz")

	if int(state_node.get("coins")) <= coins_before or int(state_node.get("total_practiced_in_cafe")) != 3:
		printerr("FAIL: Completing 3-question checkup did not award coins or track practiced count")
		get_tree().quit(1)
		return

	# 6. Chuyển sang Thách Đấu Nhóm
	game.call("switch_zone", "group-study-room")
	await get_tree().process_frame
	var group_hud: PanelContainer = game.get("boss_hud") as PanelContainer
	if group_hud == null or not group_hud.visible:
		printerr("FAIL: Group challenge HUD did not appear in group-study-room")
		get_tree().quit(1)
		return

	print("GODOT_HEADLESS_TEST_PASS coins=%d practiced=%d channel=%s hero=%s" % [
		int(state_node.get("coins")),
		int(state_node.get("total_practiced_in_cafe")),
		str(state_node.get("current_channel_id")),
		str(state_node.get("hero_id")),
	])
	get_tree().quit(0)

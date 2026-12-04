extends Node

## Kiểm thử Headless tự động dự án Godot 4.3 `game_godot/` (`TC-05` + `T131`).

func _ready() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	var state_node: Node = get_node_or_null("/root/CafeState")
	if state_node == null:
		printerr("FAIL: Autoload CafeState missing")
		get_tree().quit(1)
		return

	if not ResourceLoader.exists("res://resources/characters/an-nhien.tres") or not ResourceLoader.exists("res://resources/characters/ms-vy-anh.tres"):
		printerr("FAIL: Character SpriteFrames .tres missing")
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

	# 1. Mới vào game phải mở Sảnh Chờ (lobby_modal) trước, Mic mặc định TẮT
	var lobby: Control = game.get("lobby_modal") as Control
	if lobby == null or not lobby.visible:
		printerr("FAIL: Startup lobby_modal must be visible first on entering game")
		get_tree().quit(1)
		return
	if bool(state_node.get("mic_active")):
		printerr("FAIL: Mic must be OFF by default")
		get_tree().quit(1)
		return

	# Chọn nhân vật Gia Huy + Kênh #02 rồi bước vào quán (Online-First: 0 bot giả khi chưa có WS peer thật)
	var initial_peers: Dictionary = state_node.get("remote_peers")
	if not initial_peers.is_empty():
		printerr("FAIL: Online-first CafeState must not seed fake offline peer bots")
		get_tree().quit(1)
		return
	game.call("enter_cafe_from_lobby", "gia-huy", "channel_02")
	await get_tree().process_frame
	if lobby.visible or str(state_node.get("hero_id")) != "gia-huy" or str(state_node.get("current_channel_id")) != "channel_02":
		printerr("FAIL: enter_cafe_from_lobby did not apply hero/channel or hide lobby")
		get_tree().quit(1)
		return
	var after_join_peers: Dictionary = state_node.get("remote_peers")
	if not after_join_peers.is_empty():
		printerr("FAIL: join_world_channel seeded fake offline bots instead of waiting for real WS peers")
		get_tree().quit(1)
		return

	# 2. Gửi Bong bóng Chat trên đầu nhân vật & bật Mic Bàn học
	state_node.call("send_cafe_chat", "Cùng ôn Toán 12 nhé!")
	var player: CharacterBody2D = game.get_node("YSortWorld/ActorsLayer/Player") as CharacterBody2D
	if str(player.get("active_bubble_text")) != "Cùng ôn Toán 12 nhé!":
		printerr("FAIL: Overhead chat bubble did not appear on player")
		get_tree().quit(1)
		return
	state_node.call("request_or_toggle_mic")
	if not bool(state_node.get("mic_active")):
		printerr("FAIL: Mic did not toggle active in local headless test")
		get_tree().quit(1)
		return

	# 3. Di chuyển Player qua PhysicsServer2D thật
	var start_pos: Vector2 = player.global_position
	player.set("virtual_joy_vector", Vector2(1.0, 0.0))
	for _i in range(6):
		await get_tree().physics_frame
	player.set("virtual_joy_vector", Vector2.ZERO)
	if player.global_position.x <= start_pos.x:
		printerr("FAIL: Player CharacterBody2D did not move")
		get_tree().quit(1)
		return

	# 4. Kiểm tra NPC AI khung asset thật (StyleBoxTexture dialogue-box-frame.png) + Vietsub gõ nhịp + nhãn Tiếng Việt không lọt TIENG_ANH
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
	vy_npc.call("set_highlighted", true, player.global_position)
	if str(vy_npc.get("active_ambient_text")).is_empty():
		printerr("FAIL: Living NPC did not emit ambient speech bubble when player approached")
		get_tree().quit(1)
		return
	game.call("_interact_with_npc", vy_npc)
	var npc_modal: PanelContainer = game.get("npc_modal") as PanelContainer
	var panel_sb: StyleBox = npc_modal.get_theme_stylebox("panel")
	if not npc_modal.visible or not (panel_sb is StyleBoxTexture):
		printerr("FAIL: npc_modal did not bind real dialogue-box-frame.png StyleBoxTexture")
		get_tree().quit(1)
		return
	var role_btn: Button = game.get("btn_npc_role_boss") as Button
	if role_btn.text.contains("TIENG_ANH") or not role_btn.text.contains("Tiếng Anh"):
		printerr("FAIL: NPC role button still showed raw TIENG_ANH instead of Tiếng Anh: %s" % role_btn.text)
		get_tree().quit(1)
		return
	game.call("_on_npc_starter_chip_pressed", 0)
	game.call("reveal_full_vietsub")
	var speech_lbl: Label = game.get("lbl_npc_speech") as Label
	if speech_lbl.visible_characters != -1 or not speech_lbl.text.contains("Hardly"):
		printerr("FAIL: Starter chip did not produce smart Inversion reply: %s" % speech_lbl.text)
		get_tree().quit(1)
		return
	var turns_saved: Array = state_node.call("get_npc_recent_turns", "ms-vy-anh")
	if turns_saved.size() < 2:
		printerr("FAIL: Multi-turn NPC history was not recorded")
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# 4b. Chuyển qua đủ 4 bản đồ
	for zone_id in ["solo-study-room", "group-study-room", "boss-arena", "cafe-main"]:
		game.call("switch_zone", zone_id)
		await get_tree().process_frame

	# 5. Đặt Đồng hồ Đốt giờ -> hoàn thành -> nhận Xu
	var coins_before: int = int(state_node.get("coins"))
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Ôn Oxyz")
	state_node.set("burn_remaining_seconds", 1)
	state_node.call("_process", 1.2)
	if not bool(state_node.get("burn_completed_unclaimed")):
		printerr("FAIL: Burn clock did not transition to completed_unclaimed")
		get_tree().quit(1)
		return
	var gained: int = int(state_node.call("claim_burn_clock_reward"))
	if gained < 15 or int(state_node.get("coins")) != coins_before + gained:
		printerr("FAIL: Burn clock reward coins mismatch")
		get_tree().quit(1)
		return

	# 6. Order món tại Quầy Minh Barista & Thắng 1 ải Sân Đấu Boss
	var ordered: bool = bool(state_node.call("order_menu_item", "tra-dao-cam-sa"))
	if not ordered:
		printerr("FAIL: Minh Barista order failed")
		get_tree().quit(1)
		return
	var boss_reward: int = int(state_node.call("award_boss_victory", 1))
	if boss_reward != 25 or int(state_node.get("stage_level")) != 2:
		printerr("FAIL: Boss victory progression failed")
		get_tree().quit(1)
		return

	print("GODOT_HEADLESS_TEST_PASS coins=%d stage=%d channel=%s hero=%s pos=%.1f,%.1f" % [
		int(state_node.get("coins")),
		int(state_node.get("stage_level")),
		str(state_node.get("current_channel_id")),
		str(state_node.get("hero_id")),
		player.global_position.x,
		player.global_position.y,
	])
	game.queue_free()
	get_tree().quit(0)

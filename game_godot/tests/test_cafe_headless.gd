extends Node

## Kiểm thử Headless tự động dự án Godot 4.3 `game_godot/` chạy trên `SceneTree` + `PhysicsServer2D` thật (`TC-05`).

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

	# Đợi 2 khung hình vật lý để PhysicsServer2D đăng ký đầy đủ World2D space
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 1. Di chuyển Player qua PhysicsServer2D thật
	var player: CharacterBody2D = game.get_node("YSortWorld/ActorsLayer/Player") as CharacterBody2D
	var start_pos: Vector2 = player.global_position
	player.set("virtual_joy_vector", Vector2(1.0, 0.0))
	for _i in range(6):
		await get_tree().physics_frame
	player.set("virtual_joy_vector", Vector2.ZERO)
	if player.global_position.x <= start_pos.x:
		printerr("FAIL: Player CharacterBody2D did not move")
		get_tree().quit(1)
		return

	# 2. Chuyển qua đủ 4 bản đồ
	for zone_id in ["solo-study-room", "group-study-room", "boss-arena", "cafe-main"]:
		game.call("switch_zone", zone_id)
		await get_tree().process_frame

	# 3. Đặt Đồng hồ Đốt giờ -> hoàn thành -> nhận Xu
	var coins_before: int = int(state_node.get("coins"))
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Ôn Oxyz")
	state_node.set("burn_remaining_seconds", 1)
	state_node.call("_process", 1.2)
	if not bool(state_node.get("burn_completed_unclaimed")):
		printerr("FAIL: Burn clock did not transition to completed_unclaimed")
		get_tree().quit(1)
		return
	var gained: int = int(state_node.call("claim_burn_clock_reward"))
	if gained < 8 or int(state_node.get("coins")) != coins_before + gained:
		printerr("FAIL: Burn clock reward coins mismatch")
		get_tree().quit(1)
		return

	# 4. Order món tại Quầy Minh Barista
	var ordered: bool = bool(state_node.call("order_menu_item", "tra-dao-cam-sa"))
	if not ordered:
		printerr("FAIL: Minh Barista order failed")
		get_tree().quit(1)
		return

	# 5. Thắng 1 ải Sân Đấu Boss
	var boss_reward: int = int(state_node.call("award_boss_victory", 1))
	if boss_reward <= 0 or int(state_node.get("stage_level")) != 2:
		printerr("FAIL: Boss victory progression failed")
		get_tree().quit(1)
		return

	print("GODOT_HEADLESS_TEST_PASS coins=%d stage=%d pos=%.1f,%.1f" % [
		int(state_node.get("coins")),
		int(state_node.get("stage_level")),
		player.global_position.x,
		player.global_position.y,
	])
	game.queue_free()
	get_tree().quit(0)

extends Node

## Kiểm thử Headless tự động dự án Godot 4.3 `game_godot/` (`T131` + `T132` + `T133` + `T135`).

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

	# 0. Kiểm tra xóa sạch câu tiệm cận cơ bản 1 bước
	for q_item in CafeStateModel.DIAGNOSTIC_QUIZ_BANK:
		var prompt_s: String = str(q_item.get("q", ""))
		if prompt_s.contains("2x - 1)/(x + 3)") or prompt_s.contains("2x + 1)/(x - 3)"):
			printerr("FAIL: Trivial 1-step asymptote question still present in DIAGNOSTIC_QUIZ_BANK")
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

	# 4. Vào Phòng Tập Trung -> hiện Đồng hồ Pixel trên bàn + Bảng 3 bước rõ ràng
	game.call("switch_zone", "solo-study-room")
	await get_tree().process_frame
	var focus_panel: PanelContainer = game.get("focus_room_panel") as PanelContainer
	var desk_clk: AnimatedSprite2D = game.get("desk_clock_sprite") as AnimatedSprite2D
	if focus_panel == null or not focus_panel.visible or desk_clk == null or desk_clk.scale.x < 0.8 or desk_clk.z_index < 1:
		printerr("FAIL: Focus room did not display large Pixel Clock and 3-step panel")
		get_tree().quit(1)
		return
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Ôn Vectơ Oxyz")

	# 5. Kiểm tra Đề Chuẩn THPT đủ 3 Phần rõ chữ (PHẦN I -> PHẦN II Đúng/Sai a,b,c,d -> PHẦN III Trả lời ngắn)
	var coins_before: int = int(state_node.get("coins"))
	game.call("open_diagnostic_quiz_session", "focus_check", "TOAN")
	var q_modal: PanelContainer = game.get("quiz_modal") as PanelContainer
	var part_badge: Label = game.get("_lbl_quiz_part_badge") as Label
	if q_modal == null or not q_modal.visible or not part_badge.text.contains("PHẦN I"):
		printerr("FAIL: Quiz Part I header missing")
		get_tree().quit(1)
		return
	game.call("_submit_diagnostic_choice", 1) # Chọn phương án nhiễu B ở Phần I
	var diag_lbl: Label = game.get("_lbl_quiz_diag") as Label
	if not diag_lbl.text.contains("PHÁT HIỆN CHỖ NHẦM"):
		printerr("FAIL: Wrong option in Part I did not show misconception diagnosis: %s" % diag_lbl.text)
		get_tree().quit(1)
		return

	# Sang PHẦN II: Đúng / Sai 4 mệnh đề a, b, c, d
	game.call("_advance_diagnostic_quiz")
	if not part_badge.text.contains("PHẦN II") or not (game.get("_quiz_tf_box") as Control).visible:
		printerr("FAIL: Quiz Part II True/False 4-statement UI did not appear")
		get_tree().quit(1)
		return
	game.call("_set_quiz_tf_choice", 0, true)
	game.call("_set_quiz_tf_choice", 1, false)
	game.call("_set_quiz_tf_choice", 2, true)
	game.call("_set_quiz_tf_choice", 3, false)
	game.call("_submit_diagnostic_true_false")
	if not diag_lbl.text.contains("1,00 / 1,00 điểm"):
		printerr("FAIL: Part II True/False 4/4 did not award 1,00 score: %s" % diag_lbl.text)
		get_tree().quit(1)
		return

	# Sang PHẦN III: Trả lời ngắn (tự điền đáp số 18)
	game.call("_advance_diagnostic_quiz")
	if not part_badge.text.contains("PHẦN III") or not (game.get("_quiz_short_box") as Control).visible:
		printerr("FAIL: Quiz Part III Short Answer UI did not appear")
		get_tree().quit(1)
		return
	game.call("_submit_diagnostic_short_answer", "18")
	if not diag_lbl.text.contains("0,50 / 0,50 điểm"):
		printerr("FAIL: Part III Short Answer '18' did not evaluate as correct: %s" % diag_lbl.text)
		get_tree().quit(1)
		return
	game.call("_advance_diagnostic_quiz")

	if int(state_node.get("coins")) <= coins_before or int(state_node.get("total_practiced_in_cafe")) != 3:
		printerr("FAIL: Completing 3-Part THPT exam did not award coins or track practiced count")
		get_tree().quit(1)
		return

	# 5b. Kiểm tra Bảng Chữa Đề Chi Tiết sau khi làm xong & Giải lại riêng câu vừa sai (T136)
	game.call("open_post_exam_solution_review")
	var rev_modal: PanelContainer = game.get("exam_review_modal") as PanelContainer
	var rev_vbox: VBoxContainer = game.get("_exam_review_vbox") as VBoxContainer
	var btn_retry_wrong: Button = game.get("_btn_exam_review_retry_wrong") as Button
	if rev_modal == null or not rev_modal.visible or rev_vbox == null or rev_vbox.get_child_count() != 3:
		printerr("FAIL: Post-exam solution review modal did not render all 3 question solution cards")
		get_tree().quit(1)
		return
	if btn_retry_wrong == null or not btn_retry_wrong.visible or not btn_retry_wrong.text.contains("1"):
		printerr("FAIL: Retry wrong questions button did not identify the 1 wrong question")
		get_tree().quit(1)
		return
	game.call("_retry_wrong_questions_from_review")
	if not q_modal.visible or (game.get("_quiz_set") as Array).size() != 1:
		printerr("FAIL: _retry_wrong_questions_from_review did not reload only the 1 wrong item")
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# 5c. Kiểm tra chuẩn QĐ 764 nhóm môn KHXH (Lịch sử đúng 2 Phần + Đoạn Tư Liệu) & Tiếng Anh (MCQ mới)
	var hist_set: Array = state_node.call("get_questions_for_subject", "LICH_SU", 3)
	if hist_set.size() != 2 or str(hist_set[0].get("format", "")) != "mcq" or str(hist_set[1].get("format", "")) != "true_false_4":
		printerr("FAIL: LICH_SU must strictly follow QĐ 764 2-part format (Part I MCQ + Part II True/False)")
		get_tree().quit(1)
		return
	if str(hist_set[1].get("context_passage", "")).is_empty():
		printerr("FAIL: LICH_SU Part II True/False must include historical context_passage")
		get_tree().quit(1)
		return
	var eng_set: Array = state_node.call("get_questions_for_subject", "TIENG_ANH", 3)
	if eng_set.is_empty() or str(eng_set[0].get("format", "")) != "mcq":
		printerr("FAIL: TIENG_ANH must use QĐ 764 MULTIPLE_CHOICE format")
		get_tree().quit(1)
		return

	# 5d. Kiểm tra Sân Boss 9 Môn THPT đã mở khóa đầy đủ (không khóa cứng ở Boss Tiếng Anh — T137)
	if CafeStateModel.CORE_9_BOSS_SUBJECTS.size() != 9:
		printerr("FAIL: CORE_9_BOSS_SUBJECTS must contain all 9 THPT subjects")
		get_tree().quit(1)
		return
	game.call("switch_zone", "boss-arena")
	await get_tree().process_frame
	var b_hud: PanelContainer = game.get("boss_hud") as PanelContainer
	if b_hud == null or not b_hud.visible:
		printerr("FAIL: boss_hud must be visible inside boss-arena")
		get_tree().quit(1)
		return
	for b_subj in CafeStateModel.CORE_9_BOSS_SUBJECTS:
		var b_spec: Dictionary = CafeStateModel.get_boss_for_subject(b_subj)
		if b_subj != "TIENG_ANH" and str(b_spec.get("sprite", "")) == "boss-ngu-phap":
			printerr("FAIL: Non-English subject %s wrongly locked to boss-ngu-phap" % b_subj)
			get_tree().quit(1)
			return
	game.call("select_boss_subject", "TIN_HOC")
	await get_tree().process_frame
	var tin_set: Array = state_node.call("get_questions_for_subject", "TIN_HOC", 3)
	if str(state_node.get("active_boss_subject")) != "TIN_HOC" or tin_set.size() != 3:
		printerr("FAIL: Switching Boss to TIN_HOC did not load 3-part Informatics exam")
		get_tree().quit(1)
		return

	# 6. Kiểm tra Mã Phòng Bạn Bè (#MC-8899) tự đồng bộ hostZone & Xóa Cache Phòng
	game.call("open_room_cache_modal")
	var rc_modal: PanelContainer = game.get("room_cache_modal") as PanelContainer
	if rc_modal == null or not rc_modal.visible:
		printerr("FAIL: room_cache_modal did not open")
		get_tree().quit(1)
		return
	var joined_ok: bool = bool(game.call("join_friend_room_from_ui", "MC-8899"))
	if not joined_ok or str(state_node.get("current_channel_id")) != "room_MC8899" or str(state_node.call("get_shareable_room_code")) != "MC-8899":
		printerr("FAIL: Joining friend room code MC-8899 failed")
		get_tree().quit(1)
		return

	# Giả lập nhận gói channel_welcome từ phòng bạn bè đang ngồi ở Thách Đấu Nhóm (group-study-room)
	state_node.call("_handle_ws_packet", {
		"type": "channel_welcome",
		"channelId": "room_MC8899",
		"isPrivateRoom": true,
		"hostZone": "group-study-room",
		"peers": [
			{"peerId": "friend_01", "alias": "Minh 12A1", "heroId": "an-nhien", "gradeLevel": "Lớp 12", "zone": "group-study-room", "x": 520, "y": 460}
		]
	})
	await get_tree().process_frame
	if str(state_node.get("current_zone")) != "group-study-room" or (state_node.get("remote_peers") as Dictionary).size() != 1:
		printerr("FAIL: Joining friend room did not auto-sync to hostZone 'group-study-room'")
		get_tree().quit(1)
		return

	# Xóa Cache Phòng -> dọn sạch bóng ma peer & lịch sử tạm
	game.call("clear_room_cache_from_ui")
	await get_tree().process_frame
	if not (state_node.get("remote_peers") as Dictionary).is_empty():
		printerr("FAIL: clear_room_cache_from_ui did not purge cached remote_peers")
		get_tree().quit(1)
		return

	# 7. T138: Kiểm tra Phòng Tổ Đội Boss Raid 16-Bit (3 người -> Ready Gate -> Crit & Counterattack), Đấu Nhóm 2v2 & NPC Persona
	game.call("switch_zone", "boss-arena")
	game.call("open_raid_party_lobby", "coop", 3)
	await get_tree().process_frame
	if bool(state_node.call("can_start_raid_battle")):
		printerr("FAIL: Co-op Raid must require leader Ready before starting")
		get_tree().quit(1)
		return
	state_node.call("toggle_player_raid_ready")
	if not bool(state_node.call("can_start_raid_battle")):
		printerr("FAIL: Co-op Raid should be ready once all 3 party members are Ready")
		get_tree().quit(1)
		return
	state_node.call("start_raid_battle")
	var boss_hp_init: int = int(state_node.get("raid_boss_hp"))
	var turn_crit: Dictionary = state_node.call("resolve_raid_combat_turn", true, 100, 6000, false)
	if not bool(turn_crit["is_crit"]) or int(state_node.get("raid_boss_hp")) >= boss_hp_init or int(state_node.get("raid_party_combo")) != 1:
		printerr("FAIL: Fast accurate Raid answer must trigger Crit damage and Combo x1")
		get_tree().quit(1)
		return
	var turn_wrong: Dictionary = state_node.call("resolve_raid_combat_turn", false, 0, 12000, false)
	if int(turn_wrong["counter_damage"]) <= 0 or int(state_node.get("raid_party_combo")) != 0:
		printerr("FAIL: Wrong Raid answer must reset Combo to 0 and trigger Boss Counterattack")
		get_tree().quit(1)
		return

	# Đấu Nhóm 2v2 & Persona Engine
	game.call("start_team_pvp_battle_screen", "2v2", "TOAN")
	await get_tree().process_frame
	var sb_2v2: Dictionary = state_node.call("record_team_pvp_turn", 0, true, 100, 9000)
	if int(sb_2v2["alpha_score"]) <= 100 or int(sb_2v2["alpha_count"]) != 2 or int(sb_2v2["omega_count"]) != 2:
		printerr("FAIL: 2v2 Team PvP scoreboard did not aggregate accuracy + speed bonus properly")
		get_tree().quit(1)
		return
	state_node.set("just_defeated_boss_level", 4)
	var gruff_line: String = str(state_node.call("get_npc_contextual_greeting", "bao-thach-thuc", ""))
	var cheerful_line: String = str(state_node.call("get_npc_contextual_greeting", "minh-barista", ""))
	if gruff_line == cheerful_line or not gruff_line.contains("Cấp 4"):
		printerr("FAIL: NPC Persona Engine did not differentiate Gruff vs Cheerful boss-victory greeting")
		get_tree().quit(1)
		return

	print("GODOT_HEADLESS_TEST_PASS coins=%d practiced=%d room=%s zone=%s hero=%s" % [
		int(state_node.get("coins")),
		int(state_node.get("total_practiced_in_cafe")),
		str(state_node.call("get_shareable_room_code")),
		str(state_node.get("current_zone")),
		str(state_node.get("hero_id")),
	])
	get_tree().quit(0)

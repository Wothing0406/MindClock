extends Node

## Kiểm thử Headless tự động dự án Godot 4.3 `game_godot/` (`T131` + `T132` + `T133` + `T135`).

func _ready() -> void:
	call_deferred("_run_suite")


func _maybe_capture(fname: String) -> void:
	var cdir: String = OS.get_environment("MINDCLOCK_CAPTURE_DIR").strip_edges()
	if cdir.is_empty():
		return
	for _i in range(10):
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(cdir.path_join(fname))


func _run_suite() -> void:
	var state_node: Node = get_node_or_null("/root/CafeState")
	if state_node == null:
		printerr("FAIL: Autoload CafeState missing")
		get_tree().quit(1)
		return
	state_node.set("today_focus_minutes", 0)
	state_node.set("audio_muted", false)
	state_node.set("reduce_motion", false)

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

	# 3. NPC sống động + khung vẽ thật dialogue-box-frame.png + chip chủ đề 1 chạm (đổi môn -> mentor trong Sảnh tự đổi theo!)
	state_node.set("burn_subject", "TIENG_ANH")
	game.call("switch_zone", "cafe-main")
	await get_tree().process_frame
	var npcs: Array = game.get("spawned_npcs")
	var vy_npc: Node2D = null
	for n in npcs:
		if str(n.get("npc_slug")) == "ms-vy-anh":
			vy_npc = n
			break
	if vy_npc == null:
		printerr("FAIL: Ms Vy Anh NPC missing in cafe-main when burn_subject=TIENG_ANH")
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

	# 4. Kiểm tra Sảnh Quán không đặt đồng hồ đốt giờ và chỉ giữ đúng 3 NPC vai trò rõ (Barista + Dẫn đường + Mentor môn đang học)
	if game.get("desk_clock_sprite") != null or (game.get("spawned_npcs") as Array).size() != 3:
		printerr("FAIL: Cafe Lobby (cafe-main) must have no burn-clock desk and display strictly 3 purposeful NPCs")
		get_tree().quit(1)
		return
	state_node.set("burn_subject", "TOAN")

	# Giả lập có người chơi khác đang ở solo-study-room -> khi ta vào Phòng Solo vẫn phải ẩn sạch 100% (0 spawned_peers)!
	(state_node.get("remote_peers") as Dictionary)["stranger_01"] = {
		"peerId": "stranger_01",
		"alias": "Người lạ",
		"heroId": "gia-huy",
		"gradeLevel": "Lớp 12",
		"zone": "solo-study-room",
		"x": 620,
		"y": 460,
	}
	game.call("switch_zone", "solo-study-room")
	await get_tree().process_frame
	var focus_panel: PanelContainer = game.get("focus_room_panel") as PanelContainer
	var desk_clk: AnimatedSprite2D = game.get("desk_clock_sprite") as AnimatedSprite2D
	if focus_panel == null or not focus_panel.visible or desk_clk == null or desk_clk.scale.x < 0.25 or desk_clk.scale.x > 0.45 or desk_clk.z_index < 1:
		printerr("FAIL: Focus room did not display proportional desk Pixel Clock and Solo study panel")
		get_tree().quit(1)
		return
	if not (game.get("spawned_peers") as Dictionary).is_empty() or (game.get("chat_bar") as Control).visible:
		printerr("FAIL: Solo Study Room must strictly isolate 1 player (0 remote peers, chat_bar hidden)")
		get_tree().quit(1)
		return
	var solo_npcs: Array = game.get("spawned_npcs") as Array
	if solo_npcs.size() != 1 or str((solo_npcs[0] as Node2D).get("subject_code")) != str(state_node.get("burn_subject")):
		printerr("FAIL: T144 Solo Study Room must spawn strictly 1 mentor NPC matching selected subject")
		get_tree().quit(1)
		return
	(state_node.get("remote_peers") as Dictionary).clear()
	await _maybe_capture("t141_01_solo_room_warm_cafe.png")

	# T146: Kiểm tra Stardew HUD + Hotbar đáy + Ngồi đúng ghế & NameTag không đè đồng hồ/ly nước + Floating Joystick
	var sw_panel: PanelContainer = game.get("stardew_hud_panel") as PanelContainer
	var b_hotbar: PanelContainer = game.get("bottom_hotbar") as PanelContainer
	var top_pill: PanelContainer = game.get("top_nav_bar") as PanelContainer
	if sw_panel == null or not sw_panel.visible or b_hotbar == null or not b_hotbar.visible or top_pill.size.x > 240.0:
		printerr("FAIL: T146 Stardew HUD + bottom_hotbar + compact top_nav_bar pill failed layout check")
		get_tree().quit(1)
		return
	var name_lbl: Label = player.get_node("NameTag") as Label
	var drink_sp: Sprite2D = game.get("served_drink_sprite") as Sprite2D
	if name_lbl.offset_top < 0.0 or drink_sp == null or absf(desk_clk.position.x - 640.0) < 60.0 or absf(drink_sp.position.x - 640.0) < 60.0:
		printerr("FAIL: T146 Sitting NameTag or desk props still overlap center seat")
		get_tree().quit(1)
		return

	# T146: Kiểm tra Tự đóng bảng Solo khi bắt đầu học + NPC kiểm tra khi Nghỉ 5p / Tạm dừng
	game.call("start_solo_focus_from_ui", 25, "spaced_pomodoro")
	if focus_panel.visible or not bool(state_node.get("burn_running")):
		printerr("FAIL: T146 Starting Solo clock did not auto-hide focus_room_panel")
		get_tree().quit(1)
		return
	game.call("_request_break_or_pause_with_npc_check", "pause")
	await get_tree().process_frame
	var break_q_modal: PanelContainer = game.get("quiz_modal") as PanelContainer
	if not break_q_modal.visible or (game.get("_quiz_set") as Array).size() != 1:
		printerr("FAIL: T146 Pausing running timer did not open 1-question NPC break check")
		get_tree().quit(1)
		return
	var bq: Array = game.get("_quiz_set") as Array
	var bq_wrong: int = (int(bq[0].get("correct", 0)) + 1) % 4
	game.call("_submit_diagnostic_choice", bq_wrong)
	game.call("_advance_diagnostic_quiz")
	var pen_modal: PanelContainer = game.get("break_penalty_modal") as PanelContainer
	if pen_modal == null or not pen_modal.visible:
		printerr("FAIL: T146 Wrong break check did not prompt coin/annoyance penalty choice")
		get_tree().quit(1)
		return
	var exp_before_pen: int = int(state_node.get("streak"))
	game.call("resolve_break_penalty_choice", false)
	if not bool(state_node.get("npc_annoy_active")) or not bool((solo_npcs[0] as Node2D).get("is_annoying_player")) or int(state_node.get("streak")) != exp_before_pen:
		printerr("FAIL: T146 Choosing annoyance mode did not activate NPC desk nagging cleanly")
		get_tree().quit(1)
		return
	var coins_before_fee: int = int(state_node.get("coins"))
	game.call("resolve_break_penalty_choice", true)
	if int(state_node.get("coins")) != coins_before_fee - 5 or bool(state_node.get("npc_annoy_active")):
		printerr("FAIL: T146 Paying 5 Xu treat did not settle NPC annoyance cleanly")
		get_tree().quit(1)
		return

	# T147: Kiểm tra nút Đóng không được lách break_check + Shop Decor Phòng Solo + Thẻ Bảo Lưu Chuỗi + Wall-Clock 00:00
	game.call("start_solo_focus_from_ui", 25, "spaced_pomodoro")
	game.call("_request_break_or_pause_with_npc_check", "pause")
	game.call("_on_quiz_close_pressed")
	if not pen_modal.visible:
		printerr("FAIL: T147 Closing break_check via Đóng button must route to break_penalty_modal instead of bypassing")
		get_tree().quit(1)
		return
	pen_modal.visible = false

	state_node.set("coins", int(state_node.get("coins")) + 120)
	var decor_res: Dictionary = state_node.call("order_decor_item", "den_am_sunset")
	if not bool(decor_res.get("equipped", false)):
		decor_res = state_node.call("order_decor_item", "den_am_sunset")
	var cat_res: Dictionary = state_node.call("order_decor_item", "meo_ngu_ban")
	if not bool(cat_res.get("equipped", false)):
		cat_res = state_node.call("order_decor_item", "meo_ngu_ban")
	var shield_res: Dictionary = state_node.call("buy_streak_shield")
	game.call("_sync_desk_visuals")
	var decor_group: Node2D = game.get("_solo_decor_group") as Node2D
	if not bool(decor_res.get("ok", false)) or not bool(cat_res.get("ok", false)) or not bool(shield_res.get("ok", false)) or decor_group == null or decor_group.get_child_count() < 2:
		printerr("FAIL: T147 Solo Decor Shop, Streak Shield, or desk decor visual group failed")
		get_tree().quit(1)
		return

	game.call("_close_all_modals")
	game.call("start_solo_focus_from_ui", 25, "spaced_pomodoro")
	state_node.call("debug_rewind_wall_clock_seconds", 1600.0)
	await get_tree().process_frame
	if int(state_node.get("burn_remaining_seconds")) != 0 or not bool(state_node.get("burn_completed_unclaimed")) or not break_q_modal.visible:
		printerr("FAIL: T147 Wall-clock timer reaching 00:00 did not auto-trigger focus_check quiz")
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# T146: Kiểm tra Floating Joystick di chuyển theo vị trí ngón tay
	var touch_ev := InputEventScreenTouch.new()
	touch_ev.index = 1
	touch_ev.pressed = true
	touch_ev.position = Vector2(238, 520)
	game.call("_unhandled_input", touch_ev)
	if Vector2(game.get("joy_base_pos")).distance_to(Vector2(238, 520)) > 2.0:
		printerr("FAIL: T146 Floating joystick did not snap base to touch point")
		get_tree().quit(1)
		return
	var rel_ev := InputEventScreenTouch.new()
	rel_ev.index = 1
	rel_ev.pressed = false
	rel_ev.position = Vector2(238, 520)
	game.call("_unhandled_input", rel_ev)

	# Kiểm tra chuyển đổi Học Ngắt Quãng (25p học / 5p nghỉ) & Học Chuyên Sâu (45-90p khóa chuyên đề)
	state_node.call("start_pomodoro_break_5m")
	if str(state_node.get("pomodoro_phase")) != "BREAK" or int(state_node.get("burn_remaining_seconds")) != 300:
		printerr("FAIL: Spaced Pomodoro 5m break did not set BREAK phase with 300s")
		get_tree().quit(1)
		return
	state_node.call("set_solo_study_mode", "deep_work")
	state_node.set("deep_focus_topic_id", "xac_suat_co_dieu_kien")
	var deep_qset: Array = state_node.call("get_questions_for_subject", "TOAN", 3)
	if str(deep_qset[0].get("topic_id", "")) != "xac_suat_co_dieu_kien":
		printerr("FAIL: Deep Work mode did not lock generated Part I question to chosen deep_focus_topic_id")
		get_tree().quit(1)
		return
	state_node.call("set_solo_study_mode", "spaced_pomodoro")
	var dyn_set_1: Array = state_node.call("get_questions_for_subject", "TOAN", 3)
	var dyn_set_2: Array = state_node.call("get_questions_for_subject", "TOAN", 3)
	if str(dyn_set_1[0].get("q", "")) == str(dyn_set_2[0].get("q", "")) or not str(dyn_set_1[0].get("source_label", "")).contains("Bộ đề") or str(dyn_set_1[0].get("source_label", "")).contains("VNHSGE"):
		printerr("FAIL: Consecutive Math question sets must rotate topics/parameters cleanly without VNHSGE jargon")
		get_tree().quit(1)
		return
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Pomodoro Toán")

	# 5. Kiểm tra Đề Chuẩn THPT đủ 3 Phần rõ chữ (PHẦN I -> PHẦN II Đúng/Sai a,b,c,d -> PHẦN III Trả lời ngắn)
	var coins_before: int = int(state_node.get("coins"))
	var practiced_before: int = int(state_node.get("total_practiced_in_cafe"))
	game.call("open_diagnostic_quiz_session", "focus_check", "TOAN")
	var q_modal: PanelContainer = game.get("quiz_modal") as PanelContainer
	var part_badge: Label = game.get("_lbl_quiz_part_badge") as Label
	if q_modal == null or not q_modal.visible or not part_badge.text.contains("PHẦN I"):
		printerr("FAIL: Quiz Part I header missing")
		get_tree().quit(1)
		return
	var active_qset: Array = game.get("_quiz_set") as Array
	var wrong_p1_idx: int = (int(active_qset[0].get("correct", 0)) + 1) % 4
	game.call("_submit_diagnostic_choice", wrong_p1_idx)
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
	var p2_stmts: Array = ((game.get("_quiz_set") as Array)[1] as Dictionary).get("statements", [])
	for si in range(mini(4, p2_stmts.size())):
		game.call("_set_quiz_tf_choice", si, bool((p2_stmts[si] as Dictionary).get("is_true", false)))
	game.call("_submit_diagnostic_true_false")
	if not diag_lbl.text.contains("1,00 / 1,00 điểm"):
		printerr("FAIL: Part II True/False 4/4 did not award 1,00 score: %s" % diag_lbl.text)
		get_tree().quit(1)
		return

	# Sang PHẦN III: Trả lời ngắn (điền đáp số chuẩn của bài động vừa sinh)
	game.call("_advance_diagnostic_quiz")
	if not part_badge.text.contains("PHẦN III") or not (game.get("_quiz_short_box") as Control).visible:
		printerr("FAIL: Quiz Part III Short Answer UI did not appear")
		get_tree().quit(1)
		return
	var expected_sa: String = str(active_qset[2].get("answer", "18"))
	game.call("_submit_diagnostic_short_answer", expected_sa)
	if not diag_lbl.text.contains("0,50 / 0,50 điểm"):
		printerr("FAIL: Part III Short Answer '%s' did not evaluate as correct: %s" % [expected_sa, diag_lbl.text])
		get_tree().quit(1)
		return
	game.call("_advance_diagnostic_quiz")

	if int(state_node.get("coins")) <= coins_before or int(state_node.get("total_practiced_in_cafe")) != practiced_before + 3:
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

	# 5d. Kiểm tra Sân Boss 12 Môn THPT đã mở khóa đầy đủ (gồm GDKT_PL, CONG_NGHE_CN, CONG_NGHE_NN)
	if CafeStateModel.CORE_9_BOSS_SUBJECTS.size() < 12:
		printerr("FAIL: CORE_9_BOSS_SUBJECTS must contain all 12 THPT subjects")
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
	game.call("select_boss_subject", "HOA_HOC")
	await _maybe_capture("t141_02_boss_arena_hoa_aura.png")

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

	# 7. T138 + T139 + T144: Kiểm tra Phòng Tổ Đội Boss Raid 16-Bit (mặc định slot trống chờ bạn thật, chỉ ghép AI khi chủ động bật +Ghép AI)
	game.call("switch_zone", "boss-arena")
	game.call("open_raid_party_lobby", "coop", 3)
	await get_tree().process_frame
	var coop_members_default: Array = state_node.get("raid_members") as Array
	if coop_members_default.size() != 3 or not bool(coop_members_default[1].get("is_empty_slot", false)):
		printerr("FAIL: T144 Co-op Raid must NOT auto-fill AI bots before user invites or opts in")
		get_tree().quit(1)
		return
	if bool(state_node.call("can_start_raid_battle")):
		printerr("FAIL: Co-op Raid with empty slots must require inviting friends or toggling AI companions")
		get_tree().quit(1)
		return
	state_node.call("toggle_raid_ai_allies", true)
	game.call("_refresh_raid_lobby_ui")
	await get_tree().process_frame
	if bool(state_node.call("can_start_raid_battle")):
		printerr("FAIL: Co-op Raid must still require leader Ready before starting")
		get_tree().quit(1)
		return
	state_node.call("toggle_player_raid_ready")
	if not bool(state_node.call("can_start_raid_battle")):
		printerr("FAIL: Co-op Raid should be ready once all 3 party members are Ready")
		get_tree().quit(1)
		return
	state_node.call("start_raid_battle")
	game.call("open_diagnostic_quiz_session", "boss_battle", "TOAN")
	await get_tree().process_frame

	var lb_dock: PanelContainer = game.get("live_boss_dock") as PanelContainer
	var lb_top: PanelContainer = game.get("live_boss_top_hud") as PanelContainer
	var vfx_stage: Node2D = game.get("live_raid_vfx") as Node2D
	if q_modal.visible or lb_dock == null or not lb_dock.visible or lb_top == null or not lb_top.visible or not bool(game.get("_live_raid_active")):
		printerr("FAIL: Live on-map 16-bit Boss Raid must hide fullscreen quiz_modal and show open arena + bottom live_boss_dock")
		get_tree().quit(1)
		return
	if (game.get("_raid_ally_nodes") as Array).size() != 2:
		printerr("FAIL: 3-member Co-op Raid must spawn 2 visible ally heroes around the Giant Titan Boss")
		get_tree().quit(1)
		return
	var lobby_subj_row: GridContainer = game.get("_raid_lobby_subj_row") as GridContainer
	if lobby_subj_row == null or lobby_subj_row.get_child_count() < 12:
		printerr("FAIL: T142 raid_lobby_modal must show 12 subject buttons before battle")
		get_tree().quit(1)
		return
	for chk_s in ["GDKT_PL", "CONG_NGHE_CN", "CONG_NGHE_NN"]:
		var chk_qs: Array = state_node.call("get_questions_for_subject", chk_s, 2)
		if chk_qs.size() < 2 or str((chk_qs[0] as Dictionary).get("subject", "")) != chk_s:
			printerr("FAIL: Missing offline questions for %s (got %s)" % [chk_s, str(chk_qs)])
			get_tree().quit(1)
			return
		var kk_lbl_chk: String = str((chk_qs[0] as Dictionary).get("knowledge_kind_label", ""))
		if kk_lbl_chk.is_empty():
			printerr("FAIL: Missing knowledge_kind_label for %s" % chk_s)
			get_tree().quit(1)
			return
	for fx_chk in ["slash_teal", "counter_amber", "heal_emerald", "victory_burst", "focus_halo", "walk_dust", "theory_insight", "dawn_bell_wave", "parry_shield", "subject_crit"]:
		var fx_sf: SpriteFrames = load("res://resources/fx/%s.tres" % fx_chk) as SpriteFrames
		if fx_sf == null or fx_sf.get_animation_names().is_empty():
			printerr("FAIL: FX resource missing animations: %s" % fx_chk)
			get_tree().quit(1)
			return
		var fx_a0: StringName = StringName(fx_sf.get_animation_names()[0])
		if fx_sf.get_frame_count(fx_a0) < 4 or fx_sf.get_frame_texture(fx_a0, 0) == null:
			printerr("FAIL: FX resource %s has too few frames or missing texture: %d" % [fx_chk, fx_sf.get_frame_count(fx_a0)])
			get_tree().quit(1)
			return
	for b_chk in ["boss-dao-ham", "boss-vat-ly", "boss-phan-ung", "boss-sinh-hoc", "boss-ngu-van", "boss-lich-su", "boss-dia-ly", "boss-ngu-phap", "boss-tin-hoc", "boss-gdkt-pl", "boss-cong-nghe-cn", "boss-cong-nghe-nn"]:
		var b_sf: SpriteFrames = load("res://resources/characters/%s.tres" % b_chk) as SpriteFrames
		if b_sf == null or not b_sf.has_animation(&"hit") or not b_sf.has_animation(&"rage") or not b_sf.has_animation(&"defeat"):
			printerr("FAIL: Boss SpriteFrames %s must include hit/rage/defeat animations" % b_chk)
			get_tree().quit(1)
			return
	game.call("switch_zone", "cafe-main")
	await _maybe_capture("v2_00_cafe_main.png")
	game.call("switch_zone", "challenge-sanctuary")
	if str(state_node.get("current_zone")) != "challenge-sanctuary" or (game.get("spawned_npcs") as Array).size() < 2:
		printerr("FAIL: Dawn Sanctuary (challenge-sanctuary) must load and spawn >= 2 guide NPCs")
		get_tree().quit(1)
		return
	await _maybe_capture("v2_01_dawn_sanctuary.png")
	var math_dedup_qs: Array = state_node.call("get_questions_for_subject", "TOAN", 10)
	for mq_chk in math_dedup_qs:
		if str((mq_chk as Dictionary).get("format", "")) == "mcq":
			var opts_chk: Array = (mq_chk as Dictionary).get("options", [])
			var seen_o: Dictionary = {}
			for o_val in opts_chk:
				var o_str: String = str(o_val).strip_edges()
				if seen_o.has(o_str):
					printerr("FAIL: Duplicate MCQ option '%s' in %s" % [o_str, str(mq_chk.get("q", ""))])
					get_tree().quit(1)
					return
				seen_o[o_str] = true
	game.call("switch_zone", "group-study-room")
	await _maybe_capture("v2_02_group_study_room.png")
	game.call("switch_zone", "solo-study-room")
	var solo_drink: Sprite2D = game.get("served_drink_sprite") as Sprite2D
	var solo_clk: AnimatedSprite2D = game.get("desk_clock_sprite") as AnimatedSprite2D
	if solo_drink == null or solo_drink.scale.x > 0.16 or solo_clk == null or solo_clk.scale.x > 0.40:
		printerr("FAIL: Desk drink/clock scale is oversized (drink=%s clock=%s)" % [str(solo_drink.scale if solo_drink else Vector2.ZERO), str(solo_clk.scale if solo_clk else Vector2.ZERO)])
		get_tree().quit(1)
		return
	var orig_drink_id: String = str(state_node.get("served_drink_id"))
	state_node.set("served_drink_id", "ca-phe-sua-da")
	var cbuff: Dictionary = state_node.call("get_active_drink_buff")
	state_node.set("served_drink_id", orig_drink_id)
	if int(cbuff.get("crit_window_ms", 0)) != 21000:
		printerr("FAIL: Coffee drink buff must extend crit window to 21000ms")
		get_tree().quit(1)
		return
	var prev_eq: Array = (state_node.get("equipped_decor_ids") as Array).duplicate()
	var eq_test: Array[String] = ["den_am_sunset", "dia_lofi_vinyl", "bo_sach_thu_khoa"]
	state_node.set("equipped_decor_ids", eq_test)
	game.call("_sync_desk_visuals")
	var d_grp: Node2D = game.get("_solo_decor_group") as Node2D
	if d_grp == null or d_grp.get_child_count() < 3:
		printerr("FAIL: Real decor sprites must render in _solo_decor_group")
		get_tree().quit(1)
		return
	for d_ch in d_grp.get_children():
		if not (d_ch is Sprite2D):
			printerr("FAIL: Placeholder non-Sprite2D decor detected: %s" % d_ch.get_class())
			get_tree().quit(1)
			return
	state_node.set("equipped_decor_ids", prev_eq)
	state_node.call("start_raid_battle")
	game.call("switch_zone", "boss-arena")
	game.call("start_live_onmap_boss_raid", "TOAN")
	# Kiểm tra chuyển Pha 2 ở <= 50% HP rồi reset trận về Pha 1 sạch sẽ cho các test phía sau
	state_node.set("raid_boss_hp", int(float(state_node.get("raid_boss_max_hp")) * 0.52))
	state_node.set("raid_phase", 1)
	var ph_res: Dictionary = state_node.call("resolve_raid_combat_turn", true, 100, 12000, false, "theory")
	if int(ph_res.get("phase", 1)) != 2 or not bool(ph_res.get("phase_changed", false)):
		printerr("FAIL: Boss must transition to Phase 2 Enrage at <=50% HP (got %s)" % str(ph_res))
		get_tree().quit(1)
		return
	state_node.call("start_raid_battle")
	game.call("switch_zone", "boss-arena")
	game.call("start_live_onmap_boss_raid", "TOAN")
	var scope_lbl: Label = game.get("_lbl_live_boss_scope") as Label
	if scope_lbl == null or not scope_lbl.text.contains("Toán") or scope_lbl.text.contains("Mức:") or scope_lbl.text.contains("Gemini"):
		printerr("FAIL: T142 live_boss_top_hud must show clean student-friendly scope badge on Boss header")
		get_tree().quit(1)
		return
	if (game.get("_quiz_set") as Array).size() < 8:
		printerr("FAIL: T142 live raid must load >= 8-10 distinct questions up front instead of looping 2 hardcoded items")
		get_tree().quit(1)
		return

	# T141: Kiểm tra Boss theo môn có AnimatedSprite2D + Hào quang đổi màu theo môn + nút đáp án >= 48px
	var subj_boss_av: AnimatedSprite2D = game.get("_subject_boss_avatar") as AnimatedSprite2D
	if subj_boss_av == null or not subj_boss_av.is_playing():
		printerr("FAIL: T141 Subject Boss AnimatedSprite2D must exist and actively animate")
		get_tree().quit(1)
		return
	var toan_aura: Color = vfx_stage.get("aura_color")
	vfx_stage.call("set_subject_aura", true, game.call("_subject_aura_color", "HOA_HOC"), 5)
	var hoa_aura: Color = vfx_stage.get("aura_color")
	if toan_aura.is_equal_approx(hoa_aura) or not bool(vfx_stage.get("aura_active")):
		printerr("FAIL: T141 Subject Boss aura must be active and distinct per subject")
		get_tree().quit(1)
		return
	var dock_mcq_btns: Array = game.get("_dock_mcq_btns") as Array
	if dock_mcq_btns.size() != 4 or (dock_mcq_btns[0] as Button).custom_minimum_size.y < 48.0:
		printerr("FAIL: T141 live_boss_dock MCQ touch buttons must be >= 48px tall")
		get_tree().quit(1)
		return

	# Kiểm tra cơ chế Né / Khiên Đỡ Vòng Đỏ AoE Đập Đất của Boss
	vfx_stage.set("aoe_active", true)
	vfx_stage.set("aoe_center", (game.get("player") as Node2D).global_position)
	game.call("dodge_or_shield_boss_aoe")
	var dodge_res: Dictionary = game.call("trigger_boss_aoe_slam_now")
	if bool(dodge_res.get("hit", true)):
		printerr("FAIL: dodge_or_shield_boss_aoe must evade Boss AoE slam with 0 damage")
		get_tree().quit(1)
		return

	# Kiểm tra Trả lời ĐÚNG ngay tại Thanh Đáy -> Lao lên chém CRIT + Tia Sáng Tổ Đội + Phá Chiêu Boss
	await _maybe_capture("t141_03_live_boss_combat_touch_dock.png")
	var boss_hp_init: int = int(state_node.get("raid_boss_hp"))
	vfx_stage.set("aoe_active", true)
	var raid_q0_correct: int = int((game.get("_quiz_set") as Array)[0].get("correct", 0))
	game.call("_submit_live_dock_mcq", raid_q0_correct)
	if int(state_node.get("raid_boss_hp")) >= boss_hp_init or int(state_node.get("raid_party_combo")) != 1 or bool(vfx_stage.get("aoe_active")):
		printerr("FAIL: Correct answer in bottom dock must deal Crit damage, increment Combo, and interrupt Boss AoE")
		get_tree().quit(1)
		return
	if (vfx_stage.get("projectiles") as Array).size() < 2:
		printerr("FAIL: Party attack must spawn visible energy projectiles converging on Giant Boss")
		get_tree().quit(1)
		return

	# Sang Hiệp 2 (Đúng/Sai 4 ý) -> kiểm chứng T159 khởi đầu [null, null, null, null] (không chọn sẵn!), chặn nộp khi <4/4, và khi làm sai >=2 ý Boss Phản Đòn
	game.call("_advance_live_raid_wave")
	var init_tf_vals: Array = game.get("_dock_tf_vals") as Array
	if init_tf_vals.size() != 4 or init_tf_vals[0] != null or init_tf_vals[1] != null or init_tf_vals[2] != null or init_tf_vals[3] != null:
		printerr("FAIL: T159 True/False dock must start unselected [null, null, null, null], got: %s" % str(init_tf_vals))
		get_tree().quit(1)
		return
	var leader_hp_before_counter: int = int((state_node.get("raid_members") as Array)[0]["hp"])
	game.call("set_live_dock_tf_choice", 0, false)
	game.call("_submit_live_dock_tf")
	if bool(game.get("_quiz_answered_current")):
		printerr("FAIL: T159 _submit_live_dock_tf must NOT submit when fewer than 4/4 statements are chosen")
		get_tree().quit(1)
		return
	game.call("set_live_dock_tf_choice", 1, true)
	game.call("set_live_dock_tf_choice", 2, false)
	game.call("set_live_dock_tf_choice", 3, true)
	game.call("_submit_live_dock_tf")
	var exp0_lbl: Label = (game.get("_dock_tf_explain_labels") as Array)[0] as Label
	var exp0_after: String = exp0_lbl.text if exp0_lbl != null else ""
	if exp0_lbl == null or not exp0_lbl.visible or (not exp0_after.contains("Đáp án:") and not exp0_after.contains("✓ Đúng")):
		printerr("FAIL: T159 True/False dock must reveal inline per-statement explanation after grading: %s" % exp0_after)
		get_tree().quit(1)
		return
	var leader_hp_after_counter: int = int((state_node.get("raid_members") as Array)[0]["hp"])
	if leader_hp_after_counter >= leader_hp_before_counter or int(state_node.get("raid_party_combo")) != 0:
		printerr("FAIL: Wrong answer in bottom dock must trigger Boss Counterattack (-HP to party) and reset Combo to 0")
		get_tree().quit(1)
		return
	# T142: Trả lời tiếp thêm 3 hiệp nữa (nâng HP Boss lên 900 để không kết thúc sớm trước hiệp 5) -> kiểm chứng 5 ID khác nhau
	state_node.set("raid_boss_max_hp", 900)
	state_node.set("raid_boss_hp", 900)
	for _extra_w in range(3):
		game.call("_advance_live_raid_wave")
		var cur_q_arr: Array = game.get("_quiz_set") as Array
		if cur_q_arr.is_empty():
			printerr("FAIL: T142 Boss wave ran out of questions")
			get_tree().quit(1)
			return
		var cur_w_q: Dictionary = cur_q_arr[0]
		if str(cur_w_q.get("format", "")) == "short_answer":
			game.call("_submit_live_dock_short", str(cur_w_q.get("answer", "1")))
		elif str(cur_w_q.get("format", "")) == "true_false_4":
			for tf_i in range(4):
				game.call("set_live_dock_tf_choice", tf_i, (tf_i % 2) == 0)
			game.call("_submit_live_dock_tf")
		else:
			game.call("_submit_live_dock_mcq", int(cur_w_q.get("correct", 0)))
	var asked_ids: Array = game.get("_asked_boss_question_ids") as Array
	var unique_asked: Dictionary = {}
	for aid in asked_ids:
		unique_asked[str(aid)] = true
	if asked_ids.size() < 5 or unique_asked.size() != asked_ids.size():
		printerr("FAIL: T142 Boss combat repeated question IDs! asked=%s" % str(asked_ids))
		get_tree().quit(1)
		return
	game.call("_stop_live_onmap_boss_raid")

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

	# 8. T149 M3: Kiểm tra parse_wav_bytes_to_stream (RIFF subchunk JUNK/LIST + PCM16/PCM8 + invalid -> null)
	var sample_pcm16 := PackedByteArray([0x00, 0x00, 0x10, 0x20, 0xF0, 0xDF, 0x01, 0x02])
	var wav_junk: PackedByteArray = _build_test_wav_with_junk(24000, 1, 16, sample_pcm16)
	var parsed_stream = state_node.call("parse_wav_bytes_to_stream", wav_junk)
	if not (parsed_stream is AudioStreamWAV):
		printerr("FAIL: T149 parse_wav_bytes_to_stream failed on valid PCM16 WAV with JUNK subchunk")
		get_tree().quit(1)
		return
	var wav_st: AudioStreamWAV = parsed_stream as AudioStreamWAV
	if wav_st.mix_rate != 24000 or wav_st.format != AudioStreamWAV.FORMAT_16_BITS or wav_st.stereo or wav_st.data != sample_pcm16:
		printerr("FAIL: T149 parsed AudioStreamWAV metadata/data mismatch: mix=%d fmt=%d len=%d" % [wav_st.mix_rate, wav_st.format, wav_st.data.size()])
		get_tree().quit(1)
		return

	var sample_pcm8 := PackedByteArray([0x80, 0x90, 0xA0, 0x70])
	var wav_8bit_stereo: PackedByteArray = _build_test_wav_with_junk(16000, 2, 8, sample_pcm8)
	var parsed_8 = state_node.call("parse_wav_bytes_to_stream", wav_8bit_stereo)
	if not (parsed_8 is AudioStreamWAV) or (parsed_8 as AudioStreamWAV).format != AudioStreamWAV.FORMAT_8_BITS or not (parsed_8 as AudioStreamWAV).stereo or (parsed_8 as AudioStreamWAV).mix_rate != 16000:
		printerr("FAIL: T149 parse_wav_bytes_to_stream failed on 8-bit stereo WAV")
		get_tree().quit(1)
		return

	if state_node.call("parse_wav_bytes_to_stream", PackedByteArray()) != null or state_node.call("parse_wav_bytes_to_stream", "NOT_RIFF_GARBAGE".to_utf8_buffer()) != null:
		printerr("FAIL: T149 parse_wav_bytes_to_stream must return null for invalid/corrupted bytes")
		get_tree().quit(1)
		return
	var truncated_wav: PackedByteArray = wav_junk.slice(0, wav_junk.size() - 3)
	if state_node.call("parse_wav_bytes_to_stream", truncated_wav) != null:
		printerr("FAIL: T149 parse_wav_bytes_to_stream must return null for truncated WAV subchunk")
		get_tree().quit(1)
		return

	# 8b. T149 M3: Kiểm tra loại trừ phát kép (Mutual Exclusion) giữa Web/Desktop (_npc_tts_player) và Android Bridge (npcSpeakVi)
	var wav_b64_ok: String = Marshalls.raw_to_base64(wav_junk)
	state_node.set("_native_http_bridge_override", false)
	state_node.set("voice_tts_enabled", true)
	state_node.set("audio_muted", false)
	state_node.set("last_host_event_name", "")
	var played_local: bool = bool(state_node.call("speak_npc_line", "Chào em, cùng giải nhanh câu Oxyz nhé!", wav_b64_ok, {"voice": "Aoede"}, []))
	var local_player: AudioStreamPlayer = state_node.get("_npc_tts_player") as AudioStreamPlayer
	if not played_local or local_player == null or local_player.stream == null or str(state_node.get("last_host_event_name")) == "npcSpeakVi":
		printerr("FAIL: T149 Web/Desktop speak_npc_line must play via _npc_tts_player without emitting npcSpeakVi")
		get_tree().quit(1)
		return

	state_node.set("_native_http_bridge_override", true)
	state_node.set("last_host_event_name", "")
	state_node.set("last_host_event_data", {})
	var delegated_bridge: bool = bool(state_node.call("speak_npc_line", "Câu này nhớ công thức nguyên hàm nha!", wav_b64_ok, {"voice": "Kore"}, [{"index": 0, "textVi": "Câu này nhớ công thức nguyên hàm nha!", "startMs": 0, "endMs": 1400}]))
	var host_evt: Dictionary = state_node.get("last_host_event_data") as Dictionary
	if not delegated_bridge or str(state_node.get("last_host_event_name")) != "npcSpeakVi" or str(host_evt.get("wavBase64", "")) != wav_b64_ok or local_player.playing:
		printerr("FAIL: T149 Native bridge speak_npc_line must delegate exclusively via npcSpeakVi without playing _npc_tts_player")
		get_tree().quit(1)
		return
	state_node.set("_native_http_bridge_override", null)
	state_node.call("stop_npc_voice")

	# 8c. T149 M3: Kiểm tra _on_npc_http_completed với audioWavBase64 + vietsubSegments và fallback audioWavBase64: null
	game.call("switch_zone", "cafe-main")
	await get_tree().process_frame
	var cafe_npcs: Array = game.get("spawned_npcs") as Array
	var vy_for_tts: Node2D = null
	for n in cafe_npcs:
		if str(n.get("npc_slug")) == "ms-vy-anh":
			vy_for_tts = n
			break
	if vy_for_tts != null:
		game.call("_interact_with_npc", vy_for_tts)
	var http_payload_ok := JSON.stringify({
		"npcId": "ms-vy-anh",
		"npcName": "Ms Vy Anh",
		"replyTextVi": "Nhớ đảo trợ động từ had lên trước chủ ngữ với Hardly nhé.",
		"followUpHintVi": "Thử tự đặt 1 câu đảo ngữ ngay nào!",
		"audioWavBase64": wav_b64_ok,
		"ttsModel": "gemini-2.5-flash-preview-tts",
		"ttsVoice": "Aoede",
		"ttsStatus": "ok",
		"voiceProfile": {"voice": "Aoede", "rate": 1.0},
		"vietsubSegments": [
			{"index": 0, "textVi": "Nhớ đảo trợ động từ had lên trước chủ ngữ", "startMs": 0, "endMs": 1800},
			{"index": 1, "textVi": "với Hardly nhé.", "startMs": 1800, "endMs": 2900},
		],
	})
	game.call("_on_npc_http_completed", 0, 200, PackedStringArray(), http_payload_ok.to_utf8_buffer())
	var voice_status_lbl: Label = game.get("lbl_npc_voice_status") as Label
	if not bool(game.get("_has_active_tts_audio")) or voice_status_lbl == null or not voice_status_lbl.text.contains("Đang đọc thoại") or voice_status_lbl.text.contains("AI"):
		printerr("FAIL: T149/T151 _on_npc_http_completed with audioWavBase64 did not activate clean voice status label")
		get_tree().quit(1)
		return
	if (game.get("_vietsub_timeline") as Array).size() < 2:
		printerr("FAIL: T149 _on_npc_http_completed did not build vietsubSegments timeline")
		get_tree().quit(1)
		return
	var blip_pl: AudioStreamPlayer = game.get("sfx_blip_player") as AudioStreamPlayer
	if blip_pl != null:
		blip_pl.stop()
	game.call("_tick_vietsub_typewriter", 0.5)
	if blip_pl != null and blip_pl.playing:
		printerr("FAIL: T149 blip_mentor_f.wav must be suppressed while active TTS audio is playing")
		get_tree().quit(1)
		return
	game.call("reveal_full_vietsub")
	if not speech_lbl.text.contains("Hardly"):
		printerr("FAIL: T149 Vietsub speech label missing reply text after audio response")
		get_tree().quit(1)
		return

	# Fallback text-only khi audioWavBase64 là null
	var http_payload_fb := JSON.stringify({
		"npcId": "ms-vy-anh",
		"npcName": "Ms Vy Anh",
		"replyTextVi": "Mạng TTS đang bận, đọc nhanh bản chữ Vietsub này nha em!",
		"audioWavBase64": null,
		"ttsModel": null,
		"ttsVoice": "Aoede",
		"ttsStatus": "fallback_text_only",
		"vietsubSegments": [
			{"index": 0, "textVi": "Mạng TTS đang bận, đọc nhanh bản chữ Vietsub này nha em!", "startMs": 0, "endMs": 2200},
		],
	})
	game.call("_on_npc_http_completed", 0, 200, PackedStringArray(), http_payload_fb.to_utf8_buffer())
	if bool(game.get("_has_active_tts_audio")) or bool(state_node.get("npc_tts_active")):
		printerr("FAIL: T149 fallback_text_only with audioWavBase64: null must deactivate active TTS audio")
		get_tree().quit(1)
		return
	if not speech_lbl.text.contains("Vietsub") or voice_status_lbl == null or voice_status_lbl.visible or voice_status_lbl.text.contains("fallback_text_only"):
		printerr("FAIL: T149/T151 fallback_text_only did not degrade cleanly without raw tech status")
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# 9. T151: Kiểm tra đồng bộ Pixel Art gỗ-kem (chat_bar corner_radius <= 3, nền sáng ấm) & lọc sạch nhãn kỹ thuật trên đề online
	var chat_p: PanelContainer = game.get("chat_bar") as PanelContainer
	var chat_sb: StyleBoxFlat = chat_p.get_theme_stylebox("panel") as StyleBoxFlat if chat_p != null else null
	if chat_sb == null or chat_sb.corner_radius_top_left > 3 or chat_sb.bg_color.r < 0.85:
		printerr("FAIL: T151 chat_bar must use cozy pixel-art cream & wood frame (corner_radius <= 3, warm bright bg)")
		get_tree().quit(1)
		return
	var raw_jargon_exam := JSON.stringify({
		"scopeBadgeVi": "Môn Toán · Nguồn: Gemini AI Thời Gian Thực",
		"questions": [
			{
				"questionId": "t151_jargon_q1",
				"subject": "TOAN",
				"examPart": 1,
				"examPartLabelVi": "PHẦN 1 · MULTIPLE_CHOICE",
				"questionFormat": "MULTIPLE_CHOICE",
				"topic": "vecto_khong_gian",
				"topicTitleVi": "Chuyên đề: Vectơ và hệ trục tọa độ trong không gian Oxyz (Thông hiểu – Vận dụng) · Nguồn: Gemini AI Thời Gian Thực (gemini-flash-lite-latest) · Khuôn mẫu VNHSGE-TOAN-G12",
				"difficultyLabelVi": "Thông hiểu – Vận dụng",
				"stem": "Trong không gian Oxyz, cho điểm A(1; 2; 3). Hình chiếu vuông góc của A lên mặt phẳng (Oxy) là:",
				"options": ["M(1; 2; 0)", "N(0; 0; 3)", "P(1; 0; 3)", "Q(0; 2; 3)"],
				"correctIndex": 0,
				"optionDiagnosticsVi": ["Chính xác", "Sai", "Sai", "Sai"],
				"solution": {"stepByStepVi": ["Chiếu lên (Oxy) thì z = 0 -> M(1; 2; 0)."]},
			}
		],
	})
	game.call("open_diagnostic_quiz_session", "focus_check", "TOAN")
	game.call("_on_online_quiz_http_completed", 0, 200, PackedStringArray(), raw_jargon_exam.to_utf8_buffer())
	var clean_part_txt: String = (game.get("_lbl_quiz_part_badge") as Label).text
	var clean_topic_txt: String = (game.get("_lbl_quiz_topic") as Label).text
	if clean_part_txt.contains("MULTIPLE_CHOICE") or clean_topic_txt.contains("Gemini") or clean_topic_txt.contains("VNHSGE") or clean_topic_txt.contains("Thông hiểu") or clean_topic_txt.contains("Nguồn:"):
		printerr("FAIL: T151 online quiz leaked technical jargon: part='%s' topic='%s'" % [clean_part_txt, clean_topic_txt])
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# 10. T152: Phòng Học Chill (Lo-Fi BGM loop + Chill Ambiance Canvas + Reduce Motion + Real Daily Focus Minutes + Zero "Cache" jargon)
	game.call("switch_zone", "solo-study-room")
	state_node.call("apply_host_json", JSON.stringify({
		"todayFocusMinutes": 135,
		"audioMuted": false,
		"bgmVolume": 0.65,
		"sfxVolume": 0.80,
		"voiceVolume": 0.85,
		"reduceMotion": false,
	}))
	await get_tree().create_timer(0.1).timeout
	var bgm_p: AudioStreamPlayer = game.get("bgm_player") as AudioStreamPlayer
	if bgm_p == null or bgm_p.stream == null:
		printerr("FAIL: T152 bgm_player must load real lofi_cafe_loop.wav stream in solo-study-room")
		get_tree().quit(1)
		return
	var stardew_coins_lbl: Label = game.get("lbl_stardew_coins") as Label
	if stardew_coins_lbl == null or not stardew_coins_lbl.text.contains("135p học"):
		printerr("FAIL: T152 stardew HUD must display real todayFocusMinutes ('135p học'), got: %s" % [stardew_coins_lbl.text if stardew_coins_lbl != null else "null"])
		get_tree().quit(1)
		return
	var btn_chill_bgm: Button = game.get("btn_stardew_chill_bgm") as Button
	if btn_chill_bgm == null or btn_chill_bgm.text != "Nhạc":
		printerr("FAIL: T152 btn_stardew_chill_bgm should show 'Nhạc' when unmuted")
		get_tree().quit(1)
		return
	btn_chill_bgm.emit_signal("pressed")
	await get_tree().process_frame
	if not bool(state_node.get("audio_muted")) or btn_chill_bgm.text != "Im" or bgm_p.playing:
		printerr("FAIL: T152 toggling btn_stardew_chill_bgm must mute BGM and show 'Im'")
		get_tree().quit(1)
		return
	# Kiểm tra Reduce Motion đóng băng chuyển động nắng/khói trà
	state_node.set("reduce_motion", true)
	var chill_before: float = float(game.get("_chill_time"))
	await get_tree().create_timer(0.12).timeout
	var chill_after: float = float(game.get("_chill_time"))
	if absf(chill_after - chill_before) > 0.001:
		printerr("FAIL: T152 _chill_time must freeze when reduce_motion is true")
		get_tree().quit(1)
		return
	var cache_modal_p: PanelContainer = game.get("room_cache_modal") as PanelContainer
	if cache_modal_p != null:
		for node_d in cache_modal_p.find_children("*", "Label", true, false):
			var ltxt: String = (node_d as Label).text
			if ltxt.contains("Cache") or ltxt.contains("cache"):
				printerr("FAIL: T152 room_cache_modal leaked technical word 'Cache': %s" % ltxt)
				get_tree().quit(1)
				return

	# T155: Kiểm tra Khóa chat khi đồng hồ chạy + Mở chat khi nghỉ/chốt ca + Chốt ca 3 câu 90 giây (0/3 hoặc >90s -> 0 Xu/0 phút; >=2/3 <=90s -> 100%)
	game.call("switch_zone", "cafe-main")
	await get_tree().process_frame
	state_node.set("deep_focus_topic_id", "khao_sat_ham_so")
	game.call("start_solo_focus_from_ui", 25, "spaced_pomodoro")
	var chat_in: LineEdit = game.get("input_cafe_chat") as LineEdit
	var chat_btn: Button = game.get("btn_send_chat") as Button
	if not bool(state_node.call("is_chat_locked_by_focus")) or chat_in == null or chat_in.editable or chat_btn == null or not chat_btn.disabled:
		printerr("FAIL: T155 Chat bar must be locked while focus shift clock is running")
		get_tree().quit(1)
		return
	state_node.call("start_pomodoro_break_5m")
	if bool(state_node.call("is_chat_locked_by_focus")) or not chat_in.editable or chat_btn.disabled:
		printerr("FAIL: T155 Chat bar must unlock during 5m break")
		get_tree().quit(1)
		return
	var coins_t155_before: int = int(state_node.get("coins"))
	var mins_t155_before: int = int(state_node.get("today_focus_minutes"))
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Ca 25p · Đạo hàm & Cực trị")
	state_node.call("finish_focus_for_checkup")
	var zero_res: Dictionary = state_node.call("complete_focus_checkout", 0, 40)
	if int(zero_res.get("reward_coins", -1)) != 0 or int(zero_res.get("awarded_minutes", -1)) != 0 or int(state_node.get("coins")) != coins_t155_before or int(state_node.get("today_focus_minutes")) != mins_t155_before:
		printerr("FAIL: T155 0/3 focus checkout must award 0 coins and 0 focus minutes")
		get_tree().quit(1)
		return
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Ca 25p · Đạo hàm & Cực trị")
	state_node.call("finish_focus_for_checkup")
	var late_res: Dictionary = state_node.call("complete_focus_checkout", 3, 95)
	if int(late_res.get("reward_coins", -1)) != 0 or int(late_res.get("awarded_minutes", -1)) != 0:
		printerr("FAIL: T155 >90s focus checkout must award 0 coins and 0 focus minutes")
		get_tree().quit(1)
		return
	state_node.call("start_burn_clock", 25, "pomodoro_rose", "TOAN", "Ca 25p · Đạo hàm & Cực trị")
	state_node.call("finish_focus_for_checkup")
	var full_res: Dictionary = state_node.call("complete_focus_checkout", 2, 48)
	if int(full_res.get("reward_coins", 0)) != 20 or int(full_res.get("awarded_minutes", 0)) != 25 or int(state_node.get("today_focus_minutes")) != mins_t155_before + 25:
		printerr("FAIL: T155 2/3 focus checkout within 90s must award full 20 coins and 25 focus minutes")
		get_tree().quit(1)
		return

	# T156 & T158: Kiểm tra định dạng LaTeX Toán - Lý - Hóa, lọc ngoặc lồng + biểu đồ + đếm giờ đốt giờ học thật
	var formatted_mc: String = CafeStateModel.format_math_chem_vi("Đun CH3COOC2H5 với H2SO4; véc-tơ chỉ phương u = (1; -2; 2); $\\frac{x^2+1}{x-1}$ và $\\sqrt{14}$, B = 10^-6 T, c = 3·10^8 m/s, SA \\perp (ABCD).")
	if formatted_mc.contains("\\frac") or formatted_mc.contains("\\sqrt") or not formatted_mc.contains("CH₃COOC₂H₅") or not formatted_mc.contains("H₂SO₄") or not formatted_mc.contains("u⃗") or not formatted_mc.contains("10⁻⁶") or not formatted_mc.contains("3·10⁸") or not formatted_mc.contains("⊥"):
		printerr("FAIL: T158 format_math_chem_vi did not format Math/Physics/Chemistry formulas cleanly: %s" % formatted_mc)
		get_tree().quit(1)
		return
	var nested_cleaned: String = str(game.call("_clean_student_copy_gd", "Chuyên đề: Vectơ và hệ trục tọa độ trong không gian Oxyz (Thông hiểu – Vận dụng (7,0 – 8,5 điểm · Bám sát bài đang học trên lớp)) · Nguồn: Gemini AI Thời Gian Thực (gemini-flash-lite-latest) · Khuôn mẫu VNHSGE-TOAN-G12-VECTO_KHONG_GIAN"))
	if nested_cleaned.contains("Gemini") or nested_cleaned.contains("VNHSGE") or nested_cleaned.contains("Thông hiểu") or nested_cleaned.contains("7,0") or nested_cleaned.contains("Nguồn"):
		printerr("FAIL: T158 _clean_student_copy_gd leaked nested technical metadata: %s" % nested_cleaned)
		get_tree().quit(1)
		return
	game.call("open_diagnostic_quiz_session", "quick_practice", "TOAN")
	if (game.get("chat_bar") as Control).visible:
		printerr("FAIL: T158 chat_bar must hide while quiz_modal is open to avoid overlap")
		get_tree().quit(1)
		return
	game.call("_tick_quiz_practice_burn_timer", 45.0)
	var burn_lbl_txt: String = (game.get("_lbl_quiz_burn_timer") as Label).text
	if not burn_lbl_txt.contains("00:45"):
		printerr("FAIL: T158 quiz burn timer did not tick to 00:45: %s" % burn_lbl_txt)
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# T159: Kiểm chứng Sảnh Chờ (Lobby), Mua đồ có trạng thái rõ + giữ toast + bàn nước tại Sảnh, 6 NPC tại Sảnh & chuẩn hóa Toán/LaTeX trong thoại NPC
	game.call("switch_zone", "cafe-main")
	await get_tree().process_frame
	var lobby_btn_txt: String = (game.get("btn_lobby_channel") as Button).text
	if not lobby_btn_txt.begins_with("Sảnh Chờ"):
		printerr("FAIL: T159 top-left button must clearly display 'Sảnh Chờ', got: %s" % lobby_btn_txt)
		get_tree().quit(1)
		return
	var main_npcs: Array = game.get("spawned_npcs") as Array
	if main_npcs.size() != 3:
		printerr("FAIL: cafe-main must display strictly 3 purposeful NPCs, got: %d" % main_npcs.size())
		get_tree().quit(1)
		return
	if game.get("served_drink_sprite") == null:
		printerr("FAIL: T159 cafe-main must have a visible study table drink sprite so bought drinks appear immediately")
		get_tree().quit(1)
		return
	state_node.set("coins", 50)
	state_node.set("served_drink_id", "ca-phe-sua-da")
	(state_node.get("owned_drinks") as Dictionary).clear()
	game.call("_open_menu_modal")
	var drink_btns_map: Dictionary = game.get("_drink_buttons") as Dictionary
	var soda_btn: Button = drink_btns_map.get("soda-viet-quat") as Button
	if soda_btn == null:
		printerr("FAIL: T159 _drink_buttons missing soda-viet-quat")
		get_tree().quit(1)
		return
	soda_btn.pressed.emit()
	var menu_status_txt: String = (game.get("_lbl_menu_status") as Label).text
	if not menu_status_txt.contains("Đã mua") or not soda_btn.text.contains("[Đang đặt]") or not (game.get("toast_panel") as Control).visible:
		printerr("FAIL: T159 buying drink must show clear status, mark [Đang đặt], and keep toast visible! status=%s btn=%s" % [menu_status_txt, soda_btn.text])
		get_tree().quit(1)
		return
	game.call("open_mentor_by_subject", "SINH_HOC")
	if not (game.get("npc_modal") as Control).visible:
		printerr("FAIL: T159 open_mentor_by_subject('SINH_HOC') must open npc_modal with 1 tap")
		get_tree().quit(1)
		return
	game.call("_start_vietsub_line", "Với x thuộc [1; 80], áp dụng $\\frac{p_1}{T_1} = \\frac{p_2}{T_2}$ tại M(x0; y0; z0) trong axit H+.")
	game.call("reveal_full_vietsub")
	var npc_speech_txt: String = (game.get("lbl_npc_speech") as Label).text
	if npc_speech_txt.contains("\\frac") or not npc_speech_txt.contains("x ∈ [1; 80]") or not npc_speech_txt.contains("x₀") or not npc_speech_txt.contains("H⁺"):
		printerr("FAIL: T159 NPC speech must format LaTeX/math/chemistry cleanly: %s" % npc_speech_txt)
		get_tree().quit(1)
		return
	game.call("_close_all_modals")

	# Shifted-Logistic Elo (Pelánek, 2016) + Difficulty Tiers + Daily Quests + Anti-rapid-guess
	var elo_win: Dictionary = CafeStateModel.apply_shifted_logistic_elo(1000, 1000, true, 0.25, 24.0)
	var elo_loss: Dictionary = CafeStateModel.apply_shifted_logistic_elo(1000, 1000, false, 0.25, 24.0)
	if int(elo_win["delta"]) != 9 or int(elo_loss["delta"]) != -15:
		printerr("FAIL: Shifted-logistic Elo (g=0.25, K=24, matched) must be +9 / -15, got %s / %s" % [str(elo_win["delta"]), str(elo_loss["delta"])])
		get_tree().quit(1)
		return
	var tiered_qs: Array = state_node.call("get_questions_for_subject", "TOAN", 3)
	if tiered_qs.is_empty() or int(tiered_qs[0].get("difficulty_tier", 0)) < 1 or str(tiered_qs[0].get("difficulty_label_vi", "")).is_empty():
		printerr("FAIL: Questions must carry difficulty_tier (1..4) and difficulty_label_vi")
		get_tree().quit(1)
		return
	var rapid_ev: Dictionary = state_node.call("record_elo_turn", tiered_qs[0], true, "quick_practice", 900, false)
	var assist_ev: Dictionary = state_node.call("record_elo_turn", tiered_qs[0], true, "quick_practice", 8000, true)
	if str(rapid_ev.get("frozen_reason", "")) != "rapid_guess" or int(rapid_ev["delta"]) != 0 or str(assist_ev.get("frozen_reason", "")) != "assisted_50_50" or int(assist_ev["delta"]) != 0:
		printerr("FAIL: Rapid guess (<2.5s) and 50/50 assisted turns must freeze Elo updates")
		get_tree().quit(1)
		return
	state_node.call("ensure_daily_quests_fresh")
	(state_node.get("daily_quest_progress") as Dictionary)["practice_3"] = 3
	(state_node.get("daily_quest_claimed") as Dictionary)["practice_3"] = false
	var q_got1: int = int(state_node.call("claim_daily_quest", "practice_3"))
	var q_got2: int = int(state_node.call("claim_daily_quest", "practice_3"))
	if q_got1 != 15 or q_got2 != 0:
		printerr("FAIL: Daily quest claim must grant 15 coins once (got %d, %d)" % [q_got1, q_got2])
		get_tree().quit(1)
		return
	# Gói B visual captures (Daily Quest modal, Shop caffeine cutoff, Quiz diagram + Elo badge, Vật lí & Hóa học whiteboards)
	game.call("_open_daily_quest_modal")
	await _maybe_capture("gb_01_daily_quests.png")
	game.call("_open_menu_modal")
	await _maybe_capture("gb_05_shop_caffeine.png")
	game.call("_close_all_modals")
	state_node.set("burn_subject", "VAT_LY")
	game.call("switch_zone", "group-study-room")
	await _maybe_capture("gb_03_whiteboard_phys.png")
	state_node.set("burn_subject", "HOA_HOC")
	game.call("switch_zone", "group-study-room")
	await _maybe_capture("gb_04_whiteboard_chem.png")
	state_node.set("burn_subject", "TOAN")
	game.call("_refresh_hud_labels")
	# Kiểm tra chặn cứng lỗi gắn nhầm đồ thị hàm số sang câu Thống kê
	var mismatched_stat_q := {
		"subject": "TOAN",
		"topic_id": "mau_so_lieu_ghep_nhom",
		"q": "Mẫu số liệu ghép nhóm có tứ phân vị thứ nhất Q₁ = 14 phút và Q₃ = 21 phút.",
		"diagram_spec": {"kind": "function_graph", "params": {"graphType": "rational"}},
	}
	if str(game.call("_detect_quiz_diagram_kind", mismatched_stat_q)) != "":
		printerr("FAIL: Diagram guard must reject function_graph attached to a Statistics question")
		get_tree().quit(1)
		return
	# Kiểm tra xoay vòng đa dạng đề Toán (Part II & Part III không lặp lại dạng liên tiếp)
	var ex1: Array = state_node.call("get_questions_for_subject", "TOAN", 3)
	var ex2: Array = state_node.call("get_questions_for_subject", "TOAN", 3)
	if ex1.size() == 3 and ex2.size() == 3:
		if str(ex1[1].get("id", "")).left(14) == str(ex2[1].get("id", "")).left(14) or str(ex1[2].get("id", "")).left(14) == str(ex2[2].get("id", "")).left(14):
			printerr("FAIL: Consecutive Math exams repeated identical Part II/III archetype")
			get_tree().quit(1)
			return
	# Kiểm tra các môn khác cũng sinh câu động kèm hình thật đúng chuyên ngành
	var ly_q: Array = state_node.call("get_questions_for_subject", "VAT_LY", 3)
	var hoa_q: Array = state_node.call("get_questions_for_subject", "HOA_HOC", 3)
	var cn_q: Array = state_node.call("get_questions_for_subject", "CONG_NGHE_CN", 2)
	var van_q: Array = state_node.call("get_questions_for_subject", "NGU_VAN", 2)
	var su_q: Array = state_node.call("get_questions_for_subject", "LICH_SU", 2)
	var anh_q: Array = state_node.call("get_questions_for_subject", "TIENG_ANH", 2)
	if ly_q.is_empty() or not str(ly_q[0].get("id", "")).begins_with("dyn_ly_") or hoa_q.is_empty() or not str(hoa_q[0].get("id", "")).begins_with("dyn_hoa_") or cn_q.is_empty() or str(cn_q[0].get("diagram_spec", {}).get("kind", "")) != "three_phase_circuit":
		printerr("FAIL: Non-Math STEM/Tech subjects must emit dynamic questions with matching diagrams")
		get_tree().quit(1)
		return
	if van_q.is_empty() or not str(van_q[0].get("id", "")).begins_with("dyn_van_") or su_q.is_empty() or not str(su_q[0].get("id", "")).begins_with("dyn_su_") or anh_q.is_empty() or not str(anh_q[0].get("id", "")).begins_with("dyn_anh_"):
		printerr("FAIL: Văn/Sử/Anh must emit rotating curated short questions")
		get_tree().quit(1)
		return
	game.call("open_diagnostic_quiz_session", "quick_practice", "TOAN")
	var qs_cur: Array = game.get("_quiz_set") as Array
	if not qs_cur.is_empty():
		qs_cur[0] = {
			"id": "test_rational_match",
			"subject": "TOAN",
			"grade": "Lớp 12",
			"exam_part": 1,
			"difficulty_tier": 2,
			"difficulty_label_vi": "Hiểu bài",
			"item_elo": 1000,
			"knowledge_kind": "theory",
			"knowledge_kind_label": "Lí thuyết",
			"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (Khảo sát hàm số)",
			"topic_id": "khao_sat_ham_so",
			"topic_title": "Đồ thị hàm phân thức & Tiệm cận",
			"format": "mcq",
			"q": "Cho hàm số y = (2x − 1) / (x − 1) có đồ thị như hình vẽ trên. Giao điểm của hai đường tiệm cận là:",
			"options": ["I(1; 2)", "I(2; 1)", "I(−1; 2)", "I(1; −2)"],
			"correct": 0,
			"errors": ["Đúng: TCĐ x = 1, TCN y = 2 => I(1; 2).", "Sai: đảo tung độ và hoành độ.", "Sai: đổi sai dấu TCĐ.", "Sai: đổi sai dấu TCN."],
			"fix": "TCĐ x = 1 (nghiệm mẫu) và TCN y = 2 (tỉ số hệ số x) => giao điểm I(1; 2).",
			"diagram_spec": {
				"kind": "function_graph",
				"titleVi": "Đồ thị hàm số y = (2x − 1) / (x − 1)",
				"params": {"graphType": "rational", "a": 2.0, "b": -1.0, "c": 1.0, "d": -1.0, "xAsym": 1.0, "yAsym": 2.0},
			},
		}
		game.call("_render_current_diagnostic_question")
	await _maybe_capture("gb_02_quiz_diagram_elo.png")
	game.call("_close_all_modals")

	# T197: Kiểm tra idempotent rank-ledger sync payload + offline-safe guard + wave_circuit renderer
	var saved_api_base: String = str(state_node.get("api_base_url"))
	var saved_auth_tok: String = str(state_node.get("auth_token"))
	var saved_synced: Array = (state_node.get("synced_ledger_keys") as Array).duplicate()
	state_node.set("api_base_url", "")
	state_node.set("auth_token", "")
	(state_node.get("synced_ledger_keys") as Array).clear()
	var test_q_rlc := {
		"id": "t197_rlc_item",
		"subject": "VAT_LY",
		"format": "mcq",
		"difficulty_tier": 3,
		"item_elo": 1140,
		"topic_id": "dien_xoay_chieu",
		"topic_title": "Mạch RLC nối tiếp",
		"q": "Đoạn mạch R–L–C mắc nối tiếp gồm R = 30 Ω, Z_L = 80 Ω và Z_C = 40 Ω. Tổng trở Z bằng:",
		"options": ["50 Ω", "150 Ω", "70 Ω", "40 Ω"],
		"correct": 0,
		"errors": ["Đúng", "Sai", "Sai", "Sai"],
		"fix": "Z = √(30² + 40²) = 50 Ω.",
		"diagram_spec": {
			"kind": "wave_circuit",
			"titleVi": "Sơ đồ đoạn mạch điện xoay chiều R–L–C nối tiếp",
			"params": {"rTex": "R = 30 Ω", "lTex": "L (Z_L=80Ω)", "cTex": "C (Z_C=40Ω)", "uTex": "u = 100√2cos(100πt)"},
		},
	}
	state_node.call("record_elo_turn", test_q_rlc, true, "quick_practice", 6500, false)
	var batch1: Dictionary = state_node.call("build_rank_ledger_sync_payload", 50)
	var b1_entries: Array = batch1.get("entries", [])
	if b1_entries.is_empty():
		printerr("FAIL: T197 build_rank_ledger_sync_payload returned empty after recording Elo turn")
		get_tree().quit(1)
		return
	var first_entry: Dictionary = b1_entries[0]
	for req_k in ["idempotencyKey", "subject", "mode", "itemId", "tier", "assisted", "rapidGuess", "correct", "elapsedMs", "deltaElo", "eloAfter"]:
		if not first_entry.has(req_k):
			printerr("FAIL: T197 ledger sync payload missing required field: %s" % req_k)
			get_tree().quit(1)
			return
	var offline_sent: bool = bool(game.call("sync_rank_ledger_to_api"))
	if offline_sent:
		printerr("FAIL: T197 sync_rank_ledger_to_api must return false when offline/no token")
		get_tree().quit(1)
		return
	var keys_to_mark: Array = []
	for be in b1_entries:
		keys_to_mark.append(str((be as Dictionary).get("idempotencyKey", "")))
	state_node.call("mark_rank_ledger_synced", keys_to_mark)
	var batch2: Dictionary = state_node.call("build_rank_ledger_sync_payload", 50)
	for b2e in (batch2.get("entries", []) as Array):
		var b2k: String = str((b2e as Dictionary).get("idempotencyKey", ""))
		if keys_to_mark.has(b2k):
			printerr("FAIL: T197 already-synced ledger key returned again: %s" % b2k)
			get_tree().quit(1)
			return
	state_node.set("api_base_url", saved_api_base)
	state_node.set("auth_token", saved_auth_tok)
	(state_node.get("synced_ledger_keys") as Array).clear()
	for old_sk in saved_synced:
		(state_node.get("synced_ledger_keys") as Array).append(str(old_sk))

	var det_rlc: String = str(game.call("_detect_quiz_diagram_kind", {"subject": "VAT_LY", "q": "Đoạn mạch RLC nối tiếp có điện trở R = 40 Ω"}))
	if det_rlc != "wave_circuit":
		printerr("FAIL: T197 offline wave_circuit auto-detect returned %s" % det_rlc)
		get_tree().quit(1)
		return
	game.call("open_diagnostic_quiz_session", "quick_practice", "VAT_LY")
	var qset_rlc: Array = game.get("_quiz_set") as Array
	if qset_rlc.size() > 0:
		qset_rlc[0] = test_q_rlc
		game.call("_render_current_diagnostic_question")
	await _maybe_capture("t197_wave_circuit.png")
	game.call("_close_all_modals")
	game.call("switch_zone", "cafe-main")

	# T198: Kiểm tra ánh sáng sinh học (4 mốc giờ, alpha <= 0.14) + mặt đồng hồ cơ mini 28x28
	var expected_phases := {6: "dawn", 12: "day", 18: "dusk", 22: "night"}
	for hr in expected_phases.keys():
		var st_c: Dictionary = state_node.call("circadian_tint_for_hour", int(hr))
		var ph: String = str(st_c.get("phase", ""))
		var col_c: Color = st_c.get("color", Color(0, 0, 0, 1))
		if ph != str(expected_phases[hr]) or col_c.a > 0.14:
			printerr("FAIL: T198 circadian_tint_for_hour(%d) got phase=%s alpha=%.3f" % [int(hr), ph, col_c.a])
			get_tree().quit(1)
			return
	var dial_ctrl: Control = game.get("_focus_clock_dial") as Control
	if dial_ctrl == null or not dial_ctrl.visible or dial_ctrl.custom_minimum_size.x < 26.0:
		printerr("FAIL: T198 _focus_clock_dial missing or too small")
		get_tree().quit(1)
		return
	state_node.set("debug_hour_override", 18)
	game.call("_refresh_hud_labels")
	var amb_canvas: Node2D = game.get("chill_ambiance_canvas") as Node2D
	if amb_canvas != null:
		amb_canvas.queue_redraw()
	await _maybe_capture("t198_cafe_dial_dusk.png")
	state_node.set("debug_hour_override", 6)
	game.call("switch_zone", "solo-study-room")
	state_node.set("burn_running", true)
	state_node.set("burn_remaining_seconds", 1020)
	game.call("_refresh_hud_labels")
	if amb_canvas != null:
		amb_canvas.queue_redraw()
	await _maybe_capture("t198_solo_dial_dawn.png")
	state_node.set("burn_running", false)
	state_node.set("debug_hour_override", -1)
	game.call("switch_zone", "cafe-main")

	# T210: Kiểm tra thoại offline Thầy Kiên + chụp GPU bảng biến thiên −2 & ghế ngồi Solo
	var nh_reply: String = str(game.call("_local_smart_npc_reply", "thay-kien-toan", "Toán", "tính nguyên hàm"))
	if nh_reply.contains("chưa có hướng dẫn"):
		printerr("FAIL: T210 Thầy Kiên offline reply missed nguyên hàm: %s" % nh_reply)
		get_tree().quit(1)
		return
	game.call("switch_zone", "solo-study-room")
	await _maybe_capture("t210_solo_seat.png")
	game.call("open_diagnostic_quiz_session", "quick_practice", "TOAN")
	var qset_vt: Array = game.get("_quiz_set") as Array
	if not qset_vt.is_empty():
		qset_vt[0] = {
			"id": "t210_var_table",
			"subject": "TOAN",
			"format": "true_false_4",
			"difficulty_tier": 2,
			"topic_id": "khao_sat_ham_so",
			"topic_title": "Bảng biến thiên hàm bậc ba",
			"q": "Cho hàm số y = x³ − 3x có bảng biến thiên như hình trên. Xét tính đúng/sai của 4 mệnh đề:",
			"statements": [
				{"key": "a", "text": "Hàm số đồng biến trên khoảng (−1; 1).", "is_true": false},
				{"key": "b", "text": "Hàm số đạt cực đại tại x = −1 với y(CĐ) = 2.", "is_true": true},
				{"key": "c", "text": "Hàm số đạt cực tiểu tại x = 1 với y(CT) = −2.", "is_true": true},
				{"key": "d", "text": "Hàm số đồng biến trên khoảng (1; +∞).", "is_true": true},
			],
			"diagram_spec": {
				"kind": "variation_table",
				"titleVi": "Bảng biến thiên hàm số y = x³ − 3x",
				"params": {"aSign": 1, "x1": "-1", "x2": "1", "y1": "2", "y2": "−2"},
			},
		}
		game.call("_render_current_diagnostic_question")
	await _maybe_capture("t210_variation_table.png")
	game.call("_close_all_modals")
	game.call("switch_zone", "cafe-main")

	# Reset test pollution in local meta
	(state_node.get("mastery_elo") as Dictionary).clear()
	(state_node.get("subject_attempt_counts") as Dictionary).clear()
	state_node.set("pvp_elo", 1000)
	state_node.set("stage_level", 1)
	state_node.set("today_focus_minutes", 0)
	state_node.set("audio_muted", false)
	state_node.set("reduce_motion", false)
	state_node.call("_save_local_meta")
	print("GODOT_HEADLESS_TEST_PASS coins=%d practiced=%d room=%s zone=%s hero=%s" % [
		int(state_node.get("coins")),
		int(state_node.get("total_practiced_in_cafe")),
		str(state_node.call("get_shareable_room_code")),
		str(state_node.get("current_zone")),
		str(state_node.get("hero_id")),
	])
	get_tree().quit(0)


func _u16_le(v: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(2)
	b.encode_u16(0, v)
	return b


func _u32_le(v: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(4)
	b.encode_u32(0, v)
	return b


func _build_test_wav_with_junk(sample_rate: int, channels: int, bits_per_sample: int, pcm_bytes: PackedByteArray) -> PackedByteArray:
	var block_align: int = channels * int(bits_per_sample / 8)
	var byte_rate: int = sample_rate * block_align
	var junk_payload := PackedByteArray([0x4D, 0x43, 0x4B, 0x31, 0x32]) # 5 bytes (odd) -> tests word alignment padding
	var body := PackedByteArray()
	body.append_array("WAVE".to_ascii_buffer())
	body.append_array("fmt ".to_ascii_buffer())
	body.append_array(_u32_le(16))
	body.append_array(_u16_le(1))
	body.append_array(_u16_le(channels))
	body.append_array(_u32_le(sample_rate))
	body.append_array(_u32_le(byte_rate))
	body.append_array(_u16_le(block_align))
	body.append_array(_u16_le(bits_per_sample))
	body.append_array("JUNK".to_ascii_buffer())
	body.append_array(_u32_le(junk_payload.size()))
	body.append_array(junk_payload)
	body.append(0)
	body.append_array("data".to_ascii_buffer())
	body.append_array(_u32_le(pcm_bytes.size()))
	body.append_array(pcm_bytes)

	var out := PackedByteArray()
	out.append_array("RIFF".to_ascii_buffer())
	out.append_array(_u32_le(body.size()))
	out.append_array(body)
	return out

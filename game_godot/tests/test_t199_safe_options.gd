extends SceneTree

const StateModel = preload("res://scripts/cafe_state.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var good := {"format": "mcq", "subject": "HOA_HOC", "q": "Giá trị pin?", "options": ["2.03 V", "2.71 V", "1.35 V", "-2.71 V"]}
	var duplicate := {"format": "mcq", "subject": "HOA_HOC", "q": "Câu trùng", "options": ["2.03 V", "2.71 V", "1.35 V", "2,710 V"]}
	if not StateModel.has_safe_mcq_options(good) or StateModel.has_safe_mcq_options(duplicate):
		printerr("FAIL: visible option comparison")
		quit(1)
		return
	var same_value := {"format": "mcq", "options": ["−2,710 V", "-2.71 V", "2.03 V", "1.35 V"]}
	var same_fraction := {"format": "mcq", "options": ["\\frac{1}{2}", "\\dfrac{1}{2}", "0", "2"]}
	if StateModel.has_safe_mcq_options(same_value) or StateModel.has_safe_mcq_options(same_fraction):
		printerr("FAIL: equivalent visible choices were accepted")
		quit(1)
		return
	var game := (load("res://scenes/main_game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var bad_set: Array[Dictionary] = [duplicate]
	game.set("_quiz_set", bad_set)
	game.set("_quiz_idx", 0)
	game.call("_render_live_dock_question")
	var stem := game.get("_lbl_dock_q_stem") as Label
	var mcq := game.get("_dock_mcq_grid") as Control
	if not (game.get("_quiz_set") as Array).is_empty() or not bool(game.get("_quiz_answered_current")) or mcq.visible or not stem.text.contains("Chưa có câu"):
		printerr("FAIL: unsafe question must be hidden and combat paused")
		quit(1)
		return
	var good_set: Array[Dictionary] = [good]
	game.set("_quiz_set", good_set)
	game.set("_quiz_idx", 0)
	game.call("_render_live_dock_question")
	var buttons: Array = game.get("_dock_mcq_btns")
	if not mcq.visible or not (buttons[1] as Button).text.contains("2.71 V") or not (buttons[3] as Button).text.contains("-2.71 V"):
		printerr("FAIL: valid signed options must remain visible: ", mcq.visible, " B=", (buttons[1] as Button).text, " D=", (buttons[3] as Button).text)
		quit(1)
		return
	print("T199_SAFE_OPTIONS_PASS")
	quit(0)
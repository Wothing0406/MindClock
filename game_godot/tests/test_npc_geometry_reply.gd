extends SceneTree

const VectorTerm = preload("res://scripts/cafe_vector_term.gd")

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var game := (load("res://scenes/main_game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame

	var question := "Quy tắc tìm đỉnh C' hình hộp Oxyz nhanh nhất?"
	var box_reply: String = game.call("_local_smart_npc_reply", "thay-kien-toan", "Toán", question)
	if not box_reply.contains("AB") or not box_reply.contains("AD") or box_reply.contains("pháp tuyến"):
		printerr("FAIL: box question received the wrong guidance: " + box_reply)
		quit(1)
		return

	var plane_reply: String = game.call("_local_smart_npc_reply", "thay-kien-toan", "Toán", "Lập phương trình mặt phẳng Oxyz cần chú ý gì?")
	if not plane_reply.contains("pháp tuyến"):
		printerr("FAIL: plane question lost its guidance: " + plane_reply)
		quit(1)
		return

	var other_reply: String = game.call("_local_smart_npc_reply", "thay-kien-toan", "Toán", "Tìm tọa độ điểm M trong Oxyz")
	if other_reply.contains("pháp tuyến"):
		printerr("FAIL: a general coordinate question was treated as a plane")
		quit(1)
		return

	game.call("_spawn_npc", "thay-kien-toan", "Thầy Kiên", "TOAN", "mentor", Vector2.ZERO, Vector2.ZERO, "Chào em")
	var npc: Node2D = (game.get("spawned_npcs") as Array).back()
	game.call("_open_npc_chat_direct", npc)
	for chip in game.get("npc_starter_buttons"):
		var button := chip as Button
		button.grab_focus()
		if not button.has_focus():
			printerr("FAIL: starter button cannot receive keyboard focus")
			quit(1)
			return
		var normal_color := button.get_theme_color("font_color")
		for state in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			if button.get_theme_color(state) != normal_color:
				printerr("FAIL: starter button text color differs in state: " + state)
				quit(1)
				return
		if button.get_theme_stylebox("focus") == null:
			printerr("FAIL: starter button has no keyboard focus style")
			quit(1)
			return
	game.call("_on_npc_starter_chip_pressed", 0)
	game.call("reveal_full_vietsub")
	await process_frame
	var speech: Label = game.get("lbl_npc_speech") as Label
	var vector_rule: VBoxContainer = game.get("npc_box_vector_rule") as VBoxContainer
	if speech == null or vector_rule == null or not vector_rule.visible:
		printerr("FAIL: box starter button did not display box guidance")
		quit(1)
		return
	var expected := ["AC'", "AB", "AD", "AA'"]
	var found: Array[String] = []
	var formula_row := vector_rule.get_child(0) as HFlowContainer
	for child in formula_row.get_children():
		var arrow := child.get_node_or_null("Arrow") as TextureRect
		var label := child.get_node_or_null("VectorLabel") as Label
		if arrow != null and label != null:
			if arrow.texture == null or not arrow.is_visible_in_tree() or arrow.size.x < label.get_combined_minimum_size().x:
				printerr("FAIL: vector arrow does not span the vector label")
				quit(1)
				return
			if arrow.global_position.y + arrow.size.y > label.global_position.y + 1:
				printerr("FAIL: vector arrow is not above its label")
				quit(1)
				return
			var image := arrow.texture.get_image()
			var left_ink := false
			var right_ink := false
			for y in range(image.get_height()):
				for x in range(image.get_width()):
					if image.get_pixel(x, y).a > 0.1:
						left_ink = left_ink or x < image.get_width() / 5
						right_ink = right_ink or x > image.get_width() * 4 / 5
			if not left_ink or not right_ink:
				printerr("FAIL: vector arrow image is missing its line or arrowhead")
				quit(1)
				return
			found.append(label.text)
	if found != expected:
		printerr("FAIL: vector formula terms are incomplete: " + str(found))
		quit(1)
		return

	var capture_path := OS.get_environment("MINDCLOCK_VECTOR_CAPTURE")
	if not capture_path.is_empty():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image == null or image.is_empty() or image.save_png(capture_path) != OK:
			printerr("FAIL: could not capture the rendered vector formula")
			quit(1)
			return

	var request: HTTPRequest = game.get("npc_http") as HTTPRequest
	request.set_meta("last_slug", "thay-kien-toan")
	request.set_meta("last_subj_vi", "Toán")
	request.set_meta("last_question", question)
	game.call("_on_npc_http_completed", 1, 501, PackedStringArray(), PackedByteArray())
	game.call("reveal_full_vietsub")
	if not vector_rule.visible:
		printerr("FAIL: box guidance was lost when the API request failed")
		quit(1)
		return

	var wrong_vertex: String = game.call("_local_smart_npc_reply", "thay-kien-toan", "Toán", "Tìm tọa độ đỉnh B' của hình hộp ABCD.A'B'C'D'")
	if wrong_vertex.contains("AC'"):
		printerr("FAIL: requested B' but was given the formula for C'")
		quit(1)
		return
	var known_vertex: String = game.call("_local_smart_npc_reply", "thay-kien-toan", "Toán", "Tìm đỉnh B' của hình hộp khi biết đỉnh C'")
	if known_vertex.contains("AC'"):
		printerr("FAIL: known C' was mistaken for the requested B'")
		quit(1)
		return
	var mixed_question: String = game.call("_local_smart_npc_reply", "thay-kien-toan", "Toán", "Tìm đỉnh B' và mặt phẳng của hình hộp")
	if mixed_question.contains("n=(A;B;C)") or not mixed_question.contains("hay"):
		printerr("FAIL: mixed box and plane question was not clarified")
		quit(1)
		return
	var physics_reply: String = game.call("_local_smart_npc_reply", "anh-hai-ly", "Vật lý", "Từ thông qua mặt phẳng khung dây như thế nào?")
	if physics_reply.contains("pháp tuyến n=(A;B;C)"):
		printerr("FAIL: physics was mistaken for a maths plane")
		quit(1)
		return
	var biology_reply: String = game.call("_local_smart_npc_reply", "anh-nam-sinh", "Sinh học", "Tính xác suất kiểu gen ở đời con")
	if biology_reply.contains("Bayes") or biology_reply.contains("sơ đồ cây 2 nhánh"):
		printerr("FAIL: biology was mistaken for a maths Bayes question")
		quit(1)
		return

	var latex_reply := "Ta có \\overrightarrow{AB} = \\vec{CD} + \\vec{EF}."
	var segments := [{"textVi": latex_reply, "startMs": 0, "endMs": 1200}]
	game.call("_start_vietsub_line", latex_reply, "", {}, segments, "fallback_text_only", "", "", "Hãy xét điểm A.")
	game.call("reveal_full_vietsub")
	await process_frame
	if not vector_rule.visible or vector_rule.get_child_count() != 1:
		printerr("FAIL: latex vector equation was not rendered")
		quit(1)
		return
	var latex_found: Array[String] = []
	for child in vector_rule.get_child(0).get_children():
		var label := child.get_node_or_null("VectorLabel") as Label
		if label != null:
			latex_found.append(label.text)
	if latex_found != ["AB", "CD", "EF"]:
		printerr("FAIL: latex vectors were lost or changed: " + str(latex_found))
		quit(1)
		return
	var spoken: String = game.get("_npc_spoken_text")
	var hint: Label = game.get("lbl_npc_hint") as Label
	if not spoken.contains("vectơ AB") or not spoken.contains("vectơ CD") or not spoken.contains("vectơ EF"):
		printerr("FAIL: fallback voice did not retain vector terms: " + spoken)
		quit(1)
		return
	if hint == null or not hint.visible or hint.text != "Hãy xét điểm A." or speech.text.contains(hint.text):
		printerr("FAIL: hint was not displayed separately from narrated speech")
		quit(1)
		return
	if (game.get("_last_npc_vietsub_segments") as Array) != segments or not speech.text.contains("AB"):
		printerr("FAIL: original speech or subtitle timing was lost")
		quit(1)
		return

	game.call("_start_vietsub_line", "Dùng vectơ MN = MP + PN; sau đó xét vectơ PQ.")
	game.call("reveal_full_vietsub")
	await process_frame
	if vector_rule.get_child_count() != 2 or not vector_rule.visible:
		printerr("FAIL: differently named vectors or multiple expressions were not rendered")
		quit(1)
		return

	for expression_with_coefficient in [
		"vectơ AB = AC + CB + 2BD",
		"\\vec{AB} = \\vec{AC} + \\vec{CB} + 2\\vec{BD}",
		"vectơ AB = AC + CB / 2",
		"\\vec{AB} = \\vec{AC} + \\vec{CB} \\cdot 2",
		"2 vectơ AB = AC + CB",
		"2\\vec{AB} = \\vec{AC} + \\vec{CB}",
		"-\\vec{AB} = \\vec{AC} + \\vec{CB}",
		"vectơ AB = AC + CB²",
		"\\vec{AB} = \\vec{AC} + \\vec{CB}^2",
	]:
		var extracted: Array = VectorTerm.extract_expressions(expression_with_coefficient)
		for expression in extracted:
			for part in expression["parts"]:
				if not part["vector"]:
					printerr("FAIL: an incomplete vector equation was rendered: " + expression_with_coefficient)
					quit(1)
					return

	for separator in ["+", "-", "×", "*", "/", "÷"]:
		var repeated_vector_words := "vectơ AB %s vectơ BC = vectơ AC" % separator
		var individual_vectors: Array = VectorTerm.extract_expressions(repeated_vector_words)
		var names: Array[String] = []
		for expression in individual_vectors:
			for part in expression["parts"]:
				if not part["vector"]:
					printerr("FAIL: repeated vector words created an assumed equation")
					quit(1)
					return
				names.append(str(part["text"]))
		if names != ["AB", "BC", "AC"]:
			printerr("FAIL: a vector before %s was not recognized: %s" % [separator, str(names)])
			quit(1)
			return

	var payload := JSON.stringify({
		"replyTextVi": "Với vectơ AB = AC + CB, hãy cộng hai vectơ.",
		"followUpHintVi": "Em đã biết tọa độ điểm nào?",
		"vietsubSegments": [{"textVi": "Với vectơ AB = AC + CB, hãy cộng hai vectơ.", "startMs": 0, "endMs": 2100}],
		"audioWavBase64": null,
	})
	game.call("_on_npc_http_completed", 0, 200, PackedStringArray(), payload.to_utf8_buffer())
	if not speech.text.contains("AC + CB") or speech.text.contains("Em đã biết") or not hint.text.contains("Em đã biết"):
		printerr("FAIL: HTTP reply and follow-up are not displayed in the correct places")
		quit(1)
		return
	if str(game.get("_npc_spoken_text")).contains("Em đã biết"):
		printerr("FAIL: original audio was matched against extra follow-up text")
		quit(1)
		return

	game.call("_start_vietsub_line", "Đây là câu trả lời đầy đủ, với cả phần cuối.", "", {}, [{"textVi": "Đây là bản tóm tắt.", "startMs": 0, "endMs": 500}], "fallback_text_only")
	if not (game.get("_vietsub_timeline") as Array).is_empty() or speech.visible_characters != -1 or not speech.text.contains("phần cuối"):
		printerr("FAIL: mismatched subtitle timing did not fall back to the full reply")
		quit(1)
		return
	var state_node: Node = game.get("cs") as Node
	state_node.set("_native_http_bridge_override", true)
	state_node.set("voice_tts_enabled", true)
	state_node.set("audio_muted", false)
	game.call("_start_vietsub_line", latex_reply, "", {}, segments, "fallback_text_only", "", "", "Câu gợi ý riêng.")
	var host_event: Dictionary = state_node.get("last_host_event_data") as Dictionary
	var host_text: String = str(host_event.get("textVi", ""))
	if str(state_node.get("last_host_event_name")) != "npcSpeakVi" or not host_text.contains("vectơ AB") or not host_text.contains("vectơ EF") or host_text.contains("Câu gợi ý riêng"):
		printerr("FAIL: no-audio bridge did not receive the full spoken reply")
		quit(1)
		return
	state_node.set("_native_http_bridge_override", null)

	game.call("_start_vietsub_line", "Một điểm và một vectơ pháp tuyến.")
	game.call("reveal_full_vietsub")
	if vector_rule.visible:
		printerr("FAIL: vector formula remained visible for another reply")
		quit(1)
		return

	print("NPC_GEOMETRY_REPLY_PASS")
	quit(0)

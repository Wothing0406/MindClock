extends SceneTree

func _initialize() -> void:
	call_deferred("_test_npc_font")

func _test_npc_font() -> void:
	var scene := load("res://scenes/main_game.tscn") as PackedScene
	if scene == null:
		printerr("FAIL: could not load the cafe scene")
		quit(1)
		return
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame

	var label := game.get("lbl_npc_speech") as Label
	if label == null:
		printerr("FAIL: NPC speech label is missing")
		quit(1)
		return
	var speech_font := label.get_theme_font("font")
	for character in "₀₁₂₃₄₅₆₇₈₉⁰¹²³⁴⁵⁶⁷⁸⁹→∈ịấ":
		if speech_font == null or not speech_font.has_char(character.unicode_at(0)):
			printerr("FAIL: NPC speech font is missing character: " + character)
			quit(1)
			return
	print("NPC_CHEMISTRY_FONT_PASS")
	quit(0)

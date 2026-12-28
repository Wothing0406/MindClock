extends VBoxContainer

const VECTOR_ARROW = preload("res://ui/vector_arrow.svg")

# Parse only explicit vector notation. Never guess that unrelated point names
# in ordinary prose are vectors.
static func extract_expressions(text: String) -> Array:
	var expressions: Array = []
	var covered: Array = []
	var vector_name := "[A-Za-z](?:['′]?[A-Za-z]){0,2}['′]?"
	var explicit_term := "\\\\(?:vec|overrightarrow)\\{" + vector_name + "\\}"
	var latex := RegEx.new()
	latex.compile(explicit_term + "(?:\\s*[=+\\-]\\s*" + explicit_term + ")+")
	var plain := RegEx.new()
	var point_pair := "[A-Z](?:['′]?[A-Z])?['′]?"
	plain.compile("(?i:vectơ|véc-tơ|vector)\\s+(" + point_pair + ")\\s*=\\s*(" + point_pair + "(?:\\s*[+\\-]\\s*" + point_pair + ")+)(?![A-Za-z'′])")
	var continuation := RegEx.new()
	continuation.compile("^(?:\\(|\\s*(?:[+\\-=×*/÷·^_⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉]|\\\\(?:times|cdot|div|frac)))")
	var prefix_operator := RegEx.new()
	prefix_operator.compile("(?:[0-9)\\]]|[+\\-*/×÷·])\\s*$")
	for rx in [latex, plain]:
		for match_result in rx.search_all(text):
			# A partial equation is worse than no equation: e.g. do not draw
			# AB = AC + CB when the original continues with + 2BD.
			if continuation.search(text.substr(match_result.get_end())) != null or prefix_operator.search(text.substr(0, match_result.get_start())) != null:
				continue
			var raw: String = match_result.get_string()
			var parts: Array = []
			var token := RegEx.new()
			token.compile(explicit_term + "|" + point_pair + "|[=+\\-]")
			# Exclude the leading word "vectơ" from plain notation.
			var formula: String = raw if rx == latex else match_result.get_string(1) + "=" + match_result.get_string(2)
			for item in token.search_all(formula):
				var piece: String = item.get_string()
				if piece in ["=", "+", "-"]:
					parts.append({"text": piece, "vector": false})
				else:
					if piece.begins_with("\\"):
						piece = piece.substr(piece.find("{") + 1).trim_suffix("}")
					parts.append({"text": piece, "vector": true})
			expressions.append({"start": match_result.get_start(), "parts": parts})
			covered.append(Vector2i(match_result.get_start(), match_result.get_end()))
	var single := RegEx.new()
	single.compile(explicit_term + "|(" + vector_name + ")⃗|(?i:vectơ|véc-tơ|vector)(?:\\s+(?i:chỉ phương|pháp tuyến|đơn vị|vận tốc|gia tốc|lực))?\\s+(" + point_pair + "|[a-z])(?=\\s*(?:=|\\(|,|;|\\.|[+\\-*/×÷·]|$))")
	for match_result in single.search_all(text):
		var overlaps := false
		for span in covered:
			if match_result.get_start() >= span.x and match_result.get_start() < span.y:
				overlaps = true
				break
		if overlaps:
			continue
		var name: String = match_result.get_string(1)
		if name.is_empty():
			name = match_result.get_string(2)
		if name.is_empty():
			name = match_result.get_string()
			name = name.substr(name.find("{") + 1).trim_suffix("}")
		expressions.append({"start": match_result.get_start(), "parts": [{"text": name, "vector": true}]})
	expressions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["start"] < b["start"])
	return expressions


static func spoken_text(text: String) -> String:
	var rx := RegEx.new()
	rx.compile("\\\\(?:vec|overrightarrow)\\{([^{}]+)\\}")
	return rx.sub(text, "vectơ $1", true)

func configure(text: String, color: Color) -> void:
	add_theme_constant_override("separation", 0)

	var arrow := TextureRect.new()
	arrow.name = "Arrow"
	arrow.texture = VECTOR_ARROW
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = TextureRect.STRETCH_SCALE
	arrow.custom_minimum_size = Vector2(0, 8)
	arrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arrow.modulate = color
	add_child(arrow)

	var label := Label.new()
	label.name = "VectorLabel"
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color)
	add_child(label)

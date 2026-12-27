extends Node2D

## Người chơi đồng hành trong cùng Kênh Quán (`PeerActor` — `T131`).
## Hiển thị Sprite 4x4 mượt, Nhãn tên + Lớp, Vòng sóng âm Mic gần và Bong bóng Chat trên đầu.

var peer_id: String = ""
var alias: String = "Bạn học"
var hero_id: String = "linh-ban-hoc"
var grade_level: String = "Lớp 12"
var target_pos: Vector2 = Vector2.ZERO
var pose: String = "idle"
var mic_active: bool = false
var is_muted: bool = false
var voice_pulse: float = 0.0

var anim_sprite: AnimatedSprite2D = null
var name_label: Label = null
var bubble_panel: PanelContainer = null
var bubble_label: Label = null
var bubble_timer: float = 0.0


func _ready() -> void:
	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.position = Vector2(0, -36)
	anim_sprite.scale = Vector2(1.05, 1.05)
	add_child(anim_sprite)

	name_label = Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(-95, -92)
	name_label.size = Vector2(190, 22)
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	name_label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05))
	name_label.add_theme_constant_override("outline_size", 3)
	add_child(name_label)

	bubble_panel = PanelContainer.new()
	bubble_panel.visible = false
	bubble_panel.position = Vector2(-115, -142)
	bubble_panel.custom_minimum_size = Vector2(230, 34)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.96, 0.88, 0.98)
	sb.border_color = Color(0.40, 0.23, 0.11, 0.98)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	bubble_panel.add_theme_stylebox_override("panel", sb)

	bubble_label = Label.new()
	bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_label.add_theme_font_size_override("font_size", 12)
	bubble_label.add_theme_color_override("font_color", Color(0.12, 0.10, 0.08))
	bubble_panel.add_child(bubble_label)
	add_child(bubble_panel)

	apply_peer_dict({
		"peerId": peer_id,
		"alias": alias,
		"heroId": hero_id,
		"gradeLevel": grade_level,
		"x": global_position.x,
		"y": global_position.y,
		"pose": pose,
		"micActive": mic_active,
	})


func apply_peer_dict(d: Dictionary) -> void:
	peer_id = str(d.get("peerId", peer_id))
	alias = str(d.get("alias", alias))
	var next_hero: String = str(d.get("heroId", hero_id))
	grade_level = str(d.get("gradeLevel", grade_level))
	target_pos = Vector2(float(d.get("x", global_position.x)), float(d.get("y", global_position.y)))
	if global_position == Vector2.ZERO:
		global_position = target_pos
	pose = str(d.get("pose", "idle"))
	mic_active = bool(d.get("micActive", false))

	if name_label != null:
		var mute_tag: String = " [Đã Mute]" if is_muted else (" [Mic]" if mic_active else "")
		name_label.text = "%s · %s%s" % [alias, grade_level, mute_tag]

	if anim_sprite != null:
		var frames_path: String = "res://resources/characters/%s.tres" % next_hero
		if (next_hero != hero_id or anim_sprite.sprite_frames == null) and ResourceLoader.exists(frames_path):
			hero_id = next_hero
			var res: Resource = load(frames_path)
			if res is SpriteFrames:
				anim_sprite.sprite_frames = res
		if anim_sprite.sprite_frames != null:
			var anim_name: StringName = StringName(pose)
			if not anim_sprite.sprite_frames.has_animation(anim_name):
				anim_name = &"idle"
			if anim_sprite.animation != anim_name:
				anim_sprite.play(anim_name)


func show_speech_bubble(text_vi: String, duration: float = 5.5) -> void:
	if is_muted or bubble_panel == null or bubble_label == null:
		return
	var clean: String = text_vi.strip_edges()
	if clean.is_empty():
		return
	bubble_label.text = clean
	bubble_panel.visible = true
	bubble_timer = duration


func _process(delta: float) -> void:
	if global_position.distance_to(target_pos) > 1.5:
		var prev_x: float = global_position.x
		global_position = global_position.lerp(target_pos, clampf(delta * 9.0, 0.0, 1.0))
		if anim_sprite != null and absf(global_position.x - prev_x) > 0.4:
			anim_sprite.flip_h = (global_position.x - prev_x) < 0.0

	if bubble_timer > 0.0:
		bubble_timer = maxf(0.0, bubble_timer - delta)
		if bubble_timer == 0.0 and bubble_panel != null:
			bubble_panel.visible = false

	var st: Node = get_node_or_null("/root/CafeState")
	var rm: bool = st != null and bool(st.get("reduce_motion"))
	if mic_active and not is_muted and not rm:
		voice_pulse += delta * 4.2
		queue_redraw()
	elif voice_pulse != 0.0:
		voice_pulse = 0.0
		queue_redraw()


func _draw() -> void:
	if mic_active and not is_muted:
		var r: float = 24.0 + 5.0 * (0.5 + 0.5 * sin(voice_pulse))
		draw_arc(Vector2(0, -4), r, 0.0, TAU, 28, Color(0.18, 0.88, 0.66, 0.78), 2.5)

extends CharacterBody2D

## Bộ điều khiển nhân vật chính Top-Down RPG (theo chuẩn `Godot-MCP` `character_handler.gd`).
## Hỗ trợ: WASD / Phím mũi tên / Joystick cảm ứng / Chạm bản đồ để đi / Ngồi bàn học / Bong bóng Chat / Vòng Mic gần.

@export var speed: float = 215.0
@export var acceleration: float = 1450.0
@export var friction: float = 1250.0

var virtual_joy_vector: Vector2 = Vector2.ZERO
var tap_target: Vector2 = Vector2.ZERO
var has_tap_target: bool = false
var is_sitting_study: bool = false
var action_pose_timer: float = 0.0
var action_pose_name: String = ""
var camera_trauma: float = 0.0
var active_bubble_text: String = ""
var _bubble_timer: float = 0.0
var _mic_ring_phase: float = 0.0
var _bubble_panel: PanelContainer = null
var _bubble_label: Label = null
var _loaded_skin_slug: String = ""

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var focus_halo: AnimatedSprite2D = $FocusHalo
@onready var dust_fx: AnimatedSprite2D = $WalkDust
@onready var follow_cam: Camera2D = $FollowCamera2D
@onready var name_label: Label = $NameTag


func _state() -> Node:
	return get_node_or_null("/root/CafeState")


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_build_overhead_bubble()
	var st: Node = _state()
	if st != null:
		apply_hero_skin(str(st.get("hero_id")))
		st.connect("state_updated", _on_cafe_state_updated)
		if st.has_signal("chat_bubble_received"):
			st.connect("chat_bubble_received", _on_chat_bubble_received)
		_on_cafe_state_updated()


func _build_overhead_bubble() -> void:
	_bubble_panel = PanelContainer.new()
	_bubble_panel.visible = false
	_bubble_panel.position = Vector2(-120, -146)
	_bubble_panel.custom_minimum_size = Vector2(240, 34)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.97, 0.89, 0.98)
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
	_bubble_panel.add_theme_stylebox_override("panel", sb)

	_bubble_label = Label.new()
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.add_theme_font_size_override("font_size", 12)
	_bubble_label.add_theme_color_override("font_color", Color(0.12, 0.09, 0.07))
	_bubble_panel.add_child(_bubble_label)
	add_child(_bubble_panel)


func _on_chat_bubble_received(spk_peer_id: String, _alias: String, text_vi: String) -> void:
	if spk_peer_id == "self":
		show_speech_bubble(text_vi, 5.5)


func show_speech_bubble(text_vi: String, duration: float = 5.5) -> void:
	var clean: String = text_vi.strip_edges()
	if clean.is_empty() or _bubble_panel == null or _bubble_label == null:
		return
	active_bubble_text = clean
	_bubble_label.text = clean
	_bubble_panel.visible = true
	_bubble_timer = duration


func _on_cafe_state_updated() -> void:
	var st: Node = _state()
	if st == null:
		return
	apply_hero_skin(str(st.get("hero_id")))
	if name_label != null:
		var mic_tag: String = " [Mic]" if bool(st.get("mic_active")) else ""
		name_label.text = "%s%s" % [str(st.get("player_alias")), mic_tag]
	queue_redraw()


func apply_hero_skin(slug: String) -> void:
	if slug == _loaded_skin_slug and anim_sprite != null and anim_sprite.sprite_frames != null:
		return
	var path: String = "res://resources/characters/%s.tres" % slug
	if ResourceLoader.exists(path) and anim_sprite != null:
		var frames: Resource = load(path)
		if frames is SpriteFrames:
			anim_sprite.sprite_frames = frames
			_loaded_skin_slug = slug
			_play_pose(_current_desired_pose())


func _sync_sitting_name_tag(sitting: bool) -> void:
	if name_label == null:
		return
	if sitting:
		# Đưa nhãn tên xuống dưới chân ghế khi đang ngồi học để không che đồng hồ bàn, ly nước hay thanh ghế
		name_label.offset_top = 34.0
		name_label.offset_bottom = 56.0
		name_label.modulate = Color(1.0, 1.0, 1.0, 0.78)
	else:
		name_label.offset_top = -96.0
		name_label.offset_bottom = -74.0
		name_label.modulate = Color(1.0, 1.0, 1.0, 1.0)


func set_sitting_study(sitting: bool, seat_pos: Vector2 = Vector2.ZERO) -> void:
	is_sitting_study = sitting
	has_tap_target = false
	velocity = Vector2.ZERO
	if sitting and seat_pos != Vector2.ZERO:
		global_position = seat_pos
	_sync_sitting_name_tag(sitting)
	if focus_halo != null:
		focus_halo.visible = sitting
		if sitting and focus_halo.sprite_frames != null:
			focus_halo.play("loop")
	_play_pose(_current_desired_pose())
	var st: Node = _state()
	if st != null and st.has_method("queue_player_move"):
		st.call("queue_player_move", global_position, _current_desired_pose(), "main_table" if sitting else "")


func move_to_world_point(world_pt: Vector2) -> void:
	if is_sitting_study:
		is_sitting_study = false
		_sync_sitting_name_tag(false)
		if focus_halo != null:
			focus_halo.visible = false
	tap_target = world_pt.clamp(Vector2(90.0, 125.0), Vector2(1190.0, 655.0))
	has_tap_target = true


func trigger_action_pose(pose_name: String, duration: float = 0.55) -> void:
	action_pose_name = pose_name
	action_pose_timer = duration
	_play_pose(pose_name)


func add_camera_shake(amount: float = 0.35) -> void:
	camera_trauma = clampf(camera_trauma + amount, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if action_pose_timer > 0.0:
		action_pose_timer = maxf(0.0, action_pose_timer - delta)

	if _bubble_timer > 0.0:
		_bubble_timer = maxf(0.0, _bubble_timer - delta)
		if _bubble_timer == 0.0 and _bubble_panel != null:
			_bubble_panel.visible = false

	var st: Node = _state()
	if st != null and bool(st.get("mic_active")):
		_mic_ring_phase += delta * 4.5
		queue_redraw()

	if follow_cam != null:
		if camera_trauma > 0.0:
			camera_trauma = maxf(0.0, camera_trauma - 1.6 * delta)
			var s: float = camera_trauma * camera_trauma
			follow_cam.offset = Vector2(randf_range(-18.0, 18.0) * s, randf_range(-12.0, 12.0) * s)
		else:
			follow_cam.offset = Vector2.ZERO

	var input_vec: Vector2 = virtual_joy_vector
	if st != null:
		var ext_v = st.get("external_joy_vector")
		if ext_v is Vector2 and ext_v.length_squared() > 0.001:
			input_vec += ext_v
	if Input.is_action_pressed("move_right") or Input.is_action_pressed("ui_right"):
		input_vec.x += 1.0
	if Input.is_action_pressed("move_left") or Input.is_action_pressed("ui_left"):
		input_vec.x -= 1.0
	if Input.is_action_pressed("move_down") or Input.is_action_pressed("ui_down"):
		input_vec.y += 1.0
	if Input.is_action_pressed("move_up") or Input.is_action_pressed("ui_up"):
		input_vec.y -= 1.0

	if input_vec.length_squared() > 0.01:
		has_tap_target = false
		if is_sitting_study:
			set_sitting_study(false)
		input_vec = input_vec.normalized()
	elif has_tap_target:
		var diff: Vector2 = tap_target - global_position
		if diff.length() <= 10.0:
			has_tap_target = false
			input_vec = Vector2.ZERO
		else:
			input_vec = diff.normalized()

	if is_sitting_study:
		velocity = Vector2.ZERO
	elif input_vec != Vector2.ZERO:
		velocity = velocity.move_toward(input_vec * speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	var prev_pos: Vector2 = global_position
	if not is_sitting_study:
		move_and_slide()
		global_position = global_position.clamp(Vector2(80.0, 118.0), Vector2(1200.0, 665.0))

	if st != null and prev_pos.distance_squared_to(global_position) > 0.25 and st.has_method("queue_player_move"):
		st.call("queue_player_move", global_position, _current_desired_pose(), "")

	if anim_sprite != null and absf(velocity.x) > 8.0:
		anim_sprite.flip_h = velocity.x < 0.0

	if dust_fx != null:
		var moving: bool = velocity.length() > 45.0 and not is_sitting_study
		dust_fx.visible = moving
		if moving and not dust_fx.is_playing():
			dust_fx.play("loop")

	_play_pose(_current_desired_pose())


func _draw() -> void:
	var st: Node = _state()
	if st != null and bool(st.get("mic_active")):
		var r: float = 28.0 + 6.0 * (0.5 + 0.5 * sin(_mic_ring_phase))
		draw_arc(Vector2(0, -4), r, 0.0, TAU, 32, Color(0.18, 0.90, 0.68, 0.82), 2.5)
		draw_arc(Vector2(0, -4), 220.0, 0.0, TAU, 64, Color(0.18, 0.90, 0.68, 0.14), 1.5)


func _current_desired_pose() -> String:
	if action_pose_timer > 0.0 and not action_pose_name.is_empty():
		return action_pose_name
	if is_sitting_study:
		return "sit"
	if velocity.length() > 18.0:
		return "walk"
	return "idle"


func _play_pose(pose: String) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	var target: StringName = StringName(pose)
	if not anim_sprite.sprite_frames.has_animation(target):
		target = &"idle"
	if anim_sprite.animation != target:
		anim_sprite.play(target)

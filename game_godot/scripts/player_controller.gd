extends CharacterBody2D

## Bộ điều khiển nhân vật chính Top-Down RPG (theo chuẩn `Godot-MCP` `character_handler.gd`).
## Hỗ trợ: WASD / Phím mũi tên / Joystick cảm ứng / Chạm bản đồ để đi (Tap-to-Walk) / Ngồi bàn học / Tung chiêu.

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

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var focus_halo: AnimatedSprite2D = $FocusHalo
@onready var dust_fx: AnimatedSprite2D = $WalkDust
@onready var follow_cam: Camera2D = $FollowCamera2D
@onready var name_label: Label = $NameTag


func _state() -> Node:
	return get_node_or_null("/root/CafeState")


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var st: Node = _state()
	if st != null:
		apply_hero_skin(str(st.get("hero_id")))
		st.connect("state_updated", _on_cafe_state_updated)


func _on_cafe_state_updated() -> void:
	var st: Node = _state()
	if st == null:
		return
	apply_hero_skin(str(st.get("hero_id")))
	if name_label != null:
		name_label.text = str(st.get("player_alias"))


func apply_hero_skin(slug: String) -> void:
	var path: String = "res://resources/characters/%s.tres" % slug
	if ResourceLoader.exists(path) and anim_sprite != null:
		var frames: Resource = load(path)
		if frames is SpriteFrames:
			anim_sprite.sprite_frames = frames
			_play_pose(_current_desired_pose())


func set_sitting_study(sitting: bool, seat_pos: Vector2 = Vector2.ZERO) -> void:
	is_sitting_study = sitting
	has_tap_target = false
	velocity = Vector2.ZERO
	if sitting and seat_pos != Vector2.ZERO:
		global_position = seat_pos
	if focus_halo != null:
		focus_halo.visible = sitting
		if sitting and focus_halo.sprite_frames != null:
			focus_halo.play("loop")
	_play_pose(_current_desired_pose())


func move_to_world_point(world_pt: Vector2) -> void:
	if is_sitting_study:
		is_sitting_study = false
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

	if follow_cam != null:
		if camera_trauma > 0.0:
			camera_trauma = maxf(0.0, camera_trauma - 1.6 * delta)
			var s: float = camera_trauma * camera_trauma
			follow_cam.offset = Vector2(randf_range(-18.0, 18.0) * s, randf_range(-12.0, 12.0) * s)
		else:
			follow_cam.offset = Vector2.ZERO

	var input_vec: Vector2 = virtual_joy_vector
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

	if not is_sitting_study:
		move_and_slide()
		global_position = global_position.clamp(Vector2(80.0, 118.0), Vector2(1200.0, 665.0))

	if anim_sprite != null and absf(velocity.x) > 8.0:
		anim_sprite.flip_h = velocity.x < 0.0

	if dust_fx != null:
		var moving: bool = velocity.length() > 45.0 and not is_sitting_study
		dust_fx.visible = moving
		if moving and not dust_fx.is_playing():
			dust_fx.play("loop")

	_play_pose(_current_desired_pose())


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
	if anim_sprite.animation != target or not anim_sprite.is_playing():
		anim_sprite.play(target)

extends CharacterBody2D

## Thực thể NPC Cố vấn / Barista / Boss trên bản đồ 2D.

@export var npc_slug: String = "minh-barista"
@export var display_name: String = "Minh Barista"
@export var subject_code: String = "HOA_HOC"
@export var interact_kind: String = "barista" # barista | mentor | boss | study_buddy
@export var greeting_vi: String = "Chào buổi sáng! Hôm nay bạn muốn gọi món gì để bắt đầu phiên Đốt giờ?"
@export var patrol_span: Vector2 = Vector2.ZERO

var home_pos: Vector2 = Vector2.ZERO
var _patrol_phase: float = 0.0
var is_talking: bool = false

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var name_label: Label = $NameTag
@onready var prompt_badge: Label = $PromptBadge


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	home_pos = global_position
	_patrol_phase = float(absi(npc_slug.hash()) % 100) * 0.05
	refresh_visuals()


func refresh_visuals() -> void:
	if name_label != null:
		name_label.text = display_name
	var frames_path: String = "res://resources/characters/%s.tres" % npc_slug
	if ResourceLoader.exists(frames_path) and anim_sprite != null:
		var res: Resource = load(frames_path)
		if res is SpriteFrames:
			anim_sprite.sprite_frames = res
			anim_sprite.play(&"idle")


func set_talking(talking: bool) -> void:
	is_talking = talking
	if anim_sprite != null and anim_sprite.sprite_frames != null:
		var anim_name: StringName = &"talk" if talking and anim_sprite.sprite_frames.has_animation(&"talk") else &"idle"
		anim_sprite.play(anim_name)


func set_highlighted(near_player: bool) -> void:
	if prompt_badge != null:
		prompt_badge.visible = near_player


func _physics_process(delta: float) -> void:
	if is_talking or patrol_span == Vector2.ZERO:
		return
	_patrol_phase += delta * 0.85
	var target: Vector2 = home_pos + patrol_span * sin(_patrol_phase)
	var step: Vector2 = target - global_position
	if step.length() > 2.0:
		velocity = step.normalized() * 42.0
		move_and_slide()
		if anim_sprite != null:
			anim_sprite.flip_h = velocity.x < -2.0
			if anim_sprite.sprite_frames != null and anim_sprite.animation != &"walk":
				anim_sprite.play(&"walk")
	else:
		velocity = Vector2.ZERO
		if anim_sprite != null and anim_sprite.sprite_frames != null and anim_sprite.animation != &"idle":
			anim_sprite.play(&"idle")

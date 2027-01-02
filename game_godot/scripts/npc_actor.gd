extends CharacterBody2D

## Thực thể NPC Cố vấn / Barista / Boss trên bản đồ 2D với FSM sinh hoạt sống động:
## Đi dạo đa điểm (multi-waypoint stroll), dừng xem sách/pha chế, xoay mặt chào khi người chơi lại gần,
## và tự bật bong bóng suy nghĩ / mẹo học tập ngắn trên đầu để quán luôn sống động, không đứng đơ cứng.

enum NpcRoutineState {
	IDLE_PAUSE,
	STROLL_WAYPOINT,
	WORK_GESTURE,
	GREET_PLAYER,
	APPROACH_PLAYER,
}

const AMBIENT_BUBBLE_LINES: Dictionary = {
	"minh-barista": [
		"Xong ca học nhớ ghé lấy nước nhận buff nhé!",
		"Tích Xu bằng giờ học thật, không cần vội.",
	],
	"thay-kien-toan": [
		"Nhớ đặt ĐKXĐ trước khi đạo hàm nhé các em!",
		"Bài xác suất Bayes vẽ sơ đồ cây là sáng ngay.",
		"Cần gợi ý Oxyz hay Tiệm cận cứ gọi thầy!",
	],
	"ms-vy-anh": [
		"Gặp Hardly đầu câu là nhớ đảo ngữ liền nha!",
		"Soi time marker trước là ẵm trọn điểm chia thì!",
		"Cần gỡ mệnh đề quan hệ ghé chị chỉ mẹo 5s!",
	],
	"linh-ban-hoc": [
		"Quán mở sáng dần khi nhóm giữ đều nhịp học.",
		"Chọn Solo để cày sâu, hoặc Nhóm để đua đề nhé!",
	],
	"khoi-chuyen-sinh": [
		"Sương Mù Trì Hoãn dày nhất lúc mới mở mắt.",
		"Một câu đúng giờ dậy là đủ giữ lửa chuỗi sáng.",
	],
	"bao-thach-thuc": [
		"12 trụ môn đang chờ được mở sáng ở Sân Boss.",
		"Đủ chắc kiến thức rồi thì bước vào cổng nhé!",
	],
	"anh-hai-ly": [
		"Nhớ cộng 273 đổi °C sang Kelvin trước nha!",
		"Cẩn thận góc hợp với pháp tuyến trong từ thông!",
		"Đơn vị chuẩn SI là khiên chống bẫy Vật lí!",
	],
	"chi-trang-hoa": [
		"Este của phenol ăn 2 NaOH, đừng nhầm tỉ lệ nha!",
		"Đặt Bảo toàn electron là bài toán gọn hẳn!",
		"Viết sơ đồ chất trước khi bấm số mol nhé!",
	],
	"coach-an-dgnl": [
		"Đọc câu hỏi cuối cùng trước khi đọc đoạn dài!",
		"Kỷ luật 30–45s/câu, câu cứng đánh dấu lướt!",
		"Loại ngay phương án có từ tuyệt đối hóa nhé!",
	],
	"ong-hoa-ngu-van": [
		"Đoạn 200 chữ quý ở ý sâu chứ chẳng cần dài.",
		"Giữ một hình ảnh đắt giá làm trụ cột bài viết.",
	],
	"anh-nam-sinh": [
		"Phiên mã tạo mARN dùng Uraxin (U) thay Timin!",
		"Tách riêng từng cặp gen rồi mới nhân xác suất!",
	],
	"bac-minh-su": [
		"Nhớ trục vàng: Nguyên nhân → Bước ngoặt → Ý nghĩa!",
		"Hiểu bối cảnh thời cuộc sẽ không nhầm mốc!",
	],
	"co-ha-dia": [
		"Tốc độ tăng trưởng (%) thì vẽ biểu đồ Đường!",
		"Soi kỹ đơn vị bảng số liệu trước khi chọn!",
	],
	"anh-khoa-it": [
		"Kiểm tra biên N = 0 và N = 1 trước khi chốt nhé!",
		"Danh sách lớn đã sắp xếp thì chia đôi log₂(N) bước là ra ngay!",
	],
}

@export var npc_slug: String = "minh-barista"
@export var display_name: String = "Minh Barista"
@export var subject_code: String = "HOA_HOC"
@export var interact_kind: String = "barista" # barista | mentor | boss | study_buddy
@export var greeting_vi: String = "Chào buổi sáng! Hôm nay bạn muốn bắt đầu ca học tập trung nào?"
@export var patrol_span: Vector2 = Vector2.ZERO

var home_pos: Vector2 = Vector2.ZERO
var is_talking: bool = false
var active_ambient_text: String = ""

var _routine_state: int = NpcRoutineState.IDLE_PAUSE
var is_annoying_player: bool = false
var _approach_target: Vector2 = Vector2.ZERO
var _annoy_cooldown: float = 4.0

const ANNOY_LINES: Array[String] = [
	"Ê, trả lời đúng 1 câu hoặc mời 5 Xu trà đào rồi mới nghỉ nha!",
	"Tớ đứng ngay bên cạnh nhắc cho tới khi bạn chốt xong 1 câu đó!",
	"Nghỉ/tạm dừng đột xuất không qua đề là tớ lượn quanh bàn nhắc hoài à!",
]


func approach_player_for_check(target_pos: Vector2, line_vi: String, start_annoy: bool = false) -> void:
	_approach_target = target_pos.clamp(Vector2(140.0, 220.0), Vector2(1140.0, 620.0))
	is_annoying_player = start_annoy
	_routine_state = NpcRoutineState.APPROACH_PLAYER
	_state_timer = 4.5
	_annoy_cooldown = 5.2
	show_ambient_bubble(line_vi, 5.2)


func clear_annoyance(happy_line: String = "") -> void:
	is_annoying_player = false
	_routine_state = NpcRoutineState.IDLE_PAUSE
	_state_timer = 1.6
	_play_anim_safe(&"cheer")
	if not happy_line.is_empty():
		show_ambient_bubble(happy_line, 4.2)
var _state_timer: float = 1.8
var _waypoints: Array[Vector2] = []
var _wp_idx: int = 0
var _bubble_cooldown: float = 3.5
var _bubble_visible_timer: float = 0.0
var _line_cursor: int = 0
var _near_player: bool = false
var _player_world_pos: Vector2 = Vector2.ZERO

var _bubble_panel: PanelContainer = null
var _bubble_label: Label = null

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var name_label: Label = $NameTag
@onready var prompt_badge: Label = $PromptBadge


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	home_pos = global_position
	var seed_offset: int = absi(npc_slug.hash()) % 100
	_state_timer = 1.2 + float(seed_offset % 25) * 0.1
	_bubble_cooldown = 2.0 + float(seed_offset % 40) * 0.12
	_line_cursor = seed_offset % 3
	_rebuild_waypoints()
	_build_ambient_bubble_ui()
	refresh_visuals()


func _rebuild_waypoints() -> void:
	_waypoints.clear()
	_waypoints.append(home_pos)
	if interact_kind == "boss":
		_waypoints.append(home_pos + Vector2(0, -38))
		_waypoints.append(home_pos + Vector2(-28, 22))
		_waypoints.append(home_pos + Vector2(0, 38))
	elif patrol_span.length() > 4.0:
		_waypoints.append(home_pos + patrol_span)
		_waypoints.append(home_pos + Vector2(patrol_span.x * 0.45, -24.0))
		_waypoints.append(home_pos - patrol_span * 0.65)
	elif interact_kind == "barista":
		# Barista di chuyển nhẹ dọc quầy pha chế (espresso <-> quầy order)
		_waypoints.append(home_pos + Vector2(-22.0, -6.0))
		_waypoints.append(home_pos + Vector2(20.0, 4.0))
	else:
		# Cố vấn đứng cạnh bàn vẫn đi vài bước tự nhiên quanh kệ sách / bàn học
		_waypoints.append(home_pos + Vector2(18.0, -10.0))
		_waypoints.append(home_pos + Vector2(-16.0, 8.0))


func _build_ambient_bubble_ui() -> void:
	_bubble_panel = PanelContainer.new()
	_bubble_panel.visible = false
	_bubble_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bubble_panel.offset_left = -145
	_bubble_panel.offset_right = 145
	_bubble_panel.offset_top = -158
	_bubble_panel.offset_bottom = -124
	_bubble_panel.custom_minimum_size = Vector2(290, 34)
	_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.96, 0.88, 0.98)
	sb.border_color = Color(0.40, 0.23, 0.11, 0.98)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_bubble_panel.add_theme_stylebox_override("panel", sb)

	_bubble_label = Label.new()
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.add_theme_font_size_override("font_size", 15)
	_bubble_label.add_theme_color_override("font_color", Color(0.14, 0.09, 0.06))
	_bubble_panel.add_child(_bubble_label)
	add_child(_bubble_panel)


func _clamp_bubble_to_screen() -> void:
	if _bubble_panel == null:
		return
	var half_w: float = 145.0
	var min_left: float = -half_w
	var max_left: float = -half_w
	if global_position.x - half_w < 18.0:
		min_left = 18.0 - global_position.x
		_bubble_panel.offset_left = min_left
		_bubble_panel.offset_right = min_left + 290.0
	elif global_position.x + half_w > 1262.0:
		max_left = 1262.0 - 290.0 - global_position.x
		_bubble_panel.offset_left = max_left
		_bubble_panel.offset_right = max_left + 290.0
	else:
		_bubble_panel.offset_left = -half_w
		_bubble_panel.offset_right = half_w


func show_ambient_bubble(text_vi: String, duration_sec: float = 4.6) -> void:
	var clean: String = CafeStateModel.format_math_chem_vi(text_vi.strip_edges())
	if clean.is_empty() or _bubble_panel == null or _bubble_label == null:
		return
	active_ambient_text = clean
	_bubble_label.text = clean
	_clamp_bubble_to_screen()
	_bubble_panel.visible = true
	_bubble_visible_timer = duration_sec


func refresh_visuals() -> void:
	home_pos = global_position
	_rebuild_waypoints()
	if name_label != null:
		if display_name.is_empty():
			name_label.text = ""
		elif interact_kind == "barista":
			name_label.text = "%s · Quầy Nước" % display_name
		elif interact_kind == "study_buddy":
			name_label.text = "%s · Dẫn đường" % display_name
		elif interact_kind == "boss":
			name_label.text = "%s · Cổng Boss" % display_name
		elif interact_kind == "mentor" and not subject_code.is_empty():
			var s_lbl: String = CafeStateModel.subject_label_vi(subject_code)
			name_label.text = display_name if display_name.contains(s_lbl) else ("%s · %s" % [display_name, s_lbl])
		else:
			name_label.text = display_name
	if prompt_badge != null and not display_name.is_empty():
		if interact_kind == "barista":
			prompt_badge.text = "Gọi món"
			prompt_badge.visible = true
		elif interact_kind == "study_buddy":
			prompt_badge.text = "Trò chuyện"
			prompt_badge.visible = true
		elif interact_kind == "boss":
			prompt_badge.text = "Vào Sân Boss"
			prompt_badge.visible = true
		elif interact_kind == "mentor":
			prompt_badge.text = "Hỏi bài"
			prompt_badge.visible = true
	var frames_path: String = "res://resources/characters/%s.tres" % npc_slug
	if ResourceLoader.exists(frames_path) and anim_sprite != null:
		var res: Resource = load(frames_path)
		if res is SpriteFrames:
			anim_sprite.sprite_frames = res
			anim_sprite.play(&"idle")


func set_talking(talking: bool) -> void:
	is_talking = talking
	if talking and _bubble_panel != null:
		_bubble_panel.visible = false
	if anim_sprite != null and anim_sprite.sprite_frames != null:
		var anim_name: StringName = &"talk" if talking and anim_sprite.sprite_frames.has_animation(&"talk") else &"idle"
		anim_sprite.play(anim_name)


func set_highlighted(near_player: bool, player_pos: Vector2 = Vector2.ZERO) -> void:
	var became_near: bool = near_player and not _near_player
	_near_player = near_player
	if player_pos != Vector2.ZERO:
		_player_world_pos = player_pos
	if prompt_badge != null and not display_name.is_empty():
		prompt_badge.visible = near_player or (interact_kind in ["barista", "mentor"])
	if became_near and not is_talking and interact_kind != "boss":
		_routine_state = NpcRoutineState.GREET_PLAYER
		_state_timer = 1.6
		_play_anim_safe(&"cheer" if interact_kind == "barista" else &"talk")
		_pop_next_ambient_line(3.8)


func _pop_next_ambient_line(duration_sec: float = 4.5) -> void:
	var pool: Array = AMBIENT_BUBBLE_LINES.get(npc_slug, [])
	if pool.is_empty():
		show_ambient_bubble(greeting_vi.substr(0, 56), duration_sec)
		return
	var line: String = str(pool[_line_cursor % pool.size()])
	_line_cursor += 1
	show_ambient_bubble(line, duration_sec)


func _play_anim_safe(anim_name: StringName) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if anim_sprite.sprite_frames.has_animation(anim_name):
		if anim_sprite.animation != anim_name:
			anim_sprite.play(anim_name)
	elif anim_sprite.sprite_frames.has_animation(&"idle") and anim_sprite.animation != &"idle":
		anim_sprite.play(&"idle")


func _physics_process(delta: float) -> void:
	if _bubble_visible_timer > 0.0:
		_bubble_visible_timer -= delta
		if _bubble_panel != null and _bubble_panel.visible:
			_clamp_bubble_to_screen()
		if _bubble_visible_timer <= 0.0 and _bubble_panel != null:
			_bubble_panel.visible = false

	if is_talking:
		velocity = Vector2.ZERO
		if _player_world_pos != Vector2.ZERO and anim_sprite != null:
			anim_sprite.flip_h = (_player_world_pos.x < global_position.x - 4.0)
		return

	# Tự động bật bong bóng suy nghĩ quán cafe định kỳ để không gian luôn có sức sống
	if interact_kind != "boss":
		if is_annoying_player:
			_annoy_cooldown -= delta
			if _annoy_cooldown <= 0.0:
				_annoy_cooldown = 5.4
				show_ambient_bubble(ANNOY_LINES[_line_cursor % ANNOY_LINES.size()], 4.2)
				_line_cursor += 1
		else:
			_bubble_cooldown -= delta
			if _bubble_cooldown <= 0.0:
				_bubble_cooldown = randf_range(9.5, 15.5)
				_pop_next_ambient_line(4.4)

	if _near_player and _player_world_pos != Vector2.ZERO and anim_sprite != null:
		anim_sprite.flip_h = (_player_world_pos.x < global_position.x - 4.0)

	_state_timer -= delta
	match _routine_state:
		NpcRoutineState.APPROACH_PLAYER:
			var step_ap: Vector2 = _approach_target - global_position
			if step_ap.length() <= 6.0:
				velocity = Vector2.ZERO
				if _player_world_pos != Vector2.ZERO and anim_sprite != null:
					anim_sprite.flip_h = (_player_world_pos.x < global_position.x - 4.0)
				_play_anim_safe(&"talk")
				if is_annoying_player and _state_timer <= 0.0:
					# Lượn nhẹ qua lại ngay cạnh bàn để gây chú ý nhẹ nhàng
					var side_off: Vector2 = Vector2(randf_range(-56.0, 56.0), randf_range(-16.0, 26.0))
					_approach_target = (home_pos if _player_world_pos == Vector2.ZERO else _player_world_pos + Vector2(68.0, 10.0) + side_off).clamp(Vector2(140.0, 220.0), Vector2(1140.0, 620.0))
					_state_timer = 3.2
				elif not is_annoying_player and _state_timer <= 0.0:
					_routine_state = NpcRoutineState.IDLE_PAUSE
					_state_timer = 2.0
			else:
				if _state_timer <= 0.0:
					velocity = Vector2.ZERO
					_routine_state = NpcRoutineState.IDLE_PAUSE
					_state_timer = 2.0
				else:
					velocity = step_ap.normalized() * 88.0
					move_and_slide()
					if anim_sprite != null:
						anim_sprite.flip_h = velocity.x < -2.0
					_play_anim_safe(&"walk")

		NpcRoutineState.GREET_PLAYER:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_routine_state = NpcRoutineState.IDLE_PAUSE
				_state_timer = randf_range(2.0, 3.4)
				_play_anim_safe(&"idle")

		NpcRoutineState.IDLE_PAUSE:
			velocity = Vector2.ZERO
			_play_anim_safe(&"idle")
			if _state_timer <= 0.0:
				if randf() < 0.38:
					_routine_state = NpcRoutineState.WORK_GESTURE
					_state_timer = randf_range(1.4, 2.3)
					_play_anim_safe(&"talk")
				else:
					_wp_idx = (_wp_idx + 1) % maxi(1, _waypoints.size())
					_routine_state = NpcRoutineState.STROLL_WAYPOINT
					_state_timer = 5.5

		NpcRoutineState.WORK_GESTURE:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_wp_idx = (_wp_idx + 1) % maxi(1, _waypoints.size())
				_routine_state = NpcRoutineState.STROLL_WAYPOINT
				_state_timer = 5.5

		NpcRoutineState.STROLL_WAYPOINT:
			if _waypoints.is_empty():
				_routine_state = NpcRoutineState.IDLE_PAUSE
				_state_timer = 2.5
				return
			var target: Vector2 = _waypoints[_wp_idx]
			var step: Vector2 = target - global_position
			if step.length() <= 4.0 or _state_timer <= 0.0:
				velocity = Vector2.ZERO
				_routine_state = NpcRoutineState.IDLE_PAUSE
				_state_timer = randf_range(2.2, 4.2)
				_play_anim_safe(&"idle")
			else:
				var move_speed: float = 36.0 if interact_kind == "barista" else 46.0
				velocity = step.normalized() * move_speed
				move_and_slide()
				if anim_sprite != null and not _near_player:
					anim_sprite.flip_h = velocity.x < -2.0
				_play_anim_safe(&"walk")

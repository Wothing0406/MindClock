extends Node2D

## Bộ điều khiển trung tâm Thế giới Game Cafe 2D RPG (`main_game.tscn` — `T131`).
## Gồm: Sảnh Chờ (Popup Chọn Nhân Vật + Chọn Kênh Quán), Kênh Thế Giới nhiều người,
## Bong bóng Chat trên đầu, Menu Kết bạn / Mời bàn / Mute và Mic Bàn học khoảng cách gần.

const ZONE_MAPS: Dictionary = {
	"cafe-main": "res://assets/cafe_v2/maps/cafe-main.png",
	"solo-study-room": "res://assets/cafe_v2/maps/solo-study-room.png",
	"group-study-room": "res://assets/cafe_v2/maps/group-study-room.png",
	"boss-arena": "res://assets/cafe_v2/maps/boss-arena.png",
}

const ZONE_TITLES: Dictionary = {
	"cafe-main": "Quán Cafe Chính",
	"solo-study-room": "Phòng Đốt Giờ",
	"group-study-room": "Phòng Học Nhóm",
	"boss-arena": "Sân Đấu Boss",
}

@onready var map_bg: Sprite2D = $MapBackground
@onready var props_layer: Node2D = $YSortWorld/PropsLayer
@onready var actors_layer: Node2D = $YSortWorld/ActorsLayer
@onready var player: CharacterBody2D = $YSortWorld/ActorsLayer/Player
@onready var fx_layer: Node2D = $CombatFxLayer
@onready var hud_layer: CanvasLayer = $HudLayer
@onready var npc_http: HTTPRequest = $NpcHttpRequest

var npc_scene: PackedScene = preload("res://scenes/npc_actor.tscn")
var peer_script: GDScript = preload("res://scripts/peer_actor.gd")
@onready var cs: CafeStateModel = get_node("/root/CafeState") as CafeStateModel
var spawned_npcs: Array[Node2D] = []
var spawned_peers: Dictionary = {} # peer_id -> Node2D
var desk_clock_sprite: AnimatedSprite2D = null
var served_drink_sprite: Sprite2D = null
var study_seat_pos: Vector2 = Vector2(760, 445)
var nearest_target_kind: String = ""
var nearest_npc: Node2D = null

# UI Nodes trên HudLayer
var lbl_stats: Label = null
var btn_lobby_channel: Button = null
var btn_mic: Button = null
var lbl_clock_pill: Button = null
var btn_action: Button = null
var chat_bar: PanelContainer = null
var input_cafe_chat: LineEdit = null
var toast_panel: PanelContainer = null
var toast_label: Label = null
var toast_timer: float = 0.0

# Overlays trong game
var lobby_modal: PanelContainer = null
var lbl_lobby_selected: Label = null
var _draft_lobby_hero: String = "an-nhien"
var _draft_lobby_channel: String = "channel_01"
var peer_modal: PanelContainer = null
var lbl_peer_modal_title: Label = null
var btn_peer_mute: Button = null
var _selected_peer_id: String = ""
var _selected_peer_alias: String = ""
var burn_modal: PanelContainer = null
var menu_modal: PanelContainer = null
var npc_modal: PanelContainer = null
var hero_modal: PanelContainer = null
var boss_hud: PanelContainer = null
var boss_quiz_modal: PanelContainer = null

# Điều khiển cảm ứng Joystick
var joy_base_pos: Vector2 = Vector2(108, 608)
var joy_knob_offset: Vector2 = Vector2.ZERO
var joy_touch_idx: int = -1
var joy_canvas: Control = null

# Trạng thái Sân Đấu Boss
var boss_hp: int = 120
var boss_max_hp: int = 120
var player_qi: int = 1
var current_boss_quiz: Dictionary = {}
var lbl_boss_hp: Label = null
var boss_bar: ProgressBar = null
var player_bar: ProgressBar = null
var hazard_pos: Vector2 = Vector2(860, 420)
var hazard_timer: float = 0.0
var hazard_active: bool = false
var hazard_drawer: Node2D = null

# NPC Dialogue, Vietsub Typewriter, Portrait & Audio refs (T132)
var active_dialogue_npc: Node2D = null
var npc_portrait_anim: AnimatedSprite2D = null
var lbl_npc_title: Label = null
var lbl_npc_speech: Label = null
var btn_npc_voice_toggle: Button = null
var btn_npc_role_clock: Button = null
var btn_npc_role_boss: Button = null
var npc_starter_buttons: Array[Button] = []
var input_npc_ask: LineEdit = null
var victory_modal: PanelContainer = null
var lbl_victory_detail: Label = null
var boss_http: HTTPRequest = null
var _online_boss_quiz_ready: Dictionary = {}

const NPC_STARTER_CHIPS: Dictionary = {
	"minh-barista": [
		{"short": "Gọi món đánh Boss?", "full": "Hôm nay nên gọi món gì để đánh Boss khỏe?"},
		{"short": "Cách kiếm Xu nhanh?", "full": "Làm sao kiếm Xu nhanh nhất trong quán?"},
		{"short": "Đang buồn ngủ quá!", "full": "Đang buồn ngủ quá, cứu mình lấy lại tập trung!"},
	],
	"linh-ban-hoc": [
		{"short": "Hay mất tập trung?", "full": "Tớ hay mất tập trung sau 10 phút thì làm sao?"},
		{"short": "Ôn không học vẹt?", "full": "Đố nhanh tớ 1 mẹo ôn bài không học vẹt đi!"},
		{"short": "Học nhóm mở Mic?", "full": "Cách học nhóm mở Mic trong quán thế nào?"},
	],
	"thay-kien-toan": [
		{"short": "Xác suất Bayes?", "full": "Mẹo phân biệt xác suất có điều kiện và Bayes?"},
		{"short": "Tìm 3 tiệm cận?", "full": "Cách tìm nhanh 3 đường tiệm cận hàm phân thức?"},
		{"short": "Mặt phẳng Oxyz?", "full": "Lập phương trình mặt phẳng Oxyz cần chú ý gì?"},
	],
	"ms-vy-anh": [
		{"short": "Đảo ngữ Hardly?", "full": "Công thức đảo ngữ Hardly...when và No sooner?"},
		{"short": "Rút gọn mệnh đề?", "full": "Mẹo rút gọn mệnh đề quan hệ V-ing và V3/ed?"},
		{"short": "Điều kiện hỗn hợp?", "full": "Làm sao phân biệt câu điều kiện hỗn hợp?"},
	],
	"anh-hai-ly": [
		{"short": "Khí lý tưởng?", "full": "Hay sai bài Khí lý tưởng đẳng tích thì sửa sao?"},
		{"short": "Góc từ thông Φ?", "full": "Góc alpha trong công thức từ thông tính thế nào?"},
		{"short": "Đổi đơn vị SI?", "full": "Mẹo đổi đơn vị SI nhanh không bấm nhầm máy?"},
	],
	"chi-trang-hoa": [
		{"short": "Thủy phân Este?", "full": "Phân biệt thủy phân este trong axit và NaOH?"},
		{"short": "Bảo toàn electron?", "full": "Khi nào dùng Bảo toàn electron nhanh nhất?"},
		{"short": "Este phenol 1:2?", "full": "Este nào tác dụng NaOH theo tỉ lệ 1:2?"},
	],
	"coach-an-dgnl": [
		{"short": "Phân bổ giờ ĐGNL?", "full": "Chiến thuật phân bổ thời gian làm bài ĐGNL?"},
		{"short": "Giải nhanh Logic?", "full": "Cách giải nhanh nhóm câu logic xếp vị trí?"},
		{"short": "Kẹt câu khó >60s?", "full": "Đang kẹt 1 câu quá 60 giây thì xử lý sao?"},
	],
}

var _vietsub_full_text: String = ""
var _vietsub_char_float: float = 0.0
var _vietsub_typing: bool = false
var _vietsub_blip_cd: float = 0.0

var sfx_chime_player: AudioStreamPlayer = null
var sfx_blip_player: AudioStreamPlayer = null
var sfx_fx_player: AudioStreamPlayer = null

const NPC_CHIME_MAP: Dictionary = {
	"minh-barista": "chime_minh_barista.wav",
	"thay-kien-toan": "chime_thay_kien.wav",
	"ms-vy-anh": "chime_ms_vy.wav",
	"linh-ban-hoc": "chime_linh_ban_hoc.wav",
	"anh-hai-ly": "chime_anh_hai.wav",
	"chi-trang-hoa": "chime_chi_trang.wav",
	"coach-an-dgnl": "chime_coach_an.wav",
	"ong-hoa-ngu-van": "chime_ong_hoa.wav",
	"anh-nam-sinh": "chime_anh_nam.wav",
	"bac-minh-su": "chime_bac_minh.wav",
	"co-ha-dia": "chime_co_ha.wav",
	"anh-khoa-it": "chime_anh_khoa_it.wav",
}


func _ready() -> void:
	_draft_lobby_hero = cs.hero_id
	_draft_lobby_channel = cs.current_channel_id
	_setup_audio_players()
	_build_in_engine_hud()
	if npc_http != null:
		npc_http.request_completed.connect(_on_npc_http_completed)
	boss_http = HTTPRequest.new()
	boss_http.timeout = 8.0
	add_child(boss_http)
	boss_http.request_completed.connect(_on_boss_http_completed)
	cs.state_updated.connect(_refresh_hud_labels)
	cs.burn_clock_ticked.connect(_on_burn_clock_ticked)
	cs.toast_requested.connect(show_toast)
	cs.channel_peers_changed.connect(_sync_remote_peer_nodes)
	cs.chat_bubble_received.connect(_on_chat_bubble_received)
	cs.speech_recognized.connect(_on_speech_recognized)
	switch_zone("cafe-main")
	_refresh_hud_labels()
	if not cs.lobby_completed and lobby_modal != null:
		lobby_modal.visible = true
		_refresh_lobby_selection_label()


func enter_cafe_from_lobby(chosen_hero_id: String = "", chosen_channel_id: String = "") -> void:
	var final_hero: String = chosen_hero_id if not chosen_hero_id.is_empty() else _draft_lobby_hero
	var final_channel: String = chosen_channel_id if not chosen_channel_id.is_empty() else _draft_lobby_channel
	cs.set_hero(final_hero)
	cs.lobby_completed = true
	cs.join_world_channel(final_channel)
	_close_all_modals()
	_sync_remote_peer_nodes()
	_refresh_hud_labels()
	show_toast("Chào mừng vào %s! Chạm bạn học để Kết bạn hoặc ngồi bàn Đốt giờ." % cs.current_channel_label)


func _unhandled_input(event: InputEvent) -> void:
	if _any_modal_open():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action("interact"):
			_trigger_context_action()
			return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		var vp_pt: Vector2 = st.position
		if st.pressed:
			if vp_pt.distance_to(joy_base_pos) <= 88.0:
				joy_touch_idx = st.index
				_update_joy(vp_pt)
				return
			if vp_pt.y > 76.0 and vp_pt.y < 632.0:
				var world_pt: Vector2 = get_canvas_transform().affine_inverse() * vp_pt
				_handle_world_tap(world_pt)
		else:
			if st.index == joy_touch_idx:
				joy_touch_idx = -1
				joy_knob_offset = Vector2.ZERO
				player.set("virtual_joy_vector", Vector2.ZERO)
				if joy_canvas != null:
					joy_canvas.queue_redraw()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == joy_touch_idx:
			_update_joy(sd.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if mb.position.distance_to(joy_base_pos) > 88.0 and mb.position.y > 76.0 and mb.position.y < 632.0:
				var wpt: Vector2 = get_canvas_transform().affine_inverse() * mb.position
				_handle_world_tap(wpt)


func _update_joy(screen_pt: Vector2) -> void:
	var delta_vec: Vector2 = screen_pt - joy_base_pos
	var max_r: float = 52.0
	if delta_vec.length() > max_r:
		delta_vec = delta_vec.normalized() * max_r
	joy_knob_offset = delta_vec
	player.set("virtual_joy_vector", delta_vec / max_r)
	if joy_canvas != null:
		joy_canvas.queue_redraw()


func _handle_world_tap(world_pt: Vector2) -> void:
	# 1. Chạm vào người chơi khác trong cùng Kênh Quán -> mở bảng Kết bạn / Mời chung bàn / Mute
	for pid in spawned_peers.keys():
		var pnode: Node2D = spawned_peers[pid] as Node2D
		if is_instance_valid(pnode) and world_pt.distance_to(pnode.global_position + Vector2(0, -32)) <= 56.0:
			_open_peer_social_modal(str(pid), str(pnode.get("alias")), str(pnode.get("grade_level")))
			return

	# 2. Chạm trực tiếp lên NPC ở gần -> mở thoại ngay
	for npc in spawned_npcs:
		if is_instance_valid(npc) and world_pt.distance_to(npc.global_position + Vector2(0, -32)) <= 56.0:
			if player.global_position.distance_to(npc.global_position) <= 185.0:
				_interact_with_npc(npc)
				return

	# 3. Chạm lên bàn Đốt giờ
	if world_pt.distance_to(study_seat_pos) <= 72.0 and cs.current_zone != "boss-arena":
		if player.global_position.distance_to(study_seat_pos) <= 185.0:
			_open_burn_clock_modal()
			return

	player.call("move_to_world_point", world_pt)


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		if toast_timer == 0.0 and toast_panel != null:
			toast_panel.visible = false

	_tick_vietsub_typewriter(delta)
	_update_proximity_prompt()
	if cs.current_zone == "boss-arena":
		_update_boss_hazard(delta)


func _update_proximity_prompt() -> void:
	nearest_npc = null
	nearest_target_kind = ""
	var best_dist: float = 135.0
	for npc in spawned_npcs:
		if not is_instance_valid(npc):
			continue
		var d: float = player.global_position.distance_to(npc.global_position)
		var is_near: bool = d <= 125.0
		npc.call("set_highlighted", is_near, player.global_position)
		if d < best_dist:
			best_dist = d
			nearest_npc = npc
			nearest_target_kind = str(npc.get("interact_kind"))

	if cs.current_zone != "boss-arena":
		var desk_d: float = player.global_position.distance_to(study_seat_pos)
		if desk_d < best_dist:
			nearest_npc = null
			nearest_target_kind = "study_desk"

	if btn_action != null:
		if cs.burn_completed_unclaimed:
			btn_action.text = "Nhận thưởng Đốt giờ (+Xu)"
			btn_action.visible = true
		elif nearest_target_kind == "barista":
			btn_action.text = "Gọi món Quầy Barista [F]"
			btn_action.visible = true
		elif nearest_target_kind == "study_desk":
			btn_action.text = "Ngồi bàn Đốt giờ [F]"
			btn_action.visible = true
		elif nearest_target_kind == "boss":
			btn_action.text = "Ra đòn Giải đề [F]"
			btn_action.visible = true
		elif nearest_npc != null:
			btn_action.text = "Trò chuyện %s" % str(nearest_npc.get("display_name"))
			btn_action.visible = true
		else:
			btn_action.text = "Đặt Đồng hồ Đốt giờ"
			btn_action.visible = cs.current_zone != "boss-arena"


func _trigger_context_action() -> void:
	if cs.burn_completed_unclaimed:
		cs.claim_burn_clock_reward()
		player.call("trigger_action_pose", "cheer", 0.9)
		_spawn_fx_burst("victory_burst", player.global_position + Vector2(0, -40))
		return
	if nearest_target_kind == "barista":
		_open_menu_modal()
	elif nearest_target_kind == "study_desk":
		_open_burn_clock_modal()
	elif nearest_target_kind == "boss":
		_open_boss_quiz_strike(1)
	elif nearest_npc != null:
		_interact_with_npc(nearest_npc)
	elif cs.current_zone != "boss-arena":
		_open_burn_clock_modal()


func switch_zone(zone_id: String) -> void:
	if not ZONE_MAPS.has(zone_id):
		return
	cs.current_zone = zone_id
	var map_path: String = str(ZONE_MAPS[zone_id])
	if ResourceLoader.exists(map_path) and map_bg != null:
		var tex: Texture2D = load(map_path)
		map_bg.texture = tex
		if tex != null and tex.get_width() > 0:
			map_bg.scale = Vector2(1280.0 / float(tex.get_width()), 720.0 / float(tex.get_height()))

	for child in props_layer.get_children():
		child.queue_free()
	for npc in spawned_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	spawned_npcs.clear()
	desk_clock_sprite = null
	served_drink_sprite = null

	player.call("set_sitting_study", false)
	if zone_id == "cafe-main":
		player.global_position = Vector2(610, 490)
		study_seat_pos = Vector2(825, 465)
		_populate_cafe_main()
	elif zone_id == "solo-study-room":
		player.global_position = Vector2(540, 470)
		study_seat_pos = Vector2(650, 420)
		_populate_study_room(false)
	elif zone_id == "group-study-room":
		player.global_position = Vector2(520, 485)
		study_seat_pos = Vector2(640, 430)
		_populate_study_room(true)
	elif zone_id == "boss-arena":
		player.global_position = Vector2(360, 455)
		_populate_boss_arena()
		_fetch_online_boss_quiz()

	if boss_hud != null:
		boss_hud.visible = (zone_id == "boss-arena")
	if chat_bar != null:
		chat_bar.visible = (zone_id != "boss-arena")
	_sync_remote_peer_nodes()
	_sync_desk_visuals()
	_refresh_hud_labels()


func _sync_remote_peer_nodes() -> void:
	# Xóa peer đã rời kênh hoặc đổi sang zone khác
	var active_ids: Dictionary = {}
	for pid in cs.remote_peers.keys():
		var pd: Dictionary = cs.remote_peers[pid]
		if str(pd.get("zone", "cafe-main")) == cs.current_zone:
			active_ids[pid] = pd

	for existing_id in spawned_peers.keys():
		if not active_ids.has(existing_id):
			var old_node: Node2D = spawned_peers[existing_id] as Node2D
			if is_instance_valid(old_node):
				old_node.queue_free()
			spawned_peers.erase(existing_id)

	for pid in active_ids.keys():
		var pd: Dictionary = active_ids[pid]
		var pnode: Node2D = null
		if spawned_peers.has(pid) and is_instance_valid(spawned_peers[pid]):
			pnode = spawned_peers[pid] as Node2D
		else:
			pnode = Node2D.new()
			pnode.set_script(peer_script)
			pnode.position = Vector2(float(pd.get("x", 740.0)), float(pd.get("y", 475.0)))
			actors_layer.add_child(pnode)
			spawned_peers[pid] = pnode
			var init_chat: String = str(pd.get("lastChatVi", ""))
			if not init_chat.is_empty():
				pnode.call_deferred("show_speech_bubble", init_chat, 6.0)
		pnode.set("is_muted", cs.muted_peer_ids.has(pid))
		pnode.call("apply_peer_dict", pd)


func _on_chat_bubble_received(spk_peer_id: String, _alias: String, text_vi: String) -> void:
	if spk_peer_id != "self" and spawned_peers.has(spk_peer_id):
		var pnode: Node2D = spawned_peers[spk_peer_id] as Node2D
		if is_instance_valid(pnode):
			pnode.call("show_speech_bubble", text_vi, 5.5)


func _on_speech_recognized(question_vi: String) -> void:
	if input_npc_ask != null and npc_modal != null and npc_modal.visible:
		input_npc_ask.text = question_vi
		_send_npc_question()


func _populate_cafe_main() -> void:
	_add_prop("res://assets/cafe_v2/props/sunlit-window.png", Vector2(640, 155), Vector2(0.85, 0.85), false)
	_add_prop("res://assets/cafe_v2/props/espresso-machine.png", Vector2(315, 255), Vector2(0.78, 0.78), true)
	_add_prop("res://assets/cafe_v2/props/oak-bookshelf.png", Vector2(1065, 250), Vector2(0.82, 0.82), true)
	_add_prop("res://assets/cafe_v2/props/retro-jukebox.png", Vector2(165, 340), Vector2(0.76, 0.76), true)
	_add_prop("res://assets/cafe_v2/props/monstera-pot.png", Vector2(1140, 520), Vector2(0.75, 0.75), false)
	_add_study_table_ensemble(study_seat_pos)

	_spawn_npc("minh-barista", "Minh Barista", "HOA_HOC", "barista", Vector2(325, 325), Vector2(22, 0),
		"Quầy vừa chiết xong shot espresso thơm lừng nè! Dùng Xu từ Bàn Đốt Giờ hoặc Báo thức Sáng Chính để gọi nước tăng Công đánh Boss nhé.")
	_spawn_npc("thay-kien-toan", "Thầy Kiên Toán", "TOAN", "mentor", Vector2(960, 355), Vector2(44, -18),
		"Chào em! Đề Toán GDPT 2018 rất chuộng tối ưu thực tế, Oxyz và xác suất có điều kiện Bayes. Đang vướng dạng nào thầy gỡ cùng em ngay!")
	_spawn_npc("ms-vy-anh", "Ms Vy Anh", "TIENG_ANH", "mentor", Vector2(465, 535), Vector2(52, -16),
		"Hey em! Muốn xử gọn đảo ngữ Hardly...when hay rút gọn phân từ trong 5 giây thì ghé bàn trò chuyện cùng chị nha!")


func _populate_study_room(is_group: bool) -> void:
	_add_prop("res://assets/cafe_v2/props/chalkboard-parabola.png", Vector2(640, 175), Vector2(0.85, 0.85), false)
	_add_prop("res://assets/cafe_v2/props/oak-bookshelf.png", Vector2(210, 260), Vector2(0.82, 0.82), true)
	_add_prop("res://assets/cafe_v2/props/monstera-pot.png", Vector2(1090, 290), Vector2(0.76, 0.76), false)
	_add_study_table_ensemble(study_seat_pos)

	_spawn_npc("linh-ban-hoc", "Linh Bạn Học", "TIENG_ANH", "mentor", Vector2(450, 415), Vector2(26, 14),
		"Ơi cậu vào rồi hả! Chạm mặt bàn bật Đồng hồ Đốt giờ 15/25/45 phút đi, tớ ngồi canh giờ cùng cậu kiếm +15..40 Xu nè!")
	if is_group:
		_spawn_npc("anh-hai-ly", "Anh Hải Lý", "VAT_LY", "mentor", Vector2(885, 405), Vector2(-24, 32),
			"Bàn nhóm đang sôi nổi phần Khí lý tưởng và Cảm ứng điện từ Vật lí 12! Nhớ đổi độ C sang Kelvin (+273) trước khi hỏi anh nha!")
		_spawn_npc("chi-trang-hoa", "Chị Trang Hóa", "HOA_HOC", "mentor", Vector2(845, 535), Vector2(40, -14),
			"Lấy nháp sạch ra cùng chị nhé! Thủy phân este trong axit là hai chiều, còn gặp NaOH là xà phòng hóa một chiều đó nha!")
	else:
		_spawn_npc("coach-an-dgnl", "Coach An ĐGNL", "DGNL", "mentor", Vector2(920, 440), Vector2(-26, 18),
			"Không gian tập trung sâu đã bật! Giữ nhịp 30 giây mỗi câu, đọc yêu cầu cuối câu trước rồi mới lọc dữ kiện nhé bạn!")

	if cs.burn_running:
		player.call("set_sitting_study", true, study_seat_pos + Vector2(0, 22))


func _populate_boss_arena() -> void:
	var quiz_idx: int = absi(cs.stage_level - 1) % CafeStateModel.THPT_BOSS_QUIZ.size()
	current_boss_quiz = CafeStateModel.THPT_BOSS_QUIZ[quiz_idx]
	boss_max_hp = 100 + (cs.stage_level - 1) * 25
	boss_hp = boss_max_hp
	cs.player_hp = cs.player_max_hp
	player_qi = 1
	hazard_timer = 2.0
	hazard_active = true
	hazard_pos = Vector2(520, 450)

	if hazard_drawer == null:
		hazard_drawer = Node2D.new()
		hazard_drawer.name = "HazardDrawer"
		props_layer.add_child(hazard_drawer)

	_spawn_npc(
		str(current_boss_quiz["boss_slug"]),
		"%s (Ải %d)" % [str(current_boss_quiz["boss_name"]), cs.stage_level],
		str(current_boss_quiz["subject"]),
		"boss",
		Vector2(900, 445),
		Vector2(0, 42),
		"Giải đúng câu chuẩn THPT GDPT 2018 để tung Tuyệt kỹ phá giáp!"
	)
	_refresh_boss_bars()


func _add_study_table_ensemble(center_pos: Vector2) -> void:
	_add_prop("res://assets/cafe_v2/props/round-study-table.png", center_pos, Vector2(0.84, 0.84), true)

	desk_clock_sprite = AnimatedSprite2D.new()
	desk_clock_sprite.position = center_pos + Vector2(-24, -44)
	desk_clock_sprite.scale = Vector2(0.56, 0.56)
	props_layer.add_child(desk_clock_sprite)

	served_drink_sprite = Sprite2D.new()
	served_drink_sprite.position = center_pos + Vector2(26, -42)
	served_drink_sprite.scale = Vector2(0.42, 0.42)
	props_layer.add_child(served_drink_sprite)


func _sync_desk_visuals() -> void:
	if desk_clock_sprite != null and is_instance_valid(desk_clock_sprite):
		var cpath: String = "res://resources/clocks/%s.tres" % cs.burn_clock_skin
		if ResourceLoader.exists(cpath):
			desk_clock_sprite.sprite_frames = load(cpath)
			if cs.burn_completed_unclaimed:
				desk_clock_sprite.play(&"ring")
			elif cs.burn_running:
				desk_clock_sprite.play(&"tick")
			else:
				desk_clock_sprite.play(&"idle")

	if served_drink_sprite != null and is_instance_valid(served_drink_sprite):
		var dpath: String = "res://assets/cafe_v2/items/%s.png" % cs.served_drink_id
		if ResourceLoader.exists(dpath):
			served_drink_sprite.texture = load(dpath)


func _add_prop(tex_path: String, pos: Vector2, sc: Vector2, solid: bool) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tex: Texture2D = load(tex_path)
	if solid:
		var sb := StaticBody2D.new()
		sb.position = pos
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.scale = sc
		sp.position = Vector2(0, -24)
		sb.add_child(sp)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(68, 32)
		col.shape = rect
		sb.add_child(col)
		props_layer.add_child(sb)
	else:
		var sp2 := Sprite2D.new()
		sp2.texture = tex
		sp2.position = pos
		sp2.scale = sc
		props_layer.add_child(sp2)


func _spawn_npc(slug: String, title: String, subj: String, kind: String, pos: Vector2, patrol: Vector2, greet: String) -> void:
	var inst: Node2D = npc_scene.instantiate() as Node2D
	inst.position = pos
	inst.set("npc_slug", slug)
	inst.set("display_name", title)
	inst.set("subject_code", subj)
	inst.set("interact_kind", kind)
	inst.set("greeting_vi", greet)
	inst.set("patrol_span", patrol)
	actors_layer.add_child(inst)
	inst.call("refresh_visuals")
	spawned_npcs.append(inst)


func _spawn_fx_burst(fx_name: String, world_pos: Vector2) -> void:
	var path: String = "res://resources/fx/%s.tres" % fx_name
	if not ResourceLoader.exists(path):
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = load(path)
	fx.global_position = world_pos
	fx.scale = Vector2(1.25, 1.25)
	fx_layer.add_child(fx)
	fx.play(&"burst")
	fx.animation_finished.connect(fx.queue_free)


func _update_boss_hazard(delta: float) -> void:
	if not hazard_active or _any_modal_open():
		return
	hazard_timer -= delta
	if hazard_timer <= 0.0:
		var dist: float = player.global_position.distance_to(hazard_pos)
		if dist <= 72.0:
			cs.player_hp = maxi(10, cs.player_hp - 12)
			player.call("add_camera_shake", 0.4)
			_spawn_fx_burst("counter_amber", player.global_position + Vector2(0, -28))
			show_toast("Trúng vùng chấn động của Boss (-12 HP)! Di chuyển để né vòng đỏ.")
		else:
			player_qi = mini(3, player_qi + 1)
		hazard_pos = player.global_position + Vector2(randf_range(-45.0, 45.0), randf_range(-35.0, 35.0))
		hazard_pos = hazard_pos.clamp(Vector2(180, 220), Vector2(1050, 600))
		hazard_timer = 3.4
		_refresh_boss_bars()
	queue_redraw()


func _draw() -> void:
	if cs != null and cs.current_zone == "boss-arena" and hazard_active:
		var pulse: float = clampf(1.0 - (hazard_timer / 3.4), 0.2, 1.0)
		draw_circle(hazard_pos, 72.0, Color(0.92, 0.22, 0.18, 0.18 + 0.22 * pulse))
		draw_arc(hazard_pos, 72.0, 0.0, TAU, 40, Color(1.0, 0.35, 0.22, 0.85), 3.0)


func _any_modal_open() -> bool:
	return (
		(lobby_modal != null and lobby_modal.visible)
		or (peer_modal != null and peer_modal.visible)
		or (burn_modal != null and burn_modal.visible)
		or (menu_modal != null and menu_modal.visible)
		or (npc_modal != null and npc_modal.visible)
		or (hero_modal != null and hero_modal.visible)
		or (boss_quiz_modal != null and boss_quiz_modal.visible)
		or (victory_modal != null and victory_modal.visible)
	)


func _close_all_modals() -> void:
	for m in [lobby_modal, peer_modal, burn_modal, menu_modal, npc_modal, hero_modal, boss_quiz_modal, victory_modal]:
		if m != null:
			m.visible = false
	_vietsub_typing = false
	if toast_panel != null:
		toast_panel.visible = false
		toast_timer = 0.0
	if active_dialogue_npc != null and is_instance_valid(active_dialogue_npc):
		active_dialogue_npc.call("set_talking", false)
	active_dialogue_npc = null
	cs.stop_npc_voice()


func _setup_audio_players() -> void:
	sfx_chime_player = AudioStreamPlayer.new()
	sfx_chime_player.volume_db = -6.0
	add_child(sfx_chime_player)

	sfx_blip_player = AudioStreamPlayer.new()
	sfx_blip_player.volume_db = -12.0
	add_child(sfx_blip_player)

	sfx_fx_player = AudioStreamPlayer.new()
	sfx_fx_player.volume_db = -5.0
	add_child(sfx_fx_player)


func _play_cafe_audio(rel_path: String, player_node: AudioStreamPlayer) -> void:
	if player_node == null:
		return
	var full_path: String = "res://assets/cafe_v2/audio/%s" % rel_path
	if ResourceLoader.exists(full_path):
		var st: Resource = load(full_path)
		if st is AudioStream:
			player_node.stream = st
			player_node.play()


func _make_frame_texture_style(ui_filename: String, margin_h: float = 46.0, margin_v: float = 34.0, fallback_bg: Color = Color(0.10, 0.13, 0.19, 0.97)) -> StyleBox:
	var path: String = "res://assets/cafe_v2/ui/%s" % ui_filename
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		if tex != null:
			var sbt := StyleBoxTexture.new()
			sbt.texture = tex
			sbt.texture_margin_left = margin_h
			sbt.texture_margin_right = margin_h
			sbt.texture_margin_top = margin_v
			sbt.texture_margin_bottom = margin_v
			sbt.content_margin_left = margin_h - 4.0
			sbt.content_margin_right = margin_h - 4.0
			sbt.content_margin_top = margin_v - 4.0
			sbt.content_margin_bottom = margin_v - 4.0
			return sbt
	return _make_card_style(fallback_bg, Color(0.88, 0.68, 0.34))


func _make_card_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _style_btn(btn: Button, primary: bool = false) -> void:
	var bg: Color = Color(0.14, 0.52, 0.45, 0.96) if primary else Color(0.20, 0.15, 0.12, 0.94)
	var bd: Color = Color(0.95, 0.76, 0.36) if primary else Color(0.62, 0.48, 0.32)
	var sb_n: StyleBoxFlat = _make_card_style(bg, bd)
	sb_n.content_margin_left = 10
	sb_n.content_margin_right = 10
	sb_n.content_margin_top = 7
	sb_n.content_margin_bottom = 7
	var sb_h: StyleBoxFlat = _make_card_style(bg.lightened(0.1), bd)
	sb_h.content_margin_left = 10
	sb_h.content_margin_right = 10
	sb_h.content_margin_top = 7
	sb_h.content_margin_bottom = 7
	var sb_p: StyleBoxFlat = _make_card_style(bg.darkened(0.12), bd)
	sb_p.content_margin_left = 10
	sb_p.content_margin_right = 10
	sb_p.content_margin_top = 7
	sb_p.content_margin_bottom = 7
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90))
	btn.add_theme_font_size_override("font_size", 13)


func _load_hero_portrait_icon(slug: String) -> Texture2D:
	var sheet_path: String = "res://assets/cafe_v2/characters/%s/idle.png" % slug
	if not ResourceLoader.exists(sheet_path):
		return null
	var tex: Texture2D = load(sheet_path)
	if tex == null or tex.get_width() < 64:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	var fw: float = float(tex.get_width()) / 4.0
	var fh: float = float(tex.get_height()) / 4.0
	atlas.region = Rect2(0.0, 0.0, fw, fh)
	return atlas


func _build_in_engine_hud() -> void:
	# 1. Thanh HUD Gỗ-Đồng trên đỉnh màn hình
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 10
	top_bar.offset_top = 8
	top_bar.offset_right = -10
	top_bar.offset_bottom = 62
	top_bar.add_theme_stylebox_override("panel", _make_card_style(Color(0.14, 0.10, 0.08, 0.93), Color(0.76, 0.58, 0.30)))
	hud_layer.add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_bar.add_child(top_row)

	btn_lobby_channel = Button.new()
	btn_lobby_channel.text = "Sảnh & Kênh"
	_style_btn(btn_lobby_channel, false)
	btn_lobby_channel.pressed.connect(func() -> void:
		_close_all_modals()
		_draft_lobby_hero = cs.hero_id
		_draft_lobby_channel = cs.current_channel_id
		_refresh_lobby_selection_label()
		lobby_modal.visible = true
	)
	top_row.add_child(btn_lobby_channel)

	btn_mic = Button.new()
	btn_mic.text = "Mic: Tắt"
	_style_btn(btn_mic, false)
	btn_mic.pressed.connect(func() -> void:
		cs.request_or_toggle_mic()
	)
	top_row.add_child(btn_mic)

	lbl_stats = Label.new()
	lbl_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_stats.clip_text = true
	lbl_stats.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_stats.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84))
	lbl_stats.add_theme_font_size_override("font_size", 13)
	top_row.add_child(lbl_stats)

	lbl_clock_pill = Button.new()
	_style_btn(lbl_clock_pill, true)
	lbl_clock_pill.pressed.connect(_on_clock_pill_pressed)
	top_row.add_child(lbl_clock_pill)

	for z_key in ["cafe-main", "solo-study-room", "group-study-room", "boss-arena"]:
		var zb := Button.new()
		zb.text = str(ZONE_TITLES[z_key])
		_style_btn(zb, z_key == "boss-arena")
		var captured_zone: String = z_key
		zb.pressed.connect(func() -> void:
			_close_all_modals()
			switch_zone(captured_zone)
		)
		top_row.add_child(zb)

	# 2. Canvas vẽ Joystick bên trái dưới + Thanh Chat Bong bóng ở giữa dưới + nút Tương tác bên phải dưới
	joy_canvas = Control.new()
	joy_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	joy_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_canvas.draw.connect(_draw_joystick)
	hud_layer.add_child(joy_canvas)

	_build_bottom_chat_bar()

	btn_action = Button.new()
	btn_action.anchor_left = 1.0
	btn_action.anchor_top = 1.0
	btn_action.anchor_right = 1.0
	btn_action.anchor_bottom = 1.0
	btn_action.offset_left = -255
	btn_action.offset_top = -72
	btn_action.offset_right = -14
	btn_action.offset_bottom = -14
	_style_btn(btn_action, true)
	btn_action.pressed.connect(_trigger_context_action)
	hud_layer.add_child(btn_action)

	# 3. Boss Combat HUD (chỉ hiện khi ở boss-arena)
	_build_boss_hud()

	# 4. Sảnh Chờ (Lobby) + các bảng tương tác RPG ngay trong Godot
	_build_burn_clock_modal()
	_build_menu_order_modal()
	_build_npc_dialogue_modal()
	_build_hero_picker_modal()
	_build_boss_quiz_modal()
	_build_victory_banner_modal()
	_build_peer_social_modal()
	_build_startup_lobby_modal()

	# 5. Toast thông báo gọn giữa màn hình
	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.anchor_left = 0.25
	toast_panel.anchor_right = 0.75
	toast_panel.anchor_top = 0.11
	toast_panel.anchor_bottom = 0.18
	toast_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.11, 0.28, 0.25, 0.96), Color(0.96, 0.80, 0.36)))
	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_color_override("font_color", Color(1, 0.98, 0.9))
	toast_panel.add_child(toast_label)
	hud_layer.add_child(toast_panel)


func _build_bottom_chat_bar() -> void:
	chat_bar = PanelContainer.new()
	chat_bar.anchor_left = 0.22
	chat_bar.anchor_right = 0.76
	chat_bar.anchor_top = 1.0
	chat_bar.anchor_bottom = 1.0
	chat_bar.offset_top = -64
	chat_bar.offset_bottom = -12
	chat_bar.add_theme_stylebox_override("panel", _make_card_style(Color(0.13, 0.10, 0.08, 0.90), Color(0.68, 0.52, 0.28)))
	hud_layer.add_child(chat_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	chat_bar.add_child(hb)

	input_cafe_chat = LineEdit.new()
	input_cafe_chat.placeholder_text = "Nhắn bong bóng chat cùng các bạn trong quán..."
	input_cafe_chat.max_length = 90
	input_cafe_chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_cafe_chat.text_submitted.connect(func(_txt: String) -> void:
		_submit_cafe_chat()
	)
	hb.add_child(input_cafe_chat)

	var btn_send_chat := Button.new()
	btn_send_chat.text = "Gửi Chat"
	_style_btn(btn_send_chat, true)
	btn_send_chat.pressed.connect(_submit_cafe_chat)
	hb.add_child(btn_send_chat)

	var btn_quick := Button.new()
	btn_quick.text = "Cùng đốt 25p!"
	_style_btn(btn_quick, false)
	btn_quick.pressed.connect(func() -> void:
		cs.send_cafe_chat("Mình vừa ngồi bàn Đốt giờ 25 phút, ai học chung không?")
	)
	hb.add_child(btn_quick)


func _submit_cafe_chat() -> void:
	if input_cafe_chat == null:
		return
	var txt: String = input_cafe_chat.text.strip_edges()
	if txt.is_empty():
		return
	input_cafe_chat.text = ""
	_play_cafe_audio("sfx/sfx_chat_pop.wav", sfx_fx_player)
	cs.send_cafe_chat(txt)


func _build_startup_lobby_modal() -> void:
	lobby_modal = PanelContainer.new()
	lobby_modal.visible = false
	lobby_modal.anchor_left = 0.09
	lobby_modal.anchor_right = 0.91
	lobby_modal.anchor_top = 0.08
	lobby_modal.anchor_bottom = 0.91
	lobby_modal.add_theme_stylebox_override("panel", _make_card_style(Color(0.13, 0.09, 0.07, 0.98), Color(0.95, 0.76, 0.36)))
	hud_layer.add_child(lobby_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	lobby_modal.add_child(vb)

	var title := Label.new()
	title.text = "SẢNH CHỜ MINDCLOCK CAFE — CHỌN NHÂN VẬT & KÊNH QUÁN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	vb.add_child(title)

	lbl_lobby_selected = Label.new()
	lbl_lobby_selected.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_lobby_selected.add_theme_color_override("font_color", Color(0.86, 0.98, 0.92))
	lbl_lobby_selected.add_theme_font_size_override("font_size", 14)
	vb.add_child(lbl_lobby_selected)

	# Hàng chọn Kênh Quán (World Channel Sharding 24 người/kênh + Nhảy kênh bạn bè)
	var ch_row := HBoxContainer.new()
	ch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ch_row.add_theme_constant_override("separation", 8)
	vb.add_child(ch_row)
	for ch in CafeStateModel.WORLD_CHANNELS:
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(280, 48)
		cb.text = "%s\n%s" % [str(ch["label"]), str(ch["desc"])]
		_style_btn(cb, str(ch["id"]) == "channel_01")
		var cid: String = str(ch["id"])
		cb.pressed.connect(func() -> void:
			_draft_lobby_channel = cid
			_refresh_lobby_selection_label()
		)
		ch_row.add_child(cb)

	# Lưới chọn 14 Nhân vật có hình Sprite thực & tên môn tiếng Việt chuẩn
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for h in CafeStateModel.HERO_ROSTER:
		var hid: String = str(h["id"])
		var hname: String = str(h["name"])
		var subj_vi: String = CafeStateModel.subject_label_vi(str(h["subject"]))
		var hb := Button.new()
		hb.custom_minimum_size = Vector2(232, 58)
		hb.text = "%s\n%s · %s" % [hname, str(h["role"]), subj_vi]
		var portrait: Texture2D = _load_hero_portrait_icon(hid)
		if portrait != null:
			hb.icon = portrait
			hb.expand_icon = true
		_style_btn(hb, hid == _draft_lobby_hero)
		hb.pressed.connect(func() -> void:
			_draft_lobby_hero = hid
			_refresh_lobby_selection_label()
		)
		grid.add_child(hb)

	var enter_row := HBoxContainer.new()
	enter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enter_row.add_theme_constant_override("separation", 12)
	vb.add_child(enter_row)

	var btn_enter := Button.new()
	btn_enter.custom_minimum_size = Vector2(360, 48)
	btn_enter.text = "BƯỚC VÀO QUÁN HỌC BÀI NGAY"
	_style_btn(btn_enter, true)
	btn_enter.pressed.connect(func() -> void:
		enter_cafe_from_lobby(_draft_lobby_hero, _draft_lobby_channel)
	)
	enter_row.add_child(btn_enter)


func _refresh_lobby_selection_label() -> void:
	if lbl_lobby_selected == null:
		return
	var h_name: String = _draft_lobby_hero
	for h in CafeStateModel.HERO_ROSTER:
		if str(h["id"]) == _draft_lobby_hero:
			h_name = "%s (%s)" % [str(h["name"]), CafeStateModel.subject_label_vi(str(h["subject"]))]
			break
	var ch_name: String = _draft_lobby_channel
	for ch in CafeStateModel.WORLD_CHANNELS:
		if str(ch["id"]) == _draft_lobby_channel:
			ch_name = str(ch["label"])
			break
	var net_tag: String = "Trực tuyến Thời gian thực" if cs.is_online_connected() else "Máy chủ Online sẵn sàng"
	var count_val: int = int(cs.online_channel_counts.get(_draft_lobby_channel, cs.remote_peers.size() + 1))
	lbl_lobby_selected.text = "%s · Nhân vật %s  |  %s (%d/24)  |  Ví chung: %d Xu · %d Sao" % [
		net_tag,
		h_name,
		ch_name,
		count_val,
		cs.coins,
		cs.stars,
	]


func _build_peer_social_modal() -> void:
	peer_modal = PanelContainer.new()
	peer_modal.visible = false
	peer_modal.anchor_left = 0.28
	peer_modal.anchor_right = 0.72
	peer_modal.anchor_top = 0.22
	peer_modal.anchor_bottom = 0.68
	peer_modal.add_theme_stylebox_override("panel", _make_card_style(Color(0.14, 0.11, 0.09, 0.98), Color(0.88, 0.68, 0.34)))
	hud_layer.add_child(peer_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	peer_modal.add_child(vb)

	lbl_peer_modal_title = Label.new()
	lbl_peer_modal_title.add_theme_font_size_override("font_size", 18)
	lbl_peer_modal_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	vb.add_child(lbl_peer_modal_title)

	var b_friend := Button.new()
	b_friend.text = "Kết bạn học tập"
	_style_btn(b_friend, true)
	b_friend.pressed.connect(func() -> void:
		cs.send_peer_social_action("friend_invite", _selected_peer_id, _selected_peer_alias)
		_close_all_modals()
	)
	vb.add_child(b_friend)

	var b_table := Button.new()
	b_table.text = "Mời ngồi chung Bàn Đốt Giờ"
	_style_btn(b_table, false)
	b_table.pressed.connect(func() -> void:
		cs.send_peer_social_action("table_invite", _selected_peer_id, _selected_peer_alias)
		_close_all_modals()
	)
	vb.add_child(b_table)

	var b_hi := Button.new()
	b_hi.text = "Nhắn chào hỏi riêng"
	_style_btn(b_hi, false)
	b_hi.pressed.connect(func() -> void:
		cs.send_peer_social_action("whisper", _selected_peer_id, _selected_peer_alias, "Chào cậu, cùng đốt giờ 25 phút nhé!")
		_close_all_modals()
	)
	vb.add_child(b_hi)

	btn_peer_mute = Button.new()
	btn_peer_mute.text = "Tắt tiếng (Mute) người này"
	_style_btn(btn_peer_mute, false)
	btn_peer_mute.pressed.connect(func() -> void:
		cs.send_peer_social_action("mute_peer", _selected_peer_id, _selected_peer_alias)
		_close_all_modals()
	)
	vb.add_child(btn_peer_mute)

	var b_close := Button.new()
	b_close.text = "Đóng"
	_style_btn(b_close, false)
	b_close.pressed.connect(_close_all_modals)
	vb.add_child(b_close)


func _open_peer_social_modal(pid: String, palias: String, pgrade: String) -> void:
	_close_all_modals()
	_selected_peer_id = pid
	_selected_peer_alias = palias
	if lbl_peer_modal_title != null:
		lbl_peer_modal_title.text = "%s · %s (Cùng kênh quán)" % [palias, pgrade]
	if btn_peer_mute != null:
		btn_peer_mute.text = "Bỏ Mute người này" if cs.muted_peer_ids.has(pid) else "Tắt tiếng (Mute) người này"
	peer_modal.visible = true


func _draw_joystick() -> void:
	joy_base_pos = Vector2(108.0, joy_canvas.size.y - 108.0)
	joy_canvas.draw_circle(joy_base_pos, 56.0, Color(0.12, 0.09, 0.07, 0.58))
	joy_canvas.draw_arc(joy_base_pos, 56.0, 0.0, TAU, 36, Color(0.88, 0.68, 0.34, 0.82), 2.5)
	joy_canvas.draw_circle(joy_base_pos + joy_knob_offset, 24.0, Color(0.20, 0.68, 0.58, 0.92))


func _on_clock_pill_pressed() -> void:
	if cs.burn_completed_unclaimed:
		cs.claim_burn_clock_reward()
		player.call("trigger_action_pose", "cheer", 0.9)
		_spawn_fx_burst("victory_burst", player.global_position + Vector2(0, -40))
	else:
		_open_burn_clock_modal()


func _refresh_hud_labels() -> void:
	if btn_lobby_channel != null:
		var short_ch: String = "#01" if cs.current_channel_id == "channel_01" else ("#02" if cs.current_channel_id == "channel_02" else "Bạn bè")
		var online_n: int = cs.remote_peers.size() + 1
		var status_dot: String = "Online" if cs.is_online_connected() else "Kênh"
		btn_lobby_channel.text = "%s %s (%d/24)" % [status_dot, short_ch, online_n]
	if btn_mic != null:
		btn_mic.text = "Mic Bàn: Bật" if cs.mic_active else "Mic: Tắt"
		_style_btn(btn_mic, cs.mic_active)
	if lbl_stats != null:
		var star_txt: String = (" · %d Sao" % cs.stars) if cs.stars > 0 else ""
		lbl_stats.text = "%s (%s) · %d Xu%s · Chuỗi %d ngày" % [
			cs.player_alias,
			cs.grade_level,
			cs.coins,
			star_txt,
			cs.streak,
		]
	_on_burn_clock_ticked(cs.burn_remaining_seconds, cs.burn_running, cs.burn_completed_unclaimed)
	_sync_desk_visuals()


func _on_burn_clock_ticked(rem_sec: int, running: bool, completed: bool) -> void:
	if lbl_clock_pill == null:
		return
	if completed:
		lbl_clock_pill.text = "00:00 · Nhận +Xu!"
	elif running:
		lbl_clock_pill.text = "Đang đốt giờ %s" % cs.format_mmss(rem_sec)
	else:
		lbl_clock_pill.text = "Đồng hồ %s" % cs.format_mmss(rem_sec)
	_sync_desk_visuals()


func show_toast(msg: String) -> void:
	if toast_panel == null or toast_label == null:
		return
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = 3.2


func _build_burn_clock_modal() -> void:
	burn_modal = _create_centered_modal()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	burn_modal.add_child(vb)

	var title := Label.new()
	title.text = "Bàn Học & Đồng hồ Đốt giờ (+15..40 Xu thật)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Chọn thời lượng và mẫu đồng hồ đặt trên mặt bàn. Khi về 00:00 bạn nhận ngay +15 đến +40 Xu vào Ví Chung."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)

	var dur_row := HBoxContainer.new()
	dur_row.add_theme_constant_override("separation", 8)
	vb.add_child(dur_row)
	for mins in [15, 25, 45, 60]:
		var b := Button.new()
		b.text = "Bắt đầu %d phút" % mins
		_style_btn(b, mins == 25)
		var captured_m: int = mins
		b.pressed.connect(func() -> void:
			cs.start_burn_clock(captured_m, cs.burn_clock_skin, cs.burn_subject, "Tập trung giải đề THPT")
			if cs.current_zone != "boss-arena":
				player.call("set_sitting_study", true, study_seat_pos + Vector2(0, 22))
			_close_all_modals()
			show_toast("Đã đặt Đồng hồ Đốt giờ %d phút trên mặt bàn!" % captured_m)
		)
		dur_row.add_child(b)

	var skin_row := HBoxContainer.new()
	skin_row.add_theme_constant_override("separation", 8)
	vb.add_child(skin_row)
	var skins: Array[Dictionary] = [
		{"id": "alarm_teal", "label": "Đồng hồ Bình Minh"},
		{"id": "pomodoro_rose", "label": "Đồng hồ Pomodoro"},
		{"id": "deep_gold", "label": "Đồng hồ Chuyên Sâu"},
	]
	for sk in skins:
		var sb := Button.new()
		sb.text = str(sk["label"])
		_style_btn(sb, false)
		var sid: String = str(sk["id"])
		sb.pressed.connect(func() -> void:
			cs.burn_clock_skin = sid
			_sync_desk_visuals()
			show_toast("Đã đổi mẫu %s trên bàn học." % str(sk["label"]))
		)
		skin_row.add_child(sb)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 8)
	vb.add_child(ctrl_row)

	var btn_pause := Button.new()
	btn_pause.text = "Tạm dừng / Tiếp tục"
	_style_btn(btn_pause, false)
	btn_pause.pressed.connect(func() -> void:
		cs.toggle_pause_burn_clock()
		_close_all_modals()
	)
	ctrl_row.add_child(btn_pause)

	var btn_close := Button.new()
	btn_close.text = "Đóng"
	_style_btn(btn_close, false)
	btn_close.pressed.connect(_close_all_modals)
	ctrl_row.add_child(btn_close)


func _open_burn_clock_modal() -> void:
	_close_all_modals()
	burn_modal.visible = true


func _build_menu_order_modal() -> void:
	menu_modal = PanelContainer.new()
	menu_modal.visible = false
	menu_modal.anchor_left = 0.14
	menu_modal.anchor_right = 0.86
	menu_modal.anchor_top = 0.10
	menu_modal.anchor_bottom = 0.84
	menu_modal.add_theme_stylebox_override("panel", _make_frame_texture_style("menu-order-board-frame.png", 46.0, 36.0, Color(0.14, 0.18, 0.16, 0.97)))
	hud_layer.add_child(menu_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	menu_modal.add_child(vb)

	var title := Label.new()
	title.text = "BẢNG THỰC ĐƠN — QUẦY MINH BARISTA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	vb.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)

	var card_style: StyleBox = _make_frame_texture_style("order-card-frame.png", 18.0, 14.0, Color(0.20, 0.15, 0.12, 0.95))
	for item in CafeStateModel.MENU_ITEMS:
		var item_btn := Button.new()
		item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_btn.custom_minimum_size = Vector2(260, 58)
		item_btn.text = "%s (%d Xu)\n%s" % [str(item["name"]), int(item["cost"]), str(item["desc"])]
		var icon_path: String = "res://assets/cafe_v2/items/%s.png" % str(item["id"])
		if ResourceLoader.exists(icon_path):
			item_btn.icon = load(icon_path)
			item_btn.expand_icon = true
		_style_btn(item_btn, false)
		item_btn.add_theme_stylebox_override("normal", card_style)
		item_btn.add_theme_stylebox_override("hover", card_style)
		item_btn.add_theme_stylebox_override("pressed", card_style)
		item_btn.add_theme_color_override("font_color", Color(0.18, 0.11, 0.06))
		item_btn.add_theme_color_override("font_hover_color", Color(0.10, 0.06, 0.03))
		item_btn.add_theme_color_override("font_pressed_color", Color(0.10, 0.06, 0.03))
		item_btn.add_theme_color_override("font_focus_color", Color(0.18, 0.11, 0.06))
		var iid: String = str(item["id"])
		item_btn.pressed.connect(func() -> void:
			if cs.order_menu_item(iid):
				_play_cafe_audio("npc_chimes/chime_minh_barista.wav", sfx_chime_player)
				_spawn_fx_burst("heal_emerald", player.global_position + Vector2(0, -36))
				_sync_desk_visuals()
				_close_all_modals()
		)
		grid.add_child(item_btn)

	var menu_footer := HBoxContainer.new()
	menu_footer.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_footer.add_theme_constant_override("separation", 10)
	vb.add_child(menu_footer)

	var talk_barista_b := Button.new()
	talk_barista_b.text = "Trò chuyện cùng Minh Barista"
	_style_btn(talk_barista_b, true)
	talk_barista_b.pressed.connect(func() -> void:
		for n in spawned_npcs:
			if is_instance_valid(n) and str(n.get("npc_slug")) == "minh-barista":
				_open_npc_chat_direct(n)
				return
	)
	menu_footer.add_child(talk_barista_b)

	var close_b := Button.new()
	close_b.text = "Đóng bảng Thực đơn"
	_style_btn(close_b, false)
	close_b.pressed.connect(_close_all_modals)
	menu_footer.add_child(close_b)


func _open_menu_modal() -> void:
	_close_all_modals()
	_play_cafe_audio("npc_chimes/chime_minh_barista.wav", sfx_chime_player)
	menu_modal.visible = true


func _build_npc_dialogue_modal() -> void:
	# Hộp thoại RPG chuẩn gắn khung vẽ thật dialogue-box-frame.png ở nửa dưới màn hình
	npc_modal = PanelContainer.new()
	npc_modal.visible = false
	npc_modal.anchor_left = 0.07
	npc_modal.anchor_right = 0.93
	npc_modal.anchor_top = 0.45
	npc_modal.anchor_bottom = 0.95
	npc_modal.add_theme_stylebox_override("panel", _make_frame_texture_style("dialogue-box-frame.png", 44.0, 30.0, Color(0.08, 0.11, 0.18, 0.98)))
	hud_layer.add_child(npc_modal)

	var root_hb := HBoxContainer.new()
	root_hb.add_theme_constant_override("separation", 14)
	npc_modal.add_child(root_hb)

	# Cột trái: Khung chân dung NPC cử động miệng talk/idle
	var portrait_card := PanelContainer.new()
	portrait_card.custom_minimum_size = Vector2(112, 118)
	portrait_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.13, 0.17, 0.25, 0.95), Color(0.92, 0.72, 0.34)))
	root_hb.add_child(portrait_card)

	var portrait_holder := Control.new()
	portrait_holder.custom_minimum_size = Vector2(92, 98)
	portrait_card.add_child(portrait_holder)

	npc_portrait_anim = AnimatedSprite2D.new()
	npc_portrait_anim.position = Vector2(46, 58)
	npc_portrait_anim.scale = Vector2(0.86, 0.86)
	portrait_holder.add_child(npc_portrait_anim)

	# Cột phải: Tiêu đề + Vietsub chạy chữ + Chọn nhanh Môn/Boss + Hỏi AI bằng chữ hoặc Mic
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	root_hb.add_child(vb)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	vb.add_child(head_row)

	lbl_npc_title = Label.new()
	lbl_npc_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_npc_title.clip_text = true
	lbl_npc_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_npc_title.add_theme_font_size_override("font_size", 17)
	lbl_npc_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
	head_row.add_child(lbl_npc_title)

	btn_npc_voice_toggle = Button.new()
	btn_npc_voice_toggle.text = "Giọng AI: Bật"
	_style_btn(btn_npc_voice_toggle, true)
	btn_npc_voice_toggle.pressed.connect(func() -> void:
		cs.voice_tts_enabled = not cs.voice_tts_enabled
		btn_npc_voice_toggle.text = "Giọng AI: Bật" if cs.voice_tts_enabled else "Giọng AI: Tắt"
		_style_btn(btn_npc_voice_toggle, cs.voice_tts_enabled)
		if not cs.voice_tts_enabled:
			cs.stop_npc_voice()
		elif not _vietsub_full_text.is_empty():
			cs.speak_npc_line(_vietsub_full_text)
	)
	head_row.add_child(btn_npc_voice_toggle)

	var btn_skip_type := Button.new()
	btn_skip_type.text = "Hiện đủ câu"
	_style_btn(btn_skip_type, false)
	btn_skip_type.pressed.connect(reveal_full_vietsub)
	head_row.add_child(btn_skip_type)

	lbl_npc_speech = Label.new()
	lbl_npc_speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_npc_speech.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_npc_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_npc_speech.custom_minimum_size = Vector2(420, 62)
	lbl_npc_speech.add_theme_font_size_override("font_size", 14)
	lbl_npc_speech.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	vb.add_child(lbl_npc_speech)

	var starter_row := HBoxContainer.new()
	starter_row.add_theme_constant_override("separation", 6)
	vb.add_child(starter_row)
	npc_starter_buttons.clear()
	for _chip_i in range(3):
		var chip_btn := Button.new()
		chip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip_btn.clip_text = true
		chip_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_style_btn(chip_btn, false)
		var idx_capture: int = _chip_i
		chip_btn.pressed.connect(func() -> void:
			_on_npc_starter_chip_pressed(idx_capture)
		)
		starter_row.add_child(chip_btn)
		npc_starter_buttons.append(chip_btn)

	var role_row := HBoxContainer.new()
	role_row.add_theme_constant_override("separation", 8)
	vb.add_child(role_row)

	btn_npc_role_clock = Button.new()
	btn_npc_role_clock.text = "Đặt đồng hồ môn Toán"
	_style_btn(btn_npc_role_clock, false)
	btn_npc_role_clock.pressed.connect(func() -> void:
		if active_dialogue_npc != null:
			var scode: String = str(active_dialogue_npc.get("subject_code"))
			cs.burn_subject = scode
			_open_burn_clock_modal()
	)
	role_row.add_child(btn_npc_role_clock)

	btn_npc_role_boss = Button.new()
	btn_npc_role_boss.text = "Đấu Boss AI (Toán)"
	_style_btn(btn_npc_role_boss, false)
	btn_npc_role_boss.pressed.connect(func() -> void:
		_close_all_modals()
		switch_zone("boss-arena")
	)
	role_row.add_child(btn_npc_role_boss)

	var ask_row := HBoxContainer.new()
	ask_row.add_theme_constant_override("separation", 6)
	vb.add_child(ask_row)

	input_npc_ask = LineEdit.new()
	input_npc_ask.placeholder_text = "Nhập câu hỏi bài tập THPT hoặc bấm Hỏi bằng Mic..."
	input_npc_ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_npc_ask.text_submitted.connect(func(_t: String) -> void:
		_send_npc_question()
	)
	ask_row.add_child(input_npc_ask)

	var btn_mic_ask := Button.new()
	btn_mic_ask.text = "Hỏi bằng Mic"
	_style_btn(btn_mic_ask, false)
	btn_mic_ask.pressed.connect(func() -> void:
		cs.request_voice_question()
	)
	ask_row.add_child(btn_mic_ask)

	var btn_send := Button.new()
	btn_send.text = "Hỏi Cố vấn"
	_style_btn(btn_send, true)
	btn_send.pressed.connect(_send_npc_question)
	ask_row.add_child(btn_send)

	var btn_close := Button.new()
	btn_close.text = "Đóng"
	_style_btn(btn_close, false)
	btn_close.pressed.connect(_close_all_modals)
	ask_row.add_child(btn_close)


func _start_vietsub_line(text_vi: String, audio_wav_b64: String = "") -> void:
	_vietsub_full_text = text_vi.strip_edges()
	if lbl_npc_speech != null:
		lbl_npc_speech.text = _vietsub_full_text
		lbl_npc_speech.visible_characters = 0
	_vietsub_char_float = 0.0
	_vietsub_typing = _vietsub_full_text.length() > 0
	if npc_portrait_anim != null and npc_portrait_anim.sprite_frames != null:
		var anim_name: StringName = &"talk" if npc_portrait_anim.sprite_frames.has_animation(&"talk") else &"idle"
		npc_portrait_anim.play(anim_name)
	cs.speak_npc_line(_vietsub_full_text, audio_wav_b64)


func reveal_full_vietsub() -> void:
	_vietsub_typing = false
	if lbl_npc_speech != null:
		lbl_npc_speech.visible_characters = -1
	if npc_portrait_anim != null and npc_portrait_anim.sprite_frames != null:
		npc_portrait_anim.play(&"idle")
	if active_dialogue_npc != null and is_instance_valid(active_dialogue_npc):
		active_dialogue_npc.call("set_talking", false)


func _tick_vietsub_typewriter(delta: float) -> void:
	if not _vietsub_typing or lbl_npc_speech == null:
		return
	_vietsub_char_float += delta * 45.0
	var shown: int = int(_vietsub_char_float)
	var total_chars: int = _vietsub_full_text.length()
	if shown >= total_chars:
		reveal_full_vietsub()
		return
	lbl_npc_speech.visible_characters = shown
	_vietsub_blip_cd -= delta
	if _vietsub_blip_cd <= 0.0:
		_vietsub_blip_cd = 0.075
		_play_cafe_audio("dialogue_blips/blip_mentor_f.wav", sfx_blip_player)


func _interact_with_npc(npc: Node2D) -> void:
	var kind: String = str(npc.get("interact_kind"))
	if kind == "barista":
		_open_menu_modal()
		return
	if kind == "boss":
		_open_boss_quiz_strike(1)
		return
	_open_npc_chat_direct(npc)


func _open_npc_chat_direct(npc: Node2D) -> void:
	_close_all_modals()
	active_dialogue_npc = npc
	npc.call("set_talking", true)
	var slug: String = str(npc.get("npc_slug"))
	var subj_code: String = str(npc.get("subject_code"))
	var subj_vi: String = CafeStateModel.subject_label_vi(subj_code)
	lbl_npc_title.text = "%s · Cố vấn %s (%s)" % [str(npc.get("display_name")), subj_vi, cs.grade_level]
	if btn_npc_role_clock != null:
		btn_npc_role_clock.text = "Đặt đồng hồ môn %s" % subj_vi
	if btn_npc_role_boss != null:
		btn_npc_role_boss.text = "Đấu Boss AI (%s)" % subj_vi

	var chips: Array = NPC_STARTER_CHIPS.get(slug, NPC_STARTER_CHIPS["thay-kien-toan"])
	for i in range(npc_starter_buttons.size()):
		var b: Button = npc_starter_buttons[i]
		if i < chips.size():
			b.visible = true
			b.text = str(chips[i]["short"])
			b.set_meta("full_prompt", str(chips[i]["full"]))
		else:
			b.visible = false

	if npc_portrait_anim != null:
		var fpath: String = "res://resources/characters/%s.tres" % slug
		if ResourceLoader.exists(fpath):
			var res: Resource = load(fpath)
			if res is SpriteFrames:
				npc_portrait_anim.sprite_frames = res

	var chime_file: String = str(NPC_CHIME_MAP.get(slug, "chime_thay_kien.wav"))
	_play_cafe_audio("npc_chimes/%s" % chime_file, sfx_chime_player)

	input_npc_ask.text = ""
	npc_modal.visible = true
	_start_vietsub_line(str(npc.get("greeting_vi")))


func _on_npc_starter_chip_pressed(chip_idx: int) -> void:
	if chip_idx < 0 or chip_idx >= npc_starter_buttons.size():
		return
	var full_q: String = str(npc_starter_buttons[chip_idx].get_meta("full_prompt", ""))
	if full_q.is_empty():
		return
	if input_npc_ask != null:
		input_npc_ask.text = full_q
	_send_npc_question()


func _local_smart_npc_reply(slug: String, subj_vi: String, q_text: String) -> String:
	var lq: String = q_text.to_lower()
	if lq.contains("buồn ngủ") or lq.contains("mất tập trung") or lq.contains("mệt"):
		return "Đừng cố cày khi mắt đang díu lại nhé! Đứng dậy vươn vai 60 giây, uống ngụm nước mát rồi chỉ cam kết đốt gọn 15 phút cho 1 bài duy nhất thôi — đà tập trung sẽ quay lại ngay!"
	if lq.contains("bayes") or lq.contains("xác suất"):
		return "Với xác suất có điều kiện & Bayes (%s): đừng nhẩm chay! Hãy vẽ sơ đồ cây 2 nhánh (A và A ngang), nhân xác suất dọc từng nhánh tính P(B) toàn phần trước rồi mới lập tỉ số P(A|B) nhé." % cs.grade_level
	if lq.contains("tiệm cận"):
		return "Mẹo tìm nhanh 3 đường tiệm cận: TCN xét lim x->vô cực; TCĐ xét nghiệm mẫu số (nhớ kiểm tra tử có triệt tiêu nghiệm đó không); TCX chia đa thức khi bậc tử = bậc mẫu + 1!"
	if lq.contains("oxyz") or lq.contains("mặt phẳng"):
		return "Lập phương trình mặt phẳng Oxyz chỉ cần khóa 2 thứ: 1 điểm đi qua M(x0;y0;z0) và vectơ pháp tuyến n=(A;B;C). Nếu mặt phẳng vuông góc 2 vectơ thì lấy tích có hướng [u1, u2] là xong!"
	if lq.contains("hardly") or lq.contains("đảo ngữ"):
		return "Công thức vàng Đảo ngữ Tiếng Anh 12: 'Hardly + had + S + V3/ed + when + S + V2/ed' — nhớ đảo trợ động từ 'had' lên ngay trước chủ ngữ thứ nhất nha em!"
	if lq.contains("rút gọn") or lq.contains("mệnh đề"):
		return "Rút gọn mệnh đề quan hệ trong 5 giây nè: chủ động rút thành V-ing; bị động rút thành V3/ed; còn đứng sau 'the first / the only / so sánh nhất' thì rút thành to-V nha!"
	if lq.contains("khí lý tưởng") or lq.contains("đẳng tích"):
		return "Bẫy số 1 chương Khí lý tưởng là quên cộng 273 để đổi độ C sang Kelvin: T(K) = t(°C) + 273! Đổi xong đặt p1/T1 = p2/T2 là bấm máy chuẩn đét ngay."
	if lq.contains("este") or lq.contains("naoh"):
		return "Nhớ kỹ nha: thủy phân este trong axit H+ là thuận nghịch 2 chiều, còn gặp NaOH là xà phòng hóa 1 chiều! Đặc biệt este của phenol sẽ ăn 2 mol NaOH tạo 2 muối + nước."
	if lq.contains("gọi món") or lq.contains("kiếm xu"):
		return "Dậy đúng Báo thức Sáng Chính nhận ngay +30 Xu, ngồi Bàn Đốt Giờ nhận +15..40 Xu! Có Xu rồi gọi Cà phê sữa đá (+6 Công) hoặc Combo Bình Minh (+14 Công) là đánh Boss cực nhàn."
	return "Câu hỏi '%s' rất hay ở chương trình %s (%s)! Bước đầu tiên là tóm tắt điều kiện xác định / đơn vị chuẩn trên giấy nháp, viết công thức gốc rồi gửi bước biến đổi đầu để mình kiểm tra tiếp nhé!" % [q_text.substr(0, 56), subj_vi, cs.grade_level]


func _send_npc_question() -> void:
	var q_text: String = input_npc_ask.text.strip_edges()
	if q_text.is_empty() or active_dialogue_npc == null:
		return
	input_npc_ask.text = ""
	var slug: String = str(active_dialogue_npc.get("npc_slug"))
	var subj: String = str(active_dialogue_npc.get("subject_code"))
	var subj_vi: String = CafeStateModel.subject_label_vi(subj)
	var prior_turns: Array = cs.get_npc_recent_turns(slug).duplicate(true)
	cs.append_npc_turn(slug, "user", q_text)
	if lbl_npc_speech != null:
		lbl_npc_speech.visible_characters = -1
		lbl_npc_speech.text = "%s đang suy nghĩ câu trả lời cho bạn..." % str(active_dialogue_npc.get("display_name"))
	_vietsub_typing = false

	var base: String = cs.resolve_effective_api_base()
	if not base.is_empty() and npc_http != null and npc_http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		var url: String = base + "/v1/cafe/npc/ask"
		var headers := PackedStringArray(["Content-Type: application/json"])
		if not cs.auth_token.is_empty():
			headers.append("Authorization: Bearer " + cs.auth_token)
		var body := JSON.stringify({
			"npcId": slug,
			"questionText": q_text,
			"gradeLevel": cs.grade_level,
			"subjectCode": subj,
			"recentTurns": prior_turns,
			"includeAudio": cs.voice_tts_enabled,
		})
		npc_http.set_meta("last_slug", slug)
		npc_http.set_meta("last_subj_vi", subj_vi)
		npc_http.set_meta("last_question", q_text)
		var err: int = npc_http.request(url, headers, HTTPClient.METHOD_POST, body)
		if err == OK:
			return

	var smart_local: String = _local_smart_npc_reply(slug, subj_vi, q_text)
	cs.append_npc_turn(slug, "assistant", smart_local)
	_start_vietsub_line(smart_local)


func _on_npc_http_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var slug: String = str(npc_http.get_meta("last_slug", "thay-kien-toan")) if npc_http != null else "thay-kien-toan"
	var subj_vi: String = str(npc_http.get_meta("last_subj_vi", "Toán")) if npc_http != null else "Toán"
	var last_q: String = str(npc_http.get_meta("last_question", "")) if npc_http != null else ""
	if response_code >= 200 and response_code < 300:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary:
			var reply_txt: String = str(parsed.get("replyTextVi", parsed.get("replyVi", ""))).strip_edges()
			var hint_txt: String = str(parsed.get("followUpHintVi", "")).strip_edges()
			var wav_b64: String = str(parsed.get("audioWavBase64", "")) if parsed.get("audioWavBase64") != null else ""
			if not reply_txt.is_empty():
				var combined: String = "%s %s" % [reply_txt, hint_txt] if (not hint_txt.is_empty() and not reply_txt.contains(hint_txt)) else reply_txt
				cs.append_npc_turn(slug, "assistant", combined)
				_start_vietsub_line(combined, wav_b64)
				return
	var fallback_txt: String = _local_smart_npc_reply(slug, subj_vi, last_q)
	cs.append_npc_turn(slug, "assistant", fallback_txt)
	_start_vietsub_line(fallback_txt)


func _build_hero_picker_modal() -> void:
	hero_modal = _create_centered_modal()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	hero_modal.add_child(vb)

	var title := Label.new()
	title.text = "Chọn Nhân Vật Đồng Hành (14 nhân vật)"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	vb.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)

	for h in CafeStateModel.HERO_ROSTER:
		var b := Button.new()
		b.custom_minimum_size = Vector2(188, 42)
		b.text = str(h["name"])
		_style_btn(b, false)
		var hid: String = str(h["id"])
		item_connect_hero(b, hid, str(h["name"]))

	var close_b := Button.new()
	close_b.text = "Đóng"
	_style_btn(close_b, false)
	close_b.pressed.connect(_close_all_modals)
	vb.add_child(close_b)


func item_connect_hero(b: Button, hid: String, hname: String) -> void:
	b.pressed.connect(func() -> void:
		cs.set_hero(hid)
		_close_all_modals()
		show_toast("Đã chuyển sang nhân vật %s!" % hname)
	)
	hero_modal.get_child(0).get_child(1).add_child(b)


func _build_boss_hud() -> void:
	boss_hud = PanelContainer.new()
	boss_hud.visible = false
	boss_hud.anchor_left = 0.16
	boss_hud.anchor_right = 0.84
	boss_hud.anchor_bottom = 1.0
	boss_hud.anchor_top = 1.0
	boss_hud.offset_top = -148
	boss_hud.offset_bottom = -10
	boss_hud.add_theme_stylebox_override("panel", _make_frame_texture_style("boss-hud-frame.png", 48.0, 28.0, Color(0.18, 0.08, 0.08, 0.96)))
	hud_layer.add_child(boss_hud)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	boss_hud.add_child(vb)

	lbl_boss_hp = Label.new()
	lbl_boss_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_boss_hp.add_theme_color_override("font_color", Color(1.0, 0.92, 0.78))
	vb.add_child(lbl_boss_hp)

	var bars_row := HBoxContainer.new()
	bars_row.add_theme_constant_override("separation", 12)
	vb.add_child(bars_row)

	player_bar = ProgressBar.new()
	player_bar.max_value = 100
	player_bar.value = 100
	player_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_row.add_child(player_bar)

	boss_bar = ProgressBar.new()
	boss_bar.max_value = 120
	boss_bar.value = 120
	boss_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_row.add_child(boss_bar)

	var skill_row := HBoxContainer.new()
	skill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skill_row.add_theme_constant_override("separation", 10)
	vb.add_child(skill_row)

	var skills: Array[Dictionary] = [
		{"tier": 1, "label": "[1] Đánh thường (28 ST)"},
		{"tier": 2, "label": "[2] Phá Giáp (42 ST)"},
		{"tier": 3, "label": "[3] Tuyệt Kỹ THPT (60 ST)"},
	]
	for sk in skills:
		var sb := Button.new()
		sb.text = str(sk["label"])
		_style_btn(sb, int(sk["tier"]) == 3)
		var stier: int = int(sk["tier"])
		sb.pressed.connect(func() -> void:
			_open_boss_quiz_strike(stier)
		)
		skill_row.add_child(sb)


func _refresh_boss_bars() -> void:
	if lbl_boss_hp != null:
		lbl_boss_hp.text = "Ải %d · HP Bạn: %d/%d (+%d Công) · Khí: %d/3 · HP Boss: %d/%d" % [
			cs.stage_level,
			cs.player_hp,
			cs.player_max_hp,
			cs.bonus_atk,
			player_qi,
			boss_hp,
			boss_max_hp,
		]
	if player_bar != null:
		player_bar.max_value = cs.player_max_hp
		player_bar.value = cs.player_hp
	if boss_bar != null:
		boss_bar.max_value = boss_max_hp
		boss_bar.value = boss_hp


var _pending_skill_tier: int = 1
var _lbl_boss_q: Label = null
var _boss_opt_buttons: Array[Button] = []


func _build_boss_quiz_modal() -> void:
	boss_quiz_modal = _create_centered_modal()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	boss_quiz_modal.add_child(vb)

	var hdr := Label.new()
	hdr.text = "Ra Đòn Giải Đề THPT GDPT 2018"
	hdr.add_theme_font_size_override("font_size", 19)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46))
	vb.add_child(hdr)

	_lbl_boss_q = Label.new()
	_lbl_boss_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_boss_q.custom_minimum_size = Vector2(540, 56)
	vb.add_child(_lbl_boss_q)

	for idx in range(4):
		var ob := Button.new()
		_style_btn(ob, false)
		var captured_idx: int = idx
		ob.pressed.connect(func() -> void:
			_resolve_boss_answer(captured_idx)
		)
		vb.add_child(ob)
		_boss_opt_buttons.append(ob)

	var cancel_b := Button.new()
	cancel_b.text = "Tạm lùi né đòn"
	_style_btn(cancel_b, false)
	cancel_b.pressed.connect(_close_all_modals)
	vb.add_child(cancel_b)


func _fetch_online_boss_quiz() -> void:
	var base: String = cs.resolve_effective_api_base()
	if base.is_empty() or cs.auth_token.is_empty() or boss_http == null:
		return
	if boss_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var subj_q: String = cs.burn_subject if not cs.burn_subject.is_empty() else "TOAN"
	var url: String = "%s/v1/challenges/next?subject=%s&grade=%s&mode=ai_regen" % [
		base,
		subj_q.uri_encode(),
		cs.grade_level.uri_encode(),
	]
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer " + cs.auth_token,
	])
	boss_http.request(url, headers, HTTPClient.METHOD_GET)


func _on_boss_http_completed(_res: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code < 200 or code >= 300:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var q_dict: Dictionary = parsed.get("question", parsed) if parsed.get("question") is Dictionary else parsed
	var opts = q_dict.get("options", [])
	var prompt_txt: String = str(q_dict.get("prompt", "")).strip_edges()
	if not prompt_txt.is_empty() and opts is Array and opts.size() >= 4:
		_online_boss_quiz_ready = {
			"subject": str(q_dict.get("subjectCode", cs.burn_subject)),
			"boss_slug": "boss-dao-ham",
			"boss_name": "Boss Trực Tuyến THPT",
			"q": "[Đề Online · %s] %s" % [cs.grade_level, prompt_txt],
			"options": [str(opts[0]), str(opts[1]), str(opts[2]), str(opts[3])],
			"correct": clampi(int(q_dict.get("correctOptionIndex", 0)), 0, 3),
		}


func _open_boss_quiz_strike(skill_tier: int) -> void:
	_pending_skill_tier = skill_tier
	if not _online_boss_quiz_ready.is_empty():
		current_boss_quiz = _online_boss_quiz_ready.duplicate(true)
		_online_boss_quiz_ready.clear()
		_fetch_online_boss_quiz()
	else:
		current_boss_quiz = CafeStateModel.THPT_BOSS_QUIZ[randi() % CafeStateModel.THPT_BOSS_QUIZ.size()]
		_fetch_online_boss_quiz()
	_lbl_boss_q.text = str(current_boss_quiz["q"])
	var opts: Array = current_boss_quiz["options"]
	for i in range(4):
		_boss_opt_buttons[i].text = "%s. %s" % [["A", "B", "C", "D"][i], str(opts[i])]
	_close_all_modals()
	boss_quiz_modal.visible = true


func _build_victory_banner_modal() -> void:
	victory_modal = PanelContainer.new()
	victory_modal.visible = false
	victory_modal.anchor_left = 0.24
	victory_modal.anchor_right = 0.76
	victory_modal.anchor_top = 0.20
	victory_modal.anchor_bottom = 0.70
	victory_modal.add_theme_stylebox_override("panel", _make_frame_texture_style("stage-clear-frame.png", 44.0, 34.0, Color(0.12, 0.18, 0.14, 0.98)))
	hud_layer.add_child(victory_modal)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	victory_modal.add_child(vb)

	var banner_path := "res://assets/cafe_v2/ui/victory-banner-frame.png"
	if ResourceLoader.exists(banner_path):
		var tr := TextureRect.new()
		tr.texture = load(banner_path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(320, 68)
		vb.add_child(tr)

	var hdr := Label.new()
	hdr.text = "VƯỢT ẢI BOSS THPT THÀNH CÔNG!"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 21)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	vb.add_child(hdr)

	lbl_victory_detail = Label.new()
	lbl_victory_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_victory_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_victory_detail.add_theme_color_override("font_color", Color(0.95, 0.98, 0.94))
	vb.add_child(lbl_victory_detail)

	var btn_next := Button.new()
	btn_next.text = "Sang Ải Tiếp Theo"
	_style_btn(btn_next, true)
	btn_next.pressed.connect(_close_all_modals)
	vb.add_child(btn_next)


func _resolve_boss_answer(chosen_idx: int) -> void:
	_close_all_modals()
	var correct_idx: int = int(current_boss_quiz.get("correct", 0))
	var boss_node: Node2D = spawned_npcs[0] if spawned_npcs.size() > 0 else null
	if chosen_idx == correct_idx:
		_play_cafe_audio("sfx/sfx_boss_hit.wav", sfx_fx_player)
		var base_dmg: int = 28 if _pending_skill_tier == 1 else (42 if _pending_skill_tier == 2 else 60)
		var total_dmg: int = base_dmg + cs.bonus_atk
		boss_hp = maxi(0, boss_hp - total_dmg)
		player.call("trigger_action_pose", "cast", 0.65)
		player.call("add_camera_shake", 0.35)
		if boss_node != null:
			_spawn_fx_burst("slash_teal", boss_node.global_position + Vector2(0, -36))
		if boss_hp <= 0:
			_play_cafe_audio("sfx/sfx_combo_burst.wav", sfx_fx_player)
			var cleared_stage: int = cs.stage_level
			var gained_coins: int = cs.award_boss_victory(cleared_stage)
			if boss_node != null:
				_spawn_fx_burst("victory_burst", boss_node.global_position + Vector2(0, -42))
			player.call("trigger_action_pose", "cheer", 1.1)
			switch_zone("boss-arena")
			if victory_modal != null and lbl_victory_detail != null:
				lbl_victory_detail.text = "Hoàn thành Ải %d! Nhận +%d Xu vào Ví Chung · +15 EXP · Tiến sang Ải %d." % [
					cleared_stage,
					gained_coins,
					cs.stage_level,
				]
				victory_modal.visible = true
			return
		show_toast("Đòn chuẩn xác! Gây %d sát thương lên Boss!" % total_dmg)
	else:
		_play_cafe_audio("sfx/sfx_defeat_warn.wav", sfx_fx_player)
		cs.player_hp = maxi(10, cs.player_hp - 15)
		player.call("add_camera_shake", 0.45)
		_spawn_fx_burst("counter_amber", player.global_position + Vector2(0, -32))
		show_toast("Đáp án chưa khớp — Boss phản đòn (-15 HP)! Không sao, thử lại ngay!")
	_refresh_boss_bars()


func _create_centered_modal() -> PanelContainer:
	var p := PanelContainer.new()
	p.visible = false
	p.anchor_left = 0.18
	p.anchor_right = 0.82
	p.anchor_top = 0.12
	p.anchor_bottom = 0.78
	p.add_theme_stylebox_override("panel", _make_card_style(Color(0.14, 0.10, 0.08, 0.97), Color(0.88, 0.68, 0.34)))
	hud_layer.add_child(p)
	return p

extends Node2D

const CafeVectorTerm = preload("res://scripts/cafe_vector_term.gd")

## Bộ điều khiển trung tâm Thế giới MindClock Cafe Online (`main_game.tscn` — `T133`).
## Tinh gọn triệt để theo góp ý của Cô giáo:
## 1. Cỡ chữ lớn rõ nét (17px–26px) dễ đọc ngay trên màn hình điện thoại.
## 2. Xóa sạch toàn bộ nút đồng hồ trùng lặp; Quầy Nước mở mua 1 chạm ngay trên thanh đỉnh.
## 3. Phòng Tập Trung có Đồng hồ Pixel MindClock cỡ lớn trên bàn + Bảng vòng lặp 3 bước rõ ràng:
##    (Chọn môn & thời lượng -> Đồng hồ Pixel đếm ngược -> Chốt 3 câu phát hiện & sửa lỗi sai +Xu).
## 4. Thách Đấu Nhóm thi đua giải bộ đề chuyên đề THPT thúc đẩy học nhóm (bỏ đánh máu/vòng đỏ rối mắt).

const ZONE_MAPS: Dictionary = {
	"cafe-main": "res://assets/cafe_v2/maps/cafe-main.png",
	"challenge-sanctuary": "res://assets/cafe_v2/maps/challenge-sanctuary.png",
	"solo-study-room": "res://assets/cafe_v2/maps/solo-study-room.png",
	"group-study-room": "res://assets/cafe_v2/maps/group-study-room.png",
	"boss-arena": "res://assets/cafe_v2/maps/boss-arena.png",
}

const ZONE_TITLES: Dictionary = {
	"cafe-main": "Sảnh Quán",
	"challenge-sanctuary": "Bình Minh",
	"solo-study-room": "Bàn Tự Học",
	"group-study-room": "Đấu 1v1 · Nhóm",
	"boss-arena": "Sân Boss",
}

const ZONE_STORY_BEATS: Dictionary = {
	"cafe-main": "Quán Học Bình Minh: Xua Sương Mù Trì Hoãn bằng nhịp học thật. Gặp Linh để xem tiến độ Chương.",
	"challenge-sanctuary": "Sảnh Bình Minh: Giữ chuông sáng mỗi ngày để thắp lửa chuỗi trước khi vào bài.",
	"solo-study-room": "Bàn Tự Học: Đếm giờ tập trung 25/5 hoặc 45–90 phút, chốt 3 câu kiểm tra cuối ca.",
	"group-study-room": "Đấu 1v1 & Đua Nhóm: Đối kháng trực tiếp cùng bộ đề 1v1/2v2/3v3 theo đúng môn đang học.",
	"boss-arena": "Sân Boss 12 Môn: Giải phóng từng cột trụ môn học qua 3 Chương để tan sương mù.",
}

const BESPOKE_BOSS_SPRITES: Array[String] = [
	"boss-dao-ham", "boss-vat-ly", "boss-phan-ung", "boss-sinh-hoc",
	"boss-ngu-van", "boss-lich-su", "boss-dia-ly", "boss-ngu-phap",
	"boss-tin-hoc", "boss-gdkt-pl", "boss-cong-nghe-cn", "boss-cong-nghe-nn",
]

# Bảng màu Pixel Art Gỗ Ấm & Giấy Kem (`T151` — đồng bộ 100% khung gỗ-kem kiểu Stardew Cafe):
const C_NIGHT := Color(0.922, 0.847, 0.718, 0.98)        # #EBD8B7 gỗ sồi mật ong
const C_HUD := Color(0.961, 0.902, 0.796, 0.98)          # #F5E6CB giấy kem ấm pixel
const C_HUD_ELEVATED := Color(0.992, 0.953, 0.878, 0.99) # #FDF3E0 nút kem sáng pixel
const C_HUD_TEXT := Color(0.184, 0.106, 0.055)           # #2F1B0E mực nâu cà phê đậm (>= 11:1)
const C_HUD_MUTED := Color(0.420, 0.286, 0.184)          # #6B492F nâu ca cao dịu
const C_BORDER_SUBTLE := Color(0.490, 0.306, 0.176)      # #7D4E2D viền gỗ pixel
const C_BORDER_WARM := Color(0.388, 0.224, 0.114)        # #63391D viền gỗ hạt dẻ đậm
const C_PAPER := Color(0.988, 0.969, 0.925, 0.99)        # #FCF7EC giấy vở kem sáng
const C_CARD := Color(1.000, 0.988, 0.957, 0.99)         # #FFFCE4 thẻ giấy sáng
const C_INK := Color(0.165, 0.098, 0.051)                # #2A190D mực đen nâu sắc nét
const C_INK_MUTED := Color(0.396, 0.278, 0.192)          # #654731 mực phụ
const C_OUTLINE := Color(0.690, 0.525, 0.353)            # #B0865A kẻ khung giấy gỗ
const C_TEAL := Color(0.094, 0.447, 0.396, 0.99)         # #187265 xanh matcha đậm (nút chính)
const C_TEAL_BRIGHT := Color(0.067, 0.388, 0.341)        # #116357 chữ nhấn xanh rừng trên nền kem
const C_TEAL_SOFT := Color(0.882, 0.945, 0.914, 0.99)    # #E1F1E9 nền xanh dịu
const C_SUNRISE := Color(0.667, 0.302, 0.051)            # #AA4D0D cam quế đậm nổi trên nền kem
const C_SUNRISE_SOFT := Color(0.988, 0.894, 0.710)       # #FCE4B5 vàng mơ nhạt
const C_CORAL := Color(0.698, 0.200, 0.235, 0.98)        # #B2333C đỏ gạch cảnh báo
const C_CORAL_SOFT := Color(1.000, 0.910, 0.902, 0.98)   # #FFE8E6 nền hồng nhạt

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
var spawned_peers: Dictionary = {}
var desk_clock_sprite: AnimatedSprite2D = null
var hud_pixel_clock_sprite: AnimatedSprite2D = null
var served_drink_sprite: Sprite2D = null
var study_seat_pos: Vector2 = Vector2(760, 445)
var nearest_target_kind: String = ""
var nearest_npc: Node2D = null

# UI Nodes trên HudLayer (Chữ lớn rõ nét, không lặp nút)
var lbl_stats: Label = null
var btn_lobby_channel: Button = null
var btn_friend_room: Button = null
var btn_mic: Button = null
var btn_quick_shop: Button = null
var btn_action: Button = null
var chat_bar: PanelContainer = null
var input_cafe_chat: LineEdit = null
var toast_panel: PanelContainer = null
var toast_label: Label = null
var toast_timer: float = 0.0

# Bảng Đồng hồ Pixel Tập Trung ngay trong Phòng Tập Trung (Vòng lặp 3 bước rõ ràng)
var focus_room_panel: PanelContainer = null
var lbl_focus_big_timer: Label = null
var lbl_focus_step_guide: Label = null
var btn_focus_finish_quiz: Button = null
var _btn_solo_spaced: Button = null
var _btn_solo_deep: Button = null
var _solo_spaced_dur_row: HBoxContainer = null
var _solo_deep_box: VBoxContainer = null
var _solo_deep_topic_row: HBoxContainer = null
var _lbl_solo_active_subj: Label = null
var _btn_solo_toggle_subj: Button = null
var _solo_subj_picker_row: GridContainer = null
var _solo_subj_buttons: Dictionary = {}
var btn_send_chat: Button = null
var _focus_checkout_opened_msec: int = 0

# Overlays trong game
var lobby_modal: PanelContainer = null
var daily_quest_modal: PanelContainer = null
var _daily_quest_vbox: VBoxContainer = null
var lbl_lobby_selected: Label = null
var input_lobby_room_code: LineEdit = null
var _draft_lobby_hero: String = "an-nhien"
var _draft_lobby_channel: String = "channel_01"
var room_cache_modal: PanelContainer = null
var lbl_room_cache_info: Label = null
var input_join_room_code: LineEdit = null
var peer_modal: PanelContainer = null
var lbl_peer_modal_title: Label = null
var btn_peer_mute: Button = null
var _selected_peer_id: String = ""
var _selected_peer_alias: String = ""
var menu_modal: PanelContainer = null
var lbl_menu_wallet_title: Label = null
var npc_modal: PanelContainer = null
var boss_hud: PanelContainer = null
var lbl_group_challenge_hdr: Label = null
var quiz_modal: PanelContainer = null
var victory_modal: PanelContainer = null
var lbl_victory_detail: Label = null
var exam_review_modal: PanelContainer = null
var _exam_review_vbox: VBoxContainer = null
var _btn_exam_review_retry_wrong: Button = null
var _session_review_log: Array[Dictionary] = []

# --- T138: UI Nodes cho 16-Bit Boss Raid Co-op (1..4) & Đấu Nhóm PvP (1v1/2v2/3v3) ---
var raid_lobby_modal: PanelContainer = null
var _lbl_raid_lobby_title: Label = null
var _lbl_raid_lobby_code: Label = null
var _raid_party_cards_hb: HBoxContainer = null
var _raid_mode_btns: Array[Button] = []
var _btn_raid_ai_toggle: Button = null
var _btn_raid_ready: Button = null
var _btn_raid_start_battle: Button = null

var _rpg_battle_hud_box: PanelContainer = null
var _lbl_rpg_boss_title: Label = null
var _bar_rpg_boss_hp: ProgressBar = null
var _lbl_rpg_combo_badge: Label = null
var _lbl_rpg_boss_bark: Label = null
var _rpg_party_strip_hb: HBoxContainer = null
var _btn_rpg_ultimate: Button = null
var _armed_ultimate: bool = false

var _team_pvp_hud_box: PanelContainer = null
var _lbl_team_pvp_score: Label = null
var _team_pvp_mode_row: HBoxContainer = null
var _team_pvp_fmt_buttons: Dictionary = {}
var _btn_boss_hud_primary: Button = null
var _btn_boss_hud_secondary: Button = null
var _boss_subj_grid: GridContainer = null
var _btn_group_toggle_subj: Button = null
var _group_subj_picker_open: bool = false
var _boss_subj_buttons: Dictionary = {}
var _whiteboard_canvas: Control = null
var mentor_switch_row: HBoxContainer = null

var _question_opened_msec: int = 0
var _battle_trauma: float = 0.0
var _trauma_time: float = 0.0
var _hitstop_timer: float = 0.0
var _is_bespoke_boss_sprite: bool = false
var _shown_zone_lore: Dictionary = {}
var _last_touch_msec: int = -1000
var _last_world_interact_msec: int = -1000
var _zone_nav_buttons: Dictionary = {}

# --- T139: Sân Khấu Đánh Boss 16-Bit Trực Tiếp Trên Bản Đồ (70% màn hình trên mở thoáng, 30% đáy giải đề) ---
var live_raid_vfx: LiveBossRaidStage = null
var _live_raid_active: bool = false
var _titan_boss_sprite: Sprite2D = null
var _subject_boss_avatar: AnimatedSprite2D = null
var _titan_boss_base_pos: Vector2 = Vector2(640, 226)
var _titan_boss_lunge_t: float = 0.0
var _titan_boss_flash_t: float = 0.0
var _player_flash_t: float = 0.0
var _player_shield_t: float = 0.0
var _dodge_cooldown: float = 0.0
var _aoe_cast_cooldown: float = 2.2
var _aoe_cast_elapsed: float = 0.0
var _aoe_cast_duration: float = 5.0
var _raid_ally_nodes: Array[Node2D] = []

var live_boss_top_hud: PanelContainer = null
var top_nav_bar: PanelContainer = null
var stardew_hud_panel: PanelContainer = null
var bottom_hotbar: PanelContainer = null
var lbl_stardew_day_subj: Label = null
var lbl_stardew_clock: Label = null
var _focus_clock_dial: Control = null
var lbl_stardew_coins: Label = null
var btn_stardew_pause: Button = null
var btn_stardew_solo_cfg: Button = null
var break_penalty_modal: PanelContainer = null
var _lbl_break_penalty_msg: Label = null
var _btn_break_pay_coin: Button = null
var _pending_break_reason: String = ""
var _solo_decor_group: Node2D = null
var _decor_buttons: Dictionary = {}
var _drink_buttons: Dictionary = {}
var _lbl_menu_status: Label = null
var _btn_shop_streak_shield: Button = null
var _lbl_live_boss_name: Label = null
var _lbl_live_boss_scope: Label = null
var _bar_live_boss_hp: ProgressBar = null
var _lbl_live_boss_combo: Label = null
var _lbl_live_boss_cast: Label = null
var _dock_item_btns: Dictionary = {}
var _asked_boss_question_ids: Array[String] = []
var _raid_lobby_subj_row: GridContainer = null

var live_boss_dock: PanelContainer = null
var _dock_expanded: bool = false
var _lbl_dock_q_badge: Label = null
var _lbl_dock_q_stem: Label = null
var _btn_dock_dodge: Button = null
var _btn_dock_ult: Button = null
var _btn_dock_expand: Button = null
var _dock_mcq_grid: GridContainer = null
var _dock_mcq_btns: Array[Button] = []
var _dock_tf_box: VBoxContainer = null
var _dock_tf_btns: Array[Button] = []
var _dock_tf_stmt_labels: Array[Label] = []
var _dock_tf_explain_labels: Array[Label] = []
var _dock_tf_true_btns: Array[Button] = []
var _dock_tf_false_btns: Array[Button] = []
var _btn_dock_submit_tf: Button = null
var _dock_tf_vals: Array = [null, null, null, null]
var _dock_short_hb: HBoxContainer = null
var _input_dock_short: LineEdit = null
var _dock_feedback_hb: HBoxContainer = null
var _lbl_dock_feedback: Label = null
var _btn_dock_next: Button = null

# Điều khiển cảm ứng Floating Joystick
var joy_base_pos: Vector2 = Vector2(104, 586)
var _joy_home_pos: Vector2 = Vector2(104, 586)
var _joy_active: bool = false
var joy_knob_offset: Vector2 = Vector2.ZERO
var joy_touch_idx: int = -1
var joy_canvas: Control = null

# Trạng thái Bộ Đề Chuẩn THPT 3 Phần (Phần I · Phần II Đúng/Sai · Phần III Trả lời ngắn)
var _quiz_mode: String = "focus_check" # focus_check | group_challenge
var _quiz_set: Array[Dictionary] = []
var _quiz_idx: int = 0
var _quiz_correct_count: int = 0
var _quiz_answered_current: bool = false
var _lbl_quiz_hdr: Label = null
var _lbl_quiz_burn_timer: Label = null
var _lbl_quiz_part_badge: Label = null
var _lbl_quiz_topic: Label = null
var _quiz_diagram_box: PanelContainer = null
var _quiz_diagram_canvas: Control = null
var _quiz_diagram_kind: String = ""
var _quiz_diagram_spec: Dictionary = {}
var _quiz_burn_accum_sec: float = 0.0
var _quiz_current_q_sec: float = 0.0
var _quiz_answered_total: int = 0
var _quiz_passage_box: PanelContainer = null
var _lbl_quiz_passage: Label = null
var _lbl_quiz_prompt: Label = null
var _quiz_mcq_box: VBoxContainer = null
var _quiz_opt_buttons: Array[Button] = []
var _quiz_tf_box: VBoxContainer = null
var _quiz_tf_stmt_labels: Array[Label] = []
var _quiz_tf_explain_labels: Array[Label] = []
var _quiz_tf_true_btns: Array[Button] = []
var _quiz_tf_false_btns: Array[Button] = []
var _quiz_tf_choices: Array = [null, null, null, null]
var _btn_quiz_submit_tf: Button = null
var _quiz_short_box: VBoxContainer = null
var _lbl_quiz_short_hint: Label = null
var _input_quiz_short: LineEdit = null
var _btn_quiz_submit_short: Button = null
var _quiz_diag_box: PanelContainer = null
var _lbl_quiz_diag: Label = null
var _btn_quiz_next: Button = null

# NPC Dialogue, Vietsub Typewriter, Portrait & Audio refs
var active_dialogue_npc: Node2D = null
var npc_portrait_anim: AnimatedSprite2D = null
var lbl_npc_title: Label = null
var lbl_npc_voice_status: Label = null
var lbl_npc_speech: Label = null
var npc_box_vector_rule: VBoxContainer = null
var lbl_npc_hint: Label = null
var _has_npc_box_vector_rule := false
var btn_npc_voice_toggle: Button = null
var btn_npc_role_boss: Button = null
var npc_starter_buttons: Array[Button] = []
var input_npc_ask: LineEdit = null
var boss_http: HTTPRequest = null
var _ledger_sync_http: HTTPRequest = null
var _ledger_sync_inflight_keys: Array[String] = []
var _online_quiz_extra: Array[Dictionary] = []

var _vietsub_full_text: String = ""
var _npc_spoken_text: String = ""
var _vietsub_char_float: float = 0.0
var _vietsub_typing: bool = false
var _vietsub_blip_cd: float = 0.0
var _has_active_tts_audio: bool = false
var _last_npc_wav_b64: String = ""
var _last_npc_voice_profile: Dictionary = {}
var _last_npc_vietsub_segments: Array = []
var _last_npc_tts_status: String = ""
var _last_npc_tts_voice: String = ""
var _last_npc_tts_model: String = ""
var _vietsub_timeline: Array[Dictionary] = []
var _vietsub_elapsed_ms: float = 0.0
var _vietsub_total_ms: float = 0.0

var sfx_chime_player: AudioStreamPlayer = null
var sfx_blip_player: AudioStreamPlayer = null
var sfx_fx_player: AudioStreamPlayer = null
var bgm_player: AudioStreamPlayer = null
var _current_bgm_track: String = ""
var btn_stardew_chill_bgm: Button = null
var chill_ambiance_canvas: Node2D = null
var _chill_time: float = 0.0
var _npc_ask_in_flight: bool = false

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

const NPC_STARTER_CHIPS: Dictionary = {
	"minh-barista": [
		{"short": "Chọn nước góc học tập?", "full": "Hôm nay nên chọn món gì đặt lên bàn học cho tỉnh táo?"},
		{"short": "Cách nhận thêm Xu?", "full": "Làm sao nhận Xu nhanh và đều đặn mỗi ngày?"},
		{"short": "Đang buồn ngủ quá!", "full": "Đang buồn ngủ quá, cứu mình lấy lại tập trung!"},
	],
	"linh-ban-hoc": [
		{"short": "Cốt truyện quán?", "full": "Cốt truyện Quán Học Bình Minh là gì?"},
		{"short": "Nên làm gì trước?", "full": "Hôm nay tớ nên bắt đầu từ đâu?"},
		{"short": "Học nhóm thế nào?", "full": "Cách vào đua đề nhóm cùng bạn bè?"},
	],
	"khoi-chuyen-sinh": [
		{"short": "Chuông sáng để làm gì?", "full": "Tại sao phải làm 1 câu ngay khi chuông reo?"},
		{"short": "Mất chuỗi thì sao?", "full": "Lỡ dậy trễ mất chuỗi thì phải làm sao?"},
		{"short": "Tiến độ mở sáng?", "full": "Mình đã mở sáng bao nhiêu môn rồi?"},
	],
	"bao-thach-thuc": [
		{"short": "Luật Sân Boss?", "full": "Đấu Boss 12 môn hoạt động thế nào?"},
		{"short": "Nên chọn môn nào?", "full": "Mình nên vào đánh Boss môn nào trước?"},
		{"short": "Đánh tổ đội sao?", "full": "Rủ bạn đánh chung Boss bằng cách nào?"},
	],
	"thay-kien-toan": [
		{"short": "Hình hộp Oxyz?", "full": "Quy tắc tìm đỉnh C' hình hộp Oxyz nhanh nhất?"},
		{"short": "Bẫy tiệm cận căn?", "full": "Cách tránh bẫy đếm thừa tiệm cận đứng hàm chứa căn?"},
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


func _install_math_symbol_font_fallbacks() -> void:
	# Gắn chuỗi font OFL/MIT (NotoSansMath đầu tiên cho dấu mũi tên n⃗, ℝ, ℤ, ℕ, ℚ, ∉, →, ⇒, ∈, ⊥, △, ∠)
	# vào CẢ project theme default_font (roboto-medium.ttf) lẫn ThemeDB.fallback_font để xóa sạch ô vuông [□].
	var fbs: Array[Font] = []
	for fpath in [
		"res://ui/fonts/NotoSansMath-Regular.ttf",
		"res://ui/fonts/KaTeX_Main-Regular.ttf",
		"res://ui/fonts/KaTeX_AMS-Regular.ttf",
		"res://ui/fonts/DejaVuSans.ttf",
		"res://ui/fonts/Inter-Regular.otf",
	]:
		if ResourceLoader.exists(fpath):
			var fb := load(fpath) as Font
			if fb != null:
				fbs.append(fb)
	if fbs.is_empty():
		return
	var targets: Array[Font] = []
	if ThemeDB.fallback_font != null:
		targets.append(ThemeDB.fallback_font)
	var proj_theme: Theme = ThemeDB.get_project_theme()
	if proj_theme != null and proj_theme.default_font != null:
		targets.append(proj_theme.default_font)
	if ResourceLoader.exists("res://ui/fonts/roboto-medium.ttf"):
		var roboto := load("res://ui/fonts/roboto-medium.ttf") as Font
		if roboto != null:
			targets.append(roboto)
	for tgt in targets:
		if tgt is FontFile and not (tgt in fbs):
			(tgt as FontFile).fallbacks = fbs


func _ready() -> void:
	_install_math_symbol_font_fallbacks()
	_draft_lobby_hero = cs.hero_id
	_draft_lobby_channel = cs.current_channel_id
	live_raid_vfx = LiveBossRaidStage.new()
	live_raid_vfx.z_index = 8
	fx_layer.add_child(live_raid_vfx)
	chill_ambiance_canvas = Node2D.new()
	chill_ambiance_canvas.name = "ChillAmbianceCanvas"
	chill_ambiance_canvas.z_index = 4
	chill_ambiance_canvas.draw.connect(_draw_chill_study_ambiance)
	$YSortWorld.add_child(chill_ambiance_canvas)
	_setup_audio_players()
	_build_in_engine_hud()
	if npc_http != null:
		npc_http.request_completed.connect(_on_npc_http_completed)
	boss_http = HTTPRequest.new()
	boss_http.timeout = 32.0
	add_child(boss_http)
	boss_http.request_completed.connect(_on_online_quiz_http_completed)
	_ledger_sync_http = HTTPRequest.new()
	_ledger_sync_http.timeout = 12.0
	add_child(_ledger_sync_http)
	_ledger_sync_http.request_completed.connect(_on_ledger_sync_http_completed)
	cs.native_http_completed.connect(_on_native_http_completed)
	cs.state_updated.connect(_refresh_hud_labels)
	cs.burn_clock_ticked.connect(_on_burn_clock_ticked)
	cs.burn_clock_completed.connect(_on_burn_clock_completed)
	cs.toast_requested.connect(show_toast)
	cs.channel_peers_changed.connect(_sync_remote_peer_nodes)
	cs.chat_bubble_received.connect(_on_chat_bubble_received)
	cs.speech_recognized.connect(_on_speech_recognized)
	cs.host_zone_synced.connect(_on_host_zone_synced)
	if cs.has_signal("external_action_requested"):
		cs.external_action_requested.connect(_on_external_action_requested)
	if cs.has_signal("deep_focus_checkin_due"):
		cs.deep_focus_checkin_due.connect(_on_deep_focus_checkin_due)
	if cs.has_signal("external_joy_moved"):
		cs.external_joy_moved.connect(_on_external_joy_moved)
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
	show_toast("Bước 1/3: Lại bàn học để bắt đầu ca 15 phút -> Bước 2: Chốt 3 câu nhận Xu -> Bước 3: Gọi nước / Thử sức Đấu trường.")


func _on_external_joy_moved(_vec: Vector2) -> void:
	if not cs.lobby_completed and lobby_modal != null and lobby_modal.visible:
		enter_cafe_from_lobby(cs.hero_id, cs.current_channel_id)


func _on_external_action_requested(act: String) -> void:
	if act == "enter_cafe":
		if not cs.lobby_completed:
			enter_cafe_from_lobby(cs.hero_id, cs.current_channel_id)
		if not cs.pending_auto_zone.is_empty():
			var ztarget: String = cs.pending_auto_zone
			cs.pending_auto_zone = ""
			switch_zone(ztarget)
		return
	if not cs.lobby_completed and lobby_modal != null and lobby_modal.visible:
		enter_cafe_from_lobby(cs.hero_id, cs.current_channel_id)
		return
	if _any_modal_open():
		return
	if act == "dodge":
		dodge_or_shield_boss_aoe()
	elif act == "interact" or act == "sit":
		_trigger_context_action()


func _is_in_floating_joy_zone(vp_pt: Vector2) -> bool:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var y_max: float = 468.0 if _live_raid_active else (vp_size.y - 70.0)
	return vp_pt.x >= 16.0 and vp_pt.x <= vp_size.x * 0.42 and vp_pt.y >= 112.0 and vp_pt.y <= y_max


func _clamp_joy_base(vp_pt: Vector2) -> Vector2:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var y_max: float = 418.0 if _live_raid_active else (vp_size.y - 96.0)
	return Vector2(
		clampf(vp_pt.x, 66.0, vp_size.x * 0.36),
		clampf(vp_pt.y, 138.0, y_max)
	)


func _reset_floating_joy() -> void:
	joy_touch_idx = -1
	_joy_active = false
	joy_knob_offset = Vector2.ZERO
	joy_base_pos = Vector2(88.0, 408.0) if _live_raid_active else _joy_home_pos
	player.set("virtual_joy_vector", Vector2.ZERO)
	if joy_canvas != null:
		joy_canvas.queue_redraw()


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
		_last_touch_msec = Time.get_ticks_msec()
		if st.pressed:
			var world_tap: Vector2 = get_canvas_transform().affine_inverse() * vp_pt
			if _try_interact_actor_at(world_tap):
				get_viewport().set_input_as_handled()
				return
			if _is_in_floating_joy_zone(vp_pt):
				joy_base_pos = _clamp_joy_base(vp_pt)
				_joy_active = true
				joy_touch_idx = st.index
				_update_joy(vp_pt)
				get_viewport().set_input_as_handled()
				return
			var vp_h: float = get_viewport().get_visible_rect().size.y
			if vp_pt.y > 68.0 and vp_pt.y < maxf(200.0, vp_h - 74.0):
				_handle_world_tap(world_tap)
				get_viewport().set_input_as_handled()
		else:
			if st.index == joy_touch_idx:
				_reset_floating_joy()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == joy_touch_idx:
			_update_joy(sd.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		# Chặn sự kiện mouse giả lập phát ngay sau ScreenTouch trên Web/Mobile (diệt lỗi double-click mở 2 lần!)
		if (Time.get_ticks_msec() - _last_touch_msec) < 350 or (_joy_active and joy_touch_idx != -99):
			return
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var wpt: Vector2 = get_canvas_transform().affine_inverse() * mb.position
				if _try_interact_actor_at(wpt):
					get_viewport().set_input_as_handled()
					return
				if _is_in_floating_joy_zone(mb.position):
					joy_base_pos = _clamp_joy_base(mb.position)
					_joy_active = true
					joy_touch_idx = -99
					_update_joy(mb.position)
					get_viewport().set_input_as_handled()
					return
				var vp_h: float = get_viewport().get_visible_rect().size.y
				if mb.position.y > 68.0 and mb.position.y < maxf(200.0, vp_h - 74.0):
					_handle_world_tap(wpt)
					get_viewport().set_input_as_handled()
			elif joy_touch_idx == -99:
				_reset_floating_joy()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if _joy_active and joy_touch_idx != -99:
			return
		var mm: InputEventMouseMotion = event
		if joy_touch_idx == -99:
			_update_joy(mm.position)


func _update_joy(screen_pt: Vector2) -> void:
	var delta_vec: Vector2 = screen_pt - joy_base_pos
	var max_r: float = 52.0
	if delta_vec.length() > max_r:
		delta_vec = delta_vec.normalized() * max_r
	joy_knob_offset = delta_vec
	player.set("virtual_joy_vector", delta_vec / max_r)
	if joy_canvas != null:
		joy_canvas.queue_redraw()


func _try_interact_actor_at(world_pt: Vector2) -> bool:
	var now_ms: int = Time.get_ticks_msec()
	if (now_ms - _last_world_interact_msec) < 280:
		return true
	for pid in spawned_peers.keys():
		var pnode: Node2D = spawned_peers[pid] as Node2D
		if is_instance_valid(pnode) and world_pt.distance_to(pnode.global_position + Vector2(0, -32)) <= 60.0:
			_last_world_interact_msec = now_ms
			_open_peer_social_modal(str(pid), str(pnode.get("alias")), str(pnode.get("grade_level")))
			return true

	for npc in spawned_npcs:
		if is_instance_valid(npc) and world_pt.distance_to(npc.global_position + Vector2(0, -32)) <= 52.0:
			_last_world_interact_msec = now_ms
			if player.global_position.distance_to(npc.global_position) > 130.0:
				player.call("move_to_world_point", npc.global_position + Vector2(0, 44))
			_interact_with_npc(npc)
			return true
	return false


func _handle_world_tap(world_pt: Vector2) -> void:
	# Chỉ di chuyển nhân vật; tương tác NPC/bạn bè đã xử lý duy nhất 1 lần ở _unhandled_input
	player.call("move_to_world_point", world_pt)


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		if not cs.reduce_motion:
			return
		_hitstop_timer = 0.0

	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		if toast_timer == 0.0 and toast_panel != null:
			toast_panel.visible = false

	_tick_vietsub_typewriter(delta)
	_update_proximity_prompt()
	_tick_live_raid_combat(delta)
	_tick_focus_checkout_countdown()
	_tick_quiz_practice_burn_timer(delta)
	_sync_bgm_volume_ducking()
	if chill_ambiance_canvas != null and (cs.current_zone in ["solo-study-room", "cafe-main", "challenge-sanctuary"]):
		if not cs.reduce_motion and not _any_modal_open():
			_chill_time += delta
			chill_ambiance_canvas.queue_redraw()
	if _battle_trauma > 0.0:
		_battle_trauma = maxf(0.0, _battle_trauma - 1.45 * delta)
		_trauma_time += delta * 34.0
		var sh: float = _battle_trauma * _battle_trauma
		position = Vector2(10.0 * sh * sin(_trauma_time * 1.7), 7.0 * sh * sin(_trauma_time * 2.3))
		if _battle_trauma == 0.0:
			position = Vector2.ZERO


func _update_proximity_prompt() -> void:
	nearest_npc = null
	nearest_target_kind = ""
	var best_dist: float = 145.0
	for npc in spawned_npcs:
		if not is_instance_valid(npc):
			continue
		var d: float = player.global_position.distance_to(npc.global_position)
		var is_near: bool = d <= 135.0
		npc.call("set_highlighted", is_near, player.global_position)
		if d < best_dist:
			best_dist = d
			nearest_npc = npc
			nearest_target_kind = str(npc.get("interact_kind"))

	if btn_action != null:
		if cs.burn_completed_unclaimed:
			btn_action.text = "Chốt đề (+Xu)"
			btn_action.visible = true
		elif (boss_hud != null and boss_hud.visible) or (focus_room_panel != null and focus_room_panel.visible) or _any_modal_open():
			btn_action.visible = false
		elif nearest_target_kind == "barista":
			btn_action.text = "Mở Quầy Nước"
			btn_action.visible = true
		elif nearest_npc != null and nearest_target_kind != "boss":
			btn_action.text = "Hỏi bài"
			btn_action.visible = true
		elif cs.current_zone == "cafe-main":
			btn_action.text = "Vào Phòng Học"
			btn_action.visible = true
		elif cs.current_zone == "solo-study-room":
			btn_action.text = "Làm đề nhanh"
			btn_action.visible = true
		else:
			btn_action.text = "Đua đề nhóm"
			btn_action.visible = false


func _trigger_context_action() -> void:
	if cs.burn_completed_unclaimed:
		open_diagnostic_quiz_session("focus_check", cs.burn_subject)
		return
	if nearest_target_kind == "barista":
		_open_menu_modal()
	elif nearest_npc != null and nearest_target_kind != "boss":
		_interact_with_npc(nearest_npc)
	elif cs.current_zone == "cafe-main":
		switch_zone("solo-study-room")
	elif cs.current_zone == "solo-study-room":
		open_diagnostic_quiz_session("focus_check", cs.burn_subject)
	elif cs.current_zone == "boss-arena":
		open_diagnostic_quiz_session("boss_battle", cs.active_boss_subject)
	else:
		open_diagnostic_quiz_session("group_challenge", cs.burn_subject)


func switch_zone(zone_id: String) -> void:
	if not ZONE_MAPS.has(zone_id):
		return
	_stop_live_onmap_boss_raid()
	var normalized_zone: String = zone_id
	cs.current_zone = zone_id
	var map_path: String = str(ZONE_MAPS[zone_id])
	if ResourceLoader.exists(map_path) and map_bg != null:
		var tex: Texture2D = load(map_path)
		map_bg.texture = tex
		if tex != null and tex.get_width() > 0:
			map_bg.scale = Vector2(1280.0 / float(tex.get_width()), 720.0 / float(tex.get_height()))

	for child in props_layer.get_children():
		child.queue_free()
	if fx_layer != null:
		for fxc in fx_layer.get_children():
			if fxc != live_raid_vfx:
				fxc.queue_free()
	if live_raid_vfx != null:
		live_raid_vfx.clear_all()
	for npc in spawned_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	spawned_npcs.clear()
	desk_clock_sprite = null
	served_drink_sprite = null
	_titan_boss_sprite = null
	_subject_boss_avatar = null
	_whiteboard_canvas = null

	player.z_index = 0
	player.call("set_sitting_study", false)
	if normalized_zone == "cafe-main":
		player.global_position = Vector2(445, 470)
		study_seat_pos = Vector2(545, 356)
		_populate_cafe_main()
	elif normalized_zone == "challenge-sanctuary":
		player.global_position = Vector2(545, 448)
		study_seat_pos = Vector2(545, 360)
		_populate_dawn_sanctuary()
	elif normalized_zone == "solo-study-room":
		player.global_position = Vector2(735, 475)
		study_seat_pos = Vector2(745, 435)
		_populate_focus_room()
	elif normalized_zone == "boss-arena":
		player.global_position = Vector2(455, 425)
		study_seat_pos = Vector2(455, 425)
		_populate_boss_arena_room()
		_fetch_online_quiz_questions(cs.active_boss_subject)
	else:
		player.global_position = Vector2(535, 355)
		study_seat_pos = Vector2(640, 415)
		_populate_group_challenge_room()
		_fetch_online_quiz_questions(cs.burn_subject)

	if focus_room_panel != null:
		# Chỉ mở sẵn bảng chọn khi vào Phòng Solo và đồng hồ đang chưa chạy (tự ẩn ngay khi đếm giờ)
		focus_room_panel.visible = (normalized_zone == "solo-study-room" and not cs.burn_running)
		if focus_room_panel.visible:
			_refresh_solo_mode_controls()
	_group_subj_picker_open = false
	if boss_hud != null:
		boss_hud.visible = (normalized_zone == "group-study-room" or normalized_zone == "boss-arena")
		boss_hud.offset_top = -184 if normalized_zone == "group-study-room" else -148
		boss_hud.offset_bottom = -64
	if btn_action != null:
		if boss_hud != null and boss_hud.visible:
			btn_action.visible = cs.burn_completed_unclaimed
		btn_action.offset_top = -114
		btn_action.offset_bottom = -64
	if chat_bar != null:
		chat_bar.visible = (normalized_zone == "group-study-room")
	if btn_mic != null:
		btn_mic.visible = (normalized_zone != "solo-study-room")
	if btn_friend_room != null:
		btn_friend_room.visible = (normalized_zone == "group-study-room" or normalized_zone == "boss-arena")

	_sync_remote_peer_nodes()
	_sync_desk_visuals()
	_sync_zone_bgm()
	if chill_ambiance_canvas != null:
		chill_ambiance_canvas.visible = (normalized_zone in ["solo-study-room", "cafe-main", "challenge-sanctuary"])
		chill_ambiance_canvas.queue_redraw()
	if toast_panel != null:
		toast_panel.visible = false
	if ZONE_STORY_BEATS.has(normalized_zone) and not _shown_zone_lore.has(normalized_zone):
		_shown_zone_lore[normalized_zone] = true
		show_toast(str(ZONE_STORY_BEATS[normalized_zone]))
	for z_btn_k in _zone_nav_buttons.keys():
		var zb_ref: Button = _zone_nav_buttons[z_btn_k] as Button
		if zb_ref != null:
			_style_btn(zb_ref, str(z_btn_k) == normalized_zone, 14)
	_refresh_hud_labels()


func _sync_remote_peer_nodes() -> void:
	# Tách biệt 100% Phòng Học Solo 1 Mình với Sảnh Quán Chung: không bao giờ vẽ người chơi khác trong Phòng Solo!
	if cs.current_zone == "solo-study-room":
		for existing_id in spawned_peers.keys():
			var solo_old: Node2D = spawned_peers[existing_id] as Node2D
			if is_instance_valid(solo_old):
				solo_old.queue_free()
		spawned_peers.clear()
		return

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


func _story_progress_line() -> String:
	var cleared_n: int = cs.cleared_boss_subjects.size()
	var act_n: int = 1 if cleared_n < 4 else (2 if cleared_n < 8 else 3)
	return "Chương %d/3 · %d/12 môn đã mở sáng" % [act_n, cleared_n]


func _populate_cafe_main() -> void:
	# Bật Y-sort và đặt collider sát đúng bản vẽ cafe-main.png (1280x720) để không đi xuyên quầy/bàn/tường
	if props_layer != null:
		props_layer.y_sort_enabled = true
	study_seat_pos = Vector2(545, 356)
	# Tường bao quanh phòng
	_add_invisible_rect_collider(Vector2(640, 110), Vector2(1280, 210)) # tường trên & dãy cửa sổ/bàn sát tường
	_add_invisible_rect_collider(Vector2(20, 360), Vector2(40, 720))   # tường trái
	_add_invisible_rect_collider(Vector2(1260, 360), Vector2(40, 720)) # tường phải
	_add_invisible_rect_collider(Vector2(640, 700), Vector2(1280, 44)) # biên dưới
	# Tủ jukebox trái & quầy pha chế chữ L (chừa lối đi bên phải & khoảng giữa cho Minh Barista)
	_add_invisible_rect_collider(Vector2(78, 482), Vector2(74, 108))   # jukebox
	_add_invisible_rect_collider(Vector2(252, 384), Vector2(265, 68))  # mặt quầy espresso trên
	_add_invisible_rect_collider(Vector2(260, 524), Vector2(255, 76))  # tủ bánh dưới
	_add_invisible_rect_collider(Vector2(360, 456), Vector2(56, 128))  # cạnh phải chữ L
	# 4 cụm bàn học trung tâm (kèm ghế)
	_add_invisible_rect_collider(Vector2(545, 382), Vector2(124, 96))
	_add_invisible_rect_collider(Vector2(760, 382), Vector2(152, 96))
	_add_invisible_rect_collider(Vector2(545, 565), Vector2(124, 100))
	_add_invisible_rect_collider(Vector2(760, 565), Vector2(152, 100))
	# Vách ngăn góc học phải & 2 bàn góc học
	_add_invisible_rect_collider(Vector2(855, 148), Vector2(24, 296))
	_add_invisible_rect_collider(Vector2(990, 268), Vector2(102, 70))
	_add_invisible_rect_collider(Vector2(1130, 268), Vector2(102, 70))
	# Ly nước chỉ hiển thị trên MẶT bàn khi đã gọi món (không để lơ lửng giữa lối đi!)
	served_drink_sprite = Sprite2D.new()
	served_drink_sprite.z_index = 2
	served_drink_sprite.visible = false
	served_drink_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	served_drink_sprite.position = Vector2(545, 356)
	served_drink_sprite.scale = Vector2(0.135, 0.135)
	props_layer.add_child(served_drink_sprite)

	# 3 NPC tách rõ khoảng cách, không đè tên nhau hay cắt bóng thoại mép phải
	_spawn_npc("minh-barista", "Minh Barista", "", "barista", Vector2(245, 452), Vector2(10, 0),
		"Mình giữ quầy nước và decor. Học xong ca nhớ ghé đổi Xu nhé!")
	_spawn_npc("linh-ban-hoc", "Linh Bạn Học", "", "study_buddy", Vector2(648, 472), Vector2(14, 0),
		"%s. Vào Đấu Solo hoặc Đua Nhóm để cùng xua Sương Mù Trì Hoãn nhé!" % _story_progress_line())
	var subj_code: String = str(cs.burn_subject).strip_edges().to_upper()
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(subj_code)
	var mslug: String = str(bspec.get("mentor", "thay-kien-toan"))
	var mname: String = str(bspec.get("mentor_name", "Thầy Kiên Toán"))
	_spawn_npc(mslug, mname, subj_code, "mentor", Vector2(1040, 358), Vector2(16, -6),
		"Đang trực môn %s. Vướng công thức nào thì chạm hỏi thẳng nhé!" % CafeStateModel.subject_label_vi(subj_code))


func _spawn_focus_room_subject_mentor() -> void:
	for npc in spawned_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	spawned_npcs.clear()
	var subj_code: String = str(cs.burn_subject).strip_edges().to_upper()
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(subj_code)
	var mslug: String = str(bspec.get("mentor", "thay-kien-toan"))
	var mname: String = str(bspec.get("mentor_name", "Thầy Kiên Toán"))
	var subj_vi: String = CafeStateModel.subject_label_vi(subj_code)
	_spawn_npc(
		mslug,
		mname,
		subj_code,
		"mentor",
		Vector2(895, 418),
		Vector2(-56, 22),
		"Ngồi vào bàn thả lỏng nhé. Khi nào vướng bài %s cứ gọi mình." % subj_vi
	)


func _populate_focus_room() -> void:
	# Sử dụng trực tiếp bàn học trên solo-study-room.png + collider bàn thật để nhân vật không bước xuyên bàn.
	study_seat_pos = Vector2(640, 290)
	_add_invisible_rect_collider(Vector2(640, 290), Vector2(210, 56))
	_add_study_table_ensemble(study_seat_pos, true, false)
	_spawn_focus_room_subject_mentor()

	# Ngồi trực tiếp vào ghế gỗ giữa bàn học (sprite sit-0 không kèm ghế riêng)
	player.z_index = 2
	player.call("set_sitting_study", true, Vector2(640, 366))


func _populate_dawn_sanctuary() -> void:
	# Dùng trực tiếp bàn gỗ, Đồng hồ Báo thức Vàng, Pha lê & Chuông có sẵn trên challenge-sanctuary.png
	study_seat_pos = Vector2(545, 360)
	_add_invisible_rect_collider(Vector2(545, 360), Vector2(180, 68))
	_add_invisible_rect_collider(Vector2(246, 365), Vector2(88, 76))
	_add_invisible_rect_collider(Vector2(870, 365), Vector2(82, 72))
	_spawn_npc(
		"khoi-chuyen-sinh",
		"Khôi Chuyển Sinh",
		cs.burn_subject,
		"mentor",
		Vector2(380, 435),
		Vector2(24, 0),
		"%s. Chuông sáng reo — chốt nhanh 1 câu để giữ lửa chuỗi nhé!" % _story_progress_line()
	)
	var bspec_d: Dictionary = CafeStateModel.get_boss_for_subject(cs.active_boss_subject)
	_spawn_npc(
		"bao-thach-thuc",
		"Bảo Thách Thức",
		cs.active_boss_subject,
		"boss",
		Vector2(775, 435),
		Vector2(-24, 0),
		"Chương %d/3: %s (%s) đang chờ bên Sân Boss. Chạm khi sẵn sàng!" % [
			int(bspec_d.get("act", 1)),
			str(bspec_d.get("name", "Boss")),
			CafeStateModel.subject_label_vi(cs.active_boss_subject),
		]
	)


func _spawn_group_room_npcs() -> void:
	for npc in spawned_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	spawned_npcs.clear()
	var subj_code: String = str(cs.burn_subject).strip_edges().to_upper()
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(subj_code)
	var mslug: String = str(bspec.get("mentor", "thay-kien-toan"))
	var mname: String = str(bspec.get("mentor_name", "Thầy Kiên Toán"))
	var subj_vi: String = CafeStateModel.subject_label_vi(subj_code)
	# Đúng 2 NPC có vai trò thật: Linh dẫn phòng nhóm + 1 Cố vấn khớp đúng môn bảng trắng & panel
	_spawn_npc("linh-ban-hoc", "Linh Bạn Học", "", "study_buddy", Vector2(350, 445), Vector2(18, 8),
		"Phòng đua đề %s (%s). Chọn 1v1, 2v2 hoặc 3v3 ở dưới để bắt đầu nhé!" % [subj_vi, _story_progress_line()])
	_spawn_npc(mslug, mname, subj_code, "mentor", Vector2(920, 395), Vector2(-18, 16),
		"Mình đứng cạnh bảng %s — cần soi lại bước nào cứ hỏi nhé!" % subj_vi)


func _populate_group_challenge_room() -> void:
	# Dùng trực tiếp bàn học nhóm, bảng trắng, jukebox & kệ nước trên group-study-room.png (xóa bỏ prop chồng lặp!)
	_whiteboard_canvas = Control.new()
	_whiteboard_canvas.position = Vector2(804, 120)
	_whiteboard_canvas.size = Vector2(188, 100)
	_whiteboard_canvas.z_index = 0
	_whiteboard_canvas.z_as_relative = false
	_whiteboard_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whiteboard_canvas.draw.connect(_draw_group_whiteboard)
	props_layer.add_child(_whiteboard_canvas)

	study_seat_pos = Vector2(640, 415)
	_add_invisible_rect_collider(Vector2(640, 415), Vector2(360, 128))
	_add_invisible_rect_collider(Vector2(1070, 600), Vector2(210, 96))
	_spawn_group_room_npcs()
	_refresh_group_challenge_banner()


func _draw_group_whiteboard() -> void:
	if _whiteboard_canvas == null:
		return
	var w: float = _whiteboard_canvas.size.x
	var h: float = _whiteboard_canvas.size.y
	var fnt: Font = ThemeDB.fallback_font
	var subj: String = str(cs.burn_subject).strip_edges().to_upper()
	var grid_col := Color(0.55, 0.62, 0.68, 0.25)
	var axis_col := Color(0.16, 0.20, 0.26, 0.92)
	var teal_col := Color(0.05, 0.45, 0.46, 1.0)
	var coral_col := Color(0.80, 0.31, 0.24, 0.92)
	var muted_col := Color(0.28, 0.34, 0.40, 0.85)
	# Crisp textbook coordinate box inside the dry-erase board
	var pad_l: float = 8.0
	var pad_r: float = 14.0
	var pad_t: float = 18.0
	var pad_b: float = 8.0
	var gw: float = w - pad_l - pad_r
	var gh: float = h - pad_t - pad_b
	# Subtle graph paper grid
	for gi in range(1, 8):
		var gx: float = pad_l + gw * (float(gi) / 8.0)
		_whiteboard_canvas.draw_line(Vector2(gx, pad_t), Vector2(gx, pad_t + gh), grid_col, 1.0)
	for gj in range(1, 4):
		var gy: float = pad_t + gh * (float(gj) / 4.0)
		_whiteboard_canvas.draw_line(Vector2(pad_l, gy), Vector2(pad_l + gw, gy), grid_col, 1.0)
	if subj == "VAT_LY":
		if fnt != null:
			_whiteboard_canvas.draw_string(fnt, Vector2(pad_l, 12), "x = A cos(ωt)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, axis_col)
		var oy_w: float = pad_t + gh * 0.50
		_draw_axis_arrow(_whiteboard_canvas, Vector2(pad_l, oy_w), Vector2(pad_l + gw, oy_w), axis_col, 1.2)
		_draw_axis_arrow(_whiteboard_canvas, Vector2(pad_l + 10.0, pad_t + gh), Vector2(pad_l + 10.0, pad_t), axis_col, 1.2)
		var pts := PackedVector2Array()
		for i in range(73):
			var t_f: float = float(i) / 72.0
			pts.append(Vector2(pad_l + 10.0 + t_f * (gw - 18.0), oy_w - cos(t_f * TAU * 1.5) * (gh * 0.34)))
		_whiteboard_canvas.draw_polyline(pts, teal_col, 1.9, true)
		_whiteboard_canvas.draw_dashed_line(Vector2(pad_l + 10.0, oy_w - gh * 0.34), Vector2(pad_l + gw - 6.0, oy_w - gh * 0.34), coral_col, 1.0, 3.0)
		_whiteboard_canvas.draw_dashed_line(Vector2(pad_l + 10.0, oy_w + gh * 0.34), Vector2(pad_l + gw - 6.0, oy_w + gh * 0.34), coral_col, 1.0, 3.0)
		if fnt != null:
			_whiteboard_canvas.draw_string(fnt, Vector2(pad_l + 1, oy_w - gh * 0.30), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, coral_col)
			_whiteboard_canvas.draw_string(fnt, Vector2(pad_l + gw - 7, oy_w + 10), "t", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, muted_col)
	elif subj == "HOA_HOC":
		if fnt != null:
			_whiteboard_canvas.draw_string(fnt, Vector2(pad_l, 12), "ΔrH < 0 · Phản ứng tỏa nhiệt", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, axis_col)
		_draw_axis_arrow(_whiteboard_canvas, Vector2(pad_l + 8.0, pad_t + gh), Vector2(pad_l + gw, pad_t + gh), axis_col, 1.2)
		_draw_axis_arrow(_whiteboard_canvas, Vector2(pad_l + 8.0, pad_t + gh), Vector2(pad_l + 8.0, pad_t), axis_col, 1.2)
		var pts_h := PackedVector2Array()
		for i in range(65):
			var u: float = float(i) / 64.0
			var base_y: float = lerpf(pad_t + gh * 0.42, pad_t + gh * 0.78, clampf((u - 0.15) / 0.70, 0.0, 1.0))
			var bump: float = exp(-pow((u - 0.46) / 0.13, 2.0)) * (gh * 0.46)
			pts_h.append(Vector2(pad_l + 12.0 + u * (gw - 22.0), base_y - bump))
		_whiteboard_canvas.draw_polyline(pts_h, teal_col, 2.0, true)
		_whiteboard_canvas.draw_dashed_line(Vector2(pad_l + 12.0, pad_t + gh * 0.42), Vector2(pad_l + gw * 0.65, pad_t + gh * 0.42), coral_col, 1.0, 3.0)
		if fnt != null:
			_whiteboard_canvas.draw_string(fnt, Vector2(pad_l + gw * 0.69, pad_t + gh * 0.59), "ΔH", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, coral_col)
	else:
		# Default textbook THPT Calculus: y = (2x - 1)/(x - 1) with asymptotes + crisp left panel y = x³ - 3x
		if fnt != null:
			_whiteboard_canvas.draw_string(fnt, Vector2(pad_l, 12), "y = x³ - 3x", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, axis_col)
			_whiteboard_canvas.draw_string(fnt, Vector2(pad_l + gw * 0.54, 12), "y = (2x-1)/(x-1)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, axis_col)
		# Left mini-plot: cubic
		var ox1: float = pad_l + gw * 0.24
		var oy1: float = pad_t + gh * 0.52
		_draw_axis_arrow(_whiteboard_canvas, Vector2(pad_l, oy1), Vector2(pad_l + gw * 0.46, oy1), axis_col, 1.1)
		_draw_axis_arrow(_whiteboard_canvas, Vector2(ox1, pad_t + gh), Vector2(ox1, pad_t), axis_col, 1.1)
		var pts_c := PackedVector2Array()
		for i in range(49):
			var xv: float = -2.1 + 4.2 * (float(i) / 48.0)
			var yv: float = xv * xv * xv - 3.0 * xv
			var px: float = ox1 + xv * 14.0
			var py: float = oy1 - yv * 10.5
			if py >= pad_t and py <= pad_t + gh:
				pts_c.append(Vector2(px, py))
		if pts_c.size() >= 2:
			_whiteboard_canvas.draw_polyline(pts_c, teal_col, 1.7, true)
		# Extrema dots (-1, 2) and (1, -2)
		_whiteboard_canvas.draw_circle(Vector2(ox1 - 14.0, oy1 - 21.0), 2.5, coral_col)
		_whiteboard_canvas.draw_circle(Vector2(ox1 + 14.0, oy1 + 21.0), 2.5, coral_col)
		# Divider
		_whiteboard_canvas.draw_line(Vector2(pad_l + gw * 0.50, pad_t + 2.0), Vector2(pad_l + gw * 0.50, pad_t + gh - 2.0), grid_col, 1.0)
		# Right mini-plot: rational y = (2x - 1)/(x - 1), asymptotes x=1, y=2
		var ox2: float = pad_l + gw * 0.72
		var oy2: float = pad_t + gh * 0.64
		_draw_axis_arrow(_whiteboard_canvas, Vector2(pad_l + gw * 0.52, oy2), Vector2(pad_l + gw, oy2), axis_col, 1.1)
		_draw_axis_arrow(_whiteboard_canvas, Vector2(ox2, pad_t + gh), Vector2(ox2, pad_t), axis_col, 1.1)
		var sx_as: float = ox2 + 9.5
		var sy_as: float = oy2 - 19.0
		_whiteboard_canvas.draw_dashed_line(Vector2(sx_as, pad_t), Vector2(sx_as, pad_t + gh), coral_col, 1.0, 3.0)
		_whiteboard_canvas.draw_dashed_line(Vector2(pad_l + gw * 0.52, sy_as), Vector2(pad_l + gw, sy_as), coral_col, 1.0, 3.0)
		var branch := PackedVector2Array()
		for i in range(65):
			var xv: float = -2.2 + 5.6 * (float(i) / 64.0)
			if absf(xv - 1.0) < 0.24:
				if branch.size() >= 2:
					_whiteboard_canvas.draw_polyline(branch, teal_col, 1.7, true)
				branch = PackedVector2Array()
				continue
			var yv: float = (2.0 * xv - 1.0) / (xv - 1.0)
			var px: float = ox2 + xv * 9.5
			var py: float = oy2 - yv * 9.5
			if py < pad_t or py > pad_t + gh or px < pad_l + gw * 0.52 or px > pad_l + gw:
				if branch.size() >= 2:
					_whiteboard_canvas.draw_polyline(branch, teal_col, 1.7, true)
				branch = PackedVector2Array()
				continue
			branch.append(Vector2(px, py))
		if branch.size() >= 2:
			_whiteboard_canvas.draw_polyline(branch, teal_col, 1.7, true)
		if fnt != null:
			_whiteboard_canvas.draw_string(fnt, Vector2(ox1 - 8, oy1 + 10), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, muted_col)
			_whiteboard_canvas.draw_string(fnt, Vector2(ox2 - 8, oy2 + 10), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, muted_col)


func _draw_axis_arrow(canvas: CanvasItem, from_p: Vector2, to_p: Vector2, col: Color, width: float = 1.5) -> void:
	canvas.draw_line(from_p, to_p, col, width, true)
	var d: Vector2 = (to_p - from_p).normalized()
	if d.length_squared() < 0.01:
		return
	var n := Vector2(-d.y, d.x)
	var ah: float = maxf(4.5, width * 3.4)
	var aw: float = ah * 0.45
	canvas.draw_colored_polygon(PackedVector2Array([to_p, to_p - d * ah + n * aw, to_p - d * ah - n * aw]), col)


func _populate_boss_arena_room() -> void:
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(cs.active_boss_subject)
	var bname: String = str(bspec.get("name", "Thống Lĩnh Không Gian Oxyz"))
	var mslug: String = str(bspec.get("mentor", "thay-kien-toan"))
	var mname: String = str(bspec.get("mentor_name", "Thầy Kiên Toán"))
	var subj_vi: String = CafeStateModel.subject_label_vi(cs.active_boss_subject)

	# Đặt Đại Boss Khổng Lồ + Avatar Boss theo từng môn có hào quang động ngay giữa Sân Đấu!
	_ensure_titan_boss_on_arena()
	if live_raid_vfx != null:
		live_raid_vfx.boss_pos = _titan_boss_base_pos
		live_raid_vfx.set_subject_aura(true, _subject_aura_color(cs.active_boss_subject), 5)

	_spawn_npc(mslug, mname, cs.active_boss_subject, "mentor", Vector2(365, 350), Vector2(14, 0),
		"Trọng tài %s môn %s đây! Đại Boss %s đang trấn giữ vòng ma pháp — bấm Lập Tổ Đội bên dưới để vây đánh trực tiếp trên sàn đấu!" % [mname, subj_vi, bname])

	_refresh_group_challenge_banner()


func select_boss_subject(subject_code: String) -> void:
	var clean: String = subject_code.strip_edges().to_upper()
	if not CafeStateModel.SUBJECT_BOSS_ROSTER.has(clean):
		return
	# Giữ độc lập môn đánh Boss và môn bàn học solo (không ghi đè cs.burn_subject!).
	cs.active_boss_subject = clean
	if cs.current_zone == "boss-arena":
		for npc in spawned_npcs:
			if is_instance_valid(npc):
				npc.queue_free()
		spawned_npcs.clear()
		_populate_boss_arena_room()
	_fetch_online_quiz_questions(clean)
	_refresh_group_challenge_banner()
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(clean)
	show_toast("Đã triệu hồi %s (Boss môn %s · Cấp %d)!" % [str(bspec["name"]), CafeStateModel.subject_label_vi(clean), cs.stage_level])


func _add_study_table_ensemble(center_pos: Vector2, large_pixel_clock: bool, include_round_table_prop: bool = true) -> void:
	if include_round_table_prop:
		_add_prop("res://assets/cafe_v2/props/round-study-table.png", center_pos, Vector2(0.92, 0.92) if large_pixel_clock else Vector2(0.84, 0.84), true)

	desk_clock_sprite = AnimatedSprite2D.new()
	desk_clock_sprite.z_index = 2
	desk_clock_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	desk_clock_sprite.position = center_pos + (Vector2(-74, -22) if large_pixel_clock else Vector2(-46, -20))
	desk_clock_sprite.scale = Vector2(0.36, 0.36) if large_pixel_clock else Vector2(0.30, 0.30)
	props_layer.add_child(desk_clock_sprite)

	served_drink_sprite = Sprite2D.new()
	served_drink_sprite.z_index = 2
	served_drink_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	served_drink_sprite.position = center_pos + (Vector2(64, -18) if large_pixel_clock else Vector2(46, -18))
	served_drink_sprite.scale = Vector2(0.135, 0.135)
	props_layer.add_child(served_drink_sprite)


func _sync_desk_visuals() -> void:
	var cpath: String = "res://resources/clocks/%s.tres" % cs.burn_clock_skin
	if ResourceLoader.exists(cpath):
		var frames: SpriteFrames = load(cpath)
		var anim_to_play: StringName = &"ring" if cs.burn_completed_unclaimed else (&"tick" if cs.burn_running else &"idle")
		if desk_clock_sprite != null and is_instance_valid(desk_clock_sprite):
			desk_clock_sprite.sprite_frames = frames
			desk_clock_sprite.play(anim_to_play)
		if hud_pixel_clock_sprite != null and is_instance_valid(hud_pixel_clock_sprite):
			hud_pixel_clock_sprite.sprite_frames = frames
			hud_pixel_clock_sprite.play(anim_to_play)

	if served_drink_sprite != null and is_instance_valid(served_drink_sprite):
		var dpath: String = "res://assets/cafe_v2/items/%s.png" % cs.served_drink_id
		if ResourceLoader.exists(dpath):
			served_drink_sprite.texture = load(dpath)
			var wide_item: bool = cs.served_drink_id in ["banh-mi-cafe", "combo-morning-tray"]
			var ds: float = 0.155 if wide_item else 0.135
			served_drink_sprite.scale = Vector2(ds, ds)

	# Render các món Decor bằng SPRITE PIXEL THẬT đúng tỉ lệ mặt bàn (22–35px, bỏ hoàn toàn ColorRect/Label giả!)
	if _solo_decor_group != null and is_instance_valid(_solo_decor_group):
		_solo_decor_group.queue_free()
		_solo_decor_group = null
	if cs.current_zone == "solo-study-room" and props_layer != null:
		_solo_decor_group = Node2D.new()
		_solo_decor_group.z_index = 2
		props_layer.add_child(_solo_decor_group)
		var base_desk := study_seat_pos
		var decor_sprites: Array[Dictionary] = [
			{"id": "den_am_sunset", "tex": "res://assets/cafe_v2/items/study-candle.png", "off": Vector2(-42, -24), "sc": 0.115},
			{"id": "chau_sen_da", "tex": "res://assets/cafe_v2/props/monstera-pot.png", "off": Vector2(-104, -18), "sc": 0.115},
			{"id": "dia_lofi_vinyl", "tex": "res://assets/cafe_v2/items/lofi-headphones.png", "off": Vector2(26, -20), "sc": 0.105},
			{"id": "meo_ngu_ban", "tex": "res://assets/cafe_v2/items/exp-croissant.png", "off": Vector2(88, -16), "sc": 0.110},
			{"id": "bo_sach_thu_khoa", "tex": "res://assets/cafe_v2/items/golden-fountain-pen.png", "off": Vector2(-8, -18), "sc": 0.105},
		]
		for ds_item in decor_sprites:
			var did_k: String = str(ds_item["id"])
			var tex_p: String = str(ds_item["tex"])
			if cs.equipped_decor_ids.has(did_k) and ResourceLoader.exists(tex_p):
				var dsp := Sprite2D.new()
				dsp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				dsp.texture = load(tex_p)
				dsp.position = base_desk + (ds_item["off"] as Vector2)
				var dsc: float = float(ds_item["sc"])
				dsp.scale = Vector2(dsc, dsc)
				_solo_decor_group.add_child(dsp)


func _add_invisible_rect_collider(center_pos: Vector2, box_size: Vector2) -> void:
	var sb := StaticBody2D.new()
	sb.position = center_pos
	sb.collision_layer = 2
	sb.collision_mask = 0
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = box_size
	col.shape = rect
	sb.add_child(col)
	props_layer.add_child(sb)


func _add_prop(tex_path: String, pos: Vector2, sc: Vector2, solid: bool) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tex: Texture2D = load(tex_path)
	if solid:
		var sb := StaticBody2D.new()
		sb.position = pos
		sb.collision_layer = 2
		sb.collision_mask = 0
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.scale = sc
		var scaled_sz: Vector2 = tex.get_size() * sc
		sp.position = Vector2(0, -scaled_sz.y * 0.12)
		sb.add_child(sp)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(
			clampf(scaled_sz.x * 0.78, 44.0, 240.0),
			clampf(scaled_sz.y * 0.34, 24.0, 88.0)
		)
		col.shape = rect
		col.position = Vector2(0, scaled_sz.y * 0.18)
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
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.sprite_frames = load(path)
	fx.global_position = world_pos
	var is_pixel_64: bool = (fx_name in ["theory_insight", "dawn_bell_wave", "parry_shield", "subject_crit"])
	fx.scale = Vector2(1.45, 1.45) if is_pixel_64 else Vector2(1.25, 1.25)
	if fx_name in ["parry_shield", "dawn_bell_wave"]:
		fx.modulate.a = 0.78
	fx.z_index = 12
	fx_layer.add_child(fx)
	if fx.sprite_frames != null and fx.sprite_frames.has_animation(&"burst"):
		fx.play(&"burst")
		fx.animation_finished.connect(fx.queue_free)
	elif fx.sprite_frames != null and fx.sprite_frames.get_animation_names().size() > 0:
		var anim_n := StringName(fx.sprite_frames.get_animation_names()[0])
		fx.play(anim_n)
		var fx_ref: WeakRef = weakref(fx)
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			var fx_obj = fx_ref.get_ref()
			if fx_obj != null and is_instance_valid(fx_obj):
				fx_obj.queue_free()
		)


func _any_modal_open() -> bool:
	return (
		(lobby_modal != null and lobby_modal.visible)
		or (room_cache_modal != null and room_cache_modal.visible)
		or (peer_modal != null and peer_modal.visible)
		or (menu_modal != null and menu_modal.visible)
		or (npc_modal != null and npc_modal.visible)
		or (raid_lobby_modal != null and raid_lobby_modal.visible)
		or (quiz_modal != null and quiz_modal.visible)
		or (victory_modal != null and victory_modal.visible)
		or (exam_review_modal != null and exam_review_modal.visible)
		or (daily_quest_modal != null and daily_quest_modal.visible)
		or (break_penalty_modal != null and break_penalty_modal.visible)
	)


func _close_all_modals(keep_toast: bool = false) -> void:
	for m in [lobby_modal, room_cache_modal, peer_modal, menu_modal, npc_modal, raid_lobby_modal, quiz_modal, victory_modal, exam_review_modal, break_penalty_modal, daily_quest_modal]:
		if m != null:
			m.visible = false
	_vietsub_typing = false
	_has_active_tts_audio = false
	if not keep_toast and toast_panel != null:
		toast_panel.visible = false
		toast_timer = 0.0
	if active_dialogue_npc != null and is_instance_valid(active_dialogue_npc):
		active_dialogue_npc.call("set_talking", false)
	active_dialogue_npc = null
	cs.stop_npc_voice()
	if chat_bar != null and not _live_raid_active:
		chat_bar.visible = (cs.current_zone == "cafe-main" or cs.current_zone == "group-study-room")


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

	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "ChillBgmPlayer"
	bgm_player.volume_db = -11.0
	bgm_player.finished.connect(func() -> void:
		if bgm_player != null and not cs.audio_muted and bgm_player.stream != null:
			bgm_player.play()
	)
	add_child(bgm_player)


func _play_cafe_audio(rel_path: String, player_node: AudioStreamPlayer) -> void:
	if player_node == null or cs.audio_muted or cs.sfx_volume <= 0.01:
		return
	var full_path: String = "res://assets/cafe_v2/audio/%s" % rel_path
	if ResourceLoader.exists(full_path):
		var st: Resource = load(full_path)
		if st is AudioStream:
			var base_db: float = -12.0 if player_node == sfx_blip_player else (-6.0 if player_node == sfx_chime_player else -5.0)
			player_node.volume_db = base_db + linear_to_db(clampf(cs.sfx_volume, 0.05, 1.0))
			player_node.stream = st
			player_node.play()


func _sync_zone_bgm() -> void:
	if bgm_player == null:
		return
	var want_track: String = "bgm/lofi_cafe_loop.wav"
	if cs.current_zone == "boss-arena":
		want_track = "bgm/boss_focus_loop.wav"
	elif cs.current_zone == "group-study-room":
		want_track = "bgm/pvp_duel_loop.wav"
	if _current_bgm_track != want_track or bgm_player.stream == null:
		var full_bgm: String = "res://assets/cafe_v2/audio/%s" % want_track
		if ResourceLoader.exists(full_bgm):
			var loaded_res: Resource = load(full_bgm)
			if loaded_res is AudioStreamWAV:
				var wav_copy: AudioStreamWAV = (loaded_res as AudioStreamWAV).duplicate() as AudioStreamWAV
				wav_copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
				var bytes_per_frame: int = (2 if wav_copy.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav_copy.stereo else 1)
				wav_copy.loop_begin = 0
				wav_copy.loop_end = maxi(1, int(wav_copy.data.size() / maxi(1, bytes_per_frame)))
				bgm_player.stream = wav_copy
			elif loaded_res is AudioStream:
				bgm_player.stream = loaded_res
			_current_bgm_track = want_track
	_sync_bgm_volume_ducking()


func _sync_bgm_volume_ducking() -> void:
	if _has_active_tts_audio and not cs.npc_tts_active:
		_has_active_tts_audio = false
		_sync_npc_voice_ui()
	if bgm_player == null or bgm_player.stream == null:
		return
	if cs.audio_muted or cs.bgm_volume <= 0.01:
		if bgm_player.playing:
			bgm_player.stop()
		return
	var duck_db: float = -10.0 if (_has_active_tts_audio or cs.npc_tts_active) else 0.0
	bgm_player.volume_db = -10.0 + linear_to_db(clampf(cs.bgm_volume, 0.05, 1.0)) + duck_db
	if not bgm_player.playing:
		bgm_player.play()


func _draw_chill_study_ambiance() -> void:
	if chill_ambiance_canvas == null:
		return
	var is_solo: bool = (cs.current_zone == "solo-study-room")
	var is_sanctuary: bool = (cs.current_zone == "challenge-sanctuary")
	if not is_solo and not is_sanctuary and cs.current_zone != "cafe-main":
		return
	var pulse: float = 0.0 if cs.reduce_motion else (0.5 + 0.5 * sin(_chill_time * 1.6))
	var circ: Dictionary = cs.get_active_circadian_state()
	var circ_col: Color = circ.get("color", Color(1.0, 0.90, 0.58, 0.04))
	var ray_col: Color = circ.get("ray_color", Color(1.0, 0.90, 0.58, 0.08))

	# 0. Lớp phủ không khí sinh học dịu mắt theo giờ thật (alpha <= 0.14 để giữ tương phản)
	chill_ambiance_canvas.draw_rect(Rect2(-120.0, -80.0, 1520.0, 900.0), Color(circ_col.r, circ_col.g, circ_col.b, minf(circ_col.a, 0.14)), true)

	# 1. Vệt nắng/ánh trăng xiên qua bàn học / đồng hồ Bình Minh
	var ray_alpha: float = clampf(ray_col.a + (0.025 * pulse if (is_solo or is_sanctuary) else 0.0), 0.02, 0.14)
	var sun_pts := PackedVector2Array([
		Vector2(380, 0),
		Vector2(690, 0),
		Vector2(910, 520),
		Vector2(520, 520),
	])
	chill_ambiance_canvas.draw_colored_polygon(sun_pts, Color(ray_col.r, ray_col.g, ray_col.b, ray_alpha))

	# 2. Quầng đèn bàn ấm quanh chỗ ngồi tập trung + vòng tập trung khi đồng hồ đang chạy
	var desk_center: Vector2 = study_seat_pos + Vector2(0, -14)
	chill_ambiance_canvas.draw_circle(desk_center, 132.0 + 6.0 * pulse, Color(1.0, 0.80, 0.38, 0.11 + 0.03 * pulse))
	chill_ambiance_canvas.draw_circle(desk_center, 74.0 + 3.0 * pulse, Color(1.0, 0.88, 0.56, 0.10))
	if cs.burn_running and is_solo:
		var clk_center: Vector2 = study_seat_pos + Vector2(-68, -22)
		chill_ambiance_canvas.draw_arc(clk_center, 20.0 + 2.5 * pulse, 0.0, TAU, 36, Color(0.16, 0.72, 0.62, 0.34), 2.2)

	# 3. Làn khói ấm bay chậm từ đúng miệng ly nước 24px trên bàn
	if served_drink_sprite != null and is_instance_valid(served_drink_sprite):
		var cup_top: Vector2 = served_drink_sprite.position + Vector2(0, -12)
		for wi in range(3):
			var phase: float = fmod(_chill_time * 0.55 + float(wi) * 0.33, 1.0) if not cs.reduce_motion else (0.25 + float(wi) * 0.25)
			var sway: float = sin(phase * TAU + float(wi)) * 5.0 if not cs.reduce_motion else (float(wi - 1) * 3.0)
			var wy: float = -phase * 26.0
			var wa: float = (1.0 - phase) * 0.36
			chill_ambiance_canvas.draw_circle(cup_top + Vector2(sway, wy), 3.2 + phase * 2.4, Color(1.0, 0.97, 0.90, wa))

	# 4. Hạt nắng bụi vàng lơ lửng dịu mắt trong phòng học
	for di in range(6):
		var dx: float = 470.0 + float(di) * 76.0 + (0.0 if cs.reduce_motion else sin(_chill_time * 0.7 + float(di) * 1.3) * 14.0)
		var dy: float = 170.0 + float((di * 53) % 210) + (0.0 if cs.reduce_motion else cos(_chill_time * 0.5 + float(di)) * 10.0)
		chill_ambiance_canvas.draw_circle(Vector2(dx, dy), 2.2, Color(1.0, 0.93, 0.68, 0.30))


func _make_frame_texture_style(ui_filename: String, margin_h: float = 46.0, margin_v: float = 34.0, fallback_bg: Color = C_HUD) -> StyleBox:
	var path: String = "res://assets/cafe_v2/ui/%s" % ui_filename
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		if tex != null:
			var sbt := StyleBoxTexture.new()
			sbt.texture = tex
			sbt.modulate_color = Color(1.0, 0.94, 0.84, 0.99)
			sbt.texture_margin_left = margin_h
			sbt.texture_margin_right = margin_h
			sbt.texture_margin_top = margin_v
			sbt.texture_margin_bottom = margin_v
			sbt.content_margin_left = margin_h - 2.0
			sbt.content_margin_right = margin_h - 2.0
			sbt.content_margin_top = margin_v - 2.0
			sbt.content_margin_bottom = margin_v - 2.0
			return sbt
	return _make_card_style(fallback_bg, C_BORDER_WARM)


func _make_card_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(2)
	sb.shadow_color = Color(0.18, 0.10, 0.05, 0.22)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _style_btn(btn: Button, primary: bool = false, font_px: int = 17) -> void:
	var bg: Color = C_TEAL if primary else C_HUD_ELEVATED
	var bd: Color = Color(0.04, 0.26, 0.22) if primary else C_BORDER_SUBTLE
	var fg: Color = Color(0.99, 0.97, 0.93) if primary else C_HUD_TEXT
	var sb_n: StyleBoxFlat = _make_card_style(bg, bd)
	sb_n.border_width_left = 2
	sb_n.border_width_top = 2
	sb_n.border_width_right = 2
	sb_n.border_width_bottom = 4
	sb_n.content_margin_left = 10
	sb_n.content_margin_right = 10
	sb_n.content_margin_top = 7
	sb_n.content_margin_bottom = 7
	var sb_h: StyleBoxFlat = _make_card_style(bg.lightened(0.06), bd)
	sb_h.border_width_left = 2
	sb_h.border_width_top = 2
	sb_h.border_width_right = 2
	sb_h.border_width_bottom = 4
	sb_h.content_margin_left = 10
	sb_h.content_margin_right = 10
	sb_h.content_margin_top = 7
	sb_h.content_margin_bottom = 7
	var sb_p: StyleBoxFlat = _make_card_style(bg.darkened(0.08), bd)
	sb_p.border_width_left = 2
	sb_p.border_width_top = 3
	sb_p.border_width_right = 2
	sb_p.border_width_bottom = 2
	sb_p.content_margin_left = 10
	sb_p.content_margin_right = 10
	sb_p.content_margin_top = 8
	sb_p.content_margin_bottom = 6
	var sb_d: StyleBoxFlat = _make_card_style(Color(0.84, 0.78, 0.68, 0.96), Color(0.55, 0.44, 0.34))
	sb_d.border_width_left = 2
	sb_d.border_width_top = 2
	sb_d.border_width_right = 2
	sb_d.border_width_bottom = 2
	sb_d.content_margin_left = 10
	sb_d.content_margin_right = 10
	sb_d.content_margin_top = 7
	sb_d.content_margin_bottom = 7
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(0.30, 0.22, 0.15))
	btn.add_theme_font_size_override("font_size", font_px)


func _style_wrong_btn(btn: Button, font_px: int = 16) -> void:
	var sb_w: StyleBoxFlat = _make_card_style(C_CORAL, Color(0.55, 0.14, 0.18))
	sb_w.border_width_left = 2
	sb_w.border_width_top = 2
	sb_w.border_width_right = 2
	sb_w.border_width_bottom = 3
	sb_w.content_margin_left = 10
	sb_w.content_margin_right = 10
	sb_w.content_margin_top = 6
	sb_w.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", sb_w)
	btn.add_theme_stylebox_override("hover", sb_w)
	btn.add_theme_stylebox_override("pressed", sb_w)
	btn.add_theme_stylebox_override("disabled", sb_w)
	btn.add_theme_color_override("font_color", Color(0.99, 0.97, 0.95))
	btn.add_theme_color_override("font_hover_color", Color(0.99, 0.97, 0.95))
	btn.add_theme_color_override("font_pressed_color", Color(0.99, 0.97, 0.95))
	btn.add_theme_color_override("font_disabled_color", Color(0.99, 0.97, 0.95))
	btn.add_theme_font_size_override("font_size", font_px)


func _style_paper_btn(btn: Button, font_px: int = 16) -> void:
	var sb_n: StyleBoxFlat = _make_card_style(C_CARD, C_OUTLINE)
	sb_n.content_margin_left = 14
	sb_n.content_margin_right = 14
	sb_n.content_margin_top = 10
	sb_n.content_margin_bottom = 10
	var sb_h: StyleBoxFlat = _make_card_style(C_TEAL_SOFT, C_TEAL)
	sb_h.content_margin_left = 14
	sb_h.content_margin_right = 14
	sb_h.content_margin_top = 10
	sb_h.content_margin_bottom = 10
	var sb_p: StyleBoxFlat = _make_card_style(C_SUNRISE_SOFT, C_SUNRISE)
	sb_p.content_margin_left = 14
	sb_p.content_margin_right = 14
	sb_p.content_margin_top = 10
	sb_p.content_margin_bottom = 10
	var sb_d: StyleBoxFlat = _make_card_style(Color(0.92, 0.89, 0.83, 1.0), C_OUTLINE)
	sb_d.content_margin_left = 14
	sb_d.content_margin_right = 14
	sb_d.content_margin_top = 10
	sb_d.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_color_override("font_color", C_INK)
	btn.add_theme_color_override("font_hover_color", C_INK)
	btn.add_theme_color_override("font_pressed_color", C_INK)
	btn.add_theme_color_override("font_focus_color", C_INK)
	btn.add_theme_color_override("font_disabled_color", C_INK)
	btn.add_theme_font_size_override("font_size", font_px)


func _style_paper_input(le: LineEdit) -> void:
	var sb_n: StyleBoxFlat = _make_card_style(C_CARD, C_OUTLINE)
	sb_n.content_margin_left = 12
	sb_n.content_margin_right = 12
	sb_n.content_margin_top = 8
	sb_n.content_margin_bottom = 8
	var sb_f: StyleBoxFlat = _make_card_style(C_CARD, C_TEAL)
	sb_f.content_margin_left = 12
	sb_f.content_margin_right = 12
	sb_f.content_margin_top = 8
	sb_f.content_margin_bottom = 8
	le.add_theme_stylebox_override("normal", sb_n)
	le.add_theme_stylebox_override("focus", sb_f)
	le.add_theme_color_override("font_color", C_INK)
	le.add_theme_color_override("font_placeholder_color", C_INK_MUTED)
	le.add_theme_color_override("caret_color", C_TEAL)


func _load_hero_portrait_icon(slug: String) -> Texture2D:
	var frame0_path: String = "res://assets/cafe_v2/characters/%s/idle-0.png" % slug
	if ResourceLoader.exists(frame0_path):
		var frame_tex: Texture2D = load(frame0_path)
		if frame_tex != null:
			return frame_tex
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
	# 1A. Pill Phòng Học nhỏ gọn góc Trái Trên (thay cho thanh dài choán chỗ màn hình)
	var top_bar := PanelContainer.new()
	top_nav_bar = top_bar
	top_bar.anchor_left = 0.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_right = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 12
	top_bar.offset_top = 10
	top_bar.offset_right = 238
	top_bar.offset_bottom = 56
	var pill_style: StyleBoxFlat = _make_card_style(C_HUD, C_BORDER_SUBTLE)
	pill_style.content_margin_left = 6
	pill_style.content_margin_right = 6
	pill_style.content_margin_top = 4
	pill_style.content_margin_bottom = 4
	top_bar.add_theme_stylebox_override("panel", pill_style)
	hud_layer.add_child(top_bar)

	btn_lobby_channel = Button.new()
	btn_lobby_channel.text = "Sảnh Chờ · #01 (1/24)"
	btn_lobby_channel.custom_minimum_size = Vector2(196, 36)
	_style_btn(btn_lobby_channel, true, 13)
	btn_lobby_channel.pressed.connect(func() -> void:
		_close_all_modals()
		_draft_lobby_hero = cs.hero_id
		_draft_lobby_channel = cs.current_channel_id
		_refresh_lobby_selection_label()
		lobby_modal.visible = true
	)
	top_bar.add_child(btn_lobby_channel)

	# Giữ lbl_stats ẩn để tương thích đồng bộ text, hiển thị qua Stardew Status Card góc Phải Trên
	lbl_stats = Label.new()
	lbl_stats.visible = false
	hud_layer.add_child(lbl_stats)

	# 1B. Thẻ Trạng Thái Kiểu Stardew Góc Phải Trên (Môn/Khối + Đồng hồ đếm + Nút Nghỉ/Cài đặt + Xu)
	stardew_hud_panel = PanelContainer.new()
	stardew_hud_panel.anchor_left = 1.0
	stardew_hud_panel.anchor_right = 1.0
	stardew_hud_panel.anchor_top = 0.0
	stardew_hud_panel.anchor_bottom = 0.0
	stardew_hud_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stardew_hud_panel.offset_left = -280
	stardew_hud_panel.offset_right = -12
	stardew_hud_panel.offset_top = 10
	stardew_hud_panel.offset_bottom = 132
	var sw_style := StyleBoxFlat.new()
	sw_style.bg_color = Color(0.953, 0.875, 0.714, 0.96) # #F3DFB6 warm Stardew parchment
	sw_style.border_color = Color(0.545, 0.341, 0.165, 1.0) # #8B572A carved wood border
	sw_style.border_width_left = 3
	sw_style.border_width_top = 3
	sw_style.border_width_right = 3
	sw_style.border_width_bottom = 5
	sw_style.set_corner_radius_all(2)
	sw_style.content_margin_left = 10
	sw_style.content_margin_right = 10
	sw_style.content_margin_top = 8
	sw_style.content_margin_bottom = 8
	stardew_hud_panel.add_theme_stylebox_override("panel", sw_style)
	hud_layer.add_child(stardew_hud_panel)

	var sw_vb := VBoxContainer.new()
	sw_vb.add_theme_constant_override("separation", 5)
	stardew_hud_panel.add_child(sw_vb)

	var sw_row1 := HBoxContainer.new()
	sw_row1.add_theme_constant_override("separation", 6)
	sw_vb.add_child(sw_row1)

	lbl_stardew_day_subj = Label.new()
	lbl_stardew_day_subj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_stardew_day_subj.clip_text = true
	lbl_stardew_day_subj.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_stardew_day_subj.add_theme_color_override("font_color", Color(0.16, 0.10, 0.05))
	lbl_stardew_day_subj.add_theme_font_size_override("font_size", 14)
	lbl_stardew_day_subj.text = "Lớp 12 · Toán"
	sw_row1.add_child(lbl_stardew_day_subj)

	var btn_sw_quest := Button.new()
	btn_sw_quest.custom_minimum_size = Vector2(30, 26)
	btn_sw_quest.text = "!"
	_style_btn(btn_sw_quest, true, 14)
	btn_sw_quest.pressed.connect(func() -> void:
		_open_daily_quest_modal()
	)
	sw_row1.add_child(btn_sw_quest)

	btn_stardew_chill_bgm = Button.new()
	btn_stardew_chill_bgm.custom_minimum_size = Vector2(54, 26)
	btn_stardew_chill_bgm.text = "Im" if cs.audio_muted else "Nhạc"
	_style_btn(btn_stardew_chill_bgm, not cs.audio_muted, 12)
	btn_stardew_chill_bgm.pressed.connect(func() -> void:
		var now_playing: bool = cs.toggle_chill_bgm()
		_sync_zone_bgm()
		_refresh_hud_labels()
		show_toast("Đã bật nhạc Lo-Fi phòng học." if now_playing else "Đã chuyển sang yên tĩnh.")
	)
	sw_row1.add_child(btn_stardew_chill_bgm)

	btn_stardew_solo_cfg = Button.new()
	btn_stardew_solo_cfg.custom_minimum_size = Vector2(34, 26)
	btn_stardew_solo_cfg.text = "Cài"
	_style_btn(btn_stardew_solo_cfg, false, 12)
	btn_stardew_solo_cfg.pressed.connect(func() -> void:
		if cs.current_zone != "solo-study-room":
			switch_zone("solo-study-room")
		if focus_room_panel != null:
			focus_room_panel.visible = not focus_room_panel.visible
			if focus_room_panel.visible:
				_refresh_solo_mode_controls()
	)
	sw_row1.add_child(btn_stardew_solo_cfg)

	var sw_row2 := HBoxContainer.new()
	sw_row2.add_theme_constant_override("separation", 6)
	sw_vb.add_child(sw_row2)

	_focus_clock_dial = Control.new()
	_focus_clock_dial.custom_minimum_size = Vector2(28, 28)
	_focus_clock_dial.size = Vector2(28, 28)
	_focus_clock_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_focus_clock_dial.tooltip_text = "Đồng hồ phiên học"
	_focus_clock_dial.draw.connect(_draw_focus_clock_dial)
	sw_row2.add_child(_focus_clock_dial)

	lbl_stardew_clock = Label.new()
	lbl_stardew_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_stardew_clock.add_theme_color_override("font_color", Color(0.07, 0.42, 0.44))
	lbl_stardew_clock.add_theme_font_size_override("font_size", 17)
	lbl_stardew_clock.text = "25:00 · Sẵn sàng"
	sw_row2.add_child(lbl_stardew_clock)

	btn_stardew_pause = Button.new()
	btn_stardew_pause.custom_minimum_size = Vector2(62, 28)
	btn_stardew_pause.text = "Dừng"
	_style_btn(btn_stardew_pause, false, 12)
	btn_stardew_pause.pressed.connect(func() -> void:
		_request_break_or_pause_with_npc_check("pause")
	)
	sw_row2.add_child(btn_stardew_pause)

	var sw_coin_tray := PanelContainer.new()
	var tray_sb := StyleBoxFlat.new()
	tray_sb.bg_color = Color(1.0, 0.965, 0.875, 1.0)
	tray_sb.border_color = Color(0.75, 0.56, 0.25, 0.8)
	tray_sb.set_border_width_all(2)
	tray_sb.set_corner_radius_all(2)
	tray_sb.content_margin_left = 8
	tray_sb.content_margin_right = 8
	tray_sb.content_margin_top = 3
	tray_sb.content_margin_bottom = 3
	sw_coin_tray.add_theme_stylebox_override("panel", tray_sb)
	sw_vb.add_child(sw_coin_tray)

	lbl_stardew_coins = Label.new()
	lbl_stardew_coins.add_theme_color_override("font_color", Color(0.55, 0.28, 0.04))
	lbl_stardew_coins.add_theme_font_size_override("font_size", 14)
	lbl_stardew_coins.text = "20 Xu · Chuỗi 0 ngày"
	sw_coin_tray.add_child(lbl_stardew_coins)

	# 1C. Hotbar Đáy Gọn (kiểu thanh công cụ đáy của Stardew Valley)
	bottom_hotbar = PanelContainer.new()
	bottom_hotbar.anchor_left = 0.5
	bottom_hotbar.anchor_right = 0.5
	bottom_hotbar.anchor_top = 1.0
	bottom_hotbar.anchor_bottom = 1.0
	bottom_hotbar.offset_left = -450
	bottom_hotbar.offset_right = 450
	bottom_hotbar.offset_top = -56
	bottom_hotbar.offset_bottom = -8
	var hb_style: StyleBoxFlat = _make_card_style(C_HUD, C_BORDER_WARM)
	hb_style.content_margin_left = 8
	hb_style.content_margin_right = 8
	hb_style.content_margin_top = 5
	hb_style.content_margin_bottom = 5
	bottom_hotbar.add_theme_stylebox_override("panel", hb_style)
	hud_layer.add_child(bottom_hotbar)

	var hot_row := HBoxContainer.new()
	hot_row.add_theme_constant_override("separation", 6)
	bottom_hotbar.add_child(hot_row)

	var short_zone_labels: Dictionary = {
		"cafe-main": "Sảnh",
		"challenge-sanctuary": "Bình Minh",
		"solo-study-room": "Tự Học",
		"group-study-room": "Đấu 1v1",
		"boss-arena": "Sân Boss",
	}
	_zone_nav_buttons.clear()
	for z_key in ["cafe-main", "challenge-sanctuary", "solo-study-room", "group-study-room", "boss-arena"]:
		var zb := Button.new()
		zb.text = str(short_zone_labels[z_key])
		zb.custom_minimum_size = Vector2(76, 36)
		_style_btn(zb, z_key == cs.current_zone, 14)
		var captured_zone: String = z_key
		zb.pressed.connect(func() -> void:
			_close_all_modals()
			switch_zone(captured_zone)
		)
		hot_row.add_child(zb)
		_zone_nav_buttons[z_key] = zb

	var btn_open_mentors := Button.new()
	btn_open_mentors.text = "Cố Vấn"
	btn_open_mentors.custom_minimum_size = Vector2(88, 36)
	_style_btn(btn_open_mentors, false, 14)
	btn_open_mentors.pressed.connect(func() -> void:
		open_mentor_by_subject(cs.burn_subject)
	)
	hot_row.add_child(btn_open_mentors)

	btn_quick_shop = Button.new()
	btn_quick_shop.text = "Quầy Nước"
	btn_quick_shop.custom_minimum_size = Vector2(138, 36)
	_style_btn(btn_quick_shop, true, 14)
	btn_quick_shop.pressed.connect(_open_menu_modal)
	hot_row.add_child(btn_quick_shop)

	btn_friend_room = Button.new()
	btn_friend_room.text = "Mời Bạn"
	btn_friend_room.custom_minimum_size = Vector2(96, 36)
	_style_btn(btn_friend_room, false, 14)
	btn_friend_room.pressed.connect(open_room_cache_modal)
	hot_row.add_child(btn_friend_room)

	btn_mic = Button.new()
	btn_mic.text = "Mic: Tắt"
	btn_mic.custom_minimum_size = Vector2(82, 36)
	_style_btn(btn_mic, false, 14)
	btn_mic.pressed.connect(func() -> void:
		cs.request_or_toggle_mic()
	)
	hot_row.add_child(btn_mic)

	# 2. Floating Joystick + Thanh Chat Sảnh Quán gọn sạch + Nút Ngữ Cảnh lớn góc phải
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
	btn_action.offset_left = -268
	btn_action.offset_top = -114
	btn_action.offset_right = -14
	btn_action.offset_bottom = -64
	_style_btn(btn_action, true, 16)
	btn_action.pressed.connect(_trigger_context_action)
	hud_layer.add_child(btn_action)

	# 3. Bảng Đồng Hồ Pixel Tập Trung & Bảng Thách Đấu Nhóm & Hộp thoại nhắc Nghỉ/Tạm dừng
	_build_focus_room_pixel_clock_panel()
	_build_group_challenge_hud()
	_build_break_penalty_modal()
	_build_daily_quest_modal()

	# 4. Các hộp thoại chữ lớn rõ nét + Thanh Chiến Đấu Boss Trực Tiếp Trên Bản Đồ (T139)
	_build_menu_order_modal()
	_build_npc_dialogue_modal()
	_build_raid_party_lobby_modal()
	_build_live_onmap_boss_battle_hud()
	_build_diagnostic_quiz_modal()
	_build_victory_banner_modal()
	_build_exam_solution_review_modal()
	_build_peer_social_modal()
	_build_room_and_cache_modal()
	_build_startup_lobby_modal()

	# 5. Toast thông báo dạng dải mảnh sát mép trên (không bao giờ che tiêu đề bảng thiết lập Solo!)
	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.anchor_left = 0.22
	toast_panel.anchor_right = 0.78
	toast_panel.anchor_top = 0.012
	toast_panel.anchor_bottom = 0.086
	toast_panel.add_theme_stylebox_override("panel", _make_card_style(C_TEAL, C_BORDER_WARM))
	toast_label = Label.new()
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color(0.99, 0.97, 0.93))
	toast_panel.add_child(toast_label)
	hud_layer.add_child(toast_panel)


func _build_bottom_chat_bar() -> void:
	chat_bar = PanelContainer.new()
	chat_bar.anchor_left = 0.22
	chat_bar.anchor_right = 0.72
	chat_bar.anchor_top = 1.0
	chat_bar.anchor_bottom = 1.0
	chat_bar.offset_top = -114
	chat_bar.offset_bottom = -64
	chat_bar.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_SUBTLE))
	hud_layer.add_child(chat_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	chat_bar.add_child(hb)

	input_cafe_chat = LineEdit.new()
	input_cafe_chat.placeholder_text = "Nhắn trao đổi bài tập cùng các bạn trong quán..."
	input_cafe_chat.max_length = 90
	input_cafe_chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_cafe_chat.add_theme_font_size_override("font_size", 17)
	_style_paper_input(input_cafe_chat)
	input_cafe_chat.text_submitted.connect(func(_txt: String) -> void:
		_submit_cafe_chat()
	)
	hb.add_child(input_cafe_chat)

	btn_send_chat = Button.new()
	btn_send_chat.text = "Gửi Chat"
	_style_btn(btn_send_chat, true, 17)
	btn_send_chat.pressed.connect(_submit_cafe_chat)
	hb.add_child(btn_send_chat)


func _submit_cafe_chat() -> void:
	if input_cafe_chat == null:
		return
	if cs.is_chat_locked_by_focus():
		show_toast("Đang trong ca tập trung — khung chat mở lại khi tạm nghỉ hoặc chốt ca.")
		return
	var txt: String = input_cafe_chat.text.strip_edges()
	if txt.is_empty():
		return
	input_cafe_chat.text = ""
	_play_cafe_audio("sfx/sfx_chat_pop.wav", sfx_fx_player)
	cs.send_cafe_chat(txt)


func _build_focus_room_pixel_clock_panel() -> void:
	# Bảng điều khiển PHÒNG SOLO 1 MÌNH: Tone Cafe Gỗ Ấm thống nhất, chừa margin rộng chống cắt chữ & nút >= 48px
	focus_room_panel = PanelContainer.new()
	focus_room_panel.visible = false
	focus_room_panel.anchor_left = 0.02
	focus_room_panel.anchor_right = 0.375
	focus_room_panel.anchor_top = 0.11
	focus_room_panel.anchor_bottom = 0.68
	var solo_style: StyleBoxFlat = _make_card_style(C_HUD, C_BORDER_WARM)
	solo_style.content_margin_left = 18
	solo_style.content_margin_right = 18
	solo_style.content_margin_top = 14
	solo_style.content_margin_bottom = 14
	focus_room_panel.add_theme_stylebox_override("panel", solo_style)
	hud_layer.add_child(focus_room_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	focus_room_panel.add_child(vb)

	var title := Label.new()
	title.text = "GÓC HỌC TẬP RIÊNG · YÊN TĨNH"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", C_SUNRISE)
	vb.add_child(title)

	# Chọn 1 trong 2 phương pháp học khoa học: Học Ngắt Quãng vs Học Chuyên Sâu
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	vb.add_child(mode_row)

	_btn_solo_spaced = Button.new()
	_btn_solo_spaced.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_solo_spaced.custom_minimum_size = Vector2(0, 48)
	_btn_solo_spaced.text = "Ngắt quãng 25p"
	_style_btn(_btn_solo_spaced, true, 15)
	_btn_solo_spaced.pressed.connect(func() -> void:
		cs.set_solo_study_mode("spaced_pomodoro")
		_refresh_solo_mode_controls()
	)
	mode_row.add_child(_btn_solo_spaced)

	_btn_solo_deep = Button.new()
	_btn_solo_deep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_solo_deep.custom_minimum_size = Vector2(0, 48)
	_btn_solo_deep.text = "Chuyên sâu 45–90p"
	_style_btn(_btn_solo_deep, false, 15)
	_btn_solo_deep.pressed.connect(func() -> void:
		cs.set_solo_study_mode("deep_work")
		_refresh_solo_mode_controls()
	)
	mode_row.add_child(_btn_solo_deep)

	# Hàng hiển thị Đồng hồ Pixel + Số đếm ngược 32px cực rõ
	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 14)
	vb.add_child(clock_row)

	var clock_box := PanelContainer.new()
	clock_box.custom_minimum_size = Vector2(96, 88)
	clock_box.add_theme_stylebox_override("panel", _make_card_style(C_HUD_ELEVATED, C_TEAL_BRIGHT))
	clock_row.add_child(clock_box)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(76, 72)
	clock_box.add_child(holder)

	hud_pixel_clock_sprite = AnimatedSprite2D.new()
	hud_pixel_clock_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud_pixel_clock_sprite.position = Vector2(38, 36)
	hud_pixel_clock_sprite.scale = Vector2(0.92, 0.92)
	holder.add_child(hud_pixel_clock_sprite)

	var timer_col := VBoxContainer.new()
	timer_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock_row.add_child(timer_col)

	lbl_focus_big_timer = Label.new()
	lbl_focus_big_timer.text = "25:00"
	lbl_focus_big_timer.add_theme_font_size_override("font_size", 32)
	lbl_focus_big_timer.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	timer_col.add_child(lbl_focus_big_timer)

	lbl_focus_step_guide = Label.new()
	lbl_focus_step_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_focus_step_guide.add_theme_font_size_override("font_size", 14)
	lbl_focus_step_guide.add_theme_color_override("font_color", C_HUD_TEXT)
	timer_col.add_child(lbl_focus_step_guide)

	# Môn đang học đồng bộ 1 nguồn với góc trên phải (chỉ mở lưới chọn khi bấm "Đổi môn")
	var subj_bar := HBoxContainer.new()
	subj_bar.add_theme_constant_override("separation", 8)
	vb.add_child(subj_bar)

	_lbl_solo_active_subj = Label.new()
	_lbl_solo_active_subj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_solo_active_subj.add_theme_font_size_override("font_size", 15)
	_lbl_solo_active_subj.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	var solo_mtx_badge: String = cs.get_active_matrix_badge_for_subject(cs.burn_subject)
	_lbl_solo_active_subj.text = (
		"Môn đang học: %s · Ma trận: %s" % [CafeStateModel.subject_label_vi(cs.burn_subject), solo_mtx_badge]
		if not solo_mtx_badge.is_empty()
		else "Môn đang học: %s" % CafeStateModel.subject_label_vi(cs.burn_subject)
	)
	subj_bar.add_child(_lbl_solo_active_subj)

	_btn_solo_toggle_subj = Button.new()
	_btn_solo_toggle_subj.custom_minimum_size = Vector2(88, 34)
	_btn_solo_toggle_subj.text = "Đổi môn"
	_style_btn(_btn_solo_toggle_subj, false, 13)
	_btn_solo_toggle_subj.pressed.connect(func() -> void:
		if _solo_subj_picker_row != null:
			_solo_subj_picker_row.visible = not _solo_subj_picker_row.visible
			_btn_solo_toggle_subj.text = "Thu gọn" if _solo_subj_picker_row.visible else "Đổi môn"
	)
	subj_bar.add_child(_btn_solo_toggle_subj)

	_solo_subj_picker_row = GridContainer.new()
	_solo_subj_picker_row.visible = false
	_solo_subj_picker_row.columns = 4
	_solo_subj_picker_row.add_theme_constant_override("h_separation", 5)
	_solo_subj_picker_row.add_theme_constant_override("v_separation", 4)
	vb.add_child(_solo_subj_picker_row)

	_solo_subj_buttons.clear()
	for scode in CafeStateModel.CORE_9_BOSS_SUBJECTS:
		var sb := Button.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 32)
		sb.clip_text = true
		sb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sb.text = CafeStateModel.subject_label_vi(scode)
		_style_btn(sb, scode == cs.burn_subject, 12)
		var captured_s: String = scode
		sb.pressed.connect(func() -> void:
			cs.burn_subject = captured_s
			var t_list: Array = CafeStateModel.DEEP_WORK_TOPICS_BY_SUBJECT.get(captured_s, [])
			if not t_list.is_empty():
				cs.deep_focus_topic_id = str(t_list[0]["id"])
			_solo_subj_picker_row.visible = false
			if _btn_solo_toggle_subj != null:
				_btn_solo_toggle_subj.text = "Đổi môn"
			_refresh_solo_mode_controls()
			_refresh_hud_labels()
			if cs.current_zone == "solo-study-room":
				_spawn_focus_room_subject_mentor()
			_fetch_online_quiz_questions(captured_s)
		)
		_solo_subj_picker_row.add_child(sb)
		_solo_subj_buttons[scode] = sb

	_solo_deep_topic_row = HBoxContainer.new()
	_solo_deep_topic_row.add_theme_constant_override("separation", 5)
	vb.add_child(_solo_deep_topic_row)

	# Khung điều khiển Chế độ 1: HỌC NGẮT QUÃNG linh hoạt (15/3 · 25/5 · 30/5 · 50/10)
	_solo_spaced_dur_row = HBoxContainer.new()
	_solo_spaced_dur_row.add_theme_constant_override("separation", 6)
	vb.add_child(_solo_spaced_dur_row)

	for pair in [[15, 3], [25, 5], [30, 5], [50, 10]]:
		var p_work: int = int(pair[0])
		var p_brk: int = int(pair[1])
		var b_pomo := Button.new()
		b_pomo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_pomo.custom_minimum_size = Vector2(0, 44)
		b_pomo.text = "%d/%dp" % [p_work, p_brk]
		_style_btn(b_pomo, p_work == 25, 14)
		b_pomo.pressed.connect(func() -> void:
			cs.pomodoro_break_minutes = p_brk
			start_solo_focus_from_ui(p_work, "spaced_pomodoro")
		)
		_solo_spaced_dur_row.add_child(b_pomo)

	var b_pomo_break := Button.new()
	b_pomo_break.custom_minimum_size = Vector2(78, 44)
	b_pomo_break.text = "Nghỉ"
	_style_btn(b_pomo_break, false, 14)
	b_pomo_break.pressed.connect(func() -> void:
		_request_break_or_pause_with_npc_check("break_5m")
	)
	_solo_spaced_dur_row.add_child(b_pomo_break)

	# Khung điều khiển Chế độ 2: HỌC CHUYÊN SÂU (45p / 60p / 90p / 120p) + kiểm tra đột xuất ngẫu nhiên
	_solo_deep_box = VBoxContainer.new()
	_solo_deep_box.visible = false
	_solo_deep_box.add_theme_constant_override("separation", 6)
	vb.add_child(_solo_deep_box)

	var deep_dur_row := HBoxContainer.new()
	deep_dur_row.add_theme_constant_override("separation", 6)
	_solo_deep_box.add_child(deep_dur_row)
	for d_mins in [45, 60, 90, 120]:
		var db := Button.new()
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.custom_minimum_size = Vector2(0, 44)
		db.text = "%dp" % d_mins
		_style_btn(db, d_mins == 60, 14)
		var dm_cap: int = d_mins
		db.pressed.connect(func() -> void:
			start_solo_focus_from_ui(dm_cap, "deep_work")
		)
		deep_dur_row.add_child(db)

	var btn_story_linh := Button.new()
	btn_story_linh.custom_minimum_size = Vector2(0, 38)
	btn_story_linh.text = "Mời bạn hỏi bài nhanh"
	_style_paper_btn(btn_story_linh, 13)
	btn_story_linh.pressed.connect(func() -> void:
		_pending_break_reason = "break_5m"
		for npc in spawned_npcs:
			if is_instance_valid(npc) and npc.has_method("approach_player_for_check"):
				npc.call(
					"approach_player_for_check",
					player.global_position + Vector2(72, 10),
					"Thấy bạn đang cày %s — thử nhanh 1 câu nhé!" % CafeStateModel.subject_label_vi(cs.burn_subject),
					false
				)
				break
		_present_break_penalty_dialog()
	)
	_solo_deep_box.add_child(btn_story_linh)

	# Bước 3: Tạm dừng hoặc Sinh Đề Mới (Gemini AI / Đa Chuyên Đề) nhận Xu
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	vb.add_child(act_row)

	var btn_pause := Button.new()
	btn_pause.custom_minimum_size = Vector2(110, 48)
	btn_pause.text = "Tạm dừng"
	_style_btn(btn_pause, false, 15)
	btn_pause.pressed.connect(func() -> void:
		_request_break_or_pause_with_npc_check("pause")
	)
	act_row.add_child(btn_pause)

	btn_focus_finish_quiz = Button.new()
	btn_focus_finish_quiz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_focus_finish_quiz.custom_minimum_size = Vector2(0, 48)
	btn_focus_finish_quiz.text = "Chốt ca 3 câu"
	_style_btn(btn_focus_finish_quiz, true, 15)
	btn_focus_finish_quiz.pressed.connect(func() -> void:
		open_diagnostic_quiz_session("focus_check", cs.burn_subject)
	)
	act_row.add_child(btn_focus_finish_quiz)


func _refresh_solo_mode_controls() -> void:
	var is_spaced: bool = (cs.solo_study_mode == "spaced_pomodoro")
	if _btn_solo_spaced != null:
		_style_btn(_btn_solo_spaced, is_spaced, 15)
	if _btn_solo_deep != null:
		_style_btn(_btn_solo_deep, not is_spaced, 15)
	if _solo_spaced_dur_row != null:
		_solo_spaced_dur_row.visible = is_spaced
	if _solo_deep_box != null:
		_solo_deep_box.visible = not is_spaced
	if _lbl_solo_active_subj != null:
		var solo_mtx_badge2: String = cs.get_active_matrix_badge_for_subject(cs.burn_subject)
		_lbl_solo_active_subj.text = (
			"Môn đang học: %s · Ma trận: %s" % [CafeStateModel.subject_label_vi(cs.burn_subject), solo_mtx_badge2]
			if not solo_mtx_badge2.is_empty()
			else "Môn đang học: %s" % CafeStateModel.subject_label_vi(cs.burn_subject)
		)
	for s_key in _solo_subj_buttons.keys():
		var sb_ref: Button = _solo_subj_buttons[s_key] as Button
		if sb_ref != null:
			_style_btn(sb_ref, str(s_key) == cs.burn_subject, 12)
	if _solo_deep_topic_row != null:
		for ch in _solo_deep_topic_row.get_children():
			ch.queue_free()
		var topics_arr: Array = CafeStateModel.DEEP_WORK_TOPICS_BY_SUBJECT.get(cs.burn_subject, [])
		for t_item in topics_arr.slice(0, 3):
			var tid: String = str(t_item["id"])
			var tb := Button.new()
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.clip_text = true
			tb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			tb.text = str(t_item["label"])
			_style_btn(tb, tid == cs.deep_focus_topic_id, 13)
			tb.pressed.connect(func() -> void:
				cs.deep_focus_topic_id = tid
				_refresh_solo_mode_controls()
				_fetch_online_quiz_questions(cs.burn_subject)
			)
			_solo_deep_topic_row.add_child(tb)
	_on_burn_clock_ticked(cs.burn_remaining_seconds, cs.burn_running, cs.burn_completed_unclaimed)


func _build_startup_lobby_modal() -> void:
	lobby_modal = PanelContainer.new()
	lobby_modal.visible = false
	lobby_modal.anchor_left = 0.07
	lobby_modal.anchor_right = 0.93
	lobby_modal.anchor_top = 0.09
	lobby_modal.anchor_bottom = 0.92
	lobby_modal.add_theme_stylebox_override("panel", _make_card_style(C_NIGHT, C_BORDER_WARM))
	hud_layer.add_child(lobby_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	lobby_modal.add_child(vb)

	var title := Label.new()
	title.text = "SẢNH CHỜ MINDCLOCK — CHỌN NHÂN VẬT & KÊNH HỌC NHÓM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", C_SUNRISE)
	vb.add_child(title)

	lbl_lobby_selected = Label.new()
	lbl_lobby_selected.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_lobby_selected.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	lbl_lobby_selected.add_theme_font_size_override("font_size", 17)
	vb.add_child(lbl_lobby_selected)

	var ch_row := HBoxContainer.new()
	ch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ch_row.add_theme_constant_override("separation", 10)
	vb.add_child(ch_row)
	for ch in CafeStateModel.WORLD_CHANNELS:
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(310, 58)
		cb.text = "%s\n%s" % [str(ch["label"]), str(ch["desc"])]
		_style_btn(cb, str(ch["id"]) == "channel_01", 16)
		var cid: String = str(ch["id"])
		cb.pressed.connect(func() -> void:
			_draft_lobby_channel = cid
			_refresh_lobby_selection_label()
		)
		ch_row.add_child(cb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for h in CafeStateModel.HERO_ROSTER:
		var hid: String = str(h["id"])
		var hname: String = str(h["name"])
		var subj_vi: String = CafeStateModel.subject_label_vi(str(h["subject"]))
		var hb := Button.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.custom_minimum_size = Vector2(280, 64)
		hb.text = "%s · %s (%s)" % [hname, str(h["role"]), subj_vi]
		var portrait: Texture2D = _load_hero_portrait_icon(hid)
		if portrait != null:
			hb.icon = portrait
			hb.expand_icon = true
		_style_btn(hb, hid == _draft_lobby_hero, 16)
		hb.pressed.connect(func() -> void:
			_draft_lobby_hero = hid
			_refresh_lobby_selection_label()
		)
		grid.add_child(hb)

	var enter_row := HBoxContainer.new()
	enter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enter_row.add_theme_constant_override("separation", 12)
	vb.add_child(enter_row)

	input_lobby_room_code = LineEdit.new()
	input_lobby_room_code.placeholder_text = "Có Mã Phòng bạn bè? Nhập ở đây (VD: MC-8899)"
	input_lobby_room_code.custom_minimum_size = Vector2(360, 50)
	input_lobby_room_code.add_theme_font_size_override("font_size", 16)
	enter_row.add_child(input_lobby_room_code)

	var btn_enter := Button.new()
	btn_enter.custom_minimum_size = Vector2(380, 54)
	btn_enter.text = "VÀO KHÔNG GIAN HỌC TẬP NGAY"
	_style_btn(btn_enter, true, 19)
	btn_enter.pressed.connect(func() -> void:
		var custom_rc: String = input_lobby_room_code.text.strip_edges() if input_lobby_room_code != null else ""
		if not custom_rc.is_empty():
			var norm_r: Dictionary = CafeStateModel.normalize_room_code_to_channel(custom_rc)
			if not str(norm_r.get("channel_id", "")).is_empty():
				enter_cafe_from_lobby(_draft_lobby_hero, str(norm_r["channel_id"]))
				return
		enter_cafe_from_lobby(_draft_lobby_hero, _draft_lobby_channel)
	)
	enter_row.add_child(btn_enter)


func _build_room_and_cache_modal() -> void:
	room_cache_modal = PanelContainer.new()
	room_cache_modal.visible = false
	room_cache_modal.anchor_left = 0.13
	room_cache_modal.anchor_right = 0.87
	room_cache_modal.anchor_top = 0.12
	room_cache_modal.anchor_bottom = 0.88
	room_cache_modal.add_theme_stylebox_override("panel", _make_card_style(C_NIGHT, C_BORDER_WARM))
	hud_layer.add_child(room_cache_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	room_cache_modal.add_child(vb)

	var hdr_row := HBoxContainer.new()
	vb.add_child(hdr_row)

	var title := Label.new()
	title.text = "MỜI BẠN BÈ & LÀM MỚI PHÒNG"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", C_SUNRISE)
	hdr_row.add_child(title)

	var close_rc := Button.new()
	close_rc.text = "Đóng"
	_style_btn(close_rc, false, 16)
	close_rc.pressed.connect(_close_all_modals)
	hdr_row.add_child(close_rc)

	var info_card := PanelContainer.new()
	info_card.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_TEAL_BRIGHT))
	vb.add_child(info_card)

	lbl_room_cache_info = Label.new()
	lbl_room_cache_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_room_cache_info.add_theme_font_size_override("font_size", 17)
	lbl_room_cache_info.add_theme_color_override("font_color", C_HUD_TEXT)
	info_card.add_child(lbl_room_cache_info)

	# 1. Tạo & Sao chép Mã Phòng Bạn Bè để bạn vào đúng khu vực đang ngồi
	var create_row := HBoxContainer.new()
	create_row.add_theme_constant_override("separation", 10)
	vb.add_child(create_row)

	var btn_create_code := Button.new()
	btn_create_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_create_code.custom_minimum_size = Vector2(280, 50)
	btn_create_code.text = "Tạo mã phòng"
	_style_btn(btn_create_code, true, 17)
	btn_create_code.pressed.connect(func() -> void:
		var new_code: String = cs.create_friend_room_code()
		_refresh_room_cache_modal()
		show_toast("Đã tạo %s tại %s! Gửi mã này cho bạn bè để vào ngồi học chung." % [new_code, str(ZONE_TITLES.get(cs.current_zone, "Phòng Học"))])
	)
	create_row.add_child(btn_create_code)

	var btn_copy_code := Button.new()
	btn_copy_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_copy_code.custom_minimum_size = Vector2(260, 50)
	btn_copy_code.text = "Chép mã phòng"
	_style_btn(btn_copy_code, false, 17)
	btn_copy_code.pressed.connect(func() -> void:
		cs.copy_current_room_code()
		_refresh_room_cache_modal()
	)
	create_row.add_child(btn_copy_code)

	# 2. Nhập Mã Phòng của bạn bè để nhảy thẳng vào đúng phòng & khu vực bạn đang ngồi
	var join_lbl := Label.new()
	join_lbl.text = "Bạn bè đang ở trong phòng? Nhập Mã Phòng bạn gửi để vào ngồi học chung ngay:"
	join_lbl.add_theme_font_size_override("font_size", 17)
	join_lbl.add_theme_color_override("font_color", C_SUNRISE)
	vb.add_child(join_lbl)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 10)
	vb.add_child(join_row)

	input_join_room_code = LineEdit.new()
	input_join_room_code.placeholder_text = "Nhập Mã Phòng (VD: MC-8899 hoặc 8899)..."
	input_join_room_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_join_room_code.custom_minimum_size = Vector2(340, 48)
	input_join_room_code.add_theme_font_size_override("font_size", 18)
	_style_paper_input(input_join_room_code)
	input_join_room_code.text_submitted.connect(func(txt: String) -> void:
		join_friend_room_from_ui(txt)
	)
	join_row.add_child(input_join_room_code)

	var btn_join_friend := Button.new()
	btn_join_friend.custom_minimum_size = Vector2(280, 48)
	btn_join_friend.text = "Vào phòng"
	_style_btn(btn_join_friend, true, 17)
	btn_join_friend.pressed.connect(func() -> void:
		join_friend_room_from_ui(input_join_room_code.text if input_join_room_code != null else "")
	)
	join_row.add_child(btn_join_friend)

	# 3. Xóa Cache Phòng (dọn bóng ma peer kẹt, lịch sử câu hỏi/chat cũ, cache WebView & làm mới kết nối)
	var cache_lbl := Label.new()
	cache_lbl.text = "Phòng bị giật hoặc hiển thị chưa khớp? Bấm làm mới lại phòng ngay:"
	cache_lbl.add_theme_font_size_override("font_size", 16)
	cache_lbl.add_theme_color_override("font_color", C_HUD_MUTED)
	vb.add_child(cache_lbl)

	var cache_row := HBoxContainer.new()
	cache_row.add_theme_constant_override("separation", 10)
	vb.add_child(cache_row)

	var btn_clear_cache := Button.new()
	btn_clear_cache.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_clear_cache.custom_minimum_size = Vector2(340, 50)
	btn_clear_cache.text = "Tải lại phòng"
	_style_btn(btn_clear_cache, false, 17)
	btn_clear_cache.pressed.connect(clear_room_cache_from_ui)
	cache_row.add_child(btn_clear_cache)

	var btn_back_public := Button.new()
	btn_back_public.custom_minimum_size = Vector2(240, 50)
	btn_back_public.text = "Về Kênh Chung #01"
	_style_btn(btn_back_public, false, 16)
	btn_back_public.pressed.connect(func() -> void:
		cs.join_world_channel("channel_01", "Kênh #01 · Sôi nổi")
		_refresh_room_cache_modal()
		_close_all_modals()
		show_toast("Đã chuyển về Kênh Chung #01 · Sôi nổi.")
	)
	cache_row.add_child(btn_back_public)


func open_room_cache_modal() -> void:
	_close_all_modals()
	_refresh_room_cache_modal()
	if room_cache_modal != null:
		room_cache_modal.visible = true


func _refresh_room_cache_modal() -> void:
	if lbl_room_cache_info == null:
		return
	var z_name: String = str(ZONE_TITLES.get(cs.current_zone, "Sảnh Quán"))
	var online_n: int = cs.remote_peers.size() + 1
	var code_txt: String = cs.get_shareable_room_code()
	var guide_line: String = (
		"Mã mời bạn bè hiện tại: #%s  (Bạn bè nhập mã này sẽ tự vào thẳng '%s' cùng bạn!)" % [code_txt, z_name]
		if cs.current_channel_id.begins_with("room_")
		else "Đang ở kênh công cộng (%s). Bấm 'Tạo Mã Phòng Nhóm Mới' hoặc 'Sao Chép Mã Phòng' để lấy mã riêng #MC-XXXX mời bạn!" % cs.current_channel_label
	)
	lbl_room_cache_info.text = "• Khu vực đang ngồi: %s  |  Phòng/Kênh: %s (%d/24 bạn)\n• %s" % [
		z_name,
		cs.current_channel_label,
		online_n,
		guide_line,
	]


func join_friend_room_from_ui(raw_code: String) -> bool:
	var ok: bool = cs.join_friend_room_by_code(raw_code)
	if ok:
		if input_join_room_code != null:
			input_join_room_code.text = ""
		_refresh_room_cache_modal()
		_close_all_modals()
	return ok


func clear_room_cache_from_ui() -> void:
	_online_quiz_extra.clear()
	for pid in spawned_peers.keys():
		var pnode: Node = spawned_peers[pid]
		if is_instance_valid(pnode):
			pnode.queue_free()
	spawned_peers.clear()
	cs.clear_cafe_room_cache()
	_refresh_room_cache_modal()
	_close_all_modals()


func _on_host_zone_synced(target_zone: String) -> void:
	if ZONE_MAPS.has(target_zone) and target_zone != cs.current_zone:
		switch_zone(target_zone)
		show_toast("Đã tự động chuyển sang %s để ngồi học cùng bạn bè trong phòng!" % str(ZONE_TITLES.get(target_zone, target_zone)))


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
	var net_tag: String = "Trực tuyến" if cs.is_online_connected() else "Máy chủ Online"
	var count_val: int = int(cs.online_channel_counts.get(_draft_lobby_channel, cs.remote_peers.size() + 1))
	lbl_lobby_selected.text = "%s · Nhân vật: %s  |  %s (%d/24)  |  Ví: %d Xu · %d Sao" % [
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
	peer_modal.anchor_left = 0.26
	peer_modal.anchor_right = 0.74
	peer_modal.anchor_top = 0.20
	peer_modal.anchor_bottom = 0.72
	peer_modal.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_WARM))
	hud_layer.add_child(peer_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	peer_modal.add_child(vb)

	lbl_peer_modal_title = Label.new()
	lbl_peer_modal_title.add_theme_font_size_override("font_size", 21)
	lbl_peer_modal_title.add_theme_color_override("font_color", C_SUNRISE)
	vb.add_child(lbl_peer_modal_title)

	var b_friend := Button.new()
	b_friend.text = "Kết bạn học tập"
	_style_btn(b_friend, true, 18)
	b_friend.pressed.connect(func() -> void:
		cs.send_peer_social_action("friend_invite", _selected_peer_id, _selected_peer_alias)
		_close_all_modals()
	)
	vb.add_child(b_friend)

	var b_table := Button.new()
	b_table.text = "Mời cùng Thách Đấu Đề Nhóm"
	_style_btn(b_table, false, 18)
	b_table.pressed.connect(func() -> void:
		cs.send_peer_social_action("table_invite", _selected_peer_id, _selected_peer_alias)
		_close_all_modals()
	)
	vb.add_child(b_table)

	var b_hi := Button.new()
	b_hi.text = "Nhắn hỏi bài riêng"
	_style_btn(b_hi, false, 18)
	b_hi.pressed.connect(func() -> void:
		cs.send_peer_social_action("whisper", _selected_peer_id, _selected_peer_alias, "Chào cậu, cùng ôn đề sửa lỗi sai nhé!")
		_close_all_modals()
	)
	vb.add_child(b_hi)

	btn_peer_mute = Button.new()
	btn_peer_mute.text = "Tắt tiếng (Mute) người này"
	_style_btn(btn_peer_mute, false, 18)
	btn_peer_mute.pressed.connect(func() -> void:
		cs.send_peer_social_action("mute_peer", _selected_peer_id, _selected_peer_alias)
		_close_all_modals()
	)
	vb.add_child(btn_peer_mute)

	var b_close := Button.new()
	b_close.text = "Đóng"
	_style_btn(b_close, false, 17)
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
	if joy_canvas == null:
		return
	if not _joy_active:
		_joy_home_pos = Vector2(100.0, maxf(240.0, joy_canvas.size.y - 110.0))
		joy_base_pos = Vector2(88.0, 408.0) if _live_raid_active else _joy_home_pos
	var ring_alpha: float = 0.85 if _joy_active else 0.34
	var fill_alpha: float = 0.62 if _joy_active else 0.26
	var knob_alpha: float = 0.96 if _joy_active else 0.45
	var r_outer: float = 52.0 if _live_raid_active else 56.0
	var r_knob: float = 22.0 if _live_raid_active else 24.0
	joy_canvas.draw_circle(joy_base_pos, r_outer, Color(0.10, 0.14, 0.24, fill_alpha))
	joy_canvas.draw_arc(joy_base_pos, r_outer, 0.0, TAU, 36, Color(0.91, 0.72, 0.43, ring_alpha), 2.5)
	joy_canvas.draw_circle(joy_base_pos + joy_knob_offset, r_knob, Color(0.12, 0.65, 0.63, knob_alpha))


func start_solo_focus_from_ui(duration_mins: int, mode_str: String = "") -> void:
	if not mode_str.is_empty():
		cs.set_solo_study_mode(mode_str)
	var topic_lbl: String = CafeStateModel.topic_label_vi(cs.burn_subject, cs.deep_focus_topic_id)
	if cs.solo_study_mode == "deep_work":
		cs.start_burn_clock(duration_mins, "deep_gold", cs.burn_subject, "Chuyên sâu %dp · %s" % [duration_mins, topic_lbl])
	else:
		cs.pomodoro_phase = "FOCUS"
		cs.start_burn_clock(duration_mins, "pomodoro_rose", cs.burn_subject, "Ca %dp · %s" % [duration_mins, topic_lbl])
	cs.npc_annoy_active = false
	for npc in spawned_npcs:
		if is_instance_valid(npc) and npc.has_method("clear_annoyance"):
			npc.call("clear_annoyance", "Tốt lắm! Tập trung hết mình nhé!")
	if focus_room_panel != null:
		focus_room_panel.visible = false
	if cs.current_zone == "solo-study-room":
		player.call("set_sitting_study", true, Vector2(560, 404))
	_refresh_solo_mode_controls()
	_refresh_hud_labels()
	show_toast("Đã thu gọn bảng thiết lập — đồng hồ %d phút đang chạy!" % duration_mins)


func _request_break_or_pause_with_npc_check(reason: String) -> void:
	if focus_room_panel != null:
		focus_room_panel.visible = false
	if reason == "break_5m":
		cs.start_pomodoro_break_5m()
		player.call("set_sitting_study", false)
	else:
		var was_running: bool = cs.burn_running
		cs.toggle_pause_burn_clock()
		if not was_running:
			_refresh_hud_labels()
			show_toast("Đã tiếp tục đếm giờ học!")
			return
	_refresh_solo_mode_controls()
	_refresh_hud_labels()

	_pending_break_reason = reason
	var reason_txt: String = "nghỉ 5 phút" if reason == "break_5m" else "tạm dừng phiên học"
	for npc in spawned_npcs:
		if is_instance_valid(npc) and npc.has_method("approach_player_for_check"):
			npc.call(
				"approach_player_for_check",
				player.global_position + Vector2(78, 8),
				"Ê! Trước khi %s, trả lời nhanh 1 câu kiểm tra nha — sai là mời 5 Xu hoặc mình đứng nhắc hoài đó!" % reason_txt,
				false
			)
			break
	open_diagnostic_quiz_session("break_check", cs.burn_subject)


func _build_break_penalty_modal() -> void:
	break_penalty_modal = PanelContainer.new()
	break_penalty_modal.visible = false
	break_penalty_modal.anchor_left = 0.24
	break_penalty_modal.anchor_right = 0.76
	break_penalty_modal.anchor_top = 0.26
	break_penalty_modal.anchor_bottom = 0.68
	break_penalty_modal.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_WARM))
	hud_layer.add_child(break_penalty_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	break_penalty_modal.add_child(vb)

	var ttl := Label.new()
	ttl.text = "CỐ VẤN ĐẾN TẬN BÀN KIỂM TRA!"
	ttl.add_theme_font_size_override("font_size", 20)
	ttl.add_theme_color_override("font_color", C_SUNRISE)
	vb.add_child(ttl)

	_lbl_break_penalty_msg = Label.new()
	_lbl_break_penalty_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_break_penalty_msg.add_theme_font_size_override("font_size", 16)
	_lbl_break_penalty_msg.add_theme_color_override("font_color", C_HUD_TEXT)
	vb.add_child(_lbl_break_penalty_msg)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	_btn_break_pay_coin = Button.new()
	_btn_break_pay_coin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_break_pay_coin.custom_minimum_size = Vector2(0, 48)
	_btn_break_pay_coin.text = "Mời Cố Vấn Trà Bánh (-5 Xu)"
	_style_btn(_btn_break_pay_coin, true, 15)
	_btn_break_pay_coin.pressed.connect(func() -> void:
		resolve_break_penalty_choice(true)
	)
	btn_row.add_child(_btn_break_pay_coin)

	var btn_annoy := Button.new()
	btn_annoy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_annoy.custom_minimum_size = Vector2(0, 48)
	btn_annoy.text = "Chịu Bị Nhắc Quanh Bàn"
	_style_btn(btn_annoy, false, 15)
	btn_annoy.pressed.connect(func() -> void:
		resolve_break_penalty_choice(false)
	)
	btn_row.add_child(btn_annoy)


func resolve_break_penalty_choice(pay_coin_fee: bool) -> void:
	var res: Dictionary = cs.resolve_break_check_fee_or_annoy(pay_coin_fee)
	if break_penalty_modal != null:
		break_penalty_modal.visible = false
	for npc in spawned_npcs:
		if not is_instance_valid(npc):
			continue
		if bool(res.get("paid", false)) and npc.has_method("clear_annoyance"):
			npc.call("clear_annoyance", "Cảm ơn ly trà nhé! Chợp mắt 5p rồi quay lại chiến tiếp!")
		elif npc.has_method("approach_player_for_check"):
			npc.call(
				"approach_player_for_check",
				player.global_position + Vector2(68, 12),
				"Hổng chịu trả 5 Xu hả? Tớ sẽ đi quanh bàn nhắc bài cho tới khi bạn giải đúng 1 câu nha!",
				true
			)
	_refresh_hud_labels()
	if bool(res.get("paid", false)):
		show_toast("Đã mời Cố vấn ly trà (-5 Xu) · Không mất EXP hay Chuỗi!")
	else:
		show_toast("Cố vấn đang đi quanh bàn nhắc bài! Bấm ! để giải lại hoặc bắt đầu phiên học.")


func _present_break_penalty_dialog() -> void:
	if break_penalty_modal == null or _lbl_break_penalty_msg == null:
		return
	_lbl_break_penalty_msg.text = (
		"Linh ghé bàn hỏi nhanh môn %s!\n"
		+ "Bạn đang %s — chọn 1 cách xử lý nhẹ nhàng (không trừ EXP hay Chuỗi):\n"
		+ "• Mời trà bánh (-5 Xu — ví còn %d Xu) để bạn ấy về bàn im lặng\n"
		+ "• Hoặc để bạn ấy nhắc quanh bàn tới khi trả lời đúng 1 câu."
	) % [CafeStateModel.subject_label_vi(cs.burn_subject), ("chuẩn bị nghỉ" if _pending_break_reason == "break_5m" else "tạm dừng"), cs.coins]
	if _btn_break_pay_coin != null:
		_btn_break_pay_coin.disabled = (cs.coins < 5)
	break_penalty_modal.visible = true


func celebrate_streak_upgrade(new_streak: int) -> void:
	cs.streak = maxi(cs.streak, new_streak)
	_play_cafe_audio("sfx/sfx_combo_burst.wav", sfx_fx_player)
	if player != null:
		player.call("trigger_action_pose", "cheer", 1.2)
		_spawn_fx_burst("victory_burst", player.global_position + Vector2(0, -44))
	_refresh_hud_labels()
	show_toast("BÙNG CHÁY CHUỖI %d NGÀY! Tiếp tục giữ vững nhịp độ nhé!" % cs.streak)


func _on_burn_clock_completed(_dur_mins: int, mode_id: String) -> void:
	for npc in spawned_npcs:
		if is_instance_valid(npc) and npc.has_method("approach_player_for_check"):
			var msg: String = (
				"Xong 25 phút rồi! Tớ tự bật nghỉ 5 phút — làm nhanh 3 câu chốt ca nhé!"
				if mode_id == "spaced_pomodoro"
				else "Xong ca tập trung rồi! Giải nhanh 3 câu chốt ca để nhận Xu & giữ chuỗi nhé!"
			)
			npc.call(
				"approach_player_for_check",
				player.global_position + Vector2(78, 8),
				msg,
				false
			)
			break
	if mode_id == "spaced_pomodoro":
		# Giữ 00:00 & burn_completed_unclaimed=true cho đến khi chốt xong câu hỏi rồi mới đếm 5 phút nghỉ (không ăn bớt giờ nghỉ).
		cs.pomodoro_phase = "BREAK_READY"
		show_toast("Hết 25 phút! Trả lời nhanh để mở 5 phút nghỉ cùng cố vấn nhé.")
	celebrate_streak_upgrade(maxi(1, cs.streak))
	if not cs.reduce_motion:
		_spawn_fx_burst("dawn_bell_wave", study_seat_pos)
	if not _any_modal_open():
		open_diagnostic_quiz_session("focus_check", cs.burn_subject)


func _on_deep_focus_checkin_due(subject_code: String, elapsed_minutes: int) -> void:
	for npc in spawned_npcs:
		if is_instance_valid(npc) and npc.has_method("approach_player_for_check"):
			npc.call(
				"approach_player_for_check",
				player.global_position + Vector2(78, 8),
				"Kiểm tra đột xuất (%d phút): Thử 1 câu %s xem có đang tập trung không nào!" % [elapsed_minutes, CafeStateModel.subject_label_vi(subject_code)],
				false
			)
			break
	show_toast("Kiểm tra đột xuất giữa ca học chuyên sâu (%d phút)!" % elapsed_minutes)
	if not _any_modal_open():
		open_diagnostic_quiz_session("break_check", subject_code)


func _refresh_hud_labels() -> void:
	if btn_lobby_channel != null:
		var short_ch: String = "#01" if cs.current_channel_id == "channel_01" else ("#02" if cs.current_channel_id == "channel_02" else ("#" + cs.get_shareable_room_code() if cs.current_channel_id.begins_with("room_") else "Bạn bè"))
		var online_n: int = cs.remote_peers.size() + 1
		btn_lobby_channel.text = "Sảnh Chờ · %s (%d/24)" % [short_ch, online_n]
	if btn_friend_room != null:
		btn_friend_room.text = ("Mã: %s" % cs.get_shareable_room_code()) if cs.current_channel_id.begins_with("room_") else "Mời Bạn"
	if btn_mic != null:
		btn_mic.text = "Mic: Bật" if cs.mic_active else "Mic: Tắt"
		_style_btn(btn_mic, cs.mic_active, 14)
	if btn_quick_shop != null:
		btn_quick_shop.text = "Quầy Nước & Decor (%d Xu)" % cs.coins
	if lbl_menu_wallet_title != null:
		lbl_menu_wallet_title.text = "QUẦY NƯỚC, DECOR SOLO & KHIÊN CHUỖI — VÍ: %d XU · KHIÊN: %d" % [cs.coins, cs.streak_shields]
	if lbl_stats != null:
		var cafe_step_hint: String = (
			"Đang ở Bước 2/3: Đang tập trung"
			if cs.burn_running
			else ("Bước 3/3: Đã học %d câu · Sẵn sàng xả hơi" % cs.total_practiced_in_cafe if cs.total_practiced_in_cafe >= 3 else "Bước 1/3: Chọn bàn học 15 phút")
		)
		lbl_stats.text = "%s (%s) · Chuỗi %d ngày · %s" % [
			cs.player_alias,
			cs.grade_level,
			cs.streak,
			cafe_step_hint,
		]
	if btn_stardew_chill_bgm != null:
		btn_stardew_chill_bgm.text = "Im" if cs.audio_muted else "Nhạc"
		_style_btn(btn_stardew_chill_bgm, not cs.audio_muted, 12)
	if lbl_stardew_day_subj != null:
		lbl_stardew_day_subj.text = "%s · %s" % [cs.grade_level, CafeStateModel.subject_label_vi(cs.burn_subject)]
	if lbl_stardew_coins != null:
		var m_elo: int = cs.get_subject_elo(cs.burn_subject)
		var m_rk: String = CafeStateModel.elo_rank_label_vi(m_elo)
		if cs.today_focus_minutes > 0:
			lbl_stardew_coins.text = "%d Xu · %dp học · %d %s" % [cs.coins, cs.today_focus_minutes, m_elo, m_rk]
		else:
			lbl_stardew_coins.text = "%d Xu · Chuỗi %dd · %d %s" % [cs.coins, cs.streak, m_elo, m_rk]
		var streak_color: Color = Color(0.05, 0.45, 0.44) if cs.streak >= 7 else (Color(0.76, 0.28, 0.04) if cs.streak >= 1 else Color(0.45, 0.34, 0.18))
		lbl_stardew_coins.add_theme_color_override("font_color", streak_color)
	_on_burn_clock_ticked(cs.burn_remaining_seconds, cs.burn_running, cs.burn_completed_unclaimed)
	_refresh_group_challenge_banner()
	_sync_desk_visuals()


func _on_burn_clock_ticked(rem_sec: int, running: bool, completed: bool) -> void:
	var clock_str: String = "00:00" if completed else cs.format_mmss(rem_sec)
	if lbl_focus_big_timer != null:
		lbl_focus_big_timer.text = clock_str
	if lbl_stardew_clock != null:
		var phase_tag: String = "Chốt ca!" if completed else ("Nghỉ 5p" if cs.pomodoro_phase == "BREAK" else ("Tập trung" if running else str(cs.get_active_circadian_state().get("label_vi", "Sẵn sàng"))))
		lbl_stardew_clock.text = "%s · %s" % [clock_str, phase_tag]
	if _focus_clock_dial != null:
		_focus_clock_dial.queue_redraw()
	if btn_stardew_pause != null:
		btn_stardew_pause.text = "Dừng" if running else "Chạy"
	var chat_locked: bool = cs.is_chat_locked_by_focus()
	if input_cafe_chat != null:
		input_cafe_chat.editable = not chat_locked
		input_cafe_chat.placeholder_text = (
			"Đang tập trung — khung chat mở lại khi tạm nghỉ hoặc chốt ca"
			if chat_locked
			else "Nhắn trao đổi bài tập cùng các bạn trong quán..."
		)
	if btn_send_chat != null:
		btn_send_chat.disabled = chat_locked
	if lbl_focus_step_guide != null:
		var subj_vi: String = CafeStateModel.subject_label_vi(cs.burn_subject)
		var topic_vi: String = CafeStateModel.topic_label_vi(cs.burn_subject, cs.deep_focus_topic_id)
		if completed:
			lbl_focus_step_guide.text = "Đủ giờ rồi! Chốt 3 câu trong 90 giây để nhận phút học thật và Xu."
		elif cs.solo_study_mode == "spaced_pomodoro":
			if cs.pomodoro_phase == "BREAK":
				lbl_focus_step_guide.text = "Đang nghỉ 5 phút · Khung chat đã mở lại."
			elif running:
				lbl_focus_step_guide.text = "Đang ôn %s (%s) · Khóa chat chống xao nhãng." % [subj_vi, topic_vi]
			else:
				lbl_focus_step_guide.text = "Chọn chuyên đề bên dưới rồi bắt đầu ca 25 phút."
		else:
			if running:
				lbl_focus_step_guide.text = "Đang học sâu %d phút %s (%s) · Khóa chat." % [cs.burn_duration_minutes, subj_vi, topic_vi]
			else:
				lbl_focus_step_guide.text = "Chọn chuyên đề bên dưới để ngồi học sâu 45–90 phút."
	_sync_desk_visuals()


func show_toast(msg: String) -> void:
	if toast_panel == null or toast_label == null:
		return
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = 3.4


func _build_menu_order_modal() -> void:
	# Bảng Quầy Nước + Shop Decor Phòng Solo lưu bền + Thẻ Bảo Lưu Chuỗi (T147)
	menu_modal = PanelContainer.new()
	menu_modal.visible = false
	menu_modal.anchor_left = 0.08
	menu_modal.anchor_right = 0.92
	menu_modal.anchor_top = 0.08
	menu_modal.anchor_bottom = 0.90
	menu_modal.add_theme_stylebox_override("panel", _make_card_style(C_NIGHT, C_BORDER_WARM))
	hud_layer.add_child(menu_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	menu_modal.add_child(vb)

	lbl_menu_wallet_title = Label.new()
	lbl_menu_wallet_title.text = "QUẦY NƯỚC, DECOR BÀN HỌC & KHIÊN CHUỖI — VÍ: 30 XU"
	lbl_menu_wallet_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_menu_wallet_title.add_theme_font_size_override("font_size", 20)
	lbl_menu_wallet_title.add_theme_color_override("font_color", C_SUNRISE)
	vb.add_child(lbl_menu_wallet_title)

	var status_card := PanelContainer.new()
	status_card.add_theme_stylebox_override("panel", _make_card_style(C_TEAL_SOFT, C_TEAL))
	vb.add_child(status_card)

	_lbl_menu_status = Label.new()
	_lbl_menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_menu_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_menu_status.add_theme_font_size_override("font_size", 15)
	_lbl_menu_status.add_theme_color_override("font_color", C_INK)
	_lbl_menu_status.text = "Chọn đồ uống hoặc decor để đặt ngay lên bàn học (kiếm thêm Xu bằng Chốt ca 25p hoặc Đấu Boss)."
	status_card.add_child(_lbl_menu_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 10)
	scroll.add_child(svb)

	var shield_hdr := Label.new()
	shield_hdr.text = "1. BẢO VỆ CHUỖI HỌC TẬP (KHIÊN CHUỖI):"
	shield_hdr.add_theme_font_size_override("font_size", 16)
	shield_hdr.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	svb.add_child(shield_hdr)

	_btn_shop_streak_shield = Button.new()
	_btn_shop_streak_shield.custom_minimum_size = Vector2(360, 52)
	_btn_shop_streak_shield.text = "Mua Thẻ Bảo Lưu Chuỗi — 45 Xu (Giữ chuỗi tự động khi lỡ 1 sáng)"
	_style_btn(_btn_shop_streak_shield, true, 16)
	_btn_shop_streak_shield.pressed.connect(func() -> void:
		var sres: Dictionary = cs.buy_streak_shield()
		if bool(sres.get("ok", false)):
			_play_cafe_audio("sfx/sfx_combo_burst.wav", sfx_fx_player)
			_spawn_fx_burst("heal_emerald", player.global_position + Vector2(0, -36))
			if _lbl_menu_status != null:
				_lbl_menu_status.text = "Đã mua +1 Thẻ Bảo Lưu Chuỗi (-%d Xu) · Hiện giữ %d Khiên · Còn %d Xu!" % [CafeStateModel.STREAK_SHIELD_COST_COINS, cs.streak_shields, cs.coins]
		elif _lbl_menu_status != null:
			var need_s: int = maxi(0, CafeStateModel.STREAK_SHIELD_COST_COINS - cs.coins)
			_lbl_menu_status.text = "Chưa đủ Xu mua Khiên Chuỗi: cần %d Xu (hiện có %d Xu, thiếu %d Xu) — Chốt ca hoặc Đấu Boss để nhận thêm Xu!" % [CafeStateModel.STREAK_SHIELD_COST_COINS, cs.coins, need_s]
		_refresh_menu_modal_items()
		_refresh_hud_labels()
	)
	svb.add_child(_btn_shop_streak_shield)

	var decor_hdr := Label.new()
	decor_hdr.text = "2. DECOR PHÒNG SOLO (MUA 1 LẦN · LƯU BỀN VỮNG):"
	decor_hdr.add_theme_font_size_override("font_size", 16)
	decor_hdr.add_theme_color_override("font_color", C_SUNRISE)
	svb.add_child(decor_hdr)

	var decor_grid := GridContainer.new()
	decor_grid.columns = 2
	decor_grid.add_theme_constant_override("h_separation", 10)
	decor_grid.add_theme_constant_override("v_separation", 8)
	svb.add_child(decor_grid)

	_decor_buttons.clear()
	for dec in CafeStateModel.DECOR_CATALOG:
		var did: String = str(dec["id"])
		var dbtn := Button.new()
		dbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dbtn.custom_minimum_size = Vector2(280, 62)
		_style_paper_btn(dbtn, 15)
		dbtn.pressed.connect(func() -> void:
			var dcost: int = int(dec["cost"])
			var dname: String = str(dec["name"])
			var was_owned: bool = cs.owned_decor_ids.has(did)
			var dres: Dictionary = cs.order_decor_item(did)
			if bool(dres.get("ok", false)):
				_play_cafe_audio("sfx/sfx_boss_hit.wav", sfx_fx_player)
				_spawn_fx_burst("heal_emerald", player.global_position + Vector2(0, -36))
				_sync_desk_visuals()
				if _lbl_menu_status != null:
					var eq_now: bool = bool(dres.get("equipped", false))
					if not was_owned:
						_lbl_menu_status.text = "Đã mua & đặt '%s' lên bàn học (-%d Xu · còn %d Xu)!" % [dname, dcost, cs.coins]
					else:
						_lbl_menu_status.text = ("Đã đặt '%s' lên bàn học!" if eq_now else "Đã cất '%s' khỏi bàn học.") % dname
			elif _lbl_menu_status != null:
				_lbl_menu_status.text = "Chưa đủ Xu mua '%s': cần %d Xu (hiện có %d Xu, thiếu %d Xu) — Chốt ca hoặc Đấu Boss nhận +15..30 Xu!" % [dname, dcost, cs.coins, maxi(0, dcost - cs.coins)]
			_refresh_menu_modal_items()
			_refresh_hud_labels()
		)
		decor_grid.add_child(dbtn)
		_decor_buttons[did] = dbtn

	var drink_hdr := Label.new()
	drink_hdr.text = "3. ĐỒ UỐNG BÀN HỌC MINH BARISTA:"
	drink_hdr.add_theme_font_size_override("font_size", 16)
	drink_hdr.add_theme_color_override("font_color", C_HUD_TEXT)
	svb.add_child(drink_hdr)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	svb.add_child(grid)

	_drink_buttons.clear()
	for item in CafeStateModel.MENU_ITEMS:
		var item_btn := Button.new()
		item_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_btn.custom_minimum_size = Vector2(300, 66)
		var icon_path: String = "res://assets/cafe_v2/items/%s.png" % str(item["id"])
		if ResourceLoader.exists(icon_path):
			item_btn.icon = load(icon_path)
			item_btn.expand_icon = true
		_style_paper_btn(item_btn, 15)
		var iid: String = str(item["id"])
		var iname: String = str(item["name"])
		var icost: int = int(item["cost"])
		item_btn.pressed.connect(func() -> void:
			if cs.served_drink_id == iid:
				if _lbl_menu_status != null:
					_lbl_menu_status.text = "'%s' đang được đặt sẵn trên bàn học của bạn rồi!" % iname
				return
			if cs.owned_drinks.has(iid):
				cs.served_drink_id = iid
				cs._save_local_meta()
				_sync_desk_visuals()
				_refresh_menu_modal_items()
				if _lbl_menu_status != null:
					_lbl_menu_status.text = "Đã đổi món trên bàn học sang '%s' (miễn phí vì đã mua)!" % iname
				show_toast("Đã đặt %s lên bàn học!" % iname)
				return
			if cs.order_menu_item(iid):
				_play_cafe_audio("npc_chimes/chime_minh_barista.wav", sfx_chime_player)
				_spawn_fx_burst("heal_emerald", player.global_position + Vector2(0, -36))
				_sync_desk_visuals()
				if _lbl_menu_status != null:
					_lbl_menu_status.text = "Đã mua '%s' (-%d Xu) · Đã đặt ngay lên bàn học (ví còn %d Xu)!" % [iname, icost, cs.coins]
				_refresh_menu_modal_items()
				_refresh_hud_labels()
			elif _lbl_menu_status != null:
				_lbl_menu_status.text = "Chưa đủ Xu gọi '%s': cần %d Xu (hiện có %d Xu, thiếu %d Xu) — Vào Solo/Đấu Boss giải đề nhận +15..30 Xu!" % [iname, icost, cs.coins, maxi(0, icost - cs.coins)]
		)
		grid.add_child(item_btn)
		_drink_buttons[iid] = item_btn

	var menu_footer := HBoxContainer.new()
	menu_footer.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_footer.add_theme_constant_override("separation", 12)
	vb.add_child(menu_footer)

	var talk_barista_b := Button.new()
	talk_barista_b.text = "Trò chuyện cùng Minh Barista"
	_style_btn(talk_barista_b, true, 16)
	talk_barista_b.pressed.connect(func() -> void:
		for n in spawned_npcs:
			if is_instance_valid(n) and str(n.get("npc_slug")) == "minh-barista":
				_open_npc_chat_direct(n)
				return
		_close_all_modals()
	)
	menu_footer.add_child(talk_barista_b)

	var close_b := Button.new()
	close_b.text = "Đóng Quầy & Decor"
	_style_btn(close_b, false, 16)
	close_b.pressed.connect(_close_all_modals)
	menu_footer.add_child(close_b)
	_refresh_menu_modal_items()


func _refresh_menu_modal_items() -> void:
	if _btn_shop_streak_shield != null:
		var sh_cost: int = CafeStateModel.STREAK_SHIELD_COST_COINS
		var sh_tag: String = ("%d Xu" % sh_cost) if cs.coins >= sh_cost else ("%d Xu · Thiếu %d Xu" % [sh_cost, sh_cost - cs.coins])
		_btn_shop_streak_shield.text = "Mua Thẻ Bảo Lưu Chuỗi (%s) — Đang giữ: %d Khiên" % [sh_tag, cs.streak_shields]
	for dec in CafeStateModel.DECOR_CATALOG:
		var did: String = str(dec["id"])
		if not _decor_buttons.has(did):
			continue
		var dbtn: Button = _decor_buttons[did] as Button
		var owned: bool = cs.owned_decor_ids.has(did)
		var equipped: bool = cs.equipped_decor_ids.has(did)
		var dcost: int = int(dec["cost"])
		var tag: String = "[Đang đặt · Bấm cất]" if equipped else ("[Đã mua · Bấm đặt]" if owned else (("%d Xu · Bấm mua" % dcost) if cs.coins >= dcost else ("%d Xu · Thiếu %d Xu" % [dcost, dcost - cs.coins])))
		dbtn.text = "%s (%s)\n%s" % [str(dec["name"]), tag, str(dec["desc"])]
		if equipped:
			_style_btn(dbtn, true, 15)
		else:
			_style_paper_btn(dbtn, 15)
	for item in CafeStateModel.MENU_ITEMS:
		var iid: String = str(item["id"])
		if not _drink_buttons.has(iid):
			continue
		var ibtn: Button = _drink_buttons[iid] as Button
		var icost: int = int(item["cost"])
		var is_active: bool = (cs.served_drink_id == iid)
		var is_owned: bool = cs.owned_drinks.has(iid)
		var itag: String = "[Đang đặt]" if is_active else ("[Đã mua · Bấm đặt]" if is_owned else (("%d Xu · Bấm mua" % icost) if cs.coins >= icost else ("%d Xu · Thiếu %d Xu" % [icost, icost - cs.coins])))
		var extra_note: String = str(item["desc"])
		if iid == "ca-phe-sua-da" and cs.is_caffeine_cutoff_hour():
			extra_note += " · [Sau %s: dễ khó ngủ, nên chọn trà/soda]" % cs.get_caffeine_cutoff_text()
		ibtn.text = "%s (%s)\n%s" % [str(item["name"]), itag, extra_note]
		if is_active:
			_style_btn(ibtn, true, 15)
		else:
			_style_paper_btn(ibtn, 15)


func _open_menu_modal() -> void:
	_close_all_modals(true)
	_refresh_menu_modal_items()
	if lbl_menu_wallet_title != null:
		lbl_menu_wallet_title.text = "QUẦY NƯỚC, DECOR BÀN HỌC & KHIÊN CHUỖI — VÍ: %d XU · KHIÊN: %d" % [cs.coins, cs.streak_shields]
	if _lbl_menu_status != null:
		var ab_lbl: String = str(cs.get_active_drink_buff().get("label", ""))
		var bed_h_disp: int = cs.target_bedtime_hour % 24
		_lbl_menu_status.text = "Ví: %d Xu · Ngủ %02d:00 (cắt cà phê %s) · %s" % [
			cs.coins,
			bed_h_disp,
			cs.get_caffeine_cutoff_text(),
			("Đang dùng: " + ab_lbl) if not ab_lbl.is_empty() else "Chưa chọn đồ uống.",
		]
	_play_cafe_audio("npc_chimes/chime_minh_barista.wav", sfx_chime_player)
	menu_modal.visible = true


func _build_daily_quest_modal() -> void:
	daily_quest_modal = PanelContainer.new()
	daily_quest_modal.visible = false
	daily_quest_modal.anchor_left = 0.22
	daily_quest_modal.anchor_right = 0.78
	daily_quest_modal.anchor_top = 0.20
	daily_quest_modal.anchor_bottom = 0.78
	daily_quest_modal.add_theme_stylebox_override("panel", _make_card_style(C_NIGHT, C_BORDER_WARM))
	hud_layer.add_child(daily_quest_modal)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	daily_quest_modal.add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = "NHIỆM VỤ HÔM NAY · KIẾM XU"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", C_SUNRISE)
	hdr.add_child(title)
	var btn_close := Button.new()
	btn_close.text = "Đóng"
	_style_btn(btn_close, false, 15)
	btn_close.pressed.connect(_close_all_modals)
	hdr.add_child(btn_close)

	var bedtime_row := HBoxContainer.new()
	bedtime_row.add_theme_constant_override("separation", 8)
	root.add_child(bedtime_row)
	var lbl_bt := Label.new()
	lbl_bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_bt.text = "Giờ đi ngủ mục tiêu (tính mốc cắt cà phê 8,8h):"
	lbl_bt.add_theme_font_size_override("font_size", 14)
	lbl_bt.add_theme_color_override("font_color", C_HUD_TEXT)
	bedtime_row.add_child(lbl_bt)
	for bh in [22, 23, 24]:
		var bb := Button.new()
		bb.custom_minimum_size = Vector2(68, 34)
		bb.text = "%02d:00" % (bh % 24)
		_style_btn(bb, cs.target_bedtime_hour == bh, 13)
		var bh_cap: int = bh
		bb.pressed.connect(func() -> void:
			cs.target_bedtime_hour = bh_cap
			cs._save_local_meta()
			show_toast("Đã đặt giờ ngủ %02d:00 · Mốc ngừng cà phê: %s." % [bh_cap % 24, cs.get_caffeine_cutoff_text()])
			_open_daily_quest_modal()
		)
		bedtime_row.add_child(bb)

	_daily_quest_vbox = VBoxContainer.new()
	_daily_quest_vbox.add_theme_constant_override("separation", 8)
	root.add_child(_daily_quest_vbox)


func _open_daily_quest_modal() -> void:
	_close_all_modals(true)
	cs.ensure_daily_quests_fresh()
	if _daily_quest_vbox != null:
		for ch in _daily_quest_vbox.get_children():
			ch.queue_free()
		for qdef in CafeStateModel.DAILY_QUESTS_DEF:
			var qid: String = str(qdef["id"])
			var tgt: int = int(qdef["target"])
			var cur: int = mini(tgt, int(cs.daily_quest_progress.get(qid, 0)))
			var claimed: bool = bool(cs.daily_quest_claimed.get(qid, false))
			var reward: int = int(qdef["reward"])
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_card_style(C_PAPER, C_OUTLINE))
			_daily_quest_vbox.add_child(row)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			row.add_child(hb)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.text = "%s\nTiến độ: %d/%d · Thưởng +%d Xu" % [str(qdef["title"]), cur, tgt, reward]
			lbl.add_theme_font_size_override("font_size", 16)
			lbl.add_theme_color_override("font_color", C_INK)
			hb.add_child(lbl)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(126, 40)
			btn.text = "Đã nhận" if claimed else ("Nhận +%d Xu" % reward if cur >= tgt else "Chưa xong")
			btn.disabled = claimed or cur < tgt
			_style_btn(btn, (not claimed and cur >= tgt), 14)
			btn.pressed.connect(func() -> void:
				var got: int = cs.claim_daily_quest(qid)
				if got > 0:
					show_toast("Đã nhận +%d Xu từ nhiệm vụ hôm nay!" % got)
				_refresh_hud_labels()
				_open_daily_quest_modal()
			)
			hb.add_child(btn)
	for ch_b in daily_quest_modal.find_children("*", "Button", true, false):
		var bt := ch_b as Button
		if bt != null and bt.text in ["22:00", "23:00", "00:00"]:
			_style_btn(bt, bt.text == ("%02d:00" % (cs.target_bedtime_hour % 24)), 13)
	daily_quest_modal.visible = true


func _build_npc_dialogue_modal() -> void:
	npc_modal = PanelContainer.new()
	npc_modal.visible = false
	npc_modal.anchor_left = 0.06
	npc_modal.anchor_right = 0.94
	npc_modal.anchor_top = 0.40
	npc_modal.anchor_bottom = 0.95
	npc_modal.add_theme_stylebox_override("panel", _make_frame_texture_style("dialogue-box-frame.png", 44.0, 30.0, C_NIGHT))
	hud_layer.add_child(npc_modal)

	var root_hb := HBoxContainer.new()
	root_hb.add_theme_constant_override("separation", 14)
	npc_modal.add_child(root_hb)

	var portrait_card := PanelContainer.new()
	portrait_card.custom_minimum_size = Vector2(124, 132)
	portrait_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait_card.add_theme_stylebox_override("panel", _make_card_style(C_HUD_ELEVATED, C_BORDER_WARM))
	root_hb.add_child(portrait_card)

	var portrait_holder := Control.new()
	portrait_holder.custom_minimum_size = Vector2(102, 110)
	portrait_holder.clip_contents = true
	portrait_card.add_child(portrait_holder)

	npc_portrait_anim = AnimatedSprite2D.new()
	npc_portrait_anim.position = Vector2(51, 56)
	npc_portrait_anim.scale = Vector2(0.84, 0.84)
	portrait_holder.add_child(npc_portrait_anim)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	root_hb.add_child(vb)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	vb.add_child(head_row)

	lbl_npc_title = Label.new()
	lbl_npc_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_npc_title.clip_text = true
	lbl_npc_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl_npc_title.add_theme_font_size_override("font_size", 21)
	lbl_npc_title.add_theme_color_override("font_color", Color(1.0, 0.89, 0.50))
	head_row.add_child(lbl_npc_title)

	btn_npc_role_boss = Button.new()
	btn_npc_role_boss.text = "Luyện 3 câu"
	_style_btn(btn_npc_role_boss, true, 16)
	btn_npc_role_boss.pressed.connect(func() -> void:
		var kind_now: String = str(active_dialogue_npc.get("interact_kind")) if active_dialogue_npc != null else "mentor"
		var slug_now: String = str(active_dialogue_npc.get("npc_slug")) if active_dialogue_npc != null else ""
		if kind_now == "study_buddy":
			_close_all_modals()
			switch_zone("solo-study-room" if cs.current_zone == "cafe-main" else "group-study-room")
			return
		var scode: String = str(active_dialogue_npc.get("subject_code")) if active_dialogue_npc != null else cs.burn_subject
		if slug_now == "khoi-chuyen-sinh":
			open_diagnostic_quiz_session("morning_check", scode)
			return
		open_diagnostic_quiz_session("quick_practice", scode)
	)
	head_row.add_child(btn_npc_role_boss)

	btn_npc_voice_toggle = Button.new()
	btn_npc_voice_toggle.text = "Loa: Bật"
	_style_btn(btn_npc_voice_toggle, cs.voice_tts_enabled, 15)
	btn_npc_voice_toggle.pressed.connect(func() -> void:
		cs.voice_tts_enabled = not cs.voice_tts_enabled
		if not cs.voice_tts_enabled:
			cs.stop_npc_voice()
			_has_active_tts_audio = false
		elif not _npc_spoken_text.is_empty():
			_has_active_tts_audio = cs.speak_npc_line(
				_npc_spoken_text,
				_last_npc_wav_b64,
				_last_npc_voice_profile,
				_last_npc_vietsub_segments
			)
		_sync_npc_voice_ui()
	)
	head_row.add_child(btn_npc_voice_toggle)

	mentor_switch_row = HBoxContainer.new()
	mentor_switch_row.visible = false
	mentor_switch_row.add_theme_constant_override("separation", 4)
	vb.add_child(mentor_switch_row)

	lbl_npc_voice_status = Label.new()
	lbl_npc_voice_status.visible = false
	lbl_npc_voice_status.add_theme_font_size_override("font_size", 12)
	lbl_npc_voice_status.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	vb.add_child(lbl_npc_voice_status)

	var speech_paper_box := PanelContainer.new()
	speech_paper_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speech_paper_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speech_paper_box.add_theme_stylebox_override("panel", _make_card_style(C_PAPER, C_BORDER_SUBTLE))
	vb.add_child(speech_paper_box)

	lbl_npc_speech = Label.new()
	lbl_npc_speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_npc_speech.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lbl_npc_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_npc_speech.custom_minimum_size = Vector2(440, 66)
	lbl_npc_speech.add_theme_font_size_override("font_size", 18)
	lbl_npc_speech.add_theme_color_override("font_color", C_INK)
	var speech_content := VBoxContainer.new()
	speech_paper_box.add_child(speech_content)
	speech_content.add_child(lbl_npc_speech)

	npc_box_vector_rule = VBoxContainer.new()
	npc_box_vector_rule.name = "BoxVectorRule"
	npc_box_vector_rule.add_theme_constant_override("separation", 6)
	npc_box_vector_rule.visible = false
	speech_content.add_child(npc_box_vector_rule)
	lbl_npc_hint = Label.new()
	lbl_npc_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_npc_hint.add_theme_font_size_override("font_size", 18)
	lbl_npc_hint.add_theme_color_override("font_color", C_INK)
	lbl_npc_hint.visible = false
	speech_content.add_child(lbl_npc_hint)

	var starter_row := HBoxContainer.new()
	starter_row.add_theme_constant_override("separation", 8)
	vb.add_child(starter_row)
	npc_starter_buttons.clear()
	for _chip_i in range(3):
		var chip_btn := Button.new()
		chip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip_btn.clip_text = true
		chip_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_style_btn(chip_btn, false, 16)
		chip_btn.add_theme_color_override("font_focus_color", C_HUD_TEXT)
		chip_btn.add_theme_color_override("font_hover_pressed_color", C_HUD_TEXT)
		var idx_capture: int = _chip_i
		chip_btn.pressed.connect(func() -> void:
			_on_npc_starter_chip_pressed(idx_capture)
		)
		starter_row.add_child(chip_btn)
		npc_starter_buttons.append(chip_btn)

	var ask_row := HBoxContainer.new()
	ask_row.add_theme_constant_override("separation", 8)
	vb.add_child(ask_row)

	input_npc_ask = LineEdit.new()
	input_npc_ask.placeholder_text = "Nhập câu hỏi bài tập để phát hiện chỗ nhầm..."
	input_npc_ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_npc_ask.add_theme_font_size_override("font_size", 17)
	_style_paper_input(input_npc_ask)
	input_npc_ask.text_submitted.connect(func(_t: String) -> void:
		_send_npc_question()
	)
	ask_row.add_child(input_npc_ask)

	var btn_mic_ask := Button.new()
	btn_mic_ask.text = "Hỏi bằng Mic"
	_style_btn(btn_mic_ask, false, 16)
	btn_mic_ask.pressed.connect(func() -> void:
		cs.request_voice_question()
	)
	ask_row.add_child(btn_mic_ask)

	var btn_send := Button.new()
	btn_send.text = "Hỏi Cố vấn"
	_style_btn(btn_send, true, 17)
	btn_send.pressed.connect(_send_npc_question)
	ask_row.add_child(btn_send)

	var btn_close := Button.new()
	btn_close.text = "Đóng"
	_style_btn(btn_close, false, 16)
	btn_close.pressed.connect(_close_all_modals)
	ask_row.add_child(btn_close)


func _sync_npc_voice_ui() -> void:
	if btn_npc_voice_toggle != null:
		btn_npc_voice_toggle.text = "Loa: Bật" if cs.voice_tts_enabled else "Loa: Tắt"
		_style_btn(btn_npc_voice_toggle, cs.voice_tts_enabled, 15)
	if lbl_npc_voice_status != null:
		# Chỉ hiện dòng trạng thái khi đang phát giọng nói thật (bỏ chữ rác "Phụ đề sẵn sàng").
		if cs.voice_tts_enabled and _has_active_tts_audio:
			lbl_npc_voice_status.visible = true
			lbl_npc_voice_status.text = "Đang đọc thoại..."
			lbl_npc_voice_status.add_theme_color_override("font_color", Color(0.58, 0.96, 0.84))
		else:
			lbl_npc_voice_status.visible = false


func _build_vietsub_timeline(segments: Array, total_chars: int) -> void:
	_vietsub_timeline.clear()
	_vietsub_elapsed_ms = 0.0
	_vietsub_total_ms = 0.0
	if segments.is_empty() or total_chars <= 0:
		return
	var char_cursor: int = 0
	var max_end_ms: float = 0.0
	var rendered_segments: PackedStringArray = []
	for seg in segments:
		if not (seg is Dictionary):
			continue
		var seg_text: String = str(seg.get("textVi", "")).strip_edges()
		var start_ms: float = float(seg.get("startMs", max_end_ms))
		var end_ms: float = maxf(start_ms + 120.0, float(seg.get("endMs", start_ms + 900.0)))
		var formatted_segment: String = CafeStateModel.format_math_chem_vi(seg_text)
		rendered_segments.append(formatted_segment)
		var next_char: int = mini(total_chars, char_cursor + maxi(1, formatted_segment.length() + 1))
		_vietsub_timeline.append({
			"start_ms": start_ms,
			"end_ms": end_ms,
			"start_char": char_cursor,
			"end_char": next_char,
		})
		char_cursor = next_char
		max_end_ms = maxf(max_end_ms, end_ms)
	# AI-provided subtitle lines can summarize or omit content. Their character
	# offsets cannot safely time a different reply: show the full reply instead.
	var whitespace := RegEx.new()
	whitespace.compile("\\s+")
	var segment_content: String = whitespace.sub(" ".join(rendered_segments).strip_edges(), " ", true)
	var reply_content: String = whitespace.sub(_vietsub_full_text.strip_edges(), " ", true)
	if segment_content != reply_content:
		_vietsub_timeline.clear()
		return
	if not _vietsub_timeline.is_empty():
		if char_cursor < total_chars:
			var extra_chars: int = total_chars - char_cursor
			var tail_end: float = max_end_ms + float(extra_chars) * 22.0
			_vietsub_timeline.append({
				"start_ms": max_end_ms,
				"end_ms": tail_end,
				"start_char": char_cursor,
				"end_char": total_chars,
			})
			max_end_ms = tail_end
		else:
			_vietsub_timeline[_vietsub_timeline.size() - 1]["end_char"] = total_chars
		_vietsub_total_ms = max_end_ms


func _start_vietsub_line(text_vi: String, audio_wav_b64: String = "", voice_profile: Dictionary = {}, vietsub_segments: Array = [], tts_status: String = "", tts_voice: String = "", tts_model: String = "", hint_vi: String = "") -> void:
	var display_text := text_vi.strip_edges()
	var hint_text := hint_vi.strip_edges()
	var expressions: Array = CafeVectorTerm.extract_expressions(display_text + " " + hint_text)
	_has_npc_box_vector_rule = not expressions.is_empty()
	if npc_box_vector_rule != null:
		npc_box_vector_rule.visible = false
		for child in npc_box_vector_rule.get_children():
			npc_box_vector_rule.remove_child(child)
			child.queue_free()
		for expression in expressions:
			var row := HFlowContainer.new()
			row.add_theme_constant_override("h_separation", 6)
			npc_box_vector_rule.add_child(row)
			for part in expression["parts"]:
				if bool(part["vector"]):
					var vector_term := CafeVectorTerm.new()
					row.add_child(vector_term)
					vector_term.configure(str(part["text"]), C_INK)
				else:
					var operator := Label.new()
					operator.text = str(part["text"])
					operator.add_theme_font_size_override("font_size", 18)
					operator.add_theme_color_override("font_color", C_INK)
					operator.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					row.add_child(operator)
	_vietsub_full_text = CafeStateModel.format_math_chem_vi(display_text)
	_npc_spoken_text = CafeStateModel.format_math_chem_vi(CafeVectorTerm.spoken_text(display_text))
	if lbl_npc_hint != null:
		lbl_npc_hint.text = CafeStateModel.format_math_chem_vi(hint_text)
		lbl_npc_hint.visible = not hint_text.is_empty()
	_last_npc_wav_b64 = audio_wav_b64.strip_edges()
	_last_npc_voice_profile = voice_profile.duplicate(true)
	_last_npc_vietsub_segments = vietsub_segments.duplicate(true)
	_last_npc_tts_status = tts_status
	_last_npc_tts_voice = tts_voice
	_last_npc_tts_model = tts_model
	if lbl_npc_speech != null:
		lbl_npc_speech.text = _vietsub_full_text
		lbl_npc_speech.visible_characters = 0
	_vietsub_char_float = 0.0
	_build_vietsub_timeline(_last_npc_vietsub_segments, _vietsub_full_text.length())
	_vietsub_typing = _vietsub_full_text.length() > 0
	if npc_portrait_anim != null and npc_portrait_anim.sprite_frames != null:
		var anim_name: StringName = &"talk" if npc_portrait_anim.sprite_frames.has_animation(&"talk") else &"idle"
		npc_portrait_anim.play(anim_name)
	_has_active_tts_audio = cs.speak_npc_line(_npc_spoken_text, _last_npc_wav_b64, _last_npc_voice_profile, _last_npc_vietsub_segments)
	if _has_active_tts_audio and sfx_blip_player != null and sfx_blip_player.playing:
		sfx_blip_player.stop()
	_sync_npc_voice_ui()
	if _has_npc_box_vector_rule or not hint_text.is_empty() or (not vietsub_segments.is_empty() and _vietsub_timeline.is_empty()):
		reveal_full_vietsub()


func reveal_full_vietsub() -> void:
	_vietsub_typing = false
	if lbl_npc_speech != null:
		lbl_npc_speech.visible_characters = -1
	if npc_box_vector_rule != null:
		npc_box_vector_rule.visible = _has_npc_box_vector_rule
	if npc_portrait_anim != null and npc_portrait_anim.sprite_frames != null:
		npc_portrait_anim.play(&"idle")
	if active_dialogue_npc != null and is_instance_valid(active_dialogue_npc):
		active_dialogue_npc.call("set_talking", false)


func _tick_vietsub_typewriter(delta: float) -> void:
	if not _vietsub_typing or lbl_npc_speech == null:
		return
	if cs.reduce_motion:
		reveal_full_vietsub()
		return
	var total_chars: int = _vietsub_full_text.length()
	var shown: int = 0
	if not _vietsub_timeline.is_empty() and _vietsub_total_ms > 0.0:
		_vietsub_elapsed_ms += delta * 1000.0
		if _vietsub_elapsed_ms >= _vietsub_total_ms:
			reveal_full_vietsub()
			return
		for seg_info in _vietsub_timeline:
			var s_ms: float = float(seg_info["start_ms"])
			var e_ms: float = float(seg_info["end_ms"])
			if _vietsub_elapsed_ms >= e_ms:
				shown = int(seg_info["end_char"])
			elif _vietsub_elapsed_ms >= s_ms:
				var frac: float = clampf((_vietsub_elapsed_ms - s_ms) / maxf(1.0, e_ms - s_ms), 0.0, 1.0)
				shown = int(lerpf(float(seg_info["start_char"]), float(seg_info["end_char"]), frac))
				break
	else:
		_vietsub_char_float += delta * 48.0
		shown = int(_vietsub_char_float)
		if shown >= total_chars:
			reveal_full_vietsub()
			return
	lbl_npc_speech.visible_characters = shown
	_vietsub_blip_cd -= delta
	if _vietsub_blip_cd <= 0.0:
		_vietsub_blip_cd = 0.075
		if not _has_active_tts_audio and not cs.npc_tts_active:
			_play_cafe_audio("dialogue_blips/blip_mentor_f.wav", sfx_blip_player)


func open_mentor_by_subject(subject_code: String) -> void:
	var clean_s: String = subject_code.strip_edges().to_upper()
	if not CafeStateModel.SUBJECT_BOSS_ROSTER.has(clean_s):
		clean_s = "TOAN"
	cs.burn_subject = clean_s
	for n in spawned_npcs:
		if is_instance_valid(n) and str(n.get("interact_kind")) == "mentor" and str(n.get("subject_code")).to_upper() == clean_s:
			_open_npc_chat_direct(n)
			return
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(clean_s)
	var mslug: String = str(bspec.get("mentor", "thay-kien-toan"))
	var mname: String = str(bspec.get("mentor_name", "Thầy Kiên Toán"))
	var subj_vi: String = CafeStateModel.subject_label_vi(clean_s)
	var spawned_virtual: Node2D = null
	for n in spawned_npcs:
		if is_instance_valid(n) and str(n.get("npc_slug")) == mslug:
			spawned_virtual = n
			break
	if spawned_virtual == null:
		_spawn_npc(
			mslug,
			mname,
			clean_s,
			"mentor",
			player.global_position + Vector2(92, -16),
			Vector2(14, 0),
			"Chào em! Mình là %s phụ trách môn %s — có công thức hay bài tập nào cần gỡ cứ hỏi ngay nhé!" % [mname, subj_vi]
		)
		spawned_virtual = spawned_npcs[spawned_npcs.size() - 1]
	_open_npc_chat_direct(spawned_virtual)


func _interact_with_npc(npc: Node2D) -> void:
	var kind: String = str(npc.get("interact_kind"))
	if kind == "barista":
		_open_menu_modal()
		return
	if kind == "boss":
		switch_zone("boss-arena")
		open_raid_party_lobby()
		return
	_open_npc_chat_direct(npc)


func _open_npc_chat_direct(npc: Node2D) -> void:
	_close_all_modals()
	active_dialogue_npc = npc
	npc.call("set_talking", true)
	var slug: String = str(npc.get("npc_slug"))
	var kind_now: String = str(npc.get("interact_kind"))
	var subj_code: String = str(npc.get("subject_code"))
	var subj_vi: String = CafeStateModel.subject_label_vi(subj_code if not subj_code.is_empty() else cs.burn_subject)
	# Khóa cứng 1 NPC = 1 vai trò/môn: không hiện thanh chọn 9 môn đè trong thoại.
	if mentor_switch_row != null:
		mentor_switch_row.visible = false
	if kind_now == "study_buddy":
		lbl_npc_title.text = "%s · Dẫn đường (%s)" % [str(npc.get("display_name")), _story_progress_line()]
		if btn_npc_role_boss != null:
			btn_npc_role_boss.text = "Vào Phòng Solo" if cs.current_zone == "cafe-main" else "Ở lại phòng nhóm"
	elif slug == "khoi-chuyen-sinh":
		lbl_npc_title.text = "%s · Chuông sáng (%s)" % [str(npc.get("display_name")), _story_progress_line()]
		if btn_npc_role_boss != null:
			btn_npc_role_boss.text = "Làm đề sáng"
	else:
		lbl_npc_title.text = "%s · %s (%s)" % [str(npc.get("display_name")), subj_vi, cs.grade_level]
		if btn_npc_role_boss != null:
			btn_npc_role_boss.text = "Luyện 3 câu"

	var chips: Array = NPC_STARTER_CHIPS.get(slug, NPC_STARTER_CHIPS["thay-kien-toan"])
	for i in range(npc_starter_buttons.size()):
		var b: Button = npc_starter_buttons[i]
		if i < chips.size():
			b.visible = true
			b.text = CafeStateModel.format_math_chem_vi(str(chips[i]["short"]))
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
	_sync_npc_voice_ui()
	var contextual_greet: String = cs.get_npc_contextual_greeting(slug, str(npc.get("greeting_vi")))
	_start_vietsub_line(contextual_greet)


func _on_npc_starter_chip_pressed(chip_idx: int) -> void:
	if chip_idx < 0 or chip_idx >= npc_starter_buttons.size():
		return
	var full_q: String = str(npc_starter_buttons[chip_idx].get_meta("full_prompt", ""))
	if full_q.is_empty():
		return
	if input_npc_ask != null:
		input_npc_ask.text = full_q
	_send_npc_question()


func _local_smart_npc_reply(_slug: String, _subj_vi: String, q_text: String) -> String:
	var lq: String = q_text.to_lower()
	var subject: String = _subj_vi.to_lower()
	var is_math := subject == "toán" or _slug == "thay-kien-toan"
	var is_english := subject == "tiếng anh" or _slug == "ms-vy-anh"
	var is_physics := subject in ["vật lý", "vật lí"] or _slug == "anh-hai-ly"
	var is_chemistry := subject in ["hóa học", "hoá học"] or _slug == "chi-trang-hoa"
	var is_it := subject == "tin học" or _slug == "anh-khoa-it"
	if lq.contains("buồn ngủ") or lq.contains("mất tập trung") or lq.contains("mệt"):
		return "Vươn vai 60 giây, uống ngụm nước rồi chạy gọn 15 phút 1 chuyên đề thôi nhé!"
	if is_math and (lq.contains("bayes") or lq.contains("xác suất")):
		return "Vẽ sơ đồ cây 2 nhánh (A, A ngang), tính P(B) trước rồi mới chia lấy P(A|B)."
	if is_math and (lq.contains("nguyên hàm") or lq.contains("tích phân")):
		return "Nhớ ∫x^n dx = x^(n+1)/(n+1) + C (n≠−1). Tích phân thì tính F(b) − F(a), đừng quên đổi cận nếu đặt t."
	if is_math and (lq.contains("đạo hàm") or lq.contains("cực trị") or lq.contains("đồng biến") or lq.contains("nghịch biến")):
		return "Tính y', giải y' = 0 rồi xét dấu đổi chiều: (+ sang −) là cực đại, (− sang +) là cực tiểu."
	if is_math and (lq.contains("logarit") or lq.contains("log") or lq.contains("phương trình mũ")):
		return "Đặt điều kiện bên trong log > 0 trước; log_a(b) = c ⇔ b = a^c, chú ý đổi chiều khi 0 < a < 1."
	if is_math and (lq.contains("hình chóp") or lq.contains("lăng trụ") or lq.contains("thể tích")):
		return "Chóp: V = (1/3)·S_đáy·h; lăng trụ: V = S_đáy·h. Tìm chân đường cao trước rồi mới tính khoảng cách."
	if is_math and (lq.contains("tứ phân vị") or lq.contains("ghép nhóm") or lq.contains("phương sai")):
		return "Xác định nhóm chứa Q1 (n/4), Q3 (3n/4) bằng tần số tích lũy rồi nội suy: Q = L + ((k−cf)/f)·h."
	if is_math and lq.contains("cấp số"):
		return "CSC: u_n = u_1 + (n−1)d; CSN: u_n = u_1·q^(n−1). Đọc kỹ xem đề cho công sai d hay công bội q."
	if is_math and lq.contains("tiệm cận"):
		return "TCN: x→∞; TCĐ: nghiệm mẫu (lọc trùng tử); TCX: chia đa thức khi bậc tử = bậc mẫu + 1."
	if is_math and lq.contains("hình hộp") and lq.contains("mặt phẳng"):
		return "Em cần tìm tọa độ một đỉnh hay phương trình mặt phẳng? Hãy gửi phần đề và các dữ kiện đã biết nhé."
	if is_math and lq.contains("hình hộp") and (lq.contains("đỉnh") or lq.contains("quy tắc")):
		var c_prime_target := RegEx.new()
		c_prime_target.compile("(?:tìm|tính|xác định)\\s+(?:tọa độ\\s+)?(?:của\\s+)?đỉnh\\s+c['′](?![a-z])")
		if c_prime_target.search(lq) != null:
			return "Ví dụ, với hình hộp ABCD.A'B'C'D', vectơ AC' = AB + AD + AA'. Em hãy tính ba vectơ từ tọa độ A rồi cộng chúng."
		return "Chọn một đỉnh gốc và phân tích vectơ đến đỉnh cần tìm theo các cạnh của hình hộp. Em gửi tên các đỉnh và tọa độ đã biết nhé."
	if is_math and (lq.contains("mặt phẳng") or lq.contains("pháp tuyến")):
		return "Cần 1 điểm M và pháp tuyến n=(A;B;C). Vuông góc 2 vectơ thì lấy tích có hướng."
	if is_math and lq.contains("oxyz") and (lq.contains("đường thẳng") or lq.contains("chỉ phương")):
		return "Với đường thẳng trong Oxyz, em hãy xác định một điểm thuộc đường thẳng và một vectơ chỉ phương."
	if is_math and lq.contains("oxyz"):
		return "Em gửi thêm đề bài nhé. Em cần tìm tọa độ điểm, phương trình hay khoảng cách trong Oxyz?"
	if is_english and (lq.contains("hardly") or lq.contains("đảo ngữ")):
		return "Hardly + had + S + V3/ed + when + S + V2/ed (đảo 'had' lên trước S)."
	if is_english and (lq.contains("rút gọn") or lq.contains("mệnh đề")):
		return "Chủ động rút V-ing, bị động V3/ed; sau the first/only dùng to-V."
	if is_physics and (lq.contains("khí lý tưởng") or lq.contains("đẳng tích")):
		return "Đổi sang Kelvin trước: T(K) = t(°C) + 273, rồi đặt p1/T1 = p2/T2."
	if is_chemistry and (lq.contains("este") or lq.contains("naoh")):
		return "Thủy phân trong H+ là 2 chiều; NaOH là 1 chiều. Este của phenol ăn 2 mol NaOH."
	if is_it and (lq.contains("bảng") or lq.contains("khóa chính") or lq.contains("dữ liệu")):
		return "Tách rõ tiêu đề cột, chọn khóa chính duy nhất và khớp khóa chung khi ghép bảng."
	if lq.contains("cốt truyện") or lq.contains("sương mù"):
		return "Quán Học Bình Minh giữ nhịp học để xua Sương Mù Trì Hoãn khỏi 12 môn THPT (%s)." % _story_progress_line()
	if lq.contains("bắt đầu từ đâu") or lq.contains("tiến độ"):
		return "Bước 1: Chuông sáng ở Bình Minh -> Bước 2: Ca Solo/Nhóm -> Bước 3: Phá ấn ở Sân Boss (%s)." % _story_progress_line()
	if lq.contains("mất chuỗi") or lq.contains("chuông reo"):
		return "Chốt 1 câu sáng để giữ chuỗi; nếu lỡ đứt thì mua Khiên ở Quầy Nước hoặc cày lại từ hôm nay."
	if lq.contains("đánh boss") or lq.contains("tổ đội"):
		return "Vào Sân Boss chọn đúng môn, chọn Solo hoặc lập Tổ đội 2–4 người bằng mã phòng."
	if lq.contains("chọn món") or lq.contains("nhận xu") or lq.contains("kiếm xu"):
		return "Dậy đúng báo thức +30 Xu, xong ca học +15..40 Xu, sửa lỗi +5 Xu."
	var subj_hint_now: String = CafeStateModel.subject_label_vi(cs.burn_subject)
	return "Môn %s: em hãy tách rõ giả thiết, công thức chính rồi hỏi lại từng bước cụ thể nhé!" % subj_hint_now


func _send_npc_question() -> void:
	if _npc_ask_in_flight:
		return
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
		lbl_npc_speech.text = "%s đang xem bài..." % str(active_dialogue_npc.get("display_name"))
	if npc_box_vector_rule != null:
		npc_box_vector_rule.visible = false
	if lbl_npc_hint != null:
		lbl_npc_hint.visible = false
	_vietsub_typing = false

	var base: String = cs.resolve_effective_api_base()
	if not base.is_empty():
		var is_authed: bool = not cs.auth_token.strip_edges().is_empty()
		var npc_endpoint: String = "/v1/cafe/npc/ask" if is_authed else "/v1/cafe/npc/ask-guest"
		var url: String = base + npc_endpoint
		var body := JSON.stringify({
			"npcId": slug,
			"questionText": q_text,
			"gradeLevel": cs.grade_level,
			"subjectCode": subj,
			"recentTurns": prior_turns,
			"includeAudio": true,
			"playerContext": cs.get_player_persona_context_payload(),
		})
		if npc_http != null:
			npc_http.set_meta("last_slug", slug)
			npc_http.set_meta("last_subj_vi", subj_vi)
			npc_http.set_meta("last_question", q_text)
			npc_http.set_meta("last_endpoint", npc_endpoint)
		if cs.post_api_json_cors_safe("npc_ask", url, body):
			_npc_ask_in_flight = true
			return
		if npc_http != null and npc_http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			var headers := PackedStringArray(["Content-Type: application/json"])
			if is_authed:
				headers.append("Authorization: Bearer " + cs.auth_token)
			var err: int = npc_http.request(url, headers, HTTPClient.METHOD_POST, body)
			if err == OK:
				_npc_ask_in_flight = true
				return

	var smart_local: String = _local_smart_npc_reply(slug, subj_vi, q_text)
	cs.append_npc_turn(slug, "assistant", smart_local)
	_start_vietsub_line(smart_local, "", {}, [], "fallback_text_only")


func _on_npc_http_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_npc_ask_in_flight = false
	var slug: String = str(npc_http.get_meta("last_slug", "thay-kien-toan")) if npc_http != null else "thay-kien-toan"
	var subj_vi: String = str(npc_http.get_meta("last_subj_vi", "Toán")) if npc_http != null else "Toán"
	var last_q: String = str(npc_http.get_meta("last_question", "")) if npc_http != null else ""
	if response_code >= 200 and response_code < 300:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary:
			var raw_reply = parsed.get("replyTextVi", parsed.get("replyVi", ""))
			var reply_txt: String = str(raw_reply).strip_edges() if raw_reply != null else ""
			var raw_hint = parsed.get("followUpHintVi", "")
			var hint_txt: String = str(raw_hint).strip_edges() if raw_hint != null else ""
			var raw_wav = parsed.get("audioWavBase64", null)
			var wav_b64: String = str(raw_wav).strip_edges() if raw_wav != null else ""
			var raw_model = parsed.get("ttsModel", "")
			var tts_model: String = str(raw_model).strip_edges() if raw_model != null else ""
			var raw_voice = parsed.get("ttsVoice", "")
			var tts_voice: String = str(raw_voice).strip_edges() if raw_voice != null else ""
			var raw_status = parsed.get("ttsStatus", "")
			var tts_status: String = str(raw_status).strip_edges() if raw_status != null else ""
			if tts_status.is_empty() and wav_b64.is_empty():
				tts_status = "fallback_text_only"
			var voice_prof: Dictionary = parsed.get("voiceProfile", {}) if parsed.get("voiceProfile") is Dictionary else {}
			var segments: Array = parsed.get("vietsubSegments", []) if parsed.get("vietsubSegments") is Array else []
			var raw_npc_name = parsed.get("npcName", null)
			var npc_disp: String = str(raw_npc_name).strip_edges() if raw_npc_name != null else ""
			if npc_disp.is_empty():
				npc_disp = str(active_dialogue_npc.get("display_name")) if active_dialogue_npc != null else "Cố vấn"
			if lbl_npc_title != null:
				lbl_npc_title.text = "%s — Môn %s" % [npc_disp, subj_vi]
			if not reply_txt.is_empty():
				var combined: String = "%s %s" % [reply_txt, hint_txt] if (not hint_txt.is_empty() and not reply_txt.contains(hint_txt)) else reply_txt
				cs.append_npc_turn(slug, "assistant", combined)
				_start_vietsub_line(reply_txt, wav_b64, voice_prof, segments, tts_status, tts_voice, tts_model, hint_txt if not reply_txt.contains(hint_txt) else "")
				return
	var fallback_txt: String = _local_smart_npc_reply(slug, subj_vi, last_q)
	cs.append_npc_turn(slug, "assistant", fallback_txt)
	_start_vietsub_line(fallback_txt, "", {}, [], "fallback_text_only")


func _build_group_challenge_hud() -> void:
	# Bảng Sân Boss 12 Môn 16-Bit RPG (Co-op 2–4 & Solo) & Đài Thách Đấu Đối Kháng / Đấu Nhóm (1v1 · 2v2 · 3v3)
	boss_hud = PanelContainer.new()
	boss_hud.visible = false
	boss_hud.anchor_left = 0.06
	boss_hud.anchor_right = 0.94
	boss_hud.anchor_bottom = 1.0
	boss_hud.anchor_top = 1.0
	boss_hud.offset_top = -242
	boss_hud.offset_bottom = -64
	boss_hud.grow_vertical = Control.GROW_DIRECTION_BEGIN
	boss_hud.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_WARM))
	hud_layer.add_child(boss_hud)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 5)
	boss_hud.add_child(vb)

	var hdr_row := HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 10)
	vb.add_child(hdr_row)

	lbl_group_challenge_hdr = Label.new()
	lbl_group_challenge_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_group_challenge_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_group_challenge_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_group_challenge_hdr.add_theme_font_size_override("font_size", 16)
	lbl_group_challenge_hdr.add_theme_color_override("font_color", C_HUD_TEXT)
	hdr_row.add_child(lbl_group_challenge_hdr)

	_btn_group_toggle_subj = Button.new()
	_btn_group_toggle_subj.custom_minimum_size = Vector2(96, 32)
	_btn_group_toggle_subj.text = "Đổi môn"
	_style_btn(_btn_group_toggle_subj, false, 13)
	_btn_group_toggle_subj.pressed.connect(func() -> void:
		_group_subj_picker_open = not _group_subj_picker_open
		_refresh_group_challenge_banner()
	)
	hdr_row.add_child(_btn_group_toggle_subj)

	_boss_subj_grid = GridContainer.new()
	_boss_subj_grid.visible = false
	_boss_subj_grid.columns = 6
	_boss_subj_grid.add_theme_constant_override("h_separation", 5)
	_boss_subj_grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(_boss_subj_grid)

	_boss_subj_buttons.clear()
	for scode in CafeStateModel.CORE_9_BOSS_SUBJECTS:
		var sb := Button.new()
		sb.text = CafeStateModel.subject_label_vi(scode)
		sb.clip_text = true
		sb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_btn(sb, scode == cs.active_boss_subject, 12)
		var cap_s: String = scode
		sb.pressed.connect(func() -> void:
			_group_subj_picker_open = false
			if cs.current_zone == "group-study-room":
				cs.setup_team_pvp_lobby(cs.team_pvp_format, cap_s)
				_spawn_group_room_npcs()
				_refresh_hud_labels()
				if _whiteboard_canvas != null:
					_whiteboard_canvas.queue_redraw()
				_fetch_online_quiz_questions(cap_s)
			else:
				select_boss_subject(cap_s)
		)
		_boss_subj_grid.add_child(sb)
		_boss_subj_buttons[scode] = sb

	_team_pvp_mode_row = HBoxContainer.new()
	_team_pvp_mode_row.visible = false
	_team_pvp_mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_team_pvp_mode_row.add_theme_constant_override("separation", 8)
	vb.add_child(_team_pvp_mode_row)
	_team_pvp_fmt_buttons.clear()
	for fmt_spec in [
		{"id": "1v1", "label": "Đấu Đơn 1v1"},
		{"id": "2v2", "label": "Đấu Đôi 2v2"},
		{"id": "3v3", "label": "Đấu Đội 3v3"},
	]:
		var fb := Button.new()
		fb.text = str(fmt_spec["label"])
		_style_btn(fb, str(fmt_spec["id"]) == cs.team_pvp_format, 15)
		var cap_f: String = str(fmt_spec["id"])
		fb.pressed.connect(func() -> void:
			cs.setup_team_pvp_lobby(cap_f, cs.burn_subject)
			_refresh_group_challenge_banner()
			show_toast("Đã lập phòng %s (%s) — Hai đội cùng giải chung 1 bộ đề nhé!" % [cap_f.to_upper(), cs.team_pvp_code])
		)
		_team_pvp_mode_row.add_child(fb)
		_team_pvp_fmt_buttons[cap_f] = fb

	var fight_row := HBoxContainer.new()
	fight_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fight_row.add_theme_constant_override("separation", 10)
	vb.add_child(fight_row)

	_btn_boss_hud_primary = Button.new()
	_btn_boss_hud_primary.custom_minimum_size = Vector2(450, 42)
	_btn_boss_hud_primary.text = "Đấu Boss"
	_style_btn(_btn_boss_hud_primary, true, 16)
	_btn_boss_hud_primary.pressed.connect(func() -> void:
		if cs.current_zone == "group-study-room":
			start_team_pvp_battle_screen(cs.team_pvp_format, cs.burn_subject)
		else:
			open_raid_party_lobby("solo", 1)
	)
	fight_row.add_child(_btn_boss_hud_primary)

	_btn_boss_hud_secondary = Button.new()
	_btn_boss_hud_secondary.custom_minimum_size = Vector2(230, 42)
	_btn_boss_hud_secondary.text = "Tăng Cấp Độ Boss (+Lv)"
	_style_btn(_btn_boss_hud_secondary, false, 15)
	_btn_boss_hud_secondary.pressed.connect(func() -> void:
		if cs.current_zone == "group-study-room":
			var next_fmt: String = "3v3" if cs.team_pvp_format == "2v2" else ("1v1" if cs.team_pvp_format == "3v3" else "2v2")
			cs.setup_team_pvp_lobby(next_fmt, cs.burn_subject)
			_refresh_group_challenge_banner()
		else:
			cs.stage_level = mini(20, cs.stage_level + 1)
			select_boss_subject(cs.active_boss_subject)
	)
	fight_row.add_child(_btn_boss_hud_secondary)


func _refresh_group_challenge_banner() -> void:
	var is_group: bool = (cs.current_zone == "group-study-room")
	var shown_subj: String = cs.burn_subject if is_group else cs.active_boss_subject
	if _team_pvp_mode_row != null:
		_team_pvp_mode_row.visible = is_group
	if _boss_subj_grid != null:
		_boss_subj_grid.visible = _group_subj_picker_open
	if _btn_group_toggle_subj != null:
		_btn_group_toggle_subj.text = "Thu gọn" if _group_subj_picker_open else "Đổi môn"
	if boss_hud != null and boss_hud.visible:
		var base_h: float = -184.0 if is_group else -148.0
		boss_hud.offset_top = base_h - (76.0 if _group_subj_picker_open else 0.0)
	for sc_key in _boss_subj_buttons.keys():
		var b_ref: Button = _boss_subj_buttons[sc_key] as Button
		if b_ref != null:
			_style_btn(b_ref, str(sc_key) == shown_subj, 12)
	for f_key in _team_pvp_fmt_buttons.keys():
		var fb_ref: Button = _team_pvp_fmt_buttons[f_key] as Button
		if fb_ref != null:
			_style_btn(fb_ref, str(f_key) == cs.team_pvp_format, 15)
	if _whiteboard_canvas != null:
		_whiteboard_canvas.queue_redraw()
	if is_group:
		if cs.team_alpha_members.is_empty():
			cs.setup_team_pvp_lobby(cs.team_pvp_format, cs.burn_subject)
		if lbl_group_challenge_hdr != null:
			lbl_group_challenge_hdr.text = "ĐẤU NHÓM %s (%s) — Môn %s · Phong độ Nhóm: %d (%s)" % [
				cs.team_pvp_format.to_upper(),
				cs.team_pvp_code,
				CafeStateModel.subject_label_vi(cs.burn_subject),
				cs.pvp_elo,
				CafeStateModel.elo_rank_label_vi(cs.pvp_elo),
			]
		if _btn_boss_hud_primary != null:
			_btn_boss_hud_primary.text = "Đua đề %s" % cs.team_pvp_format.to_upper()
		if _btn_boss_hud_secondary != null:
			_btn_boss_hud_secondary.text = "Đổi thể thức"
		return

	if lbl_group_challenge_hdr != null:
		var bspec: Dictionary = CafeStateModel.get_boss_for_subject(cs.active_boss_subject)
		var subj_vi: String = CafeStateModel.subject_label_vi(cs.active_boss_subject)
		var act_n: int = int(bspec.get("act", 1))
		var mech_lbl: String = str(bspec.get("mechanic_label", ""))
		var buff_lbl: String = str(cs.get_active_drink_buff().get("label", ""))
		var cleared_tag: String = "Đã giải phóng" if cs.cleared_boss_subjects.has(cs.active_boss_subject) else "Chưa giải phóng"
		lbl_group_challenge_hdr.text = "CHƯƠNG %d/3 · %s (%s · %s) · %d/12 môn\n%s%s" % [
			act_n,
			str(bspec.get("name", "Boss")),
			subj_vi,
			cleared_tag,
			cs.cleared_boss_subjects.size(),
			mech_lbl,
			(" · Mang: %s" % buff_lbl) if not buff_lbl.is_empty() else "",
		]
	if _btn_boss_hud_primary != null:
		_btn_boss_hud_primary.text = "Đấu Boss"
	if _btn_boss_hud_secondary != null:
		_btn_boss_hud_secondary.text = "Tăng cấp Boss"


func _build_raid_party_lobby_modal() -> void:
	raid_lobby_modal = PanelContainer.new()
	raid_lobby_modal.visible = false
	raid_lobby_modal.anchor_left = 0.08
	raid_lobby_modal.anchor_right = 0.92
	raid_lobby_modal.anchor_top = 0.10
	raid_lobby_modal.anchor_bottom = 0.90
	raid_lobby_modal.add_theme_stylebox_override("panel", _make_card_style(C_NIGHT, C_BORDER_WARM))
	hud_layer.add_child(raid_lobby_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	raid_lobby_modal.add_child(vb)

	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)

	_lbl_raid_lobby_title = Label.new()
	_lbl_raid_lobby_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_raid_lobby_title.add_theme_font_size_override("font_size", 21)
	_lbl_raid_lobby_title.add_theme_color_override("font_color", C_SUNRISE)
	top_hb.add_child(_lbl_raid_lobby_title)

	var btn_close_rl := Button.new()
	btn_close_rl.text = "Đóng"
	_style_btn(btn_close_rl, false, 16)
	btn_close_rl.pressed.connect(_close_all_modals)
	top_hb.add_child(btn_close_rl)

	_lbl_raid_lobby_code = Label.new()
	_lbl_raid_lobby_code.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_raid_lobby_code.add_theme_font_size_override("font_size", 16)
	_lbl_raid_lobby_code.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	vb.add_child(_lbl_raid_lobby_code)

	var subj_pick_lbl := Label.new()
	subj_pick_lbl.text = "Chọn nhanh Môn học trước khi vào trận Boss:"
	subj_pick_lbl.add_theme_font_size_override("font_size", 15)
	subj_pick_lbl.add_theme_color_override("font_color", C_HUD_TEXT)
	vb.add_child(subj_pick_lbl)

	_raid_lobby_subj_row = GridContainer.new()
	_raid_lobby_subj_row.columns = 6
	_raid_lobby_subj_row.add_theme_constant_override("h_separation", 6)
	_raid_lobby_subj_row.add_theme_constant_override("v_separation", 5)
	vb.add_child(_raid_lobby_subj_row)
	for scode in CafeStateModel.CORE_9_BOSS_SUBJECTS:
		var s_btn := Button.new()
		s_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s_btn.custom_minimum_size = Vector2(0, 38)
		s_btn.clip_text = true
		s_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		s_btn.text = CafeStateModel.subject_label_vi(scode)
		_style_btn(s_btn, scode == cs.active_boss_subject, 14)
		var cap_scode: String = scode
		s_btn.pressed.connect(func() -> void:
			select_boss_subject(cap_scode)
			cs.setup_raid_lobby("coop" if cs.raid_members.size() > 1 else "solo", maxi(1, cs.raid_members.size()), cap_scode)
			_refresh_raid_lobby_ui()
		)
		_raid_lobby_subj_row.add_child(s_btn)

	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 8)
	vb.add_child(mode_hb)
	_raid_mode_btns.clear()
	for m_opt in [
		{"mode": "solo", "sz": 1, "label": "Đánh Đơn (Solo 1)"},
		{"mode": "coop", "sz": 2, "label": "Tổ Đội 2 Người"},
		{"mode": "coop", "sz": 3, "label": "Tổ Đội 3 Người"},
		{"mode": "coop", "sz": 4, "label": "Tổ Đội 4 Người"},
	]:
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.text = str(m_opt["label"])
		mb.set_meta("party_sz", int(m_opt["sz"]))
		_style_btn(mb, int(m_opt["sz"]) == cs.raid_target_party_size, 16)
		var c_mode: String = str(m_opt["mode"])
		var c_sz: int = int(m_opt["sz"])
		mb.pressed.connect(func() -> void:
			cs.setup_raid_lobby(c_mode, c_sz, cs.active_boss_subject)
			_refresh_raid_lobby_ui()
		)
		mode_hb.add_child(mb)
		_raid_mode_btns.append(mb)

	_raid_party_cards_hb = HBoxContainer.new()
	_raid_party_cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_raid_party_cards_hb.add_theme_constant_override("separation", 10)
	vb.add_child(_raid_party_cards_hb)

	var foot_hb := HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_hb.add_theme_constant_override("separation", 10)
	vb.add_child(foot_hb)

	_btn_raid_ai_toggle = Button.new()
	_btn_raid_ai_toggle.custom_minimum_size = Vector2(240, 48)
	_btn_raid_ai_toggle.text = "+ Ghép bạn đồng hành"
	_style_btn(_btn_raid_ai_toggle, false, 15)
	_btn_raid_ai_toggle.pressed.connect(func() -> void:
		cs.toggle_raid_ai_allies()
		_refresh_raid_lobby_ui()
	)
	foot_hb.add_child(_btn_raid_ai_toggle)

	_btn_raid_ready = Button.new()
	_btn_raid_ready.custom_minimum_size = Vector2(250, 48)
	_btn_raid_ready.text = "BẤM SẴN SÀNG"
	_style_btn(_btn_raid_ready, false, 16)
	_btn_raid_ready.pressed.connect(func() -> void:
		cs.toggle_player_raid_ready()
		_refresh_raid_lobby_ui()
	)
	foot_hb.add_child(_btn_raid_ready)

	_btn_raid_start_battle = Button.new()
	_btn_raid_start_battle.custom_minimum_size = Vector2(360, 48)
	_btn_raid_start_battle.text = "Vào đấu Boss"
	_style_btn(_btn_raid_start_battle, true, 16)
	_btn_raid_start_battle.pressed.connect(func() -> void:
		if not cs.can_start_raid_battle():
			if cs.raid_mode == "coop" and not cs.raid_include_ai_allies:
				show_toast("Chưa có bạn bè vào vị trí trống — hãy bấm '+ Ghép bạn đồng hành' hoặc chọn 'Đánh Đơn (Solo 1)'!")
			else:
				show_toast("Hãy bấm SẴN SÀNG trước khi vào trận Boss!")
			return
		cs.start_raid_battle()
		open_diagnostic_quiz_session("boss_battle", cs.active_boss_subject)
	)
	foot_hb.add_child(_btn_raid_start_battle)


func open_raid_party_lobby(mode_str: String = "solo", party_size: int = 1) -> void:
	_close_all_modals()
	cs.setup_raid_lobby(mode_str, party_size, cs.active_boss_subject)
	_refresh_raid_lobby_ui()
	raid_lobby_modal.visible = true


func _refresh_raid_lobby_ui() -> void:
	if raid_lobby_modal == null:
		return
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(cs.active_boss_subject)
	var subj_vi: String = CafeStateModel.subject_label_vi(cs.active_boss_subject)
	_lbl_raid_lobby_title.text = "PHÒNG THỬ THÁCH — %s (Môn %s · Cấp %d · Thể lực %d)" % [
		str(bspec.get("name", "Thử thách THPT")),
		subj_vi,
		cs.stage_level,
		cs.raid_boss_max_hp,
	]
	_lbl_raid_lobby_code.text = "Mã mời bạn bè: #%s · Mặc định đánh đơn; khi lập đội 2–4 người cần mời bạn thật hoặc bật '+ Ghép bạn đồng hành'." % cs.raid_room_code

	for mb in _raid_mode_btns:
		if is_instance_valid(mb):
			_style_btn(mb, int(mb.get_meta("party_sz", 1)) == cs.raid_target_party_size, 15)

	if _btn_raid_ai_toggle != null:
		_btn_raid_ai_toggle.visible = (cs.raid_mode == "coop")
		_btn_raid_ai_toggle.text = "Đã ghép đồng hành [Bấm tắt]" if cs.raid_include_ai_allies else "+ Ghép bạn đồng hành"
		_style_btn(_btn_raid_ai_toggle, cs.raid_include_ai_allies, 15)

	if _raid_lobby_subj_row != null:
		var children_s: Array = _raid_lobby_subj_row.get_children()
		for si in range(mini(children_s.size(), CafeStateModel.CORE_9_BOSS_SUBJECTS.size())):
			var s_btn: Button = children_s[si] as Button
			if s_btn != null:
				_style_btn(s_btn, CafeStateModel.CORE_9_BOSS_SUBJECTS[si] == cs.active_boss_subject, 14)

	for child in _raid_party_cards_hb.get_children():
		child.queue_free()

	for m in cs.raid_members:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rdy: bool = bool(m.get("is_ready", false))
		var is_empty: bool = bool(m.get("is_empty_slot", false))
		var card_bg: Color = C_NIGHT if is_empty else (C_TEAL_SOFT if rdy else C_HUD_ELEVATED)
		var card_bd: Color = C_BORDER_SUBTLE if is_empty else (C_TEAL if rdy else C_BORDER_WARM)
		card.add_theme_stylebox_override("panel", _make_card_style(card_bg, card_bd))
		_raid_party_cards_hb.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var h_slug: String = str(m.get("hero_id", ""))
		var icon_tex: Texture2D = _load_hero_portrait_icon(h_slug) if (not is_empty and not h_slug.is_empty()) else null
		if icon_tex != null:
			var tr := TextureRect.new()
			tr.texture = icon_tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(88, 88)
			cvb.add_child(tr)

		var l_name := Label.new()
		l_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_name.add_theme_font_size_override("font_size", 18)
		l_name.add_theme_color_override("font_color", C_HUD_MUTED if is_empty else C_SUNRISE)
		l_name.text = str(m.get("alias", "Thành viên"))
		cvb.add_child(l_name)

		var l_role := Label.new()
		l_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_role.add_theme_font_size_override("font_size", 14)
		l_role.add_theme_color_override("font_color", C_HUD_MUTED if is_empty else C_HUD_TEXT)
		if is_empty:
			l_role.text = str(m.get("role", "Chờ mời bạn bè"))
		else:
			l_role.text = "%s\nThể lực %d/%d · Nội lực %d/100\n%s" % [
				str(m.get("role", "Chiến binh")),
				int(m.get("hp", 100)),
				int(m.get("max_hp", 100)),
				int(m.get("mp", 40)),
				"[ĐÃ SẴN SÀNG]" if rdy else "[CHỜ SẴN SÀNG]",
			]
		cvb.add_child(l_role)

	var leader_rdy: bool = not cs.raid_members.is_empty() and bool(cs.raid_members[0].get("is_ready", false))
	_btn_raid_ready.text = "ĐÃ SẴN SÀNG [OK] (Bấm để hủy)" if leader_rdy else "BẤM SẴN SÀNG"
	_style_btn(_btn_raid_ready, leader_rdy, 16)
	_btn_raid_start_battle.disabled = not cs.can_start_raid_battle()


func start_team_pvp_battle_screen(fmt: String = "2v2", subject_code: String = "TOAN") -> void:
	cs.setup_team_pvp_lobby(fmt, subject_code)
	cs.start_team_pvp_race()
	open_diagnostic_quiz_session("team_pvp", cs.burn_subject)


func _build_diagnostic_quiz_modal() -> void:
	# Bảng Đề Chuẩn THPT GDPT 2018 đủ 3 Phần rõ chữ (Phần I · Phần II Đúng/Sai a,b,c,d · Phần III Trả lời ngắn)
	quiz_modal = PanelContainer.new()
	quiz_modal.visible = false
	quiz_modal.anchor_left = 0.07
	quiz_modal.anchor_right = 0.93
	quiz_modal.anchor_top = 0.06
	quiz_modal.anchor_bottom = 0.89
	quiz_modal.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_WARM))
	hud_layer.add_child(quiz_modal)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	quiz_modal.add_child(root_vb)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 8)
	root_vb.add_child(top_r)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scroll.add_child(vb)

	_lbl_quiz_hdr = Label.new()
	_lbl_quiz_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_quiz_hdr.clip_text = true
	_lbl_quiz_hdr.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_quiz_hdr.add_theme_font_size_override("font_size", 16)
	_lbl_quiz_hdr.add_theme_color_override("font_color", C_SUNRISE)
	top_r.add_child(_lbl_quiz_hdr)

	_lbl_quiz_burn_timer = Label.new()
	_lbl_quiz_burn_timer.text = "00:00"
	_lbl_quiz_burn_timer.add_theme_font_size_override("font_size", 15)
	_lbl_quiz_burn_timer.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	top_r.add_child(_lbl_quiz_burn_timer)

	var regen_q := Button.new()
	regen_q.text = "Đổi đề"
	_style_btn(regen_q, true, 14)
	regen_q.pressed.connect(func() -> void:
		var cur_s: String = str(_quiz_set[0].get("subject", cs.burn_subject)) if not _quiz_set.is_empty() else cs.burn_subject
		_online_quiz_extra.clear()
		open_diagnostic_quiz_session(_quiz_mode, cur_s)
	)
	top_r.add_child(regen_q)

	var close_q := Button.new()
	close_q.text = "Đóng"
	_style_btn(close_q, false, 14)
	close_q.pressed.connect(_on_quiz_close_pressed)
	top_r.add_child(close_q)

	# --- T138: Khung Chiến Đấu 16-Bit RPG (HP Boss, HP/MP từng thành viên, Combo & Tuyệt Kỹ) ---
	_rpg_battle_hud_box = PanelContainer.new()
	_rpg_battle_hud_box.visible = false
	_rpg_battle_hud_box.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_WARM))
	vb.add_child(_rpg_battle_hud_box)

	var rpg_vb := VBoxContainer.new()
	rpg_vb.add_theme_constant_override("separation", 5)
	_rpg_battle_hud_box.add_child(rpg_vb)

	var boss_top_hb := HBoxContainer.new()
	rpg_vb.add_child(boss_top_hb)

	_lbl_rpg_boss_title = Label.new()
	_lbl_rpg_boss_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_rpg_boss_title.add_theme_font_size_override("font_size", 18)
	_lbl_rpg_boss_title.add_theme_color_override("font_color", C_SUNRISE)
	boss_top_hb.add_child(_lbl_rpg_boss_title)

	_lbl_rpg_combo_badge = Label.new()
	_lbl_rpg_combo_badge.add_theme_font_size_override("font_size", 18)
	_lbl_rpg_combo_badge.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	boss_top_hb.add_child(_lbl_rpg_combo_badge)

	var dyn_panel_w: float = minf(720.0, maxf(240.0, get_viewport().get_visible_rect().size.x * 0.86))
	_bar_rpg_boss_hp = ProgressBar.new()
	_bar_rpg_boss_hp.custom_minimum_size = Vector2(minf(680.0, dyn_panel_w), 22)
	_bar_rpg_boss_hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_rpg_boss_hp.show_percentage = false
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = C_NIGHT
	hp_bg.set_corner_radius_all(6)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = C_CORAL
	hp_fill.set_corner_radius_all(6)
	_bar_rpg_boss_hp.add_theme_stylebox_override("background", hp_bg)
	_bar_rpg_boss_hp.add_theme_stylebox_override("fill", hp_fill)
	rpg_vb.add_child(_bar_rpg_boss_hp)

	_lbl_rpg_boss_bark = Label.new()
	_lbl_rpg_boss_bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_rpg_boss_bark.add_theme_font_size_override("font_size", 15)
	_lbl_rpg_boss_bark.add_theme_color_override("font_color", C_HUD_TEXT)
	rpg_vb.add_child(_lbl_rpg_boss_bark)

	_rpg_party_strip_hb = HBoxContainer.new()
	_rpg_party_strip_hb.add_theme_constant_override("separation", 8)
	rpg_vb.add_child(_rpg_party_strip_hb)

	_btn_rpg_ultimate = Button.new()
	_btn_rpg_ultimate.visible = false
	_btn_rpg_ultimate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_rpg_ultimate.text = "ĐỦ 100 NỘI LỰC: BẬT TUYỆT KỸ TỔ ĐỘI (x2.0 SÁT THƯƠNG + HỒI PHỤC)"
	_style_btn(_btn_rpg_ultimate, true, 16)
	_btn_rpg_ultimate.pressed.connect(func() -> void:
		_armed_ultimate = not _armed_ultimate
		_refresh_rpg_battle_hud()
	)
	rpg_vb.add_child(_btn_rpg_ultimate)

	# --- T138: Bảng Tỷ Số Đấu Nhóm Thời Gian Thực (1v1 / 2v2 / 3v3) ---
	_team_pvp_hud_box = PanelContainer.new()
	_team_pvp_hud_box.visible = false
	_team_pvp_hud_box.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_TEAL_BRIGHT))
	vb.add_child(_team_pvp_hud_box)

	_lbl_team_pvp_score = Label.new()
	_lbl_team_pvp_score.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_team_pvp_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_team_pvp_score.add_theme_font_size_override("font_size", 17)
	_lbl_team_pvp_score.add_theme_color_override("font_color", C_HUD_TEXT)
	_team_pvp_hud_box.add_child(_lbl_team_pvp_score)

	var part_banner := PanelContainer.new()
	part_banner.add_theme_stylebox_override("panel", _make_card_style(C_TEAL_SOFT, C_TEAL))
	vb.add_child(part_banner)

	var part_col := HBoxContainer.new()
	part_col.add_theme_constant_override("separation", 10)
	part_banner.add_child(part_col)

	_lbl_quiz_part_badge = Label.new()
	_lbl_quiz_part_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_quiz_part_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_quiz_part_badge.add_theme_font_size_override("font_size", 15)
	_lbl_quiz_part_badge.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	part_col.add_child(_lbl_quiz_part_badge)

	_lbl_quiz_topic = Label.new()
	_lbl_quiz_topic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_quiz_topic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_quiz_topic.add_theme_font_size_override("font_size", 15)
	_lbl_quiz_topic.add_theme_color_override("font_color", C_INK)
	part_col.add_child(_lbl_quiz_topic)

	_quiz_passage_box = PanelContainer.new()
	_quiz_passage_box.visible = false
	_quiz_passage_box.add_theme_stylebox_override("panel", _make_card_style(C_CARD, C_BORDER_WARM))
	vb.add_child(_quiz_passage_box)

	_lbl_quiz_passage = Label.new()
	_lbl_quiz_passage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_quiz_passage.add_theme_font_size_override("font_size", 16)
	_lbl_quiz_passage.add_theme_color_override("font_color", C_INK)
	_quiz_passage_box.add_child(_lbl_quiz_passage)

	# Lớp Trang Giấy Đọc Đề Dịu Mắt (#F7F7F2 + chữ #1B2741)
	var quiz_paper_card := PanelContainer.new()
	quiz_paper_card.add_theme_stylebox_override("panel", _make_card_style(C_PAPER, C_OUTLINE))
	vb.add_child(quiz_paper_card)

	var paper_vb := VBoxContainer.new()
	paper_vb.add_theme_constant_override("separation", 10)
	quiz_paper_card.add_child(paper_vb)

	_quiz_diagram_box = PanelContainer.new()
	_quiz_diagram_box.visible = false
	_quiz_diagram_box.add_theme_stylebox_override("panel", _make_card_style(C_CARD, C_OUTLINE))
	paper_vb.add_child(_quiz_diagram_box)

	_quiz_diagram_canvas = Control.new()
	_quiz_diagram_canvas.custom_minimum_size = Vector2(minf(560.0, dyn_panel_w), 156)
	_quiz_diagram_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quiz_diagram_canvas.draw.connect(_draw_quiz_diagram_canvas)
	_quiz_diagram_box.add_child(_quiz_diagram_canvas)

	_lbl_quiz_prompt = Label.new()
	_lbl_quiz_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_quiz_prompt.custom_minimum_size = Vector2(dyn_panel_w, 52)
	_lbl_quiz_prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_quiz_prompt.add_theme_font_size_override("font_size", 19)
	_lbl_quiz_prompt.add_theme_color_override("font_color", C_INK)
	paper_vb.add_child(_lbl_quiz_prompt)

	# --- Khối PHẦN I: 4 phương án A, B, C, D ---
	_quiz_mcq_box = VBoxContainer.new()
	_quiz_mcq_box.add_theme_constant_override("separation", 10)
	paper_vb.add_child(_quiz_mcq_box)
	_quiz_opt_buttons.clear()
	for idx in range(4):
		var ob := Button.new()
		ob.custom_minimum_size = Vector2(0, 48)
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ob.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_paper_btn(ob, 18)
		var captured_idx: int = idx
		ob.pressed.connect(func() -> void:
			_submit_diagnostic_choice(captured_idx)
		)
		_quiz_mcq_box.add_child(ob)
		_quiz_opt_buttons.append(ob)

	# --- Khối PHẦN II: 4 mệnh đề Đúng / Sai a), b), c), d) ---
	_quiz_tf_box = VBoxContainer.new()
	_quiz_tf_box.visible = false
	_quiz_tf_box.add_theme_constant_override("separation", 6)
	paper_vb.add_child(_quiz_tf_box)
	_quiz_tf_stmt_labels.clear()
	_quiz_tf_explain_labels.clear()
	_quiz_tf_true_btns.clear()
	_quiz_tf_false_btns.clear()
	for s_idx in range(4):
		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", _make_card_style(C_CARD, C_OUTLINE))
		_quiz_tf_box.add_child(row_card)

		var row_vb := VBoxContainer.new()
		row_vb.add_theme_constant_override("separation", 4)
		row_card.add_child(row_vb)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 8)
		row_vb.add_child(row_hb)

		var slbl := Label.new()
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slbl.add_theme_font_size_override("font_size", 16)
		slbl.add_theme_color_override("font_color", C_INK)
		row_hb.add_child(slbl)
		_quiz_tf_stmt_labels.append(slbl)

		var bt := Button.new()
		bt.custom_minimum_size = Vector2(74, 42)
		bt.text = "ĐÚNG"
		_style_paper_btn(bt, 14)
		var cap_si: int = s_idx
		bt.pressed.connect(func() -> void:
			_set_quiz_tf_choice(cap_si, true)
		)
		row_hb.add_child(bt)
		_quiz_tf_true_btns.append(bt)

		var bf := Button.new()
		bf.custom_minimum_size = Vector2(68, 42)
		bf.text = "SAI"
		_style_paper_btn(bf, 14)
		bf.pressed.connect(func() -> void:
			_set_quiz_tf_choice(cap_si, false)
		)
		row_hb.add_child(bf)
		_quiz_tf_false_btns.append(bf)

		var ex_lbl := Label.new()
		ex_lbl.visible = false
		ex_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ex_lbl.add_theme_font_size_override("font_size", 14)
		ex_lbl.add_theme_color_override("font_color", C_CORAL)
		row_vb.add_child(ex_lbl)
		_quiz_tf_explain_labels.append(ex_lbl)

	_btn_quiz_submit_tf = Button.new()
	_btn_quiz_submit_tf.custom_minimum_size = Vector2(420, 48)
	_btn_quiz_submit_tf.text = "Chấm Phần II (4 mệnh đề a, b, c, d)"
	_style_btn(_btn_quiz_submit_tf, true, 18)
	_btn_quiz_submit_tf.pressed.connect(_submit_diagnostic_true_false)
	_quiz_tf_box.add_child(_btn_quiz_submit_tf)

	# --- Khối PHẦN III: Trả lời ngắn (tự tính & điền đáp số) ---
	_quiz_short_box = VBoxContainer.new()
	_quiz_short_box.visible = false
	_quiz_short_box.add_theme_constant_override("separation", 8)
	paper_vb.add_child(_quiz_short_box)

	_lbl_quiz_short_hint = Label.new()
	_lbl_quiz_short_hint.add_theme_font_size_override("font_size", 16)
	_lbl_quiz_short_hint.add_theme_color_override("font_color", C_TEAL)
	_quiz_short_box.add_child(_lbl_quiz_short_hint)

	var short_hb := HBoxContainer.new()
	short_hb.add_theme_constant_override("separation", 10)
	_quiz_short_box.add_child(short_hb)

	_input_quiz_short = LineEdit.new()
	_input_quiz_short.max_length = 4
	_input_quiz_short.placeholder_text = "Nhập đáp số (VD: 18 · 2,7 · -4,5)..."
	_input_quiz_short.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_quiz_short.custom_minimum_size = Vector2(360, 50)
	_input_quiz_short.add_theme_font_size_override("font_size", 20)
	_style_paper_input(_input_quiz_short)
	_input_quiz_short.text_submitted.connect(func(_t: String) -> void:
		_submit_diagnostic_short_answer()
	)
	short_hb.add_child(_input_quiz_short)

	_btn_quiz_submit_short = Button.new()
	_btn_quiz_submit_short.custom_minimum_size = Vector2(260, 50)
	_btn_quiz_submit_short.text = "Chấm Đáp Số Phần III"
	_style_btn(_btn_quiz_submit_short, true, 18)
	_btn_quiz_submit_short.pressed.connect(_submit_diagnostic_short_answer)
	short_hb.add_child(_btn_quiz_submit_short)

	_quiz_diag_box = PanelContainer.new()
	_quiz_diag_box.visible = false
	_quiz_diag_box.add_theme_stylebox_override("panel", _make_card_style(C_TEAL_SOFT, C_TEAL))
	vb.add_child(_quiz_diag_box)

	_lbl_quiz_diag = Label.new()
	_lbl_quiz_diag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_quiz_diag.add_theme_font_size_override("font_size", 17)
	_lbl_quiz_diag.add_theme_color_override("font_color", C_INK)
	_quiz_diag_box.add_child(_lbl_quiz_diag)

	_btn_quiz_next = Button.new()
	_btn_quiz_next.visible = false
	_btn_quiz_next.custom_minimum_size = Vector2(320, 48)
	_btn_quiz_next.text = "Sang phần tiếp theo"
	_style_btn(_btn_quiz_next, true, 18)
	_btn_quiz_next.pressed.connect(_advance_diagnostic_quiz)
	vb.add_child(_btn_quiz_next)


func open_diagnostic_quiz_session(mode: String, subject_code: String) -> void:
	_close_all_modals()
	_quiz_mode = mode
	_armed_ultimate = false
	var clean_subj_open: String = subject_code.strip_edges().to_upper()
	if _quiz_mode == "boss_battle":
		if cs.raid_status != "IN_BATTLE":
			cs.setup_raid_lobby("solo", 1, clean_subj_open)
			cs.raid_members[0]["is_ready"] = true
			cs.start_raid_battle()
		start_live_onmap_boss_raid(clean_subj_open)
		return
	elif _quiz_mode == "team_pvp" and cs.team_pvp_status != "IN_PROGRESS":
		cs.setup_team_pvp_lobby(cs.team_pvp_format, clean_subj_open)
		cs.start_team_pvp_race()

	var target_count: int = 1 if _quiz_mode == "break_check" else 3
	_quiz_set = cs.get_questions_for_subject(clean_subj_open, target_count)
	if _quiz_mode == "break_check" and _quiz_set.size() > 1:
		_quiz_set = [_quiz_set[0]]
	var had_cached_live: bool = false
	if not _online_quiz_extra.is_empty():
		var matching_live: Array[Dictionary] = []
		for oq in _online_quiz_extra:
			if str(oq.get("subject", "")).to_upper() == clean_subj_open:
				matching_live.append(oq)
		if not matching_live.is_empty():
			_quiz_set = [matching_live[0]] if _quiz_mode == "break_check" else matching_live
			_online_quiz_extra.clear()
			had_cached_live = true
	if not had_cached_live:
		_fetch_online_quiz_questions(clean_subj_open)
	_quiz_idx = 0
	_quiz_correct_count = 0
	_quiz_burn_accum_sec = 0.0
	_quiz_current_q_sec = 0.0
	_quiz_answered_total = 0
	_session_review_log.clear()
	_focus_checkout_opened_msec = Time.get_ticks_msec() if _quiz_mode == "focus_check" else 0
	if chat_bar != null:
		chat_bar.visible = false
	_render_current_diagnostic_question()
	quiz_modal.visible = _quiz_idx < _quiz_set.size()


func _tick_focus_checkout_countdown() -> void:
	if quiz_modal == null or not quiz_modal.visible or _quiz_mode != "focus_check" or _focus_checkout_opened_msec <= 0:
		return
	var elapsed_sec: int = maxi(0, int((Time.get_ticks_msec() - _focus_checkout_opened_msec) / 1000))
	var rem_sec: int = maxi(0, 90 - elapsed_sec)
	if _lbl_quiz_hdr != null and not _quiz_set.is_empty():
		_lbl_quiz_hdr.text = "CHỐT CA 3 CÂU (%ds) — Câu %d/%d (%s)" % [rem_sec, _quiz_idx + 1, _quiz_set.size(), cs.grade_level]
	if elapsed_sec > 90:
		_focus_checkout_opened_msec = 0
		_close_all_modals()
		cs.finish_focus_for_checkup()
		cs.complete_focus_checkout(_quiz_correct_count, 91)
		_refresh_hud_labels()


func _refresh_rpg_battle_hud() -> void:
	if _rpg_battle_hud_box == null:
		return
	var show_raid: bool = (_quiz_mode == "boss_battle")
	_rpg_battle_hud_box.visible = show_raid
	if _team_pvp_hud_box != null:
		_team_pvp_hud_box.visible = (_quiz_mode == "team_pvp")
		if _quiz_mode == "team_pvp":
			var sb: Dictionary = cs.get_team_pvp_scoreboard()
			_lbl_team_pvp_score.text = "ĐUA ĐỀ CHUNG %s (%s) — ĐỘI ĐỎ · ALPHA: %d điểm  [VS]  ĐỘI XANH · OMEGA: %d điểm (Chính xác + Tốc độ)" % [
				str(sb["format"]).to_upper(),
				str(sb["code"]),
				int(sb["alpha_score"]),
				int(sb["omega_score"]),
			]
	if not show_raid:
		return

	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(cs.active_boss_subject)
	_lbl_rpg_boss_title.text = "THỬ THÁCH: %s (Cấp %d) — Thể lực: %d / %d" % [
		str(bspec.get("name", "Thử thách THPT")),
		cs.stage_level,
		cs.raid_boss_hp,
		cs.raid_boss_max_hp,
	]
	_lbl_rpg_combo_badge.text = "CHUỖI ĐÒN ĐỘI x%d · Đòn mạnh <=18s" % cs.raid_party_combo
	_bar_rpg_boss_hp.max_value = maxi(1, cs.raid_boss_max_hp)
	_bar_rpg_boss_hp.value = clampi(cs.raid_boss_hp, 0, cs.raid_boss_max_hp)
	_lbl_rpg_boss_bark.text = cs.raid_last_bark_vi

	for ch in _rpg_party_strip_hb.get_children():
		ch.queue_free()
	for m in cs.raid_members:
		var p_card := PanelContainer.new()
		p_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var alive: bool = int(m.get("hp", 0)) > 0
		p_card.add_theme_stylebox_override(
			"panel",
			_make_card_style(
				C_TEAL_SOFT if alive else C_CORAL_SOFT,
				C_TEAL if alive else C_CORAL
			)
		)
		_rpg_party_strip_hb.add_child(p_card)

		var pl := Label.new()
		pl.add_theme_font_size_override("font_size", 14)
		pl.add_theme_color_override("font_color", C_HUD_TEXT)
		pl.text = "%s\nThể lực %d/%d · Nội lực %d/100" % [
			str(m.get("alias", "Đội viên")),
			int(m.get("hp", 0)),
			int(m.get("max_hp", 100)),
			int(m.get("mp", 0)),
		]
		p_card.add_child(pl)

	var leader_mp: int = int(cs.raid_members[0].get("mp", 0)) if not cs.raid_members.is_empty() else 0
	_btn_rpg_ultimate.visible = (leader_mp >= 100)
	if leader_mp >= 100:
		_btn_rpg_ultimate.text = "ĐÃ BẬT TUYỆT KỸ TỔ ĐỘI 2.0x CHO ĐÒN NÀY!" if _armed_ultimate else "ĐỦ 100 NỘI LỰC: BẤM KÍCH HOẠT TUYỆT KỸ TỔ ĐỘI (x2.0 SÁT THƯƠNG + HỒI PHỤC)"


func _set_quiz_tf_choice(stmt_idx: int, val: bool) -> void:
	if _quiz_answered_current or stmt_idx < 0 or stmt_idx >= 4:
		return
	_quiz_tf_choices[stmt_idx] = val
	if val:
		_style_btn(_quiz_tf_true_btns[stmt_idx], true, 16)
		_style_paper_btn(_quiz_tf_false_btns[stmt_idx], 16)
	else:
		_style_paper_btn(_quiz_tf_true_btns[stmt_idx], 16)
		_style_btn(_quiz_tf_false_btns[stmt_idx], true, 16)
	_refresh_quiz_tf_submit_btn()


func _refresh_quiz_tf_submit_btn() -> void:
	if _btn_quiz_submit_tf == null:
		return
	var chosen_n: int = 0
	for c in _quiz_tf_choices:
		if c != null:
			chosen_n += 1
	if chosen_n < 4:
		_btn_quiz_submit_tf.text = "Chọn đủ 4 ý Đúng / Sai (%d/4 đã chọn)" % chosen_n
		_style_btn(_btn_quiz_submit_tf, false, 17)
	else:
		_btn_quiz_submit_tf.text = "Chấm Phần II (đã chọn đủ 4/4 ý)"
		_style_btn(_btn_quiz_submit_tf, true, 18)


static func _fmt_num_vn(v: float) -> String:
	var s: String = "%.3f" % v
	while s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	if s.ends_with("."):
		s = s.substr(0, s.length() - 1)
	if s == "-0" or s.is_empty():
		return "0"
	return s.replace(".", ",")


func _detect_quiz_diagram_kind(q: Dictionary) -> String:
	var topic_low: String = (str(q.get("topic_id", "")) + " " + str(q.get("topic_title", "")) + " " + str(q.get("q", ""))).to_lower()
	var spec_d: Variant = q.get("diagram_spec", q.get("diagramSpec", null))
	if spec_d is Dictionary and not str((spec_d as Dictionary).get("kind", "")).is_empty():
		var req_kind: String = str((spec_d as Dictionary).get("kind", ""))
		# Chặn cứng lỗi gắn nhầm đồ thị hàm số sang câu Thống kê / Xác suất / Oxyz
		if req_kind in ["function_graph", "function_curve", "variation_table"]:
			if topic_low.contains("tứ phân vị") or topic_low.contains("ghép nhóm") or topic_low.contains("xác suất") or topic_low.contains("bayes") or topic_low.contains("oxyz"):
				return ""
		return req_kind
	var subj: String = str(q.get("subject", "TOAN")).to_upper()
	var blob: String = (str(q.get("topic_title", "")) + " " + str(q.get("q", ""))).to_lower()
	if subj == "TOAN":
		if blob.contains("oxyz") or blob.contains("tọa độ trong không gian") or blob.contains("véc-tơ") or blob.contains("vectơ"):
			return "oxyz_axes"
		if blob.contains("hình chóp") or blob.contains("tứ diện") or blob.contains("lăng trụ"):
			return "space_pyramid"
		if blob.contains("bảng biến thiên"):
			return "variation_table"
		if blob.contains("cực trị") or blob.contains("đồng biến") or blob.contains("tiệm cận") or blob.contains("đồ thị"):
			return "function_curve"
	elif subj == "VAT_LY":
		if blob.contains("từ thông") and blob.contains("khung"):
			return "magnetic_loop"
		if blob.contains("rlc") or (blob.contains("điện áp xoay chiều") and (blob.contains("cuộn cảm") or blob.contains("tụ điện"))):
			return "wave_circuit"
		if blob.contains("đẳng nhiệt") or blob.contains("đẳng tích") or blob.contains("đẳng áp") or blob.contains("boyle") or blob.contains("charles"):
			return "pv_diagram"
		if blob.contains("đun nóng") or blob.contains("hóa hơi") or blob.contains("nóng chảy") or blob.contains("nhiệt dung riêng"):
			return "heating_curve"
		if blob.contains("dao động") or blob.contains("con lắc") or blob.contains("sóng"):
			return "harmonic_wave"
	elif subj == "HOA_HOC":
		if blob.contains("pin điện") or blob.contains("suất điện động") or blob.contains("điện cực chuẩn"):
			return "electrochem_cell"
		if blob.contains("ph =") or blob.contains("thang ph"):
			return "ph_scale_bar"
	elif subj == "CONG_NGHE_CN":
		if blob.contains("3 pha") or blob.contains("ba pha"):
			return "three_phase_circuit"
	elif subj == "CONG_NGHE_NN":
		if blob.contains("ph"):
			return "ph_scale_bar"
	return ""


func _draw_focus_clock_dial() -> void:
	if _focus_clock_dial == null or cs == null:
		return
	var sz: Vector2 = _focus_clock_dial.size
	var cx: float = sz.x * 0.5
	var cy: float = sz.y * 0.5
	var r: float = minf(cx, cy) - 2.0
	var center := Vector2(cx, cy)
	var is_break: bool = (cs.pomodoro_phase == "BREAK")
	var total_sec: float = maxf(60.0, float(5 * 60 if is_break else cs.burn_duration_minutes * 60))
	var rem_ratio: float = 0.0 if cs.burn_completed_unclaimed else clampf(float(cs.burn_remaining_seconds) / total_sec, 0.0, 1.0)
	var arc_col: Color = Color(0.84, 0.34, 0.16) if is_break else (C_TEAL if cs.burn_running else Color(0.54, 0.42, 0.24))
	# Mặt đồng hồ cơ giấy kem + viền đồng cổ
	_focus_clock_dial.draw_circle(center, r, Color(0.99, 0.96, 0.88, 1.0))
	_focus_clock_dial.draw_arc(center, r, 0.0, TAU, 32, Color(0.545, 0.341, 0.165, 1.0), 2.2)
	# Vạch giờ 12, 3, 6, 9
	for ti in range(4):
		var ang: float = -PI * 0.5 + float(ti) * (PI * 0.5)
		var p_in := center + Vector2(cos(ang), sin(ang)) * (r - 4.2)
		var p_out := center + Vector2(cos(ang), sin(ang)) * (r - 1.5)
		_focus_clock_dial.draw_line(p_in, p_out, Color(0.36, 0.24, 0.12, 0.85), 1.4)
	# Vòng cung thời gian còn lại
	if rem_ratio > 0.01:
		_focus_clock_dial.draw_arc(center, r - 2.8, -PI * 0.5, -PI * 0.5 + rem_ratio * TAU, 32, arc_col, 2.4)
	# Kim phút đồng hồ quay theo phần thời gian còn lại
	var hand_ang: float = -PI * 0.5 + (1.0 - rem_ratio) * TAU
	var hand_tip := center + Vector2(cos(hand_ang), sin(hand_ang)) * (r - 5.2)
	_focus_clock_dial.draw_line(center, hand_tip, C_INK, 1.8)
	_focus_clock_dial.draw_circle(center, 1.8, arc_col)


func _draw_quiz_diagram_canvas() -> void:
	if _quiz_diagram_canvas == null or _quiz_diagram_kind.is_empty():
		return
	var w: float = maxf(320.0, _quiz_diagram_canvas.size.x)
	var h: float = maxf(140.0, _quiz_diagram_canvas.size.y)
	var fnt: Font = ThemeDB.fallback_font
	var params: Dictionary = _quiz_diagram_spec.get("params", {}) if _quiz_diagram_spec.get("params", null) is Dictionary else {}
	var title_txt: String = CafeStateModel.format_math_chem_vi(str(_quiz_diagram_spec.get("titleVi", "")))
	if not title_txt.is_empty() and fnt != null:
		_quiz_diagram_canvas.draw_string(fnt, Vector2(10, 14), title_txt.substr(0, 62), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)

	if _quiz_diagram_kind == "shaded_region":
		var sh_type: String = str(params.get("shape", "dual_parabola_eye"))
		var cx_s: float = w * 0.50
		if sh_type == "wall_semicircle_parabola":
			var w_val: float = float(params.get("width", 6.0))
			var h_val: float = float(params.get("height", 3.0))
			var b_val: float = float(params.get("halfSpan", w_val * 0.25))
			var hp_val: float = float(params.get("parabolaHeight", h_val * 0.67))
			var rx_w: float = minf(w * 0.34, h - 42.0)
			var yb: float = h - 22.0
			var yt: float = yb - rx_w
			_quiz_diagram_canvas.draw_rect(Rect2(cx_s - rx_w, yt, rx_w * 2.0, rx_w), Color(0.07, 0.43, 0.45, 0.16), true)
			_quiz_diagram_canvas.draw_rect(Rect2(cx_s - rx_w, yt, rx_w * 2.0, rx_w), C_INK, false, 1.8)
			_quiz_diagram_canvas.draw_arc(Vector2(cx_s, yb), rx_w, PI, TAU, 36, C_INK, 1.8)
			var prev_pb := Vector2.ZERO
			var has_pb: bool = false
			for i_b in range(33):
				var t_b: float = -1.0 + 2.0 * (float(i_b) / 32.0)
				var px_b: float = cx_s + t_b * (b_val / maxf(0.1, w_val * 0.5)) * rx_w
				var py_b: float = yb - (1.0 - t_b * t_b) * (hp_val / maxf(0.1, h_val)) * rx_w
				var cur_pb := Vector2(px_b, py_b)
				if has_pb:
					_quiz_diagram_canvas.draw_line(prev_pb, cur_pb, C_CORAL, 2.2)
				prev_pb = cur_pb
				has_pb = true
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_s - 20, yt - 4), "%sm" % str(w_val), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_s + rx_w + 6, (yt + yb) * 0.5), "%sm" % str(h_val), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_s - 40, h - 6), "hp=%s b=%s" % [str(hp_val), str(b_val)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
			return
		elif sh_type == "square_two_parabolas":
			var sq_sz: float = minf(104.0, h - 42.0)
			var x0_sq: float = cx_s - sq_sz * 0.5
			var y0_sq: float = h - 22.0
			_quiz_diagram_canvas.draw_rect(Rect2(x0_sq, y0_sq - sq_sz, sq_sz, sq_sz), C_INK, false, 1.8)
			var p1_prev := Vector2.ZERO
			var p2_prev := Vector2.ZERO
			for i_q in range(25):
				var t_q: float = float(i_q) / 24.0
				var c1 := Vector2(x0_sq + t_q * sq_sz, y0_sq - t_q * t_q * sq_sz)
				var c2 := Vector2(x0_sq + t_q * sq_sz, y0_sq - sqrt(t_q) * sq_sz)
				if i_q > 0:
					_quiz_diagram_canvas.draw_line(p1_prev, c1, C_TEAL, 2.2)
					_quiz_diagram_canvas.draw_line(p2_prev, c2, C_CORAL, 2.2)
				p1_prev = c1
				p2_prev = c2
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, Vector2(x0_sq - 14, y0_sq + 4), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(x0_sq + sq_sz + 5, y0_sq - sq_sz + 8), "B(a;a)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_TEAL_BRIGHT)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_s - 18, h - 6), "a=%s" % str(params.get("side", 6)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			return
		elif sh_type == "two_cubic_ratio":
			var roots_arr: Array = params.get("roots", [-4, -1, 4])
			var r1_v: float = float(roots_arr[0]) if roots_arr.size() > 0 else -4.0
			var r2_v: float = float(roots_arr[1]) if roots_arr.size() > 1 else -1.0
			var r3_v: float = float(roots_arr[2]) if roots_arr.size() > 2 else 4.0
			var mid_yc: float = h * 0.56
			_quiz_diagram_canvas.draw_line(Vector2(24, mid_yc), Vector2(w - 24, mid_yc), C_INK, 1.5)
			var xmin_c: float = r1_v - 0.6
			var xmax_c: float = r3_v + 0.6
			var max_ab: float = 1.0
			for i_m in range(41):
				var xv_m: float = xmin_c + (xmax_c - xmin_c) * (float(i_m) / 40.0)
				max_ab = maxf(max_ab, absf((xv_m - r1_v) * (xv_m - r2_v) * (xv_m - r3_v)))
			var prev_c := Vector2.ZERO
			for i_c in range(61):
				var xv_c: float = xmin_c + (xmax_c - xmin_c) * (float(i_c) / 60.0)
				var yv_c: float = (xv_c - r1_v) * (xv_c - r2_v) * (xv_c - r3_v)
				var px_c: float = 28.0 + ((xv_c - xmin_c) / (xmax_c - xmin_c)) * (w - 56.0)
				var py_c: float = mid_yc - (yv_c / max_ab) * (h * 0.30)
				var cur_c := Vector2(px_c, py_c)
				if i_c > 0:
					_quiz_diagram_canvas.draw_line(prev_c, cur_c, C_TEAL if xv_c <= r2_v else C_CORAL, 2.2)
				prev_c = cur_c
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, Vector2(28, h - 8), "x=%s, %s, %s · S1/S2" % [str(r1_v), str(r2_v), str(r3_v)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			return
		var y0_e: float = h * 0.56
		_quiz_diagram_canvas.draw_line(Vector2(24, y0_e), Vector2(w - 24, y0_e), C_INK, 1.5)
		_quiz_diagram_canvas.draw_line(Vector2(cx_s, 22), Vector2(cx_s, h - 14), C_INK, 1.5)
		var pe1_prev := Vector2.ZERO
		var pe2_prev := Vector2.ZERO
		for i_e in range(33):
			var u_e: float = -1.0 + 2.0 * (float(i_e) / 32.0)
			var px_e: float = cx_s + u_e * (w * 0.30)
			var c_top := Vector2(px_e, y0_e - (1.0 - u_e * u_e) * (h * 0.30))
			var c_bot := Vector2(px_e, y0_e + (1.0 - u_e * u_e) * (h * 0.22))
			if i_e > 0:
				_quiz_diagram_canvas.draw_line(pe1_prev, c_top, C_TEAL, 2.2)
				_quiz_diagram_canvas.draw_line(pe2_prev, c_bot, C_CORAL, 2.2)
			pe1_prev = c_top
			pe2_prev = c_bot
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_s + 6, 30), "f(x)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_s + 6, h - 16), "g(x)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
		return

	if _quiz_diagram_kind == "solid_cross_section":
		var sc_type: String = str(params.get("shape", "paraboloid_cup"))
		var cx_sc: float = w * 0.50
		if sc_type == "equilateral_cross_section":
			_quiz_diagram_canvas.draw_arc(Vector2(cx_sc, h * 0.72), 54.0, 0.0, TAU, 36, C_TEAL, 1.8)
			_quiz_diagram_canvas.draw_line(Vector2(cx_sc - 34, h * 0.76), Vector2(cx_sc + 34, h * 0.66), C_CORAL, 2.2)
			_quiz_diagram_canvas.draw_line(Vector2(cx_sc - 34, h * 0.76), Vector2(cx_sc, 26), C_CORAL, 2.2)
			_quiz_diagram_canvas.draw_line(Vector2(cx_sc + 34, h * 0.66), Vector2(cx_sc, 26), C_CORAL, 2.2)
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_sc - 50, h - 8), "R=%s · tam giác đều" % str(params.get("radius", 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			return
		var yt_c: float = 30.0
		var yb_c: float = h - 18.0
		var rx_c: float = 48.0
		var fill_f: float = clampf(float(params.get("fillFraction", 0.25)), 0.1, 0.9)
		var h_f: float = sqrt(fill_f)
		var y_wat: float = yb_c - (yb_c - yt_c) * h_f
		var prev_cp := Vector2.ZERO
		for i_cp in range(33):
			var u_cp: float = -1.0 + 2.0 * (float(i_cp) / 32.0)
			var cur_cp := Vector2(cx_sc + u_cp * rx_c, yb_c - u_cp * u_cp * (yb_c - yt_c))
			if i_cp > 0:
				_quiz_diagram_canvas.draw_line(prev_cp, cur_cp, C_INK, 2.1)
			prev_cp = cur_cp
		_quiz_diagram_canvas.draw_line(Vector2(cx_sc - rx_c, yt_c), Vector2(cx_sc + rx_c, yt_c), C_INK, 1.6)
		_quiz_diagram_canvas.draw_line(Vector2(cx_sc - rx_c * h_f, y_wat), Vector2(cx_sc + rx_c * h_f, y_wat), C_TEAL, 2.4)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_sc - 20, yt_c - 6), "D=%s" % str(params.get("diameter", 8)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_sc + rx_c + 8, (yt_c + yb_c) * 0.5), "H=%s" % str(params.get("height", 10)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
		return

	if _quiz_diagram_kind == "variation_table":
		var a_sign: int = int(params.get("aSign", 1))
		var x1_s: String = str(params.get("x1", "-1"))
		var x2_s: String = str(params.get("x2", "1"))
		var y1_s: String = str(params.get("y1", "2"))
		var y2_s: String = str(params.get("y2", "-2"))
		var pad_x: float = 20.0
		var tbl_w: float = w - pad_x * 2.0
		var col0: float = pad_x + 48.0
		var y_top: float = 24.0
		var r1: float = y_top + 28.0
		var r2: float = r1 + 26.0
		var r3: float = h - 12.0
		_quiz_diagram_canvas.draw_rect(Rect2(pad_x, y_top, tbl_w, r3 - y_top), C_INK, false, 1.6)
		_quiz_diagram_canvas.draw_line(Vector2(col0, y_top), Vector2(col0, r3), C_INK, 1.4)
		_quiz_diagram_canvas.draw_line(Vector2(pad_x, r1), Vector2(pad_x + tbl_w, r1), C_INK, 1.2)
		_quiz_diagram_canvas.draw_line(Vector2(pad_x, r2), Vector2(pad_x + tbl_w, r2), C_INK, 1.2)
		var span: float = tbl_w - 48.0
		var cx1: float = col0 + span * 0.34
		var cx2: float = col0 + span * 0.68
		var cx_l: float = col0 + 18.0
		var cx_r: float = pad_x + tbl_w - 24.0
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(pad_x + 18, y_top + 19), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(pad_x + 14, r1 + 18), "y'", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(pad_x + 18, (r2 + r3) * 0.5 + 5), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_l - 10, y_top + 19), "-∞", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx1 - 8, y_top + 19), x1_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx2 - 8, y_top + 19), x2_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_r - 12, y_top + 19), "+∞", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			var s_l: String = "+" if a_sign > 0 else "-"
			var s_m: String = "-" if a_sign > 0 else "+"
			_quiz_diagram_canvas.draw_string(fnt, Vector2((cx_l + cx1) * 0.5 - 4, r1 + 18), s_l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx1 - 4, r1 + 18), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2((cx1 + cx2) * 0.5 - 4, r1 + 18), s_m, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_CORAL)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx2 - 4, r1 + 18), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2((cx2 + cx_r) * 0.5 - 4, r1 + 18), s_l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_TEAL_BRIGHT)
			var y_hi: float = r2 + 22.0
			var y_lo: float = r3 - 22.0
			var p0 := Vector2(cx_l + 6, y_lo if a_sign > 0 else y_hi)
			var p1 := Vector2(cx1, y_hi if a_sign > 0 else y_lo)
			var p2 := Vector2(cx2, y_lo if a_sign > 0 else y_hi)
			var p3 := Vector2(cx_r - 6, y_hi if a_sign > 0 else y_lo)
			_quiz_diagram_canvas.draw_line(p0, p1, C_TEAL, 2.0)
			_quiz_diagram_canvas.draw_line(p1, p2, C_CORAL, 2.0)
			_quiz_diagram_canvas.draw_line(p2, p3, C_TEAL, 2.0)
			var y1_dx: float = -10.0 if y1_s.begins_with("-") or y1_s.begins_with("−") else -5.0
			var y2_dx: float = -10.0 if y2_s.begins_with("-") or y2_s.begins_with("−") else -5.0
			_quiz_diagram_canvas.draw_string(fnt, p1 + Vector2(y1_dx, -7 if a_sign > 0 else 15), y1_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, p2 + Vector2(y2_dx, 15 if a_sign > 0 else -7), y2_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
		return

	if _quiz_diagram_kind == "function_graph":
		var ox: float = w * 0.48
		var oy: float = h * 0.56
		var top_y: float = 20.0
		var bot_y: float = h - 10.0
		var g_col := Color(0.55, 0.62, 0.68, 0.22)
		var scale_x: float = 28.0
		var scale_y: float = 18.0
		# Subtle coordinate grid & ticks
		for gx_i in range(-5, 6):
			var gx_p: float = ox + float(gx_i) * scale_x
			if gx_p >= 24.0 and gx_p <= w - 24.0:
				_quiz_diagram_canvas.draw_line(Vector2(gx_p, top_y), Vector2(gx_p, bot_y), g_col, 1.0)
				if gx_i != 0:
					_quiz_diagram_canvas.draw_line(Vector2(gx_p, oy - 3.0), Vector2(gx_p, oy + 3.0), C_INK, 1.2)
		for gy_i in range(-3, 4):
			var gy_p: float = oy - float(gy_i) * scale_y
			if gy_p >= top_y and gy_p <= bot_y:
				_quiz_diagram_canvas.draw_line(Vector2(24.0, gy_p), Vector2(w - 24.0, gy_p), g_col, 1.0)
				if gy_i != 0:
					_quiz_diagram_canvas.draw_line(Vector2(ox - 3.0, gy_p), Vector2(ox + 3.0, gy_p), C_INK, 1.2)
		_draw_axis_arrow(_quiz_diagram_canvas, Vector2(24, oy), Vector2(w - 24, oy), C_INK, 1.5)
		_draw_axis_arrow(_quiz_diagram_canvas, Vector2(ox, bot_y), Vector2(ox, top_y), C_INK, 1.5)
		var g_type: String = str(params.get("graphType", params.get("family", "")))
		if g_type == "rational":
			var a_v: float = float(params.get("a", 1.0))
			var b_v: float = float(params.get("b", 0.0))
			var c_v: float = float(params.get("c", 1.0))
			var d_v: float = float(params.get("d", -1.0))
			var x_as: float = float(params.get("xAsym", -d_v / maxf(0.001, absf(c_v))))
			var y_as: float = float(params.get("yAsym", a_v / maxf(0.001, absf(c_v))))
			var sx_as: float = clampf(ox + x_as * scale_x, 30.0, w - 30.0)
			var sy_as: float = clampf(oy - y_as * scale_y, top_y + 4.0, h - 14.0)
			_quiz_diagram_canvas.draw_dashed_line(Vector2(sx_as, top_y), Vector2(sx_as, bot_y), C_CORAL, 1.4, 4.0)
			_quiz_diagram_canvas.draw_dashed_line(Vector2(24, sy_as), Vector2(w - 24, sy_as), C_CORAL, 1.4, 4.0)
			var seg_r := PackedVector2Array()
			for i_s in range(121):
				var xv: float = -4.5 + 9.0 * (float(i_s) / 120.0)
				var den: float = c_v * xv + d_v
				if absf(den) < 0.16:
					if seg_r.size() >= 2:
						_quiz_diagram_canvas.draw_polyline(seg_r, C_TEAL, 2.2, true)
					seg_r = PackedVector2Array()
					continue
				var yv: float = (a_v * xv + b_v) / den
				var px: float = ox + xv * scale_x
				var py: float = oy - yv * scale_y
				if py < top_y or py > bot_y:
					if seg_r.size() >= 2:
						_quiz_diagram_canvas.draw_polyline(seg_r, C_TEAL, 2.2, true)
					seg_r = PackedVector2Array()
					continue
				seg_r.append(Vector2(px, py))
			if seg_r.size() >= 2:
				_quiz_diagram_canvas.draw_polyline(seg_r, C_TEAL, 2.2, true)
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, Vector2(sx_as + 5, bot_y - 6), "x=%s" % str(params.get("xAsym", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(w - 72, sy_as - 5), "y=%s" % str(params.get("yAsym", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
		elif g_type == "polynomial":
			var cs_arr: Array = params.get("coeffs", [0.35, 0.0, -0.85, 0.0])
			var c3: float = float(cs_arr[0]) if cs_arr.size() > 0 else 0.0
			var c2: float = float(cs_arr[1]) if cs_arr.size() > 1 else 0.0
			var c1: float = float(cs_arr[2]) if cs_arr.size() > 2 else 0.0
			var c0: float = float(cs_arr[3]) if cs_arr.size() > 3 else 0.0
			var seg_p := PackedVector2Array()
			for i_p in range(97):
				var xv: float = -4.0 + 8.0 * (float(i_p) / 96.0)
				var yv: float = c3 * xv * xv * xv + c2 * xv * xv + c1 * xv + c0
				var px: float = ox + xv * scale_x
				var py: float = oy - yv * (scale_y * 0.6)
				if py < top_y or py > bot_y:
					if seg_p.size() >= 2:
						_quiz_diagram_canvas.draw_polyline(seg_p, C_TEAL, 2.2, true)
					seg_p = PackedVector2Array()
					continue
				seg_p.append(Vector2(px, py))
			if seg_p.size() >= 2:
				_quiz_diagram_canvas.draw_polyline(seg_p, C_TEAL, 2.2, true)
		else:
			var seg_f := PackedVector2Array()
			for step_i in range(97):
				var u: float = -1.7 + (3.4 * float(step_i) / 96.0)
				var px: float = ox + u * 54.0
				var py: float = oy - (0.35 * u * u * u - 0.85 * u) * 34.0
				seg_f.append(Vector2(px, clampf(py, top_y, bot_y)))
			_quiz_diagram_canvas.draw_polyline(seg_f, C_TEAL, 2.3, true)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox + 7, top_y + 10), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(w - 20, oy - 6), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox - 13, oy + 14), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
		return

	if _quiz_diagram_kind == "oxyz_axes" or _quiz_diagram_kind == "space_oxyz":
		var orig := Vector2(w * 0.36, h * 0.66)
		var z_tip := Vector2(orig.x, 24.0)
		var y_tip := Vector2(w * 0.80, orig.y)
		var x_tip := Vector2(orig.x - 84.0, h - 12.0)
		_quiz_diagram_canvas.draw_line(orig, z_tip, C_INK, 1.8)
		_quiz_diagram_canvas.draw_line(orig, y_tip, C_INK, 1.8)
		_quiz_diagram_canvas.draw_line(orig, x_tip, C_INK, 1.8)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, z_tip + Vector2(6, 10), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, y_tip + Vector2(-12, -6), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, x_tip + Vector2(-12, -2), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, orig + Vector2(-16, 4), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
		var pts_arr: Array = params.get("points", [])
		if not pts_arr.is_empty():
			for p_raw in pts_arr:
				if not (p_raw is Dictionary):
					continue
				var px_v: float = float(p_raw.get("x", 0.0))
				var py_v: float = float(p_raw.get("y", 0.0))
				var pz_v: float = float(p_raw.get("z", 0.0))
				var proj := orig + Vector2(py_v * 18.0 - px_v * 9.0, -pz_v * 14.0 + px_v * 6.0)
				proj = Vector2(clampf(proj.x, 26.0, w - 70.0), clampf(proj.y, 26.0, h - 14.0))
				_quiz_diagram_canvas.draw_dashed_line(orig, proj, C_OUTLINE, 1.3, 4.0)
				_quiz_diagram_canvas.draw_circle(proj, 4.5, C_CORAL)
				var p_lbl: String = str(p_raw.get("label", p_raw.get("name", "M")))
				if fnt != null:
					_quiz_diagram_canvas.draw_string(fnt, proj + Vector2(7, -3), p_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_TEAL_BRIGHT)
			if params.has("sphereRadius") and pts_arr[0] is Dictionary:
				var c0_d: Dictionary = pts_arr[0]
				var c0_p := orig + Vector2(float(c0_d.get("y", 0.0)) * 18.0 - float(c0_d.get("x", 0.0)) * 9.0, -float(c0_d.get("z", 0.0)) * 14.0 + float(c0_d.get("x", 0.0)) * 6.0)
				c0_p = Vector2(clampf(c0_p.x, 42.0, w - 80.0), clampf(c0_p.y, 40.0, h - 30.0))
				_quiz_diagram_canvas.draw_arc(c0_p, 24.0, 0.0, TAU, 32, C_TEAL, 1.6)
		else:
			var m_pt := Vector2(orig.x + 62.0, orig.y - 36.0)
			var m_xy := Vector2(orig.x + 62.0, orig.y + 18.0)
			_quiz_diagram_canvas.draw_dashed_line(m_pt, m_xy, C_OUTLINE, 1.5, 4.0)
			_quiz_diagram_canvas.draw_dashed_line(orig, m_xy, C_OUTLINE, 1.5, 4.0)
			_quiz_diagram_canvas.draw_line(orig, m_pt, C_TEAL, 2.5)
			_quiz_diagram_canvas.draw_circle(m_pt, 4.5, C_CORAL)
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, m_pt + Vector2(8, -4), "M(x; y; z)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_TEAL_BRIGHT)
		return

	if _quiz_diagram_kind == "cylinder_cone":
		var cx: float = w * 0.50
		var y_bot: float = h - 22.0
		var y_mid: float = h * 0.48
		var rx: float = 48.0
		_quiz_diagram_canvas.draw_line(Vector2(cx - rx, y_mid), Vector2(cx - rx, y_bot), C_TEAL, 2.2)
		_quiz_diagram_canvas.draw_line(Vector2(cx + rx, y_mid), Vector2(cx + rx, y_bot), C_TEAL, 2.2)
		_quiz_diagram_canvas.draw_line(Vector2(cx - rx, y_bot), Vector2(cx + rx, y_bot), C_INK, 2.0)
		_quiz_diagram_canvas.draw_line(Vector2(cx - rx, y_mid), Vector2(cx + rx, y_mid), C_INK, 1.6)
		if bool(params.get("hasCone", false)):
			var tip := Vector2(cx, 24.0)
			_quiz_diagram_canvas.draw_line(Vector2(cx - rx, y_mid), tip, C_CORAL, 2.0)
			_quiz_diagram_canvas.draw_line(Vector2(cx + rx, y_mid), tip, C_CORAL, 2.0)
		_quiz_diagram_canvas.draw_dashed_line(Vector2(cx, y_bot), Vector2(cx + rx, y_bot), C_SUNRISE, 1.6, 4.0)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx + rx + 8, (y_mid + y_bot) * 0.5), str(params.get("cylinderHeightLabel", "h")), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx + 10, y_bot - 5), str(params.get("radiusLabel", "r")), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_SUNRISE)
		return

	if _quiz_diagram_kind == "bar_chart":
		var bars: Array = params.get("bars", [])
		if bars.is_empty():
			return
		var max_v: float = 1.0
		for b_item in bars:
			if b_item is Dictionary:
				max_v = maxf(max_v, float(b_item.get("value", 0.0)))
		var n_b: int = bars.size()
		var slot_w: float = (w - 48.0) / float(n_b)
		var base_y: float = h - 26.0
		_quiz_diagram_canvas.draw_line(Vector2(24, base_y), Vector2(w - 24, base_y), C_INK, 1.5)
		for bi in range(n_b):
			var bd: Dictionary = bars[bi] if bars[bi] is Dictionary else {}
			var bv: float = float(bd.get("value", 0.0))
			var bh: float = maxf(6.0, (bv / max_v) * (h - 62.0))
			var bx: float = 24.0 + float(bi) * slot_w + slot_w * 0.18
			var bw: float = slot_w * 0.64
			_quiz_diagram_canvas.draw_rect(Rect2(bx, base_y - bh, bw, bh), C_TEAL, true)
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, Vector2(bx, base_y - bh - 4), str(bv), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(bx - 2, base_y + 14), str(bd.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
		return

	if _quiz_diagram_kind == "ph_scale_bar":
		var ph_v: float = clampf(float(params.get("phValue", 7.0)), 0.0, 14.0)
		var bx0: float = 28.0
		var bw_t: float = w - 56.0
		var by0: float = h * 0.50
		_quiz_diagram_canvas.draw_rect(Rect2(bx0, by0, bw_t * (5.5 / 14.0), 18.0), Color("#E06D53"), true)
		_quiz_diagram_canvas.draw_rect(Rect2(bx0 + bw_t * (5.5 / 14.0), by0, bw_t * (2.0 / 14.0), 18.0), Color("#6BAA75"), true)
		_quiz_diagram_canvas.draw_rect(Rect2(bx0 + bw_t * (7.5 / 14.0), by0, bw_t * (6.5 / 14.0), 18.0), Color("#4A7FC1"), true)
		var mx: float = bx0 + bw_t * (ph_v / 14.0)
		_quiz_diagram_canvas.draw_line(Vector2(mx, by0 - 16.0), Vector2(mx, by0 + 24.0), C_INK, 2.5)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(mx - 22, by0 - 20.0), "pH = %s" % str(ph_v), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(bx0, by0 + 34.0), "0 (Chua)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(bx0 + bw_t * 0.45, by0 + 34.0), "7", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(bx0 + bw_t - 48, by0 + 34.0), "14 (Kiềm)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
		return

	if _quiz_diagram_kind == "three_phase_circuit":
		var conn_t: String = str(params.get("connection", "star"))
		var cx3: float = w * 0.50
		var cy3: float = h * 0.54
		var rad: float = 42.0
		var a_p := Vector2(cx3, cy3 - rad)
		var b_p := Vector2(cx3 - rad * 0.9, cy3 + rad * 0.6)
		var c_p := Vector2(cx3 + rad * 0.9, cy3 + rad * 0.6)
		if conn_t == "delta":
			_quiz_diagram_canvas.draw_line(a_p, b_p, C_TEAL, 2.4)
			_quiz_diagram_canvas.draw_line(b_p, c_p, C_TEAL, 2.4)
			_quiz_diagram_canvas.draw_line(c_p, a_p, C_TEAL, 2.4)
		else:
			var n_p := Vector2(cx3, cy3 + 4.0)
			_quiz_diagram_canvas.draw_line(n_p, a_p, C_TEAL, 2.4)
			_quiz_diagram_canvas.draw_line(n_p, b_p, C_TEAL, 2.4)
			_quiz_diagram_canvas.draw_line(n_p, c_p, C_TEAL, 2.4)
			_quiz_diagram_canvas.draw_circle(n_p, 4.0, C_SUNRISE)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, a_p + Vector2(-4, -6), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, b_p + Vector2(-14, 12), "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, c_p + Vector2(6, 12), "C", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(20, cy3), "Nối %s" % ("tam giác (Δ)" if conn_t == "delta" else "sao (Y)"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_TEAL_BRIGHT)
		return

	if _quiz_diagram_kind == "space_pyramid":
		var apex_lbl: String = str(params.get("apex", "S"))
		var base_v: Array = params.get("baseVertices", ["A", "B", "C"])
		var s_pt := Vector2(w * 0.46, 26.0)
		var a_pt := Vector2(w * 0.24, h * 0.78)
		var b_pt := Vector2(w * 0.52, h - 12.0)
		var c_pt := Vector2(w * 0.74, h * 0.72)
		var h_pt := Vector2(w * 0.46, h * 0.78)
		_quiz_diagram_canvas.draw_dashed_line(a_pt, c_pt, C_OUTLINE, 1.5, 5.0)
		_quiz_diagram_canvas.draw_dashed_line(s_pt, h_pt, C_SUNRISE, 1.8, 4.0)
		_quiz_diagram_canvas.draw_line(a_pt, b_pt, C_INK, 2.0)
		_quiz_diagram_canvas.draw_line(b_pt, c_pt, C_INK, 2.0)
		_quiz_diagram_canvas.draw_line(s_pt, a_pt, C_TEAL, 2.2)
		_quiz_diagram_canvas.draw_line(s_pt, b_pt, C_TEAL, 2.2)
		_quiz_diagram_canvas.draw_line(s_pt, c_pt, C_TEAL, 2.2)
		if base_v.size() >= 4:
			var d_pt := Vector2(w * 0.44, h * 0.64)
			_quiz_diagram_canvas.draw_dashed_line(a_pt, d_pt, C_OUTLINE, 1.4, 4.0)
			_quiz_diagram_canvas.draw_dashed_line(d_pt, c_pt, C_OUTLINE, 1.4, 4.0)
			_quiz_diagram_canvas.draw_dashed_line(s_pt, d_pt, C_OUTLINE, 1.4, 4.0)
			if fnt != null:
				_quiz_diagram_canvas.draw_string(fnt, d_pt + Vector2(-12, -4), str(base_v[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, s_pt + Vector2(6, 4), apex_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, a_pt + Vector2(-15, 4), str(base_v[0]) if base_v.size() > 0 else "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, b_pt + Vector2(6, 2), str(base_v[1]) if base_v.size() > 1 else "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, c_pt + Vector2(6, 4), str(base_v[2]) if base_v.size() > 2 else "C", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, h_pt + Vector2(5, -4), str(params.get("perpTarget", "H")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_SUNRISE)
		return

	if _quiz_diagram_kind == "pv_diagram":
		var proc: String = str(params.get("process", "isothermal"))
		var p_unit: String = str(params.get("pUnit", "atm"))
		var v_unit: String = str(params.get("vUnit", "L"))
		var p1_v: float = float(params.get("p1", 1.0))
		var p2_raw: Variant = params.get("p2", null)
		var v1_v: float = float(params.get("v1", 4.0))
		var v2_raw: Variant = params.get("v2", null)
		var ask_p2: bool = bool(params.get("askP2", false))
		var ask_v2: bool = bool(params.get("askV2", false))
		var ox_p: float = 74.0
		var oy_p: float = h - 26.0
		var rx_p: float = w - 42.0
		var ty_p: float = 28.0
		_draw_axis_arrow(_quiz_diagram_canvas, Vector2(ox_p, oy_p), Vector2(rx_p, oy_p), C_INK, 1.8)
		_draw_axis_arrow(_quiz_diagram_canvas, Vector2(ox_p, oy_p), Vector2(ox_p, ty_p), C_INK, 1.8)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_p + 8, ty_p + 6), "p (%s)" % p_unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(rx_p - 38, oy_p + 18), "V (%s)" % v_unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_p - 14, oy_p + 14), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
		var pt1 := Vector2(ox_p + (rx_p - ox_p) * 0.30, oy_p - (oy_p - ty_p) * 0.62)
		var pt2 := Vector2(ox_p + (rx_p - ox_p) * 0.72, oy_p - (oy_p - ty_p) * 0.28)
		if proc == "isochoric":
			pt1 = Vector2(ox_p + (rx_p - ox_p) * 0.48, oy_p - (oy_p - ty_p) * 0.32)
			pt2 = Vector2(pt1.x, oy_p - (oy_p - ty_p) * 0.74)
			_quiz_diagram_canvas.draw_line(pt1, pt2, C_TEAL, 2.8)
			_draw_axis_arrow(_quiz_diagram_canvas, pt1.lerp(pt2, 0.35), pt1.lerp(pt2, 0.65), C_CORAL, 2.4)
		elif proc == "isobaric":
			pt1 = Vector2(ox_p + (rx_p - ox_p) * 0.26, oy_p - (oy_p - ty_p) * 0.56)
			pt2 = Vector2(ox_p + (rx_p - ox_p) * 0.76, pt1.y)
			_quiz_diagram_canvas.draw_line(pt1, pt2, C_TEAL, 2.8)
			_draw_axis_arrow(_quiz_diagram_canvas, pt1.lerp(pt2, 0.35), pt1.lerp(pt2, 0.65), C_CORAL, 2.4)
		else:
			if v2_raw != null and float(v2_raw) < v1_v:
				pt1 = Vector2(ox_p + (rx_p - ox_p) * 0.72, oy_p - (oy_p - ty_p) * 0.26)
				pt2 = Vector2(ox_p + (rx_p - ox_p) * 0.28, oy_p - (oy_p - ty_p) * 0.70)
			var curve_pts := PackedVector2Array()
			for si in range(29):
				var t_u: float = float(si) / 28.0
				var lx: float = lerpf(pt1.x, pt2.x, t_u)
				var u_norm: float = clampf((lx - ox_p) / maxf(1.0, rx_p - ox_p), 0.12, 0.90)
				var u1_n: float = maxf(0.12, (pt1.x - ox_p) / maxf(1.0, rx_p - ox_p))
				var y1_h: float = (oy_p - pt1.y)
				var ly: float = oy_p - clampf(y1_h * (u1_n / u_norm), 12.0, oy_p - ty_p - 6.0)
				curve_pts.append(Vector2(lx, ly))
			_quiz_diagram_canvas.draw_polyline(curve_pts, C_TEAL, 2.8, true)
			_draw_axis_arrow(_quiz_diagram_canvas, curve_pts[12], curve_pts[16], C_CORAL, 2.2)
		# Dashed projections
		_quiz_diagram_canvas.draw_dashed_line(Vector2(ox_p, pt1.y), pt1, Color(0.35, 0.42, 0.50, 0.55), 1.2, 4.0)
		_quiz_diagram_canvas.draw_dashed_line(Vector2(pt1.x, oy_p), pt1, Color(0.35, 0.42, 0.50, 0.55), 1.2, 4.0)
		_quiz_diagram_canvas.draw_dashed_line(Vector2(ox_p, pt2.y), pt2, Color(0.35, 0.42, 0.50, 0.55), 1.2, 4.0)
		_quiz_diagram_canvas.draw_dashed_line(Vector2(pt2.x, oy_p), pt2, Color(0.35, 0.42, 0.50, 0.55), 1.2, 4.0)
		_quiz_diagram_canvas.draw_circle(pt1, 4.8, C_TEAL_BRIGHT)
		_quiz_diagram_canvas.draw_circle(pt2, 4.8, C_CORAL)
		if fnt != null:
			var p1_lbl: String = _fmt_num_vn(p1_v)
			var p2_lbl: String = "p₂ = ?" if (ask_p2 or p2_raw == null) else _fmt_num_vn(float(p2_raw))
			var v1_lbl: String = _fmt_num_vn(v1_v)
			var v2_lbl: String = "V₂ = ?" if (ask_v2 or v2_raw == null) else _fmt_num_vn(float(v2_raw))
			if proc == "isochoric":
				v2_lbl = v1_lbl
			elif proc == "isobaric":
				p2_lbl = p1_lbl
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_p - 42, pt1.y + 4), p1_lbl, HORIZONTAL_ALIGNMENT_RIGHT, 38, 11, C_INK)
			if proc != "isobaric":
				_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_p - 52, pt2.y + 4), p2_lbl, HORIZONTAL_ALIGNMENT_RIGHT, 48, 11, C_CORAL if ask_p2 else C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(pt1.x - 16, oy_p + 15), v1_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			if proc != "isochoric":
				_quiz_diagram_canvas.draw_string(fnt, Vector2(pt2.x - 16, oy_p + 15), v2_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL if ask_v2 else C_INK)
			_quiz_diagram_canvas.draw_string(fnt, pt1 + Vector2(8, -6), "(1)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, pt2 + Vector2(8, -6), "(2)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
			var t1_k: float = float(params.get("t1K", 0.0))
			var t2_v: Variant = params.get("t2K", null)
			if t1_k > 0.0:
				var t_note: String = "T₁ = %d K" % int(round(t1_k))
				if t2_v != null and float(t2_v) > 0.0:
					t_note += "  →  T₂ = %d K" % int(round(float(t2_v)))
				_quiz_diagram_canvas.draw_string(fnt, Vector2(rx_p - 170, ty_p + 12), t_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_TEAL_BRIGHT)
		return

	if _quiz_diagram_kind == "heating_curve":
		var t_start: float = float(params.get("tStart", 20.0))
		var t_end: float = float(params.get("tEnd", 100.0))
		var has_boil: bool = bool(params.get("hasBoiling", true))
		var phase_lbl: String = str(params.get("phaseLabel", "Hóa hơi (Lm)"))
		var ox_h: float = 64.0
		var oy_h: float = h - 26.0
		var rx_h: float = w - 34.0
		var ty_h: float = 28.0
		_draw_axis_arrow(_quiz_diagram_canvas, Vector2(ox_h, oy_h), Vector2(rx_h, oy_h), C_INK, 1.8)
		_draw_axis_arrow(_quiz_diagram_canvas, Vector2(ox_h, oy_h), Vector2(ox_h, ty_h), C_INK, 1.8)
		var y_low: float = oy_h - (oy_h - ty_h) * 0.24
		var y_high: float = oy_h - (oy_h - ty_h) * 0.72
		var x0_h: float = ox_h + 18.0
		var x1_h: float = ox_h + (rx_h - ox_h) * (0.48 if has_boil else 0.76)
		var x2_h: float = ox_h + (rx_h - ox_h) * 0.86
		_quiz_diagram_canvas.draw_line(Vector2(x0_h, y_low), Vector2(x1_h, y_high), C_TEAL, 3.0)
		_quiz_diagram_canvas.draw_dashed_line(Vector2(ox_h, y_low), Vector2(x0_h, y_low), Color(0.35, 0.42, 0.50, 0.5), 1.1, 4.0)
		_quiz_diagram_canvas.draw_dashed_line(Vector2(ox_h, y_high), Vector2(x1_h, y_high), Color(0.35, 0.42, 0.50, 0.5), 1.1, 4.0)
		_quiz_diagram_canvas.draw_circle(Vector2(x0_h, y_low), 4.2, C_TEAL_BRIGHT)
		_quiz_diagram_canvas.draw_circle(Vector2(x1_h, y_high), 4.2, C_CORAL)
		if has_boil:
			_quiz_diagram_canvas.draw_line(Vector2(x1_h, y_high), Vector2(x2_h, y_high), C_CORAL, 3.2)
			_quiz_diagram_canvas.draw_circle(Vector2(x2_h, y_high), 4.2, C_CORAL)
			_quiz_diagram_canvas.draw_dashed_line(Vector2(x1_h, y_high), Vector2(x1_h, oy_h), Color(0.35, 0.42, 0.50, 0.45), 1.1, 4.0)
			_quiz_diagram_canvas.draw_dashed_line(Vector2(x2_h, y_high), Vector2(x2_h, oy_h), Color(0.35, 0.42, 0.50, 0.45), 1.1, 4.0)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_h + 6, ty_h + 8), "T (°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(rx_h - 46, oy_h + 17), "Q (t)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_h - 54, y_low + 4), "%s°C" % _fmt_num_vn(t_start), HORIZONTAL_ALIGNMENT_RIGHT, 50, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_h - 54, y_high + 4), "%s°C" % _fmt_num_vn(100.0 if has_boil else t_end), HORIZONTAL_ALIGNMENT_RIGHT, 50, 11, C_CORAL)
			_quiz_diagram_canvas.draw_string(fnt, Vector2((x0_h + x1_h) * 0.5 - 32, (y_low + y_high) * 0.5 - 8), "Q₁ = mcΔT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_TEAL_BRIGHT)
			if has_boil:
				_quiz_diagram_canvas.draw_string(fnt, Vector2((x1_h + x2_h) * 0.5 - 36, y_high - 10), "Q₂ · %s" % phase_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(x1_h + 6, oy_h - 6), "m = %s kg" % _fmt_num_vn(float(params.get("mKg", 1.0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
		return

	if _quiz_diagram_kind == "magnetic_loop":
		var b_val: float = float(params.get("bVal", 0.5))
		var s_val: float = float(params.get("sVal", 0.04))
		var s_unit: String = str(params.get("sUnit", "m²"))
		var alpha_deg: float = float(params.get("alphaDeg", 60.0))
		var given_deg: float = float(params.get("givenDeg", 30.0))
		var ref_plane: bool = str(params.get("angleRef", "plane")) == "plane"
		var cx_m: float = w * 0.44
		var cy_m: float = h * 0.58
		# Đường sức từ đều B⃗ nằm ngang màu xanh lam
		var col_b := Color(0.11, 0.45, 0.72, 0.85)
		for row_i in range(-2, 3):
			var by: float = cy_m + float(row_i) * 18.0
			_draw_axis_arrow(_quiz_diagram_canvas, Vector2(cx_m - 108.0, by), Vector2(cx_m + 114.0, by), col_b, 1.35)
		# Khung dây nghiêng theo góc alpha (pháp tuyến nghiêng alpha so với B⃗)
		var plane_ang: float = deg_to_rad(90.0 - alpha_deg)
		var dir_p := Vector2(cos(plane_ang), -sin(plane_ang))
		var perp_iso := Vector2(0.32, 0.24)
		var hw_m: float = 50.0
		var p_a: Vector2 = Vector2(cx_m, cy_m) - dir_p * hw_m - perp_iso * 36.0
		var p_b: Vector2 = Vector2(cx_m, cy_m) + dir_p * hw_m - perp_iso * 36.0
		var p_c: Vector2 = Vector2(cx_m, cy_m) + dir_p * hw_m + perp_iso * 36.0
		var p_d: Vector2 = Vector2(cx_m, cy_m) - dir_p * hw_m + perp_iso * 36.0
		_quiz_diagram_canvas.draw_colored_polygon(PackedVector2Array([p_a, p_b, p_c, p_d]), Color(0.95, 0.68, 0.22, 0.20))
		_quiz_diagram_canvas.draw_polyline(PackedVector2Array([p_a, p_b, p_c, p_d, p_a]), Color(0.76, 0.44, 0.10, 1.0), 2.6, true)
		# Vectơ pháp tuyến n⃗
		var norm_ang: float = deg_to_rad(-alpha_deg)
		var n_end: Vector2 = Vector2(cx_m, cy_m) + Vector2(cos(norm_ang), sin(norm_ang)) * 68.0
		_quiz_diagram_canvas.draw_dashed_line(Vector2(cx_m, cy_m), n_end, C_CORAL, 2.2, 5.0)
		_draw_axis_arrow(_quiz_diagram_canvas, n_end - Vector2(cos(norm_ang), sin(norm_ang)) * 12.0, n_end, C_CORAL, 2.2)
		_quiz_diagram_canvas.draw_arc(Vector2(cx_m, cy_m), 26.0, norm_ang, 0.0, 20, C_CORAL, 1.6)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_m + 118.0, cy_m - 12.0), "B⃗", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col_b)
			_quiz_diagram_canvas.draw_string(fnt, n_end + Vector2(6, -2), "n⃗", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_CORAL)
			var alpha_lbl: String = "α = %s°" % _fmt_num_vn(alpha_deg)
			_quiz_diagram_canvas.draw_rect(Rect2(cx_m + 26.0, cy_m - 20.0, 52.0, 15.0), Color(0.99, 0.97, 0.92, 0.92), true)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_m + 29.0, cy_m - 8.0), alpha_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
			var info_x: float = w - 210.0
			_quiz_diagram_canvas.draw_string(fnt, Vector2(info_x, 42.0), "B = %s T" % _fmt_num_vn(b_val), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col_b)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(info_x, 62.0), "S = %s %s" % [_fmt_num_vn(s_val), s_unit], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			if ref_plane:
				_quiz_diagram_canvas.draw_string(fnt, Vector2(info_x, 82.0), "β(mp) = %s°" % _fmt_num_vn(given_deg), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
				_quiz_diagram_canvas.draw_string(fnt, Vector2(info_x, 100.0), "α = 90°−β = %s°" % _fmt_num_vn(alpha_deg), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
		return

	if _quiz_diagram_kind == "electrochem_cell":
		var m_left: String = str(params.get("anodeMetal", "Zn"))
		var p_left: float = float(params.get("anodePot", -0.76))
		var m_right: String = str(params.get("cathodeMetal", "Cu"))
		var p_right: float = float(params.get("cathodePot", 0.34))
		var hide_emf: bool = bool(params.get("hideEmf", true))
		var hide_pol: bool = bool(params.get("hidePolarity", false))
		var cx_e: float = w * 0.50
		var b_top: float = 64.0
		var b_h: float = h - 86.0
		var b_w: float = 84.0
		var lx_b: float = cx_e - 122.0
		var rx_b: float = cx_e + 38.0
		# Hai cốc dung dịch điện li
		_quiz_diagram_canvas.draw_rect(Rect2(lx_b, b_top + 20.0, b_w, b_h - 20.0), Color(0.18, 0.62, 0.68, 0.14), true)
		_quiz_diagram_canvas.draw_rect(Rect2(rx_b, b_top + 20.0, b_w, b_h - 20.0), Color(0.14, 0.44, 0.85, 0.18), true)
		_quiz_diagram_canvas.draw_rect(Rect2(lx_b, b_top, b_w, b_h), C_INK, false, 1.8)
		_quiz_diagram_canvas.draw_rect(Rect2(rx_b, b_top, b_w, b_h), C_INK, false, 1.8)
		# Hai thanh kim loại
		var e_lx: float = lx_b + 20.0
		var e_rx: float = rx_b + 48.0
		_quiz_diagram_canvas.draw_rect(Rect2(e_lx, b_top - 14.0, 14.0, b_h - 4.0), Color(0.55, 0.60, 0.66, 0.9), true)
		_quiz_diagram_canvas.draw_rect(Rect2(e_rx, b_top - 14.0, 14.0, b_h - 4.0), Color(0.80, 0.46, 0.24, 0.95), true)
		# Cầu muối chữ U ngược
		var sb_l: float = lx_b + b_w - 14.0
		var sb_r: float = rx_b + 14.0
		_quiz_diagram_canvas.draw_polyline(PackedVector2Array([Vector2(sb_l, b_top + 42.0), Vector2(sb_l, b_top - 6.0), Vector2(sb_r, b_top - 6.0), Vector2(sb_r, b_top + 42.0)]), Color(0.88, 0.80, 0.56, 0.95), 9.0, true)
		_quiz_diagram_canvas.draw_polyline(PackedVector2Array([Vector2(sb_l, b_top + 42.0), Vector2(sb_l, b_top - 6.0), Vector2(sb_r, b_top - 6.0), Vector2(sb_r, b_top + 42.0)]), C_INK, 1.5, true)
		# Dây dẫn + Vôn kế (V)
		var wire_y: float = 30.0
		_quiz_diagram_canvas.draw_polyline(PackedVector2Array([Vector2(e_lx + 7.0, b_top - 14.0), Vector2(e_lx + 7.0, wire_y), Vector2(cx_e - 14.0, wire_y)]), C_INK, 2.0, false)
		_quiz_diagram_canvas.draw_polyline(PackedVector2Array([Vector2(cx_e + 14.0, wire_y), Vector2(e_rx + 7.0, wire_y), Vector2(e_rx + 7.0, b_top - 14.0)]), C_INK, 2.0, false)
		_quiz_diagram_canvas.draw_circle(Vector2(cx_e, wire_y), 13.0, Color(0.99, 0.97, 0.92, 1.0))
		_quiz_diagram_canvas.draw_arc(Vector2(cx_e, wire_y), 13.0, 0.0, TAU, 24, C_TEAL, 2.0)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_e - 4, wire_y + 5), "V", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_TEAL_BRIGHT)
			var emf_lbl: String = "E°pin = ?" if hide_emf else ("E°pin = %s V" % ("%.2f" % (p_right - p_left)).replace(".", ","))
			_quiz_diagram_canvas.draw_string(fnt, Vector2(cx_e + 114.0, wire_y + 5.0), emf_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_CORAL)
			var l_tag: String = m_left if hide_pol else "%s (−) Anode" % m_left
			var r_tag: String = m_right if hide_pol else "%s (+) Cathode" % m_right
			_quiz_diagram_canvas.draw_string(fnt, Vector2(lx_b - 18.0, h - 8), "%s · E°=%sV" % [l_tag, ("%.2f" % p_left).replace(".", ",")], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(rx_b - 6.0, h - 8), "%s · E°=%sV" % [r_tag, ("%.2f" % p_right).replace(".", ",")], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
		return

	if _quiz_diagram_kind == "wave_circuit":
		var r_lbl: String = CafeStateModel.format_math_chem_vi(str(params.get("rTex", "R")).replace("$", "").replace("\\,", " ").replace("\\Omega", "Ω"))
		var l_lbl: String = CafeStateModel.format_math_chem_vi(str(params.get("lTex", "L")).replace("$", ""))
		var c_lbl: String = CafeStateModel.format_math_chem_vi(str(params.get("cTex", "C")).replace("$", ""))
		var u_lbl: String = CafeStateModel.format_math_chem_vi(str(params.get("uTex", "u = U₀cos(ωt + φ)")).replace("$", "").replace("\\sqrt{2}", "√2").replace("\\pi", "π").replace("\\cos", "cos").replace("\\varphi", "φ").replace("\\omega", "ω"))
		var top_y: float = 54.0
		var bot_y: float = h - 28.0
		var x_left: float = 48.0
		var x_right: float = w - 48.0
		var span: float = x_right - x_left
		# Dây dưới nối với nguồn xoay chiều ~
		_quiz_diagram_canvas.draw_line(Vector2(x_left, top_y), Vector2(x_left, bot_y), C_INK, 2.0)
		_quiz_diagram_canvas.draw_line(Vector2(x_right, top_y), Vector2(x_right, bot_y), C_INK, 2.0)
		var ac_x: float = (x_left + x_right) * 0.5
		_quiz_diagram_canvas.draw_line(Vector2(x_left, bot_y), Vector2(ac_x - 16.0, bot_y), C_INK, 2.0)
		_quiz_diagram_canvas.draw_line(Vector2(ac_x + 16.0, bot_y), Vector2(x_right, bot_y), C_INK, 2.0)
		_quiz_diagram_canvas.draw_circle(Vector2(ac_x, bot_y), 14.0, Color(0.99, 0.97, 0.92, 1.0))
		_quiz_diagram_canvas.draw_arc(Vector2(ac_x, bot_y), 14.0, 0.0, TAU, 28, C_TEAL, 2.0)
		var ac_wave := PackedVector2Array()
		for wi in range(13):
			var wt: float = float(wi) / 12.0
			ac_wave.append(Vector2(ac_x - 8.0 + wt * 16.0, bot_y - sin(wt * TAU) * 5.0))
		_quiz_diagram_canvas.draw_polyline(ac_wave, C_TEAL_BRIGHT, 1.8, true)
		# Nhánh trên: R (hộp chữ nhật) – L (cuộn cảm 3 vòng) – C (2 bản tụ)
		var r_x1: float = x_left + span * 0.10
		var r_x2: float = x_left + span * 0.28
		var l_x1: float = x_left + span * 0.42
		var l_x2: float = x_left + span * 0.62
		var c_cx: float = x_left + span * 0.80
		_quiz_diagram_canvas.draw_line(Vector2(x_left, top_y), Vector2(r_x1, top_y), C_INK, 2.0)
		_quiz_diagram_canvas.draw_rect(Rect2(r_x1, top_y - 12.0, r_x2 - r_x1, 24.0), Color(0.99, 0.97, 0.92, 1.0), true)
		_quiz_diagram_canvas.draw_rect(Rect2(r_x1, top_y - 12.0, r_x2 - r_x1, 24.0), C_INK, false, 2.0)
		_quiz_diagram_canvas.draw_line(Vector2(r_x2, top_y), Vector2(l_x1, top_y), C_INK, 2.0)
		# 3 nửa vòng cuộn cảm L
		var coil_r: float = (l_x2 - l_x1) / 6.0
		for ci in range(3):
			var ccx: float = l_x1 + coil_r * (1.0 + 2.0 * float(ci))
			_quiz_diagram_canvas.draw_arc(Vector2(ccx, top_y), coil_r, PI, TAU, 16, C_TEAL, 2.2)
		_quiz_diagram_canvas.draw_line(Vector2(l_x2, top_y), Vector2(c_cx - 6.0, top_y), C_INK, 2.0)
		# Tụ điện C
		_quiz_diagram_canvas.draw_line(Vector2(c_cx - 6.0, top_y - 14.0), Vector2(c_cx - 6.0, top_y + 14.0), C_CORAL, 2.6)
		_quiz_diagram_canvas.draw_line(Vector2(c_cx + 6.0, top_y - 14.0), Vector2(c_cx + 6.0, top_y + 14.0), C_CORAL, 2.6)
		_quiz_diagram_canvas.draw_line(Vector2(c_cx + 6.0, top_y), Vector2(x_right, top_y), C_INK, 2.0)
		# Chốt A, B
		_quiz_diagram_canvas.draw_circle(Vector2(x_left, top_y), 3.6, C_INK)
		_quiz_diagram_canvas.draw_circle(Vector2(x_right, top_y), 3.6, C_INK)
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(x_left - 16.0, top_y + 4.0), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(x_right + 8.0, top_y + 4.0), "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(r_x1, top_y + 30.0), r_lbl.substr(0, 14), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(l_x1 - 4.0, top_y + 30.0), l_lbl.substr(0, 16), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(c_cx - 26.0, top_y + 30.0), c_lbl.substr(0, 16), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CORAL)
			var u_short: String = u_lbl.substr(0, 26)
			_quiz_diagram_canvas.draw_rect(Rect2(ac_x + 19.0, bot_y - 20.0, maxf(116.0, float(u_short.length()) * 6.5 + 10.0), 16.0), Color(0.99, 0.97, 0.92, 0.96), true)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(ac_x + 23.0, bot_y - 8.0), u_short, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_INK)
		return

	if _quiz_diagram_kind == "harmonic_wave":
		var mid_y: float = h * 0.56
		_quiz_diagram_canvas.draw_line(Vector2(28, mid_y), Vector2(w - 28, mid_y), C_INK, 1.6)
		_quiz_diagram_canvas.draw_line(Vector2(44, 24), Vector2(44, h - 12), C_INK, 1.6)
		var prev := Vector2(44, mid_y)
		for step_i in range(1, 49):
			var t_f: float = float(step_i) / 48.0
			var px: float = 44.0 + t_f * (w - 84.0)
			var py: float = mid_y - sin(t_f * TAU * 1.5) * (h * 0.30)
			var cur := Vector2(px, py)
			_quiz_diagram_canvas.draw_line(prev, cur, C_TEAL, 2.4)
			prev = cur
		if fnt != null:
			_quiz_diagram_canvas.draw_string(fnt, Vector2(8, 30), str(params.get("amplitudeLabel", "+A")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(8, h - 12), str(params.get("negAmplitudeLabel", "-A")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_TEAL_BRIGHT)
			_quiz_diagram_canvas.draw_string(fnt, Vector2(w - 26, mid_y - 6), "t", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
		return

	var ox_d: float = w * 0.44
	var oy_d: float = h * 0.58
	_quiz_diagram_canvas.draw_line(Vector2(28, oy_d), Vector2(w - 28, oy_d), C_INK, 1.6)
	_quiz_diagram_canvas.draw_line(Vector2(ox_d, 22), Vector2(ox_d, h - 10), C_INK, 1.6)
	var prev_d := Vector2.ZERO
	for step_i in range(41):
		var u: float = -1.7 + (3.4 * float(step_i) / 40.0)
		var px: float = ox_d + u * 54.0
		var py: float = oy_d - (0.35 * u * u * u - 0.85 * u) * 34.0
		var cur_d := Vector2(px, clampf(py, 22.0, h - 12.0))
		if step_i > 0:
			_quiz_diagram_canvas.draw_line(prev_d, cur_d, C_TEAL, 2.4)
		prev_d = cur_d
	if fnt != null:
		_quiz_diagram_canvas.draw_string(fnt, Vector2(ox_d + 6, 30), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)
		_quiz_diagram_canvas.draw_string(fnt, Vector2(w - 26, oy_d - 6), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_INK)


func _tick_quiz_practice_burn_timer(delta: float) -> void:
	if quiz_modal == null or not quiz_modal.visible:
		return
	if not _quiz_answered_current and _quiz_current_q_sec < 180.0:
		var step: float = minf(delta, 180.0 - _quiz_current_q_sec)
		_quiz_current_q_sec += step
		_quiz_burn_accum_sec += step
	if _lbl_quiz_burn_timer != null:
		var tot_s: int = int(_quiz_burn_accum_sec)
		_lbl_quiz_burn_timer.text = "Đếm giờ %02d:%02d" % [int(tot_s / 60), tot_s % 60]


func _credit_quiz_practice_burned_minutes() -> int:
	if _quiz_mode == "focus_check" or _quiz_answered_total <= 0:
		return 0
	var active_sec: int = int(_quiz_burn_accum_sec)
	if active_sec < 30:
		return 0
	var mins: int = clampi(int(round(float(active_sec) / 60.0)), 1, 90)
	cs.today_focus_minutes += mins
	cs.emit_to_host("burnClockClaim", {
		"minutes": mins,
		"durationMinutes": mins,
		"awardedMinutes": mins,
		"rewardCoins": 0,
		"coinsEarned": 0,
		"subjectCode": cs.burn_subject,
		"source": "quiz_practice_timer",
	})
	_quiz_burn_accum_sec = 0.0
	return mins


func _render_current_diagnostic_question() -> void:
	while _quiz_idx < _quiz_set.size() and not CafeStateModel.has_safe_mcq_options(_quiz_set[_quiz_idx]):
		_quiz_set.remove_at(_quiz_idx)
	if _quiz_idx >= _quiz_set.size():
		_quiz_answered_current = true
		_close_all_modals()
		show_toast("Chưa có câu phù hợp. Hãy thử lại.")
		return
	_quiz_answered_current = false
	_quiz_current_q_sec = 0.0
	var q: Dictionary = _quiz_set[_quiz_idx]
	var q_fmt: String = str(q.get("format", "mcq"))
	var mode_title: String = "Chốt ca 3 câu (90s)" if _quiz_mode == "focus_check" else "Luyện đề"
	if _quiz_mode == "boss_battle":
		mode_title = "Đấu Boss (%s)" % ("Tổ đội" if cs.raid_mode == "coop" else "Solo")
	elif _quiz_mode == "team_pvp":
		mode_title = "Đua đề nhóm %s" % cs.team_pvp_format.to_upper()
	_lbl_quiz_hdr.text = "%s · Câu %d/%d (%s)" % [mode_title, _quiz_idx + 1, _quiz_set.size(), cs.grade_level]
	_question_opened_msec = Time.get_ticks_msec()
	_refresh_rpg_battle_hud()
	if _lbl_quiz_part_badge != null:
		var base_part: String = _clean_student_copy_gd(str(q.get("part_label", "Phần 1 · Chọn 1 đáp án")))
		var kk_lbl: String = str(q.get("knowledge_kind_label", CafeStateModel.knowledge_kind_label_vi(CafeStateModel.infer_knowledge_kind(q)))).strip_edges()
		var tier_lbl: String = str(q.get("difficulty_label_vi", CafeStateModel.difficulty_label_vi(int(q.get("difficulty_tier", 2))))).strip_edges()
		var item_elo_v: int = int(q.get("item_elo", 1000))
		var parts_arr: Array[String] = [base_part]
		if not kk_lbl.is_empty():
			parts_arr.append(kk_lbl)
		parts_arr.append("Mức: %s" % tier_lbl)
		_lbl_quiz_part_badge.text = " · ".join(parts_arr)
	var topic_raw_str: String = _clean_student_copy_gd(str(q.get("topic_title", "Bài học trong tuần")))
	var q_subj_code: String = str(q.get("subject", "TOAN"))
	var q_mtx_badge: String = cs.get_active_matrix_badge_for_subject(q_subj_code)
	_lbl_quiz_topic.text = (
		"%s · %s · Ma trận: %s" % [CafeStateModel.subject_label_vi(q_subj_code), topic_raw_str, q_mtx_badge]
		if not q_mtx_badge.is_empty()
		else "%s · %s" % [CafeStateModel.subject_label_vi(q_subj_code), topic_raw_str]
	)
	var raw_ds: Variant = q.get("diagram_spec", q.get("diagramSpec", {}))
	_quiz_diagram_spec = (raw_ds as Dictionary) if raw_ds is Dictionary else {}
	_quiz_diagram_kind = _detect_quiz_diagram_kind(q)
	if _quiz_diagram_box != null and _quiz_diagram_canvas != null:
		_quiz_diagram_box.visible = not _quiz_diagram_kind.is_empty()
		if _quiz_diagram_box.visible:
			_quiz_diagram_canvas.queue_redraw()
	var passage_txt: String = CafeStateModel.format_math_chem_vi(str(q.get("context_passage", "")).strip_edges())
	if _quiz_passage_box != null and _lbl_quiz_passage != null:
		_quiz_passage_box.visible = not passage_txt.is_empty()
		_lbl_quiz_passage.text = passage_txt
	_lbl_quiz_prompt.text = CafeStateModel.format_math_chem_vi(str(q.get("q", "")))

	_quiz_mcq_box.visible = (q_fmt == "mcq")
	_quiz_tf_box.visible = (q_fmt == "true_false_4")
	_quiz_short_box.visible = (q_fmt == "short_answer")

	if q_fmt == "mcq":
		var opts: Array = q.get("options", [])
		for i in range(4):
			var b: Button = _quiz_opt_buttons[i]
			var opt_str: String = CafeStateModel.format_math_chem_vi(str(opts[i])) if i < opts.size() else ""
			b.text = "%s. %s" % [["A", "B", "C", "D"][i], opt_str]
			_style_paper_btn(b, 18)
	elif q_fmt == "true_false_4":
		_quiz_tf_choices = [null, null, null, null]
		var stmts: Array = q.get("statements", [])
		for i in range(4):
			var s_dict: Dictionary = stmts[i] if i < stmts.size() else {}
			var st_txt: String = CafeStateModel.format_math_chem_vi(str(s_dict.get("text", "")))
			_quiz_tf_stmt_labels[i].text = "%s) %s" % [str(s_dict.get("key", ["a", "b", "c", "d"][i])), st_txt]
			if i < _quiz_tf_explain_labels.size():
				_quiz_tf_explain_labels[i].visible = false
				_quiz_tf_explain_labels[i].text = ""
			_style_paper_btn(_quiz_tf_true_btns[i], 14)
			_style_paper_btn(_quiz_tf_false_btns[i], 14)
		_btn_quiz_submit_tf.visible = true
		_refresh_quiz_tf_submit_btn()
	elif q_fmt == "short_answer":
		_lbl_quiz_short_hint.text = str(q.get("unit_hint", "Tự tính toán và điền đáp số ngắn gọn (không có A/B/C/D để khoanh bừa):"))
		_input_quiz_short.text = ""
		_input_quiz_short.editable = true
		_btn_quiz_submit_short.visible = true

	_quiz_diag_box.visible = false
	_btn_quiz_next.visible = false


func _present_diagnostic_outcome(outcome: Dictionary) -> void:
	_quiz_answered_total += 1
	var is_ok: bool = bool(outcome["is_correct"])
	var score_lbl: String = str(outcome.get("score_label", ""))
	var cur_q: Dictionary = _quiz_set[_quiz_idx] if _quiz_idx < _quiz_set.size() else {}
	_session_review_log.append({
		"question": cur_q,
		"is_correct": is_ok,
		"score_label": score_lbl,
		"student_text": str(outcome.get("student_text", "")),
		"correct_text": str(outcome.get("correct_text", "")),
		"diagnosis_vi": str(outcome.get("diagnosis_vi", "")),
		"fix_vi": str(outcome.get("fix_vi", "")),
	})
	var elapsed_ms: int = maxi(400, Time.get_ticks_msec() - _question_opened_msec)
	var assisted_now: bool = bool(cur_q.get("assisted_50_50", false))
	var elo_ev: Dictionary = cs.record_elo_turn(cur_q, is_ok, _quiz_mode, elapsed_ms, assisted_now)
	var elo_note: String = ""
	if str(elo_ev.get("frozen_reason", "")) == "assisted_50_50":
		elo_note = "Có dùng gợi ý 50/50 — giữ nguyên độ vững"
	elif str(elo_ev.get("frozen_reason", "")) == "rapid_guess":
		elo_note = "Bấm quá nhanh (<2,5s) — đọc kỹ hơn nhé"
	else:
		elo_note = "Độ vững %s: %d → %d (%+d · %s)" % [
			CafeStateModel.subject_label_vi(str(elo_ev["subject"])),
			int(elo_ev["before"]),
			int(elo_ev["after"]),
			int(elo_ev["delta"]),
			str(elo_ev["rank_vi"]),
		]
	var combat_banner: String = "[%s]\n" % elo_note
	if _quiz_mode == "boss_battle":
		var r_turn: Dictionary = cs.resolve_raid_combat_turn(is_ok, 100 if is_ok else 0, elapsed_ms, _armed_ultimate)
		_armed_ultimate = false
		if is_ok:
			_battle_trauma = 0.65 if bool(r_turn["is_crit"]) else 0.35
			combat_banner = "[ĐÒN ĐÁNH] %s GÂY -%d THỂ LỰC ĐỐI THỦ (CHUỖI x%d · %.1fs)!\n" % [
				"TUYỆT KỸ CHÍ MẠNG!" if (bool(r_turn["is_ultimate"]) and bool(r_turn["is_crit"])) else ("ĐÒN MẠNH x1.5!" if bool(r_turn["is_crit"]) else "LIÊN KÍCH TỔ ĐỘI!"),
				int(r_turn["total_damage"]),
				int(r_turn["combo"]),
				float(elapsed_ms) / 1000.0,
			]
		else:
			_battle_trauma = 0.55
			combat_banner = "[PHẢN ĐÒN] -%d THỂ LỰC TOÀN TỔ ĐỘI · GÃY CHUỖI ĐÒN!\n" % int(r_turn["counter_damage"])
		_refresh_rpg_battle_hud()
	elif _quiz_mode == "team_pvp":
		var sb_now: Dictionary = cs.record_team_pvp_turn(_quiz_idx, is_ok, 100 if is_ok else 0, elapsed_ms)
		combat_banner = "[TỶ SỐ ĐUA ĐỀ %s] Đội Đỏ Alpha %d điểm vs Đội Xanh Omega %d điểm!\n" % [
			str(sb_now["format"]).to_upper(),
			int(sb_now["alpha_score"]),
			int(sb_now["omega_score"]),
		]
		_refresh_rpg_battle_hud()

	var clean_diag_vi: String = CafeStateModel.format_math_chem_vi(str(outcome["diagnosis_vi"]))
	var clean_fix_vi: String = CafeStateModel.format_math_chem_vi(str(outcome["fix_vi"]))
	var clean_corr_txt: String = CafeStateModel.format_math_chem_vi(str(outcome["correct_text"]))
	var modal_kk: String = CafeStateModel.infer_knowledge_kind(cur_q)
	if is_ok:
		_quiz_correct_count += 1
		_play_cafe_audio("sfx/sfx_boss_hit.wav", sfx_fx_player)
		if not cs.reduce_motion:
			_spawn_fx_burst("theory_insight" if modal_kk in ["theory", "concept_trap"] else "heal_emerald", player.global_position + Vector2(0, -40))
		_quiz_diag_box.add_theme_stylebox_override("panel", _make_card_style(C_TEAL_SOFT, C_TEAL))
		_lbl_quiz_diag.text = "%sCHÍNH XÁC (%s)! %s\n• Lời giải & Ghi nhớ: %s" % [combat_banner, score_lbl, clean_diag_vi, clean_fix_vi]
	else:
		_play_cafe_audio("sfx/sfx_defeat_warn.wav", sfx_fx_player)
		if not cs.reduce_motion:
			_spawn_fx_burst("counter_amber", player.global_position + Vector2(0, -32))
		_quiz_diag_box.add_theme_stylebox_override("panel", _make_card_style(C_CORAL_SOFT, C_CORAL))
		_lbl_quiz_diag.text = "%sPHÁT HIỆN CHỖ NHẦM CẦN SỬA (%s):\n• %s\n• Đáp án chuẩn: %s\n• Cách làm đúng: %s\n(Đã lưu vào Sổ tay Lỗi sai — cuối đề có Bảng Chữa Đề Chi Tiết!)" % [
			combat_banner,
			score_lbl,
			clean_diag_vi,
			clean_corr_txt,
			clean_fix_vi,
		]
	_quiz_diag_box.visible = true
	var raid_ended: bool = (_quiz_mode == "boss_battle" and cs.raid_status in ["VICTORY", "DEFEAT"])
	_btn_quiz_next.text = "Hoàn tất Trận & Nhận Thưởng / Chữa Đề" if (raid_ended or _quiz_idx + 1 >= _quiz_set.size()) else "Sang hiệp tiếp theo"
	_btn_quiz_next.visible = true


func _submit_diagnostic_choice(chosen_idx: int) -> void:
	if _quiz_set.is_empty() or _quiz_answered_current:
		return
	_quiz_answered_current = true
	var q: Dictionary = _quiz_set[_quiz_idx]
	var outcome: Dictionary = cs.record_diagnostic_answer(q, chosen_idx)
	_style_btn(_quiz_opt_buttons[int(q.get("correct", 0))], true, 18)
	_present_diagnostic_outcome(outcome)


func _submit_diagnostic_true_false() -> void:
	if _quiz_set.is_empty() or _quiz_answered_current:
		return
	for c in _quiz_tf_choices:
		if c == null:
			show_toast("Bạn hãy chọn ĐÚNG hoặc SAI cho đủ cả 4 ý a, b, c, d trước khi chấm nhé!")
			return
	_quiz_answered_current = true
	_btn_quiz_submit_tf.visible = false
	var q: Dictionary = _quiz_set[_quiz_idx]
	var outcome: Dictionary = cs.evaluate_true_false_4(q, _quiz_tf_choices)
	var stmts: Array = q.get("statements", [])
	for i in range(mini(4, stmts.size())):
		var s_dict: Dictionary = stmts[i]
		var expect_t: bool = bool(s_dict.get("is_true", false))
		var picked_t: bool = bool(_quiz_tf_choices[i])
		var right_i: bool = (picked_t == expect_t)
		var why_i: String = CafeStateModel.format_math_chem_vi(str(s_dict.get("why", "")))
		# Giữ đúng nút học sinh ĐÃ CHỌN: đúng tô xanh, sai tô đỏ san hô (tuyệt đối không ghi đè gây hiểu nhầm chọn sai thành đúng!)
		_style_paper_btn(_quiz_tf_true_btns[i], 14)
		_style_paper_btn(_quiz_tf_false_btns[i], 14)
		if picked_t:
			if right_i:
				_style_btn(_quiz_tf_true_btns[i], true, 14)
			else:
				_style_wrong_btn(_quiz_tf_true_btns[i], 14)
		else:
			if right_i:
				_style_btn(_quiz_tf_false_btns[i], true, 14)
			else:
				_style_wrong_btn(_quiz_tf_false_btns[i], 14)
		if i < _quiz_tf_explain_labels.size():
			_quiz_tf_explain_labels[i].add_theme_color_override("font_color", C_TEAL if right_i else C_CORAL)
			_quiz_tf_explain_labels[i].text = (
				"✓ Đúng%s" % ("" if why_i.is_empty() else " — " + why_i)
				if right_i
				else "✕ Bạn chọn %s · Đáp án đúng: %s%s" % [
					"ĐÚNG" if picked_t else "SAI",
					"ĐÚNG" if expect_t else "SAI",
					"" if why_i.is_empty() else " — " + why_i,
				]
			)
			_quiz_tf_explain_labels[i].visible = true
	_present_diagnostic_outcome(outcome)


func _submit_diagnostic_short_answer(override_text: String = "") -> void:
	if _quiz_set.is_empty() or _quiz_answered_current:
		return
	var raw: String = override_text if not override_text.is_empty() else (_input_quiz_short.text.strip_edges() if _input_quiz_short != null else "")
	if raw.is_empty():
		show_toast("Hãy nhập đáp số tính được vào ô Trả lời ngắn!")
		return
	_quiz_answered_current = true
	if _input_quiz_short != null:
		_input_quiz_short.text = raw
		_input_quiz_short.editable = false
	_btn_quiz_submit_short.visible = false
	var q: Dictionary = _quiz_set[_quiz_idx]
	var outcome: Dictionary = cs.evaluate_short_answer(q, raw)
	_present_diagnostic_outcome(outcome)


func _on_quiz_close_pressed() -> void:
	if _quiz_mode == "break_check":
		if quiz_modal != null:
			quiz_modal.visible = false
		_present_break_penalty_dialog()
		return
	var mins_saved: int = _credit_quiz_practice_burned_minutes()
	_close_all_modals()
	if mins_saved > 0:
		_refresh_hud_labels()
		show_toast("Đã cộng +%d phút học thật vào hồ sơ!" % mins_saved)


func _advance_diagnostic_quiz() -> void:
	var raid_finished_early: bool = (_quiz_mode == "boss_battle" and cs.raid_status in ["VICTORY", "DEFEAT"])
	if not raid_finished_early and _quiz_idx + 1 < _quiz_set.size():
		_quiz_idx += 1
		_render_current_diagnostic_question()
		return

	_close_all_modals()
	_play_cafe_audio("sfx/sfx_combo_burst.wav", sfx_fx_player)
	var gained: int = 0
	var detail_msg: String = ""
	if _quiz_mode == "break_check":
		if _quiz_correct_count >= 1:
			cs.coins += 5
			cs.npc_annoy_active = false
			cs.session_mid_check_resolved += 1
			for npc in spawned_npcs:
				if is_instance_valid(npc) and npc.has_method("clear_annoyance"):
					npc.call("clear_annoyance", "Chính xác! Nghỉ ngơi xíu rồi quay lại học nhé (+5 Xu)!")
			detail_msg = "Vượt ải kiểm tra nhanh thành công (+5 Xu)! Cố vấn vui vẻ để bạn %s." % ("nghỉ 5 phút" if _pending_break_reason == "break_5m" else "tạm nghỉ")
			player.call("trigger_action_pose", "cheer", 1.0)
			_spawn_fx_burst("victory_burst", player.global_position + Vector2(0, -40))
			if victory_modal != null and lbl_victory_detail != null:
				lbl_victory_detail.text = detail_msg
				victory_modal.visible = true
			_refresh_hud_labels()
			return
		# Nếu trả lời chưa đúng khi xin nghỉ/tạm dừng -> hiện lựa chọn Trả phí 5 Xu hoặc bị NPC nhắc quanh bàn
		_present_break_penalty_dialog()
		return
	elif _quiz_mode == "focus_check":
		var elapsed_checkout_sec: int = 30
		if _focus_checkout_opened_msec > 0:
			elapsed_checkout_sec = maxi(1, int((Time.get_ticks_msec() - _focus_checkout_opened_msec) / 1000))
		_focus_checkout_opened_msec = 0
		cs.finish_focus_for_checkup()
		var checkout_res: Dictionary = cs.complete_focus_checkout(_quiz_correct_count, elapsed_checkout_sec)
		gained = int(checkout_res.get("reward_coins", 0))
		var mins_gained: int = int(checkout_res.get("awarded_minutes", 0))
		if gained > 0:
			detail_msg = "Chốt ca đúng %d/%d câu trong %ds · Nhận +%d phút học thật & +%d Xu!" % [_quiz_correct_count, _quiz_set.size(), elapsed_checkout_sec, mins_gained, gained]
		else:
			detail_msg = "Đúng %d/%d câu (%ds) — chưa đạt mốc chốt ca 90 giây nên nhận 0 phút học thật & 0 Xu." % [_quiz_correct_count, _quiz_set.size(), elapsed_checkout_sec]
		var weak_sum: String = cs.get_adaptive_weak_summary_vi()
		if not weak_sum.is_empty():
			detail_msg += "\n" + weak_sum
		_refresh_hud_labels()
	elif _quiz_mode == "team_pvp":
		var mins_pvp: int = _credit_quiz_practice_burned_minutes()
		var pvp_res: Dictionary = cs.finalize_team_pvp_result()
		gained = int(pvp_res["reward_coins"])
		detail_msg = str(pvp_res["summary_vi"]) + ("\nĐã cộng +%d phút học thật!" % mins_pvp if mins_pvp > 0 else "")
	else:
		var mins_prac: int = _credit_quiz_practice_burned_minutes()
		if _quiz_correct_count > 0:
			gained = cs.award_boss_victory(cs.stage_level)
			detail_msg = "Hoàn thành bài luyện (Đúng %d/%d câu)!\nNhận +%d Xu%s!" % [
				_quiz_correct_count,
				_quiz_set.size(),
				gained,
				(" & +%d phút học thật" % mins_prac) if mins_prac > 0 else "",
			]
		else:
			gained = 0
			detail_msg = "Đã hoàn thành lượt luyện (Đúng 0/%d câu). Hãy xem lại cách giải để ghi nhớ cho lượt sau nhé!" % _quiz_set.size()
	_refresh_hud_labels()
	sync_rank_ledger_to_api()
	player.call("trigger_action_pose", "cheer", 1.1)
	_spawn_fx_burst("victory_burst", player.global_position + Vector2(0, -40))
	if victory_modal != null and lbl_victory_detail != null:
		lbl_victory_detail.text = detail_msg
		victory_modal.visible = true


func sync_rank_ledger_to_api() -> bool:
	if cs == null or _ledger_sync_http == null:
		return false
	var base: String = cs.resolve_effective_api_base()
	if base.is_empty() or cs.auth_token.strip_edges().is_empty():
		return false
	if _ledger_sync_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return false
	var payload: Dictionary = cs.build_rank_ledger_sync_payload(50)
	var entries: Array = payload.get("entries", [])
	if entries.is_empty():
		return false
	_ledger_sync_inflight_keys.clear()
	for ev in entries:
		if ev is Dictionary:
			_ledger_sync_inflight_keys.append(str((ev as Dictionary).get("idempotencyKey", "")))
	var err: Error = _ledger_sync_http.request(
		base + "/v1/sync/rank-ledger",
		cs._auth_headers(),
		HTTPClient.METHOD_POST,
		JSON.stringify(payload)
	)
	if err != OK:
		_ledger_sync_inflight_keys.clear()
		return false
	return true


func _on_ledger_sync_http_completed(_res: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if code >= 200 and code < 300 and not _ledger_sync_inflight_keys.is_empty():
		cs.mark_rank_ledger_synced(_ledger_sync_inflight_keys)
	_ledger_sync_inflight_keys.clear()


func _on_native_http_completed(req_id: String, status_code: int, body_str: String) -> void:
	if req_id == "npc_ask":
		_on_npc_http_completed(0, status_code, PackedStringArray(), body_str.to_utf8_buffer())
	elif req_id == "exam_gen":
		_on_online_quiz_http_completed(0, status_code, PackedStringArray(), body_str.to_utf8_buffer())


func _fetch_online_quiz_questions(subject_override: String = "", requested_count: int = 0) -> void:
	var base: String = cs.resolve_effective_api_base()
	if base.is_empty():
		return
	var subj_q: String = subject_override if not subject_override.is_empty() else (cs.active_boss_subject if cs.current_zone == "boss-arena" else cs.burn_subject)
	if subj_q.is_empty():
		subj_q = "TOAN"
	var topic_filter: String = cs.deep_focus_topic_id if (cs.current_zone == "solo-study-room" and cs.solo_study_mode == "deep_work") else ""
	var active_mtx_topic: String = cs.get_active_matrix_topic_for_subject(subj_q)
	if topic_filter.is_empty() and not active_mtx_topic.is_empty():
		topic_filter = active_mtx_topic
	var active_mtx_id: String = cs.get_active_matrix_id_for_subject(subj_q)
	var req_count: int = requested_count if requested_count > 0 else (10 if (cs.current_zone == "boss-arena" or _live_raid_active) else 3)
	var payload_dict: Dictionary = {
		"subjectCode": subj_q,
		"gradeLevel": cs.grade_level,
		"topicId": topic_filter,
		"bossLevel": cs.stage_level,
		"playerLevel": maxi(1, 1 + int(cs.xp / 100)),
		"difficultyTier": cs.compute_target_difficulty_tier(subj_q),
		"preferLiveGemini": true,
		"questionCount": req_count,
		"excludeQuestionIds": _asked_boss_question_ids,
		"includeSolutionForPractice": true,
	}
	if not active_mtx_id.is_empty():
		payload_dict["matrixId"] = active_mtx_id
	var payload_str := JSON.stringify(payload_dict)
	var endpoint_path: String = "/v1/exams/generate" if not cs.auth_token.is_empty() else "/v1/exams/generate-practice"
	if cs.post_api_json_cors_safe("exam_gen", base + endpoint_path, payload_str):
		return
	if boss_http == null:
		return
	if boss_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		boss_http.cancel_request()
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not cs.auth_token.is_empty():
		headers.append("Authorization: Bearer " + cs.auth_token)
	boss_http.request(base + endpoint_path, headers, HTTPClient.METHOD_POST, payload_str)


func _clean_student_copy_gd(raw_text: String) -> String:
	var txt: String = raw_text.strip_edges()
	if txt.is_empty():
		return ""
	var cut_markers: Array[String] = ["· Nguồn:", "Nguồn:", "· Khuôn mẫu", "Khuôn mẫu", "VNHSGE-", "Gemini AI", "gemini-flash"]
	for mk in cut_markers:
		var idx_m: int = txt.findn(mk)
		if idx_m >= 0:
			txt = txt.substr(0, idx_m).strip_edges()
	txt = txt.replace("MULTIPLE_CHOICE", "Chọn 1 đáp án")
	txt = txt.replace("MULTIPLE CHOICE", "Chọn 1 đáp án")
	txt = txt.replace("TRUE_FALSE_4", "Đúng / Sai 4 ý")
	txt = txt.replace("TRUE_FALSE", "Đúng / Sai 4 ý")
	txt = txt.replace("SHORT_ANSWER", "Điền đáp số")
	var rx_meta_paren := RegEx.new()
	rx_meta_paren.compile("(?i)\\((?:Thông hiểu|Nhận biết|Vận dụng|Chuẩn Đề|QĐ\\s*764|Bám sát|\\d[,\\.]\\d\\s*[–-]\\s*\\d[,\\.]\\d)[^()]*\\)")
	for _pass in range(3):
		txt = rx_meta_paren.sub(txt, "", true).strip_edges()
	while txt.ends_with("·") or txt.ends_with("-") or txt.ends_with(")") and not txt.contains("("):
		txt = txt.substr(0, txt.length() - 1).strip_edges()
	if txt.begins_with("Chuyên đề:"):
		txt = txt.trim_prefix("Chuyên đề:").strip_edges()
	return txt


func _on_online_quiz_http_completed(_res: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code < 200 or code >= 300:
		if quiz_modal != null and quiz_modal.visible:
			show_toast("Mạng yếu · Đang dùng câu hỏi trên máy.")
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var qs_arr = parsed.get("questions", [])
	if not (qs_arr is Array) or qs_arr.is_empty():
		return
	var bundle_scope: String = str(parsed.get("scopeBadgeVi", ""))
	var live_batch: Array[Dictionary] = []
	for raw_q in qs_arr:
		if not (raw_q is Dictionary):
			continue
		var qid_str: String = str(raw_q.get("questionId", "live_ai_q"))
		if _asked_boss_question_ids.has(qid_str):
			continue
		var q_fmt_raw: String = str(raw_q.get("questionFormat", "MULTIPLE_CHOICE")).to_upper()
		var mapped_fmt: String = "true_false_4" if q_fmt_raw == "TRUE_FALSE" else ("short_answer" if q_fmt_raw == "SHORT_ANSWER" else "mcq")
		var sol_dict: Dictionary = raw_q.get("solution", {}) if raw_q.get("solution") is Dictionary else {}
		var steps_arr: Array = sol_dict.get("stepByStepVi", []) if sol_dict.get("stepByStepVi") is Array else []
		var fix_joined: String = "\n".join(PackedStringArray(steps_arr)) if not steps_arr.is_empty() else str(sol_dict.get("howToFixVi", ""))
		var q_scope: String = str(raw_q.get("scopeBadgeVi", "")).strip_edges()
		if q_scope.is_empty():
			q_scope = bundle_scope
		var part_num: int = int(raw_q.get("examPart", 1))
		var default_part_lbl: String = "PHẦN I · Chọn 1 đáp án đúng" if part_num == 1 else ("PHẦN II · Đúng / Sai 4 ý a, b, c, d" if part_num == 2 else "PHẦN III · Tự tính & điền đáp số")
		var clean_part_lbl: String = _clean_student_copy_gd(str(raw_q.get("examPartLabelVi", default_part_lbl)))
		var clean_topic_lbl: String = _clean_student_copy_gd(str(raw_q.get("topicTitleVi", "Bài học trong tuần")))
		var item_out: Dictionary = {
			"id": qid_str,
			"subject": str(raw_q.get("subject", cs.active_boss_subject)),
			"grade": cs.grade_level,
			"exam_part": part_num,
			"part_label": clean_part_lbl if not clean_part_lbl.is_empty() else default_part_lbl,
			"format": mapped_fmt,
			"topic_id": str(raw_q.get("topic", "live_topic")),
			"topic_title": clean_topic_lbl if not clean_topic_lbl.is_empty() else "Bài học trong tuần",
			"scope_badge": _clean_student_copy_gd(q_scope),
			"source_label": "",
			"context_passage": str(raw_q.get("contextPassageVi", "")),
			"diagram_spec": raw_q.get("diagramSpec", {}) if raw_q.get("diagramSpec") is Dictionary else {},
			"cognitive_level": str(raw_q.get("cognitiveLevel", "")),
			"cognitive_label": str(raw_q.get("cognitiveLabelVi", "")),
			"knowledge_kind": str(raw_q.get("knowledgeKind", "")),
			"knowledge_kind_label": str(raw_q.get("knowledgeKindLabelVi", "")),
			"q": str(raw_q.get("stem", "")),
			"fix": fix_joined,
		}
		if mapped_fmt == "mcq":
			var opts: Array = raw_q.get("options", [])
			if opts.size() < 4:
				continue
			item_out["options"] = [str(opts[0]), str(opts[1]), str(opts[2]), str(opts[3])]
			item_out["correct"] = clampi(int(raw_q.get("correctIndex", 0)), 0, 3)
			var diags: Array = raw_q.get("optionDiagnosticsVi", [])
			item_out["errors"] = [
				str(diags[0]) if diags.size() > 0 else "Đối chiếu công thức gốc.",
				str(diags[1]) if diags.size() > 1 else "Đối chiếu công thức gốc.",
				str(diags[2]) if diags.size() > 2 else "Đối chiếu công thức gốc.",
				str(diags[3]) if diags.size() > 3 else "Đối chiếu công thức gốc.",
			]
		elif mapped_fmt == "true_false_4":
			var stmts_in: Array = raw_q.get("statements", [])
			if stmts_in.size() < 4:
				continue
			var stmts_out: Array = []
			for st in stmts_in:
				if st is Dictionary:
					stmts_out.append({
						"key": str(st.get("key", "a")),
						"text": str(st.get("textVi", "")),
						"is_true": bool(st.get("isTrue", false)),
						"why": str(st.get("explanationVi", "")),
					})
			item_out["statements"] = stmts_out
		elif mapped_fmt == "short_answer":
			var sa_d: Dictionary = raw_q.get("shortAnswer", {}) if raw_q.get("shortAnswer") is Dictionary else {}
			item_out["canonical_answer"] = str(sa_d.get("canonical", ""))
			item_out["accepted_answers"] = sa_d.get("acceptedVariants", [str(sa_d.get("canonical", ""))])
			item_out["unit_hint"] = str(sa_d.get("roundingRuleVi", "Tối đa 4 ký tự."))
			item_out["traps"] = sa_d.get("numericTrapsVi", {})
		if CafeStateModel.has_safe_mcq_options(item_out):
			live_batch.append(item_out)
	if not live_batch.is_empty():
		var batch_subj: String = str(live_batch[0].get("subject", "")).to_upper()
		if quiz_modal != null and quiz_modal.visible and _quiz_idx == 0 and not _quiz_answered_current:
			var cur_subj_q: String = str(_quiz_set[0].get("subject", "")).to_upper() if not _quiz_set.is_empty() else ""
			if cur_subj_q.is_empty() or cur_subj_q == batch_subj:
				_quiz_set = live_batch
				_render_current_diagnostic_question()
				return
		if _live_raid_active:
			var cur_subj_r: String = str(_quiz_set[0].get("subject", "")).to_upper() if not _quiz_set.is_empty() else ""
			if cur_subj_r.is_empty() or cur_subj_r == batch_subj:
				if _quiz_set.is_empty() or (_quiz_idx == 0 and not _quiz_answered_current):
					_quiz_set = live_batch
					_quiz_idx = 0
					_render_live_dock_question()
				else:
					var cur_ids: Dictionary = {}
					for cur_item in _quiz_set:
						cur_ids[str(cur_item.get("id", ""))] = true
					for inc in live_batch:
						var inc_id: String = str(inc.get("id", ""))
						if not cur_ids.has(inc_id) and not _asked_boss_question_ids.has(inc_id):
							_quiz_set.append(inc)
							cur_ids[inc_id] = true
				return
		_online_quiz_extra = live_batch


func _build_victory_banner_modal() -> void:
	victory_modal = PanelContainer.new()
	victory_modal.visible = false
	victory_modal.anchor_left = 0.20
	victory_modal.anchor_right = 0.80
	victory_modal.anchor_top = 0.18
	victory_modal.anchor_bottom = 0.72
	victory_modal.add_theme_stylebox_override("panel", _make_card_style(C_NIGHT, C_BORDER_WARM))
	hud_layer.add_child(victory_modal)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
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
	hdr.text = "HOÀN THÀNH PHIÊN RÈN LUYỆN!"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", C_SUNRISE)
	vb.add_child(hdr)

	lbl_victory_detail = Label.new()
	lbl_victory_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_victory_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_victory_detail.add_theme_font_size_override("font_size", 18)
	lbl_victory_detail.add_theme_color_override("font_color", C_HUD_TEXT)
	vb.add_child(lbl_victory_detail)

	var act_hb := HBoxContainer.new()
	act_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	act_hb.add_theme_constant_override("separation", 12)
	vb.add_child(act_hb)

	var btn_review_sheet := Button.new()
	btn_review_sheet.text = "Xem lời giải"
	_style_btn(btn_review_sheet, false, 16)
	btn_review_sheet.pressed.connect(open_post_exam_solution_review)
	act_hb.add_child(btn_review_sheet)

	var btn_fight_boss := Button.new()
	btn_fight_boss.text = "Đánh Boss"
	_style_btn(btn_fight_boss, true, 16)
	btn_fight_boss.pressed.connect(func() -> void:
		_close_all_modals()
		cs.active_boss_subject = cs.burn_subject
		switch_zone("boss-arena")
		_refresh_group_challenge_banner()
	)
	act_hb.add_child(btn_fight_boss)

	var btn_next := Button.new()
	btn_next.text = "Học Solo tiếp"
	_style_btn(btn_next, false, 16)
	btn_next.pressed.connect(func() -> void:
		_close_all_modals()
		switch_zone("solo-study-room")
	)
	act_hb.add_child(btn_next)


func _build_exam_solution_review_modal() -> void:
	exam_review_modal = PanelContainer.new()
	exam_review_modal.visible = false
	exam_review_modal.anchor_left = 0.07
	exam_review_modal.anchor_right = 0.93
	exam_review_modal.anchor_top = 0.07
	exam_review_modal.anchor_bottom = 0.94
	exam_review_modal.add_theme_stylebox_override("panel", _make_card_style(C_NIGHT, C_BORDER_WARM))
	hud_layer.add_child(exam_review_modal)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	exam_review_modal.add_child(root_vb)

	var hdr_hb := HBoxContainer.new()
	root_vb.add_child(hdr_hb)

	var title := Label.new()
	title.text = "BẢNG CHỮA ĐỀ CHI TIẾT — XEM ĐIỂM SAI & SỬA CÁCH LÀM TỪNG CÂU"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", C_SUNRISE)
	hdr_hb.add_child(title)

	var btn_close_rev := Button.new()
	btn_close_rev.text = "Đóng"
	_style_btn(btn_close_rev, false, 16)
	btn_close_rev.pressed.connect(_close_all_modals)
	hdr_hb.add_child(btn_close_rev)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	_exam_review_vbox = VBoxContainer.new()
	_exam_review_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_exam_review_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_exam_review_vbox)

	var foot_hb := HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(foot_hb)

	_btn_exam_review_retry_wrong = Button.new()
	_btn_exam_review_retry_wrong.text = "Làm lại câu sai"
	_style_btn(_btn_exam_review_retry_wrong, true, 18)
	_btn_exam_review_retry_wrong.pressed.connect(_retry_wrong_questions_from_review)
	foot_hb.add_child(_btn_exam_review_retry_wrong)

	var btn_done_rev := Button.new()
	btn_done_rev.text = "Đã Hiểu Cách Làm · Đóng"
	_style_btn(btn_done_rev, false, 17)
	btn_done_rev.pressed.connect(_close_all_modals)
	foot_hb.add_child(btn_done_rev)


func open_post_exam_solution_review() -> void:
	_close_all_modals()
	if _exam_review_vbox == null or exam_review_modal == null:
		return
	for child in _exam_review_vbox.get_children():
		child.queue_free()

	var wrong_count: int = 0
	for idx in range(_session_review_log.size()):
		var entry: Dictionary = _session_review_log[idx]
		var q: Dictionary = entry.get("question", {})
		var ok: bool = bool(entry.get("is_correct", false))
		if not ok:
			wrong_count += 1

		var card := PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel",
			_make_card_style(
				C_TEAL_SOFT if ok else C_CORAL_SOFT,
				C_TEAL if ok else C_CORAL
			)
		)
		_exam_review_vbox.add_child(card)

		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", C_INK)
		lbl.text = (
			"CÂU %d [%s] — %s (%s)\n" % [
				idx + 1,
				_clean_student_copy_gd(str(q.get("part_label", "PHẦN THI"))),
				"ĐÚNG" if ok else "SAI · CẦN XEM CHỮA",
				str(entry.get("score_label", "")),
			]
			+ "• Đề bài: %s\n" % CafeStateModel.format_math_chem_vi(str(q.get("q", "")))
			+ "• Bài làm của bạn: %s  |  Đáp án chuẩn: %s\n" % [CafeStateModel.format_math_chem_vi(str(entry.get("student_text", ""))), CafeStateModel.format_math_chem_vi(str(entry.get("correct_text", "")))]
			+ "• Chỗ dễ nhầm: %s\n" % CafeStateModel.format_math_chem_vi(str(entry.get("diagnosis_vi", "")))
			+ "• Lời giải & Cách sửa: %s" % CafeStateModel.format_math_chem_vi(str(entry.get("fix_vi", "")))
		)
		card.add_child(lbl)

	if _btn_exam_review_retry_wrong != null:
		_btn_exam_review_retry_wrong.visible = (wrong_count > 0)
		_btn_exam_review_retry_wrong.text = "Giải Lại Riêng %d Câu Vừa Sai" % wrong_count

	exam_review_modal.visible = true


func _retry_wrong_questions_from_review() -> void:
	var wrong_q: Array[Dictionary] = []
	for entry in _session_review_log:
		if not bool(entry.get("is_correct", false)):
			var q_dict = entry.get("question")
			if q_dict is Dictionary and not q_dict.is_empty():
				wrong_q.append(q_dict)
	if wrong_q.is_empty():
		_close_all_modals()
		return
	_close_all_modals()
	_quiz_set = wrong_q
	_quiz_idx = 0
	_quiz_correct_count = 0
	_session_review_log.clear()
	_focus_checkout_opened_msec = 0
	if chat_bar != null:
		chat_bar.visible = false
	_render_current_diagnostic_question()
	quiz_modal.visible = _quiz_idx < _quiz_set.size()


# ==================== T139: SÂN KHẤU ĐÁNH BOSS 16-BIT TRỰC TIẾP TRÊN BẢN ĐỒ & THANH GIẢI ĐỀ DƯỚI ĐÁY ====================

func _subject_titan_tint(subject_code: String) -> Color:
	match subject_code.strip_edges().to_upper():
		"TOAN", "TIN_HOC":
			return Color(0.95, 0.98, 1.06)
		"VAT_LY", "HOA_HOC":
			return Color(1.06, 0.94, 0.88)
		"SINH_HOC", "DIA_LY":
			return Color(0.90, 1.06, 0.94)
		_:
			return Color(1.04, 0.96, 0.90)


func _subject_aura_color(subject_code: String) -> Color:
	match subject_code.strip_edges().to_upper():
		"TOAN":
			return Color(0.24, 0.78, 0.96)
		"VAT_LY":
			return Color(0.98, 0.54, 0.24)
		"HOA_HOC":
			return Color(0.32, 0.86, 0.60)
		"SINH_HOC":
			return Color(0.42, 0.88, 0.36)
		"NGU_VAN":
			return Color(0.96, 0.48, 0.56)
		"LICH_SU":
			return Color(0.94, 0.72, 0.26)
		"DIA_LY":
			return Color(0.26, 0.74, 0.82)
		"TIN_HOC":
			return Color(0.28, 0.92, 0.80)
		"TIENG_ANH":
			return Color(0.96, 0.78, 0.34)
		_:
			return Color(0.96, 0.72, 0.32)


func _ensure_titan_boss_on_arena() -> void:
	if _titan_boss_sprite != null and is_instance_valid(_titan_boss_sprite):
		_titan_boss_sprite.queue_free()
	if _subject_boss_avatar != null and is_instance_valid(_subject_boss_avatar):
		_subject_boss_avatar.queue_free()
	_titan_boss_sprite = Sprite2D.new()
	_titan_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tpath: String = "res://assets/cafe_v2/bosses/titan-raid-boss.png"
	if ResourceLoader.exists(tpath):
		_titan_boss_sprite.texture = load(tpath)
	_titan_boss_base_pos = Vector2(640.0, 230.0)
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(cs.active_boss_subject)
	var bslug: String = str(bspec.get("sprite", "boss-dao-ham"))
	_is_bespoke_boss_sprite = BESPOKE_BOSS_SPRITES.has(bslug)

	_titan_boss_sprite.position = _titan_boss_base_pos
	_titan_boss_sprite.scale = Vector2(0.76, 0.76)
	_titan_boss_sprite.z_index = 2
	# Boss có sprite riêng (boss-dao-ham / boss-phan-ung / boss-ngu-phap): ẩn quỷ đỏ chung để tôn trọn thiết kế từng môn!
	var titan_tint: Color = _subject_titan_tint(cs.active_boss_subject)
	_titan_boss_sprite.modulate = Color(titan_tint.r, titan_tint.g, titan_tint.b, 0.0 if _is_bespoke_boss_sprite else 0.42)
	props_layer.add_child(_titan_boss_sprite)

	# Avatar Boss đặc trưng từng môn (động liên tục với SpriteFrames idle/cast/hit/rage/defeat!)
	var frames_path: String = "res://resources/characters/%s.tres" % bslug
	if ResourceLoader.exists(frames_path):
		_subject_boss_avatar = AnimatedSprite2D.new()
		_subject_boss_avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_subject_boss_avatar.sprite_frames = load(frames_path) as SpriteFrames
		_subject_boss_avatar.position = _titan_boss_base_pos + Vector2(0.0, 42.0 if _is_bespoke_boss_sprite else 96.0)
		var b_sc: float = 2.45 if _is_bespoke_boss_sprite else 1.45
		_subject_boss_avatar.scale = Vector2(b_sc, b_sc)
		_subject_boss_avatar.z_index = 3
		if _subject_boss_avatar.sprite_frames != null and _subject_boss_avatar.sprite_frames.has_animation("idle"):
			_subject_boss_avatar.play("idle")
		elif _subject_boss_avatar.sprite_frames != null and _subject_boss_avatar.sprite_frames.has_animation("cast"):
			_subject_boss_avatar.play("cast")
		props_layer.add_child(_subject_boss_avatar)
	if live_raid_vfx != null:
		live_raid_vfx.boss_pos = _titan_boss_base_pos
		live_raid_vfx.set_subject_aura(true, _subject_aura_color(cs.active_boss_subject), 5)


func _build_live_onmap_boss_battle_hud() -> void:
	# 1. Thanh Đỉnh Mảnh (52px, y = 52..104): Thanh Máu HP Đại Boss + Đếm Combo + Đếm Nhịp Boss Đập Đất AoE
	live_boss_top_hud = PanelContainer.new()
	live_boss_top_hud.visible = false
	live_boss_top_hud.anchor_left = 0.03
	live_boss_top_hud.anchor_right = 0.97
	live_boss_top_hud.offset_top = 8
	live_boss_top_hud.offset_bottom = 84
	live_boss_top_hud.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_WARM))
	hud_layer.add_child(live_boss_top_hud)

	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 3)
	live_boss_top_hud.add_child(top_vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	top_vb.add_child(top_hb)

	_lbl_live_boss_name = Label.new()
	_lbl_live_boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_live_boss_name.size_flags_stretch_ratio = 1.2
	_lbl_live_boss_name.clip_text = true
	_lbl_live_boss_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_live_boss_name.add_theme_font_size_override("font_size", 15)
	_lbl_live_boss_name.add_theme_color_override("font_color", C_SUNRISE)
	top_hb.add_child(_lbl_live_boss_name)

	_lbl_live_boss_scope = Label.new()
	_lbl_live_boss_scope.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_live_boss_scope.size_flags_stretch_ratio = 1.0
	_lbl_live_boss_scope.clip_text = true
	_lbl_live_boss_scope.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_live_boss_scope.add_theme_font_size_override("font_size", 13)
	_lbl_live_boss_scope.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	top_hb.add_child(_lbl_live_boss_scope)

	_lbl_live_boss_cast = Label.new()
	_lbl_live_boss_cast.add_theme_font_size_override("font_size", 15)
	_lbl_live_boss_cast.add_theme_color_override("font_color", C_CORAL)
	top_hb.add_child(_lbl_live_boss_cast)

	_lbl_live_boss_combo = Label.new()
	_lbl_live_boss_combo.add_theme_font_size_override("font_size", 16)
	_lbl_live_boss_combo.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	top_hb.add_child(_lbl_live_boss_combo)

	var btn_back_cafe := Button.new()
	btn_back_cafe.text = "Về Sảnh"
	_style_btn(btn_back_cafe, false, 14)
	btn_back_cafe.pressed.connect(func() -> void:
		_stop_live_onmap_boss_raid()
		switch_zone("cafe-main")
	)
	top_hb.add_child(btn_back_cafe)

	var btn_retreat := Button.new()
	btn_retreat.text = "Rút lui"
	_style_btn(btn_retreat, false, 14)
	btn_retreat.pressed.connect(func() -> void:
		_stop_live_onmap_boss_raid()
		switch_zone("boss-arena")
	)
	top_hb.add_child(btn_retreat)

	var live_hp_w: float = minf(960.0, maxf(240.0, get_viewport().get_visible_rect().size.x * 0.88))
	_bar_live_boss_hp = ProgressBar.new()
	_bar_live_boss_hp.custom_minimum_size = Vector2(live_hp_w, 12)
	_bar_live_boss_hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_live_boss_hp.show_percentage = false
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = C_NIGHT
	hp_bg.set_corner_radius_all(5)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = C_CORAL
	hp_fill.set_corner_radius_all(5)
	_bar_live_boss_hp.add_theme_stylebox_override("background", hp_bg)
	_bar_live_boss_hp.add_theme_stylebox_override("fill", hp_fill)
	top_vb.add_child(_bar_live_boss_hp)

	# Thanh Giải Đề Chiến Đấu Dưới Đáy Màn Hình (y = 338..713 — đủ không gian hiển thị Đúng/Sai + phản hồi + nút Hiệp tiếp)
	live_boss_dock = PanelContainer.new()
	live_boss_dock.visible = false
	live_boss_dock.anchor_left = 0.04
	live_boss_dock.anchor_right = 0.96
	live_boss_dock.anchor_top = 0.47
	live_boss_dock.anchor_bottom = 0.99
	live_boss_dock.add_theme_stylebox_override("panel", _make_card_style(C_HUD, C_BORDER_WARM))
	hud_layer.add_child(live_boss_dock)

	var dock_scroll := ScrollContainer.new()
	dock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	live_boss_dock.add_child(dock_scroll)

	var dvb := VBoxContainer.new()
	dvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dvb.add_theme_constant_override("separation", 5)
	dock_scroll.add_child(dvb)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	dvb.add_child(hdr_row)

	_lbl_dock_q_badge = Label.new()
	_lbl_dock_q_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_dock_q_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dock_q_badge.add_theme_font_size_override("font_size", 15)
	_lbl_dock_q_badge.add_theme_color_override("font_color", C_SUNRISE)
	hdr_row.add_child(_lbl_dock_q_badge)

	_btn_dock_dodge = Button.new()
	_btn_dock_dodge.text = "Lướt Né / Khiên Đỡ Vòng Đỏ"
	_style_btn(_btn_dock_dodge, false, 14)
	_btn_dock_dodge.pressed.connect(dodge_or_shield_boss_aoe)
	hdr_row.add_child(_btn_dock_dodge)

	_btn_dock_ult = Button.new()
	_btn_dock_ult.visible = false
	_btn_dock_ult.text = "Bật Tuyệt Kỹ 100 Nội lực (x2.0)"
	_style_btn(_btn_dock_ult, true, 14)
	_btn_dock_ult.pressed.connect(func() -> void:
		_armed_ultimate = not _armed_ultimate
		_refresh_live_raid_top_and_party()
	)
	hdr_row.add_child(_btn_dock_ult)

	_btn_dock_expand = Button.new()
	_btn_dock_expand.text = "Mở rộng đề"
	_style_btn(_btn_dock_expand, false, 14)
	_btn_dock_expand.pressed.connect(func() -> void:
		_dock_expanded = not _dock_expanded
		live_boss_dock.anchor_top = 0.40 if _dock_expanded else 0.62
		_btn_dock_expand.text = "Thu gọn đề" if _dock_expanded else "Mở rộng đề"
	)
	hdr_row.add_child(_btn_dock_expand)

	# Dải 3 trợ giúp làm đề (Khiên thần, Đảo lượt, 50/50 — nhận mỗi 3 câu đúng liên tiếp)
	var item_row := HBoxContainer.new()
	item_row.add_theme_constant_override("separation", 6)
	dvb.add_child(item_row)
	_dock_item_btns.clear()
	for it_spec in CafeStateModel.RPG_TACTICAL_ITEMS_GD:
		var it_id: String = str(it_spec["id"])
		var ib := Button.new()
		ib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ib.text = "%s (0)" % str(it_spec["label"])
		ib.disabled = true
		_style_btn(ib, false, 13)
		ib.pressed.connect(func() -> void:
			if _quiz_answered_current:
				show_toast("Đã chốt câu này rồi — bấm Sang Hiệp Tiếp Theo nhé.")
				return
			var q_now: Dictionary = _quiz_set[_quiz_idx] if (not _quiz_set.is_empty() and _quiz_idx < _quiz_set.size()) else {}
			var q_fmt_now: String = str(q_now.get("format", "mcq"))
			if it_id == "fifty_fifty" and q_fmt_now != "mcq":
				show_toast("50/50 chỉ áp dụng cho câu trắc nghiệm 4 lựa chọn.")
				return
			if it_id == "swap_turn" and _quiz_set.size() <= 1:
				show_toast("Không còn câu khác để đảo lượt.")
				return
			var res: Dictionary = cs.use_local_raid_item(it_id)
			if bool(res.get("ok", false)):
				show_toast("%s: %s" % [str(res.get("label", "")), str(res.get("msg", ""))])
				if it_id == "swap_turn":
					_quiz_idx = (_quiz_idx + 1) % _quiz_set.size()
					_render_live_dock_question()
				elif it_id == "fifty_fifty":
					q_now["assisted_50_50"] = true
					var ci: int = int(q_now.get("correct", q_now.get("answer_idx", 0)))
					var hidden_cnt: int = 0
					for oi in range(_dock_mcq_btns.size()):
						if oi != ci and hidden_cnt < 2:
							_dock_mcq_btns[oi].disabled = true
							hidden_cnt += 1
			else:
				show_toast(str(res.get("msg", "Chưa dùng được trợ giúp.")))
			_refresh_live_raid_top_and_party()
		)
		item_row.add_child(ib)
		_dock_item_btns[it_id] = ib

	# Lớp Trang Giấy Dịu Mắt (#F7F7F2 + nút trắng + chữ #1B2741) cho phần đọc đề & bấm đáp án >= 48px
	var dock_paper := PanelContainer.new()
	dock_paper.add_theme_stylebox_override("panel", _make_card_style(C_PAPER, C_OUTLINE))
	dvb.add_child(dock_paper)

	var paper_dvb := VBoxContainer.new()
	paper_dvb.add_theme_constant_override("separation", 8)
	dock_paper.add_child(paper_dvb)

	_lbl_dock_q_stem = Label.new()
	_lbl_dock_q_stem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dock_q_stem.add_theme_font_size_override("font_size", 16)
	_lbl_dock_q_stem.add_theme_color_override("font_color", C_INK)
	paper_dvb.add_child(_lbl_dock_q_stem)

	# Lưới 2x2 cho PHẦN I (A, B, C, D) gọn trong 2 hàng — chạm tối thiểu 48px, cách đều 10px
	_dock_mcq_grid = GridContainer.new()
	_dock_mcq_grid.columns = 2
	_dock_mcq_grid.add_theme_constant_override("h_separation", 10)
	_dock_mcq_grid.add_theme_constant_override("v_separation", 10)
	paper_dvb.add_child(_dock_mcq_grid)
	_dock_mcq_btns.clear()
	for idx in range(4):
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 48)
		mb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		mb.clip_text = true
		mb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_style_paper_btn(mb, 15)
		var c_idx: int = idx
		mb.pressed.connect(func() -> void:
			_submit_live_dock_mcq(c_idx)
		)
		_dock_mcq_grid.add_child(mb)
		_dock_mcq_btns.append(mb)

	# Lưới 2x2 cho PHẦN II (Đúng/Sai 4 ý a, b, c, d — mỗi ý 2 nút Đúng / Sai tách biệt, khởi đầu chưa chọn!)
	_dock_tf_box = VBoxContainer.new()
	_dock_tf_box.visible = false
	_dock_tf_box.add_theme_constant_override("separation", 8)
	paper_dvb.add_child(_dock_tf_box)

	var tf_grid := GridContainer.new()
	tf_grid.columns = 2
	tf_grid.add_theme_constant_override("h_separation", 10)
	tf_grid.add_theme_constant_override("v_separation", 8)
	_dock_tf_box.add_child(tf_grid)
	_dock_tf_btns.clear()
	_dock_tf_stmt_labels.clear()
	_dock_tf_explain_labels.clear()
	_dock_tf_true_btns.clear()
	_dock_tf_false_btns.clear()
	for s_i in range(4):
		var cell_card := PanelContainer.new()
		cell_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell_card.add_theme_stylebox_override("panel", _make_card_style(C_CARD, C_OUTLINE))
		tf_grid.add_child(cell_card)

		var cell_vb := VBoxContainer.new()
		cell_vb.add_theme_constant_override("separation", 3)
		cell_card.add_child(cell_vb)

		var cell_hb := HBoxContainer.new()
		cell_hb.add_theme_constant_override("separation", 6)
		cell_vb.add_child(cell_hb)

		var slbl := Label.new()
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slbl.add_theme_font_size_override("font_size", 14)
		slbl.add_theme_color_override("font_color", C_INK)
		cell_hb.add_child(slbl)
		_dock_tf_stmt_labels.append(slbl)

		var btn_t := Button.new()
		btn_t.custom_minimum_size = Vector2(68, 42)
		btn_t.text = "Đúng"
		_style_paper_btn(btn_t, 14)
		var cap_si: int = s_i
		btn_t.pressed.connect(func() -> void:
			if _quiz_answered_current:
				return
			set_live_dock_tf_choice(cap_si, true)
		)
		cell_hb.add_child(btn_t)
		_dock_tf_true_btns.append(btn_t)
		_dock_tf_btns.append(btn_t)

		var btn_f := Button.new()
		btn_f.custom_minimum_size = Vector2(64, 42)
		btn_f.text = "Sai"
		_style_paper_btn(btn_f, 14)
		btn_f.pressed.connect(func() -> void:
			if _quiz_answered_current:
				return
			set_live_dock_tf_choice(cap_si, false)
		)
		cell_hb.add_child(btn_f)
		_dock_tf_false_btns.append(btn_f)

		var dex := Label.new()
		dex.visible = false
		dex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dex.add_theme_font_size_override("font_size", 12)
		dex.add_theme_color_override("font_color", C_CORAL)
		cell_vb.add_child(dex)
		_dock_tf_explain_labels.append(dex)

	var btn_fire_tf := Button.new()
	_btn_dock_submit_tf = btn_fire_tf
	btn_fire_tf.custom_minimum_size = Vector2(0, 46)
	btn_fire_tf.text = "Chọn đủ 4 ý Đúng / Sai (0/4 đã chọn)"
	_style_btn(btn_fire_tf, false, 15)
	btn_fire_tf.pressed.connect(_submit_live_dock_tf)
	_dock_tf_box.add_child(btn_fire_tf)

	# Hàng nhập cho PHẦN III (Trả lời ngắn <= 4 ký tự)
	_dock_short_hb = HBoxContainer.new()
	_dock_short_hb.visible = false
	_dock_short_hb.add_theme_constant_override("separation", 10)
	paper_dvb.add_child(_dock_short_hb)

	_input_dock_short = LineEdit.new()
	_input_dock_short.max_length = 4
	_input_dock_short.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_dock_short.placeholder_text = "Nhập đáp số (VD: 18 · 2,7 · -4,5) để tung đòn..."
	_input_dock_short.add_theme_font_size_override("font_size", 17)
	_style_paper_input(_input_dock_short)
	_input_dock_short.text_submitted.connect(func(_t: String) -> void:
		_submit_live_dock_short()
	)
	_dock_short_hb.add_child(_input_dock_short)

	var btn_fire_short := Button.new()
	btn_fire_short.custom_minimum_size = Vector2(280, 48)
	btn_fire_short.text = "TUNG ĐÒN ĐÁP SỐ PHẦN III!"
	_style_btn(btn_fire_short, true, 15)
	btn_fire_short.pressed.connect(_submit_live_dock_short)
	_dock_short_hb.add_child(btn_fire_short)

	# Dòng phản hồi kết quả đòn đánh & chuyển hiệp ngay dưới đáy
	_dock_feedback_hb = HBoxContainer.new()
	_dock_feedback_hb.visible = false
	_dock_feedback_hb.add_theme_constant_override("separation", 10)
	dvb.add_child(_dock_feedback_hb)

	_lbl_dock_feedback = Label.new()
	_lbl_dock_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_dock_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dock_feedback.add_theme_font_size_override("font_size", 14)
	_lbl_dock_feedback.add_theme_color_override("font_color", C_TEAL_BRIGHT)
	_dock_feedback_hb.add_child(_lbl_dock_feedback)

	_btn_dock_next = Button.new()
	_btn_dock_next.custom_minimum_size = Vector2(230, 48)
	_btn_dock_next.text = "Sang Hiệp Tiếp Theo ->"
	_style_btn(_btn_dock_next, true, 15)
	_btn_dock_next.pressed.connect(_advance_live_raid_wave)
	_dock_feedback_hb.add_child(_btn_dock_next)


func start_live_onmap_boss_raid(subject_code: String) -> void:
	# Luôn đồng bộ active_boss_subject để tên Boss, hình Boss và câu hỏi KHÔNG BAO GIỜ lệch môn!
	var clean_subj_raid: String = subject_code.strip_edges().to_upper()
	if CafeStateModel.SUBJECT_BOSS_ROSTER.has(clean_subj_raid):
		cs.active_boss_subject = clean_subj_raid
	if cs.current_zone != "boss-arena":
		switch_zone("boss-arena")
	_close_all_modals()
	if top_nav_bar != null:
		top_nav_bar.visible = false
	if stardew_hud_panel != null:
		stardew_hud_panel.visible = false
	if bottom_hotbar != null:
		bottom_hotbar.visible = false
	if boss_hud != null:
		boss_hud.visible = false
	if btn_action != null:
		btn_action.visible = false
	if chat_bar != null:
		chat_bar.visible = false

	# Dọn các NPC cố vấn đứng xem, chỉ giữ Đại Boss Khổng Lồ và dàn Tổ Đội bao quanh như MMORPG 16-bit!
	for npc in spawned_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	spawned_npcs.clear()
	for ally_n in _raid_ally_nodes:
		if is_instance_valid(ally_n):
			ally_n.queue_free()
	_raid_ally_nodes.clear()

	_ensure_titan_boss_on_arena()
	player.call("set_sitting_study", false)
	player.global_position = Vector2(540.0, 412.0)

	# Dàn đội hình đồng đội Co-op bao vây quanh Đại Boss Khổng Lồ
	var ally_slots: Array[Vector2] = [
		Vector2(408.0, 332.0),
		Vector2(872.0, 332.0),
		Vector2(742.0, 412.0),
	]
	for i in range(1, cs.raid_members.size()):
		var m: Dictionary = cs.raid_members[i]
		if bool(m.get("is_empty_slot", false)):
			continue
		var inst: Node2D = npc_scene.instantiate() as Node2D
		inst.position = ally_slots[(i - 1) % ally_slots.size()]
		inst.set("npc_slug", str(m.get("hero_id", "gia-huy")))
		inst.set("display_name", "")
		inst.set("subject_code", subject_code)
		inst.set("interact_kind", "study_buddy")
		inst.set("patrol_span", Vector2.ZERO)
		actors_layer.add_child(inst)
		inst.call("refresh_visuals")
		_raid_ally_nodes.append(inst)

	_quiz_set = cs.get_questions_for_subject(subject_code, 10, _asked_boss_question_ids)
	var had_cached_raid: bool = false
	if not _online_quiz_extra.is_empty():
		var matching_live: Array[Dictionary] = []
		for oq in _online_quiz_extra:
			var oq_id: String = str(oq.get("id", ""))
			if str(oq.get("subject", "")).to_upper() == subject_code and not _asked_boss_question_ids.has(oq_id):
				matching_live.append(oq)
		if not matching_live.is_empty():
			_quiz_set = matching_live
			_online_quiz_extra.clear()
			had_cached_raid = true
	if not had_cached_raid or _quiz_set.size() < 5:
		_fetch_online_quiz_questions(subject_code, 10)

	_quiz_idx = 0
	_quiz_correct_count = 0
	_session_review_log.clear()
	_live_raid_active = true
	if joy_canvas != null:
		joy_canvas.queue_redraw()
	_dock_expanded = false
	live_boss_dock.anchor_top = 0.62
	_aoe_cast_cooldown = 1.6
	_aoe_cast_elapsed = 0.0
	_player_shield_t = 0.0
	if live_raid_vfx != null:
		live_raid_vfx.clear_all()
		live_raid_vfx.active = true
		live_raid_vfx.boss_pos = _titan_boss_base_pos
		live_raid_vfx.set_subject_aura(true, _subject_aura_color(subject_code), 6)

	live_boss_top_hud.visible = true
	live_boss_dock.visible = true
	_render_live_dock_question()
	_refresh_live_raid_top_and_party()


func _stop_live_onmap_boss_raid() -> void:
	_live_raid_active = false
	if top_nav_bar != null:
		top_nav_bar.visible = true
	if stardew_hud_panel != null:
		stardew_hud_panel.visible = true
	if bottom_hotbar != null:
		bottom_hotbar.visible = true
	if joy_canvas != null:
		joy_canvas.queue_redraw()
	if live_raid_vfx != null:
		live_raid_vfx.clear_all()
	if live_boss_top_hud != null:
		live_boss_top_hud.visible = false
	if live_boss_dock != null:
		live_boss_dock.visible = false
	for ally_n in _raid_ally_nodes:
		if is_instance_valid(ally_n):
			ally_n.queue_free()
	_raid_ally_nodes.clear()
	if player != null:
		player.modulate = Color(1, 1, 1, 1)
	if btn_action != null:
		btn_action.visible = true
	if cs.current_zone == "boss-arena" and spawned_npcs.is_empty():
		_populate_boss_arena_room()


func _tick_live_raid_combat(delta: float) -> void:
	var breath: float = sin(Time.get_ticks_msec() * 0.0036)
	if _titan_boss_sprite != null and is_instance_valid(_titan_boss_sprite):
		var base_sc: float = 0.76 + 0.018 * breath
		_titan_boss_sprite.scale = Vector2(base_sc, base_sc - 0.012 * breath)
		if _titan_boss_lunge_t > 0.0:
			_titan_boss_lunge_t = maxf(0.0, _titan_boss_lunge_t - delta * 2.8)
			var lunge_offset: float = sin(_titan_boss_lunge_t * PI) * 58.0
			_titan_boss_sprite.position = _titan_boss_base_pos + Vector2(0.0, lunge_offset)
		else:
			_titan_boss_sprite.position = _titan_boss_base_pos + Vector2(0.0, 4.0 * breath)

		if _titan_boss_flash_t > 0.0:
			_titan_boss_flash_t = maxf(0.0, _titan_boss_flash_t - delta * 4.5)
			_titan_boss_sprite.modulate = Color(2.6, 2.2, 1.9, 0.0 if _is_bespoke_boss_sprite else 0.72)
		else:
			var base_tt: Color = _subject_titan_tint(cs.active_boss_subject)
			_titan_boss_sprite.modulate = Color(base_tt.r, base_tt.g, base_tt.b, 0.0 if _is_bespoke_boss_sprite else 0.42)

	if _subject_boss_avatar != null and is_instance_valid(_subject_boss_avatar):
		var base_y_off: float = 42.0 if _is_bespoke_boss_sprite else 96.0
		var float_y: float = base_y_off + 7.0 * sin(Time.get_ticks_msec() * 0.0048)
		var sway_x: float = 6.0 * cos(Time.get_ticks_msec() * 0.0024)
		var lunge_av: float = sin(_titan_boss_lunge_t * PI) * 52.0 if _titan_boss_lunge_t > 0.0 else 0.0
		_subject_boss_avatar.position = _titan_boss_base_pos + Vector2(sway_x, float_y + lunge_av)
		var base_av_sc: float = 2.45 if _is_bespoke_boss_sprite else 1.45
		var av_sc: float = base_av_sc + 0.045 * breath
		_subject_boss_avatar.scale = Vector2(av_sc, av_sc)
		if _titan_boss_flash_t > 0.0:
			_subject_boss_avatar.modulate = Color(2.4, 2.0, 1.8, 1.0)
		else:
			_subject_boss_avatar.modulate = Color(1.0, 1.0, 1.0, 1.0)

	if _player_flash_t > 0.0 and player != null:
		_player_flash_t = maxf(0.0, _player_flash_t - delta * 4.0)
		player.modulate = Color(2.4, 0.55, 0.55, 1.0) if _player_flash_t > 0.0 else Color(1, 1, 1, 1)

	if _player_shield_t > 0.0:
		_player_shield_t = maxf(0.0, _player_shield_t - delta)
	if _dodge_cooldown > 0.0:
		_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)

	if not _live_raid_active or live_raid_vfx == null:
		return

	# Khóa vùng đi chuyển của nhân vật trong khu vực sàn đấu mở (y = 135..468) để không đi khuất xuống dưới thanh câu hỏi
	if player.global_position.y > 468.0:
		player.global_position.y = 468.0
	elif player.global_position.y < 140.0:
		player.global_position.y = 140.0

	# Cập nhật nhịp Boss tụ Vòng Đỏ AoE Đập Đất trên sàn đấu
	if not _quiz_answered_current and cs.raid_status == "IN_BATTLE":
		if not live_raid_vfx.aoe_active:
			_aoe_cast_cooldown -= delta
			if _aoe_cast_cooldown <= 0.0:
				live_raid_vfx.aoe_active = true
				live_raid_vfx.aoe_center = player.global_position
				live_raid_vfx.aoe_progress = 0.0
				_aoe_cast_elapsed = 0.0
		else:
			_aoe_cast_elapsed += delta
			live_raid_vfx.aoe_progress = clampf(_aoe_cast_elapsed / _aoe_cast_duration, 0.0, 1.0)
			if _aoe_cast_elapsed >= _aoe_cast_duration:
				trigger_boss_aoe_slam_now()

	_refresh_live_raid_top_and_party()


func dodge_or_shield_boss_aoe() -> void:
	if not _live_raid_active:
		return
	if _dodge_cooldown > 0.0:
		if live_raid_vfx != null:
			live_raid_vfx.spawn_floating_text(player.global_position + Vector2(0, -64), "CHỜ HỒI LƯỚT NÉ (%.1fs)" % _dodge_cooldown, Color(1.0, 0.86, 0.42), 16)
		return
	_dodge_cooldown = 4.0
	_player_shield_t = 2.6
	var dodge_dir: float = 1.0 if player.global_position.x <= 640.0 else -1.0
	if live_raid_vfx != null and live_raid_vfx.aoe_active:
		dodge_dir = -1.0 if player.global_position.x <= live_raid_vfx.aoe_center.x else 1.0
	var target_x: float = clampf(player.global_position.x + dodge_dir * 175.0, 260.0, 1020.0)
	player.global_position = Vector2(target_x, clampf(player.global_position.y - 6.0, 140.0, 468.0))
	_spawn_fx_burst("walk_dust", player.global_position)
	_spawn_fx_burst("parry_shield", player.global_position + Vector2(0, -26))
	if live_raid_vfx != null:
		live_raid_vfx.spawn_floating_text(player.global_position + Vector2(0, -64), "LƯỚT NÉ + KHIÊN CHẮN!", Color(0.45, 0.96, 1.0), 17)
	_refresh_live_raid_top_and_party()


func trigger_boss_aoe_slam_now() -> Dictionary:
	if live_raid_vfx == null:
		return {"hit": false, "damage": 0}
	var center: Vector2 = live_raid_vfx.aoe_center
	var rad: float = live_raid_vfx.aoe_radius
	live_raid_vfx.aoe_active = false
	_aoe_cast_cooldown = 7.5
	_titan_boss_lunge_t = 1.0
	_battle_trauma = 0.62
	_play_cafe_audio("sfx/sfx_defeat_warn.wav", sfx_fx_player)
	live_raid_vfx.spawn_projectile(_titan_boss_base_pos + Vector2(0, 48), center, Color(1.0, 0.25, 0.18), 0.22, 15.0)
	live_raid_vfx.spawn_shockwave(center, Color(1.0, 0.24, 0.20, 0.95), rad * 1.45, 0.52)
	_spawn_fx_burst("counter_amber", center)

	var ground_aoe: Vector2 = center + Vector2(0.0, 8.0)
	var dx_n: float = (player.global_position.x - ground_aoe.x) / maxf(1.0, rad)
	var dy_n: float = (player.global_position.y - ground_aoe.y) / maxf(1.0, rad * 0.54)
	var inside_aoe: bool = (dx_n * dx_n + dy_n * dy_n) <= 1.0
	if inside_aoe and _player_shield_t <= 0.0 and not cs.raid_members.is_empty():
		var slam_dmg: int = 14 + cs.stage_level * 2
		cs.raid_members[0]["hp"] = maxi(1, int(cs.raid_members[0]["hp"]) - slam_dmg)
		_player_flash_t = 1.0
		var push_dir: Vector2 = (player.global_position - _titan_boss_base_pos).normalized()
		player.global_position = Vector2(
			clampf(player.global_position.x + push_dir.x * 46.0, 250.0, 1030.0),
			clampf(player.global_position.y + push_dir.y * 36.0, 140.0, 468.0)
		)
		live_raid_vfx.spawn_floating_text(player.global_position + Vector2(0, -56), "CHẤN ĐỘNG SÀN! -%d Thể lực" % slam_dmg, Color(1.0, 0.34, 0.34), 21)
		_refresh_live_raid_top_and_party()
		return {"hit": true, "damage": slam_dmg}

	live_raid_vfx.spawn_floating_text(player.global_position + Vector2(0, -56), "NÉ ĐÒN THÀNH CÔNG! (0 sát thương)", Color(0.42, 1.0, 0.72), 19)
	_refresh_live_raid_top_and_party()
	return {"hit": false, "damage": 0}


func _refresh_live_raid_top_and_party() -> void:
	if not _live_raid_active or live_boss_top_hud == null:
		return
	var bspec: Dictionary = CafeStateModel.get_boss_for_subject(cs.active_boss_subject)
	var buff_top: String = str(cs.get_active_drink_buff().get("label", ""))
	_lbl_live_boss_name.text = "[Pha %d] %s — %d / %d%s" % [
		cs.raid_phase,
		str(bspec.get("name", "Thử thách THPT")),
		cs.raid_boss_hp,
		cs.raid_boss_max_hp,
		(" · " + buff_top) if not buff_top.is_empty() else "",
	]
	_bar_live_boss_hp.max_value = maxi(1, cs.raid_boss_max_hp)
	_bar_live_boss_hp.value = clampi(cs.raid_boss_hp, 0, cs.raid_boss_max_hp)
	_lbl_live_boss_combo.text = "CHUỖI x%d" % cs.raid_party_combo
	if live_raid_vfx != null and live_raid_vfx.aoe_active:
		_lbl_live_boss_cast.text = "CẢNH BÁO VÙNG ĐỎ: %d%% (Né hoặc Giải đúng để Phá Chiêu!)" % int(round(live_raid_vfx.aoe_progress * 100.0))
	else:
		_lbl_live_boss_cast.text = "Nhịp ra đòn: %.1fs" % maxf(0.0, _aoe_cast_cooldown)
	if _btn_dock_dodge != null:
		_btn_dock_dodge.disabled = (_dodge_cooldown > 0.0)
		_btn_dock_dodge.text = ("Chờ né (%.1fs)" % _dodge_cooldown) if _dodge_cooldown > 0.0 else "Lướt Né & Khiên"

	if live_raid_vfx != null:
		live_raid_vfx.boss_enraged = (cs.raid_boss_hp <= int(cs.raid_boss_max_hp * 0.38))
		live_raid_vfx.party_markers.clear()
		if not cs.raid_members.is_empty():
			var m0: Dictionary = cs.raid_members[0]
			live_raid_vfx.party_markers.append({
				"pos": player.global_position,
				"alias": str(m0.get("alias", "Bạn")),
				"hp": int(m0.get("hp", 100)),
				"max_hp": int(m0.get("max_hp", 100)),
				"mp": int(m0.get("mp", 40)),
				"max_mp": int(m0.get("max_mp", 100)),
				"shield_active": _player_shield_t > 0.0,
			})
		for idx in range(_raid_ally_nodes.size()):
			var an: Node2D = _raid_ally_nodes[idx]
			if is_instance_valid(an) and idx + 1 < cs.raid_members.size():
				var ma: Dictionary = cs.raid_members[idx + 1]
				live_raid_vfx.party_markers.append({
					"pos": an.global_position,
					"alias": str(ma.get("alias", "Đồng đội")),
					"hp": int(ma.get("hp", 100)),
					"max_hp": int(ma.get("max_hp", 100)),
					"mp": int(ma.get("mp", 35)),
					"max_mp": int(ma.get("max_mp", 100)),
					"shield_active": false,
				})

	var leader_mp: int = int(cs.raid_members[0].get("mp", 0)) if not cs.raid_members.is_empty() else 0
	if _btn_dock_ult != null:
		_btn_dock_ult.visible = (leader_mp >= 100)
		_btn_dock_ult.text = "ĐÃ BẬT TUYỆT KỸ 2.0x!" if _armed_ultimate else "Tuyệt Kỹ 100 Nội lực (x2.0)"
	var cur_q_fmt: String = str(_quiz_set[_quiz_idx].get("format", "mcq")) if (not _quiz_set.is_empty() and _quiz_idx < _quiz_set.size()) else "mcq"
	for it_spec in CafeStateModel.RPG_TACTICAL_ITEMS_GD:
		var it_id: String = str(it_spec["id"])
		var ib_any = _dock_item_btns.get(it_id)
		if ib_any != null:
			var ib: Button = ib_any as Button
			var qty: int = int(cs.raid_inventory.get(it_id, 0))
			var mp_req: int = int(it_spec["mp"])
			var fmt_ok: bool = (it_id != "fifty_fifty" or cur_q_fmt == "mcq") and (it_id != "swap_turn" or _quiz_set.size() > 1)
			ib.text = "%s (%d)" % [str(it_spec["label"]), qty]
			ib.disabled = (qty <= 0 or leader_mp < mp_req or cs.raid_status != "IN_BATTLE" or _quiz_answered_current or not fmt_ok)


func _render_live_dock_question() -> void:
	while _quiz_idx < _quiz_set.size() and not CafeStateModel.has_safe_mcq_options(_quiz_set[_quiz_idx]):
		_quiz_set.remove_at(_quiz_idx)
	if _quiz_idx >= _quiz_set.size():
		_quiz_set.clear()
		_quiz_idx = 0
		_quiz_answered_current = true
		_dock_mcq_grid.visible = false
		_dock_tf_box.visible = false
		_dock_short_hb.visible = false
		_lbl_dock_q_stem.text = "Chưa có câu phù hợp. Hãy thử lại."
		_lbl_dock_feedback.text = "Không tính kết quả cho câu này."
		_btn_dock_next.text = "Thử câu khác"
		_dock_feedback_hb.visible = true
		if live_raid_vfx != null:
			live_raid_vfx.aoe_active = false
		return
	_quiz_answered_current = false
	_question_opened_msec = Time.get_ticks_msec()
	var q: Dictionary = _quiz_set[_quiz_idx]
	var q_fmt: String = str(q.get("format", "mcq"))
	var scope_vi: String = str(q.get("scope_badge", "")).strip_edges()
	if scope_vi.is_empty():
		scope_vi = cs._build_scope_badge_vi(str(q.get("subject", cs.active_boss_subject)), str(q.get("topic_title", "")))
	if _lbl_live_boss_scope != null:
		_lbl_live_boss_scope.text = "[%s]" % scope_vi
	var kk_lbl_dock: String = str(q.get("knowledge_kind_label", CafeStateModel.knowledge_kind_label_vi(CafeStateModel.infer_knowledge_kind(q)))).strip_edges()
	_lbl_dock_q_badge.text = "[Hiệp %d · %s · %s] — %s" % [
		_quiz_idx + 1,
		_clean_student_copy_gd(scope_vi),
		kk_lbl_dock,
		_clean_student_copy_gd(str(q.get("part_label", "Phần 1"))),
	]
	var passage_s: String = CafeStateModel.format_math_chem_vi(str(q.get("context_passage", "")).strip_edges())
	var stem_s: String = CafeStateModel.format_math_chem_vi(str(q.get("q", "")))
	_lbl_dock_q_stem.text = ("%s\n%s" % [passage_s, stem_s]) if not passage_s.is_empty() else stem_s

	_dock_mcq_grid.visible = (q_fmt == "mcq")
	_dock_tf_box.visible = (q_fmt == "true_false_4")
	_dock_short_hb.visible = (q_fmt == "short_answer")
	_dock_feedback_hb.visible = false

	if q_fmt == "mcq":
		var opts: Array = q.get("options", [])
		for i in range(4):
			var b: Button = _dock_mcq_btns[i]
			b.disabled = false
			b.text = "[%s] %s" % [["A", "B", "C", "D"][i], CafeStateModel.format_math_chem_vi(str(opts[i])) if i < opts.size() else ""]
			_style_paper_btn(b, 15)
	elif q_fmt == "true_false_4":
		_btn_dock_submit_tf.visible = true
		_dock_tf_vals = [null, null, null, null]
		for ex_i in range(_dock_tf_explain_labels.size()):
			_dock_tf_explain_labels[ex_i].visible = false
			_dock_tf_explain_labels[ex_i].text = ""
		_refresh_dock_tf_labels()
	elif q_fmt == "short_answer":
		_input_dock_short.text = ""
		_input_dock_short.editable = true


func set_live_dock_tf_choice(idx: int, val: bool) -> void:
	if idx >= 0 and idx < _dock_tf_vals.size():
		_dock_tf_vals[idx] = val
		_refresh_dock_tf_labels()


func _refresh_dock_tf_labels() -> void:
	if _quiz_set.is_empty():
		return
	var q: Dictionary = _quiz_set[_quiz_idx]
	var stmts: Array = q.get("statements", [])
	var chosen_n: int = 0
	for i in range(4):
		var s_dict: Dictionary = stmts[i] if i < stmts.size() else {}
		var key_s: String = str(s_dict.get("key", ["a", "b", "c", "d"][i]))
		var txt_s: String = CafeStateModel.format_math_chem_vi(str(s_dict.get("text", "")))
		if i < _dock_tf_stmt_labels.size():
			_dock_tf_stmt_labels[i].text = "%s) %s" % [key_s, txt_s]
		var cur_val = _dock_tf_vals[i] if i < _dock_tf_vals.size() else null
		if cur_val != null:
			chosen_n += 1
		if i < _dock_tf_true_btns.size() and i < _dock_tf_false_btns.size():
			_dock_tf_true_btns[i].disabled = false
			_dock_tf_false_btns[i].disabled = false
			if cur_val == true:
				_style_btn(_dock_tf_true_btns[i], true, 14)
				_style_paper_btn(_dock_tf_false_btns[i], 14)
			elif cur_val == false:
				_style_paper_btn(_dock_tf_true_btns[i], 14)
				_style_btn(_dock_tf_false_btns[i], true, 14)
			else:
				_style_paper_btn(_dock_tf_true_btns[i], 14)
				_style_paper_btn(_dock_tf_false_btns[i], 14)
	if _btn_dock_submit_tf != null:
		if chosen_n < 4:
			_btn_dock_submit_tf.text = "Chọn đủ 4 ý Đúng / Sai (%d/4 đã chọn)" % chosen_n
			_style_btn(_btn_dock_submit_tf, false, 15)
		else:
			_btn_dock_submit_tf.text = "Chốt 4 ý & Tung đòn vào Boss!"
			_style_btn(_btn_dock_submit_tf, true, 15)


func _submit_live_dock_mcq(chosen_idx: int) -> void:
	if _quiz_set.is_empty() or _quiz_answered_current:
		return
	_quiz_answered_current = true
	var q: Dictionary = _quiz_set[_quiz_idx]
	var outcome: Dictionary = cs.record_diagnostic_answer(q, chosen_idx)
	_style_btn(_dock_mcq_btns[int(q.get("correct", 0))], true, 15)
	_apply_live_raid_answer_outcome(q, outcome)


func _submit_live_dock_tf() -> void:
	if _quiz_set.is_empty() or _quiz_answered_current:
		return
	for v in _dock_tf_vals:
		if v == null:
			show_toast("Bạn hãy chọn Đúng hoặc Sai cho đủ cả 4 ý a, b, c, d trước khi tung đòn nhé!")
			return
	_quiz_answered_current = true
	if _btn_dock_submit_tf != null:
		_btn_dock_submit_tf.visible = false
	var q: Dictionary = _quiz_set[_quiz_idx]
	var choices_var: Array = [_dock_tf_vals[0], _dock_tf_vals[1], _dock_tf_vals[2], _dock_tf_vals[3]]
	var outcome: Dictionary = cs.evaluate_true_false_4(q, choices_var)
	var stmts: Array = q.get("statements", [])
	for i in range(mini(4, stmts.size())):
		var s_dict: Dictionary = stmts[i]
		var expect_t: bool = bool(s_dict.get("is_true", false))
		var picked_t: bool = bool(_dock_tf_vals[i])
		var right_i: bool = (picked_t == expect_t)
		var why_i: String = CafeStateModel.format_math_chem_vi(str(s_dict.get("why", "")))
		if i < _dock_tf_true_btns.size() and i < _dock_tf_false_btns.size():
			_style_paper_btn(_dock_tf_true_btns[i], 14)
			_style_paper_btn(_dock_tf_false_btns[i], 14)
			if picked_t:
				if right_i:
					_style_btn(_dock_tf_true_btns[i], true, 14)
				else:
					_style_wrong_btn(_dock_tf_true_btns[i], 14)
			else:
				if right_i:
					_style_btn(_dock_tf_false_btns[i], true, 14)
				else:
					_style_wrong_btn(_dock_tf_false_btns[i], 14)
		if i < _dock_tf_explain_labels.size():
			_dock_tf_explain_labels[i].add_theme_color_override("font_color", C_TEAL if right_i else C_CORAL)
			_dock_tf_explain_labels[i].text = (
				"✓ Đúng%s" % ("" if why_i.is_empty() else " — " + why_i)
				if right_i
				else "✕ Bạn chọn %s · Đáp án: %s%s" % [
					"ĐÚNG" if picked_t else "SAI",
					"ĐÚNG" if expect_t else "SAI",
					"" if why_i.is_empty() else " — " + why_i,
				]
			)
			_dock_tf_explain_labels[i].visible = true
	_apply_live_raid_answer_outcome(q, outcome)


func _submit_live_dock_short(override_txt: String = "") -> void:
	if _quiz_set.is_empty() or _quiz_answered_current:
		return
	var raw: String = override_txt if not override_txt.is_empty() else _input_dock_short.text.strip_edges()
	if raw.is_empty():
		show_toast("Nhập đáp số vào ô Trả lời ngắn để tung đòn vào Đại Boss!")
		return
	_quiz_answered_current = true
	_input_dock_short.editable = false
	var q: Dictionary = _quiz_set[_quiz_idx]
	var outcome: Dictionary = cs.evaluate_short_answer(q, raw)
	_apply_live_raid_answer_outcome(q, outcome)


func _apply_live_raid_answer_outcome(q: Dictionary, outcome: Dictionary) -> void:
	var qid_asked: String = str(q.get("id", "")).strip_edges()
	if not qid_asked.is_empty() and not _asked_boss_question_ids.has(qid_asked):
		_asked_boss_question_ids.append(qid_asked)
	var is_ok: bool = bool(outcome["is_correct"])
	var elapsed_ms: int = maxi(400, Time.get_ticks_msec() - _question_opened_msec)
	_session_review_log.append({
		"question": q,
		"is_correct": is_ok,
		"score_label": str(outcome.get("score_label", "")),
		"student_text": str(outcome.get("student_text", "")),
		"correct_text": str(outcome.get("correct_text", "")),
		"diagnosis_vi": str(outcome.get("diagnosis_vi", "")),
		"fix_vi": str(outcome.get("fix_vi", "")),
	})

	var acc_pts: int = int(outcome.get("accuracy_pts", 100 if is_ok else 0))
	var landed_hit: bool = is_ok or acc_pts >= 75
	var interrupted_aoe: bool = (landed_hit and live_raid_vfx != null and live_raid_vfx.aoe_active)
	if interrupted_aoe:
		live_raid_vfx.aoe_active = false
		_aoe_cast_cooldown = 8.0

	var r_turn: Dictionary = cs.resolve_raid_combat_turn(is_ok, acc_pts, elapsed_ms, _armed_ultimate, CafeStateModel.infer_knowledge_kind(q))
	_armed_ultimate = false
	var boss_hit_pos: Vector2 = _titan_boss_base_pos + Vector2(0.0, 28.0)

	if landed_hit:
		if is_ok:
			_quiz_correct_count += 1
		if bool(r_turn.get("phase_changed", false)):
			show_toast(str(r_turn.get("bark_vi", "[PHA 2] Boss Cuồng Nộ!")))
			if not cs.reduce_motion:
				_spawn_fx_burst("dawn_bell_wave", boss_hit_pos)
			_aoe_cast_duration = 5.2 if str(CafeStateModel.get_boss_for_subject(cs.active_boss_subject).get("mechanic_id", "")) == "crit_rush" else 6.2
		_play_cafe_audio("sfx/sfx_boss_hit.wav", sfx_fx_player)
		_titan_boss_flash_t = 1.0
		if not cs.reduce_motion:
			_battle_trauma = 0.76 if bool(r_turn["is_crit"]) else 0.45
			_hitstop_timer = 0.055 if (bool(r_turn["is_crit"]) or bool(r_turn["is_ultimate"])) else 0.025

		var hit_kk: String = CafeStateModel.infer_knowledge_kind(q)
		var is_insight_hit: bool = (hit_kk in ["theory", "concept_trap"])
		var subj_col: Color = _subject_aura_color(cs.active_boss_subject)
		var boss_enraged_now: bool = (cs.raid_boss_hp > 0 and float(cs.raid_boss_hp) / maxf(1.0, float(cs.raid_boss_max_hp)) <= 0.40)

		# Phát hoạt ảnh thật hit / rage / defeat trên sprite Boss
		if _subject_boss_avatar != null and is_instance_valid(_subject_boss_avatar) and _subject_boss_avatar.sprite_frames != null:
			if cs.raid_status == "VICTORY" and _subject_boss_avatar.sprite_frames.has_animation("defeat"):
				_subject_boss_avatar.play("defeat")
			elif _subject_boss_avatar.sprite_frames.has_animation("hit"):
				_subject_boss_avatar.play("hit")
				var boss_av_ref: WeakRef = weakref(_subject_boss_avatar)
				get_tree().create_timer(0.32).timeout.connect(func() -> void:
					var b_obj = boss_av_ref.get_ref()
					if b_obj != null and is_instance_valid(b_obj) and b_obj.sprite_frames != null:
						if cs.raid_status == "VICTORY" and b_obj.sprite_frames.has_animation("defeat"):
							b_obj.play("defeat")
						elif boss_enraged_now and b_obj.sprite_frames.has_animation("rage"):
							b_obj.play("rage")
						elif b_obj.sprite_frames.has_animation("idle"):
							b_obj.play("idle")
				)

		# Nhân vật lao nhát chém bằng hiệu ứng sprite để không làm lệch vị trí di chuyển thật
		var orig_pos: Vector2 = player.global_position
		var p_spr: AnimatedSprite2D = player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if p_spr != null:
			var dash_off: Vector2 = (boss_hit_pos + Vector2(0, 72) - orig_pos) * 0.25
			var base_spr_pos := Vector2(0, -36)
			var tw: Tween = create_tween()
			tw.tween_property(p_spr, "position", base_spr_pos + dash_off, 0.14)
			tw.tween_property(p_spr, "position", base_spr_pos, 0.22)
		player.call("trigger_action_pose", "cast", 0.75)

		if live_raid_vfx != null:
			live_raid_vfx.boss_enraged = boss_enraged_now
			live_raid_vfx.spawn_projectile(orig_pos + Vector2(0, -28), boss_hit_pos, Color(0.98, 0.80, 0.28) if is_insight_hit else subj_col, 0.26, 13.0, -42.0)
			live_raid_vfx.spawn_shockwave(boss_hit_pos, Color(1.0, 0.86, 0.32, 0.95), 155.0, 0.42)
			live_raid_vfx.trigger_impact_flash(boss_hit_pos, Color(1.0, 0.90, 0.42) if is_insight_hit else subj_col)
			for an in _raid_ally_nodes:
				if is_instance_valid(an):
					live_raid_vfx.spawn_projectile(an.global_position + Vector2(0, -28), boss_hit_pos, Color(1.0, 0.74, 0.28), 0.30, 10.0, -30.0)
			var dmg_tag: String = "%s -%d Thể lực (CHUỖI x%d)" % [
				"PHÁ CHIÊU + ĐÒN MẠNH x1.5!" if interrupted_aoe else ("TUYỆT KỸ 2.0x!" if bool(r_turn["is_ultimate"]) else ("HIỂU BẢN CHẤT!" if is_insight_hit else ("ĐÒN MẠNH x1.5!" if bool(r_turn["is_crit"]) else "LIÊN KÍCH!"))),
				int(r_turn["total_damage"]),
				int(r_turn["combo"]),
			]
			live_raid_vfx.spawn_floating_text(boss_hit_pos + Vector2(0, -48), dmg_tag, Color(1.0, 0.92, 0.30), 24)
			if not str(r_turn.get("dropped_item", "")).is_empty():
				show_toast("Chuỗi 3! Nhận trợ giúp: %s" % str(r_turn["dropped_item"]))

		if bool(r_turn["is_crit"]) or bool(r_turn["is_ultimate"]):
			_spawn_fx_burst("subject_crit", boss_hit_pos)
			_spawn_fx_burst("victory_burst", boss_hit_pos + Vector2(0, -18))
		elif is_insight_hit:
			_spawn_fx_burst("theory_insight", boss_hit_pos)
		else:
			_spawn_fx_burst("slash_teal", boss_hit_pos)
		if interrupted_aoe:
			_spawn_fx_burst("parry_shield", player.global_position + Vector2(0, -28))

		_lbl_dock_feedback.add_theme_color_override("font_color", C_TEAL_BRIGHT)
		var clean_corr_ok: String = CafeStateModel.format_math_chem_vi(str(outcome.get("correct_text", "")))
		var clean_fix_ok: String = CafeStateModel.format_math_chem_vi(str(outcome.get("fix_vi", "")))
		_lbl_dock_feedback.text = "[TRÚNG ĐÍCH -%d THỂ LỰC ĐỐI THỦ · %s] Đáp án: %s — %s" % [int(r_turn["total_damage"]), str(outcome.get("score_label", "")), clean_corr_ok, clean_fix_ok]
	else:
		# Trả lời SAI -> Đối thủ phản đòn hất văng cả đội!
		_play_cafe_audio("sfx/sfx_defeat_warn.wav", sfx_fx_player)
		_titan_boss_lunge_t = 1.0
		_player_flash_t = 1.0
		_battle_trauma = 0.70
		var c_dmg: int = int(r_turn["counter_damage"])

		var push_vec: Vector2 = (player.global_position - _titan_boss_base_pos).normalized() * 44.0
		player.global_position = Vector2(
			clampf(player.global_position.x + push_vec.x, 250.0, 1030.0),
			clampf(player.global_position.y + push_vec.y, 140.0, 468.0)
		)
		_spawn_fx_burst("counter_amber", player.global_position + Vector2(0, -20))
		if live_raid_vfx != null:
			live_raid_vfx.aoe_active = false
			live_raid_vfx.spawn_projectile(boss_hit_pos, player.global_position + Vector2(0, -20), Color(1.0, 0.22, 0.18), 0.24, 15.0)
			live_raid_vfx.spawn_shockwave(player.global_position, Color(1.0, 0.24, 0.20, 0.95), 135.0, 0.48)
			live_raid_vfx.spawn_floating_text(player.global_position + Vector2(0, -56), "BỊ PHẢN ĐÒN! -%d Thể lực (MẤT CHUỖI)" % c_dmg, Color(1.0, 0.34, 0.34), 22)
			for an in _raid_ally_nodes:
				if is_instance_valid(an):
					live_raid_vfx.spawn_projectile(boss_hit_pos, an.global_position + Vector2(0, -20), Color(1.0, 0.30, 0.20), 0.26, 12.0)
					_spawn_fx_burst("counter_amber", an.global_position + Vector2(0, -16))
					live_raid_vfx.spawn_floating_text(an.global_position + Vector2(0, -52), "-%d Thể lực" % c_dmg, Color(1.0, 0.42, 0.42), 18)

		_lbl_dock_feedback.add_theme_color_override("font_color", C_CORAL)
		_lbl_dock_feedback.text = "[BỊ PHẢN ĐÒN -%d THỂ LỰC ĐỘI] Đáp án chuẩn: %s — %s" % [
			c_dmg,
			CafeStateModel.format_math_chem_vi(str(outcome["correct_text"])),
			CafeStateModel.format_math_chem_vi(str(outcome["diagnosis_vi"])),
		]

	_refresh_live_raid_top_and_party()
	var raid_done: bool = (cs.raid_status in ["VICTORY", "DEFEAT"])
	_btn_dock_next.text = "Tổng Kết & Xem Chữa Đề" if raid_done else "Sang Hiệp Tiếp Theo ->"
	_dock_feedback_hb.visible = true


func _advance_live_raid_wave() -> void:
	var raid_done: bool = (cs.raid_status in ["VICTORY", "DEFEAT"])
	if not raid_done:
		var next_candidates: Array[Dictionary] = []
		for cand in _quiz_set:
			var cid: String = str(cand.get("id", ""))
			if not _asked_boss_question_ids.has(cid):
				next_candidates.append(cand)
		# Nếu số câu chưa hỏi còn < 3, gọi ngầm API sinh thêm batch 10 câu mới ngay lập tức!
		if next_candidates.size() < 3:
			_fetch_online_quiz_questions(cs.active_boss_subject, 10)
		if next_candidates.is_empty():
			next_candidates = cs.get_questions_for_subject(cs.active_boss_subject, 10, _asked_boss_question_ids)
		_quiz_set = next_candidates
		_quiz_idx = 0
		_render_live_dock_question()
		return

	_stop_live_onmap_boss_raid()
	var is_win: bool = (cs.raid_status == "VICTORY")
	var total_rounds: int = maxi(1, _session_review_log.size())
	if is_win:
		_play_cafe_audio("sfx/sfx_combo_burst.wav", sfx_fx_player)
		var gained: int = cs.award_boss_victory(cs.stage_level)
		player.call("trigger_action_pose", "cheer", 1.1)
		_spawn_fx_burst("victory_burst", player.global_position + Vector2(0, -40))
		if victory_modal != null and lbl_victory_detail != null:
			lbl_victory_detail.text = "VƯỢT THỬ THÁCH LỚN (Chuỗi đỉnh x%d · Đúng %d/%d hiệp)!\nNhận +%d Xu & mở Bảng Chữa Đề bên dưới!" % [
				cs.raid_max_combo,
				_quiz_correct_count,
				total_rounds,
				gained,
			]
			victory_modal.visible = true
	else:
		_play_cafe_audio("sfx/sfx_defeat_warn.wav", sfx_fx_player)
		if victory_modal != null and lbl_victory_detail != null:
			lbl_victory_detail.text = "CHƯA VƯỢT QUA LẦN NÀY (Đúng %d/%d hiệp).\nKhông mất Chuỗi hay Điểm rèn luyện — mở Bảng Chữa Đề để ôn lại nhé!" % [
				_quiz_correct_count,
				total_rounds,
			]
			victory_modal.visible = true
	if boss_hud != null and cs.current_zone == "boss-arena":
		boss_hud.visible = true

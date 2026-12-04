class_name CafeStateModel
extends Node

## Autoload `CafeState` — Trạng thái kinh tế, Đồng hồ Đốt giờ, Menu Barista, Boss THPT GDPT 2018 & cầu nối Native/Web.

signal state_updated
signal burn_clock_ticked(remaining_seconds: int, running: bool, completed: bool)
signal toast_requested(message_vi: String)

const HERO_ROSTER: Array[Dictionary] = [
	{"id": "an-nhien", "name": "An Nhiên", "role": "Học sinh Chuyên cần", "subject": "TOAN"},
	{"id": "gia-huy", "name": "Gia Huy", "role": "Chiến binh Đốt giờ", "subject": "VAT_LY"},
	{"id": "minh-barista", "name": "Minh Barista", "role": "Chủ Quán Cafe", "subject": "HOA_HOC"},
	{"id": "linh-ban-hoc", "name": "Linh Bạn Học", "role": "Bạn Đồng hành", "subject": "TIENG_ANH"},
	{"id": "thay-kien-toan", "name": "Thầy Kiên Toán", "role": "Cố vấn Toán 12", "subject": "TOAN"},
	{"id": "anh-hai-ly", "name": "Anh Hải Lý", "role": "Cố vấn Vật lí", "subject": "VAT_LY"},
	{"id": "chi-trang-hoa", "name": "Chị Trang Hóa", "role": "Cố vấn Hóa học", "subject": "HOA_HOC"},
	{"id": "ms-vy-anh", "name": "Ms Vy Anh", "role": "Cố vấn Tiếng Anh", "subject": "TIENG_ANH"},
	{"id": "ong-hoa-ngu-van", "name": "Ông Hòa Ngữ Văn", "role": "Cố vấn Ngữ văn", "subject": "NGU_VAN"},
	{"id": "anh-nam-sinh", "name": "Anh Nam Sinh", "role": "Cố vấn Sinh học", "subject": "SINH_HOC"},
	{"id": "bac-minh-su", "name": "Bác Minh Sử", "role": "Cố vấn Lịch sử", "subject": "LICH_SU"},
	{"id": "co-ha-dia", "name": "Cô Hà Địa", "role": "Cố vấn Địa lí", "subject": "DIA_LY"},
	{"id": "anh-khoa-it", "name": "Anh Khoa IT", "role": "Cố vấn Tin học", "subject": "TIN_HOC"},
	{"id": "coach-an-dgnl", "name": "Coach An ĐGNL", "role": "Chiến lược ĐGNL", "subject": "TOAN"},
]

const MENU_ITEMS: Array[Dictionary] = [
	{"id": "ca-phe-sua-da", "name": "Cà phê sữa đá", "cost": 12, "atk_bonus": 6, "heal": 20, "desc": "+20 HP · +6 Công đánh Boss"},
	{"id": "tra-dao-cam-sa", "name": "Trà đào cam sả", "cost": 10, "atk_bonus": 4, "heal": 25, "desc": "+25 HP · Tỉnh táo đốt giờ"},
	{"id": "soda-viet-quat", "name": "Soda việt quất", "cost": 14, "atk_bonus": 8, "heal": 15, "desc": "+8 Công · Tăng tốc giải đề"},
	{"id": "banh-mi-cafe", "name": "Bánh mì giòn", "cost": 15, "atk_bonus": 5, "heal": 35, "desc": "+35 HP · Hồi sức bền bỉ"},
	{"id": "tiramisu-cup", "name": "Tiramisu kem", "cost": 18, "atk_bonus": 10, "heal": 30, "desc": "+30 HP · +10 Công Tuyệt kỹ"},
	{"id": "combo-morning-tray", "name": "Combo Bình Minh", "cost": 25, "atk_bonus": 14, "heal": 50, "desc": "Hồi đầy HP · +14 Công"},
]

const THPT_BOSS_QUIZ: Array[Dictionary] = [
	{
		"subject": "TOAN",
		"boss_slug": "boss-dao-ham",
		"boss_name": "Ảo Ảnh Cực Trị Oxyz",
		"q": "[Toán 12 GDPT 2018] Trong Oxyz, khoảng cách từ A(1;2;2) đến B(3;5;8) bằng bao nhiêu?",
		"options": ["7", "5", "9", "11"],
		"correct": 0
	},
	{
		"subject": "TOAN",
		"boss_slug": "boss-dao-ham",
		"boss_name": "Ma Vương Tiệm Cận",
		"q": "[Toán 12 GDPT 2018] Đồ thị hàm số y = (2x + 1)/(x - 3) có tiệm cận ngang là đường nào?",
		"options": ["y = 2", "y = -3", "x = 3", "y = 1/3"],
		"correct": 0
	},
	{
		"subject": "VAT_LY",
		"boss_slug": "boss-phan-ung",
		"boss_name": "Lõi Từ Thông Cảm Ứng",
		"q": "[Vật lí 12 GDPT 2018] Khí lý tưởng đẳng tích ở 27°C có p1 = 2 atm. Đun tới 177°C thì p2 bằng:",
		"options": ["3 atm", "2,5 atm", "4 atm", "1,5 atm"],
		"correct": 0
	},
	{
		"subject": "HOA_HOC",
		"boss_slug": "boss-phan-ung",
		"boss_name": "Giả Kim Este Hóa",
		"q": "[Hóa 12 GDPT 2018] Thủy phân hoàn toàn etyl axetat (CH3COOC2H5) trong NaOH thu được muối nào?",
		"options": ["CH3COONa", "HCOONa", "C2H5ONa", "CH3COOK"],
		"correct": 0
	},
	{
		"subject": "TIENG_ANH",
		"boss_slug": "boss-ngu-phap",
		"boss_name": "Pháp Sư Đảo Ngữ",
		"q": "[Tiếng Anh 12 GDPT 2018] Hardly ____ the lab when the alarm rang.",
		"options": ["had we entered", "we had entered", "did we entered", "have we enter"],
		"correct": 0
	},
	{
		"subject": "SINH_HOC",
		"boss_slug": "boss-phan-ung",
		"boss_name": "Thực Thể Phiên Mã",
		"q": "[Sinh 12 GDPT 2018] Trong quá trình phiên mã, bazơ Adenin (A) trên mạch gốc ADN bắt cặp với:",
		"options": ["Uraxin (U)", "Timin (T)", "Guanin (G)", "Xitozin (C)"],
		"correct": 0
	},
]

var hero_id: String = "an-nhien"
var player_alias: String = "Học sinh"
var grade_level: String = "Lớp 12"
var coins: int = 30
var xp: int = 0
var streak: int = 0
var stage_level: int = 1
var current_zone: String = "cafe-main"
var api_base_url: String = ""
var auth_token: String = ""

# Trạng thái món đã gọi & chỉ số chiến đấu
var served_drink_id: String = "ca-phe-sua-da"
var bonus_atk: int = 0
var player_hp: int = 100
var player_max_hp: int = 100

# Đồng hồ Đốt giờ thực
var burn_clock_skin: String = "alarm_teal"
var burn_subject: String = "TOAN"
var burn_goal: String = "Ôn đề THPT chương trình mới"
var burn_duration_minutes: int = 25
var burn_remaining_seconds: int = 25 * 60
var burn_running: bool = false
var burn_completed_unclaimed: bool = false
var _sec_accum: float = 0.0
var _js_callback_ref = null


func _ready() -> void:
	_setup_web_bridge()


func _process(delta: float) -> void:
	if burn_running and burn_remaining_seconds > 0:
		_sec_accum += delta
		if _sec_accum >= 1.0:
			var ticks := int(_sec_accum)
			_sec_accum -= float(ticks)
			burn_remaining_seconds = max(0, burn_remaining_seconds - ticks)
			if burn_remaining_seconds == 0:
				burn_running = false
				burn_completed_unclaimed = true
				emit_to_host("burnClockFinished", {"durationMinutes": burn_duration_minutes})
			burn_clock_ticked.emit(burn_remaining_seconds, burn_running, burn_completed_unclaimed)


func start_burn_clock(minutes: int, skin: String, subject_code: String, goal_text: String) -> void:
	burn_duration_minutes = clampi(minutes, 1, 120)
	burn_clock_skin = skin if not skin.is_empty() else "alarm_teal"
	burn_subject = subject_code if not subject_code.is_empty() else "TOAN"
	burn_goal = goal_text if not goal_text.is_empty() else "Tập trung giải đề"
	burn_remaining_seconds = burn_duration_minutes * 60
	burn_running = true
	burn_completed_unclaimed = false
	_sec_accum = 0.0
	emit_to_host("burnClockStart", {
		"durationMinutes": burn_duration_minutes,
		"clockSkin": burn_clock_skin,
		"subjectCode": burn_subject,
		"taskTitle": burn_goal,
	})
	burn_clock_ticked.emit(burn_remaining_seconds, burn_running, burn_completed_unclaimed)
	state_updated.emit()


func toggle_pause_burn_clock() -> void:
	if burn_completed_unclaimed:
		return
	burn_running = not burn_running
	emit_to_host("burnClockToggle", {
		"running": burn_running,
		"remainingSeconds": burn_remaining_seconds,
	})
	burn_clock_ticked.emit(burn_remaining_seconds, burn_running, burn_completed_unclaimed)
	state_updated.emit()


func claim_burn_clock_reward() -> int:
	if not burn_completed_unclaimed:
		return 0
	burn_completed_unclaimed = false
	var reward_coins := 8 + (4 if burn_duration_minutes >= 45 else 0)
	coins += reward_coins
	xp += 12
	burn_remaining_seconds = burn_duration_minutes * 60
	emit_to_host("burnClockClaim", {
		"rewardCoins": reward_coins,
		"durationMinutes": burn_duration_minutes,
		"coins": coins,
	})
	toast_requested.emit("Hoàn thành phiên Đốt giờ! +%d Xu · +12 EXP" % reward_coins)
	burn_clock_ticked.emit(burn_remaining_seconds, false, false)
	state_updated.emit()
	return reward_coins


func order_menu_item(item_id: String) -> bool:
	for item in MENU_ITEMS:
		if item["id"] == item_id:
			var cost := int(item["cost"])
			if coins < cost:
				toast_requested.emit("Chưa đủ Xu (%d/%d Xu) — ngồi bàn Đốt giờ để nhận thêm Xu!" % [coins, cost])
				return false
			coins -= cost
			served_drink_id = item_id
			bonus_atk = maxi(bonus_atk, int(item["atk_bonus"]))
			player_hp = mini(player_max_hp, player_hp + int(item["heal"]))
			emit_to_host("orderDrink", {
				"itemId": item_id,
				"cost": cost,
				"coins": coins,
				"itemName": item["name"],
			})
			toast_requested.emit("Minh Barista đã phục vụ %s (%s)!" % [item["name"], item["desc"]])
			state_updated.emit()
			return true
	return false


func award_boss_victory(stage: int) -> int:
	var reward := 10 + stage * 4
	coins += reward
	xp += 15
	stage_level = stage + 1
	emit_to_host("bossVictory", {
		"stageCleared": stage,
		"rewardCoins": reward,
		"coins": coins,
	})
	state_updated.emit()
	return reward


func set_hero(next_hero_id: String) -> void:
	for h in HERO_ROSTER:
		if h["id"] == next_hero_id:
			hero_id = next_hero_id
			emit_to_host("heroSelected", {"heroId": hero_id})
			state_updated.emit()
			return


func format_mmss(total_sec: int) -> String:
	var m := maxi(0, total_sec) / 60
	var s := maxi(0, total_sec) % 60
	return "%02d:%02d" % [m, s]


func apply_host_json(json_str: String) -> void:
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	if d.has("heroId") and str(d["heroId"]).length() > 0:
		hero_id = str(d["heroId"])
	if d.has("alias") and str(d["alias"]).length() > 0:
		player_alias = str(d["alias"])
	if d.has("gradeLevel") and str(d["gradeLevel"]).length() > 0:
		grade_level = str(d["gradeLevel"])
	if d.has("coins"):
		coins = int(d["coins"])
	if d.has("xp"):
		xp = int(d["xp"])
	if d.has("streak"):
		streak = int(d["streak"])
	if d.has("apiBaseUrl"):
		api_base_url = str(d["apiBaseUrl"])
	if d.has("authToken"):
		auth_token = str(d["authToken"])
	if d.has("activeBurnSeconds") and int(d["activeBurnSeconds"]) > 0:
		burn_remaining_seconds = int(d["activeBurnSeconds"])
		burn_running = bool(d.get("activeBurnRunning", false))
		burn_completed_unclaimed = bool(d.get("activeBurnCompleted", false))
	state_updated.emit()
	burn_clock_ticked.emit(burn_remaining_seconds, burn_running, burn_completed_unclaimed)


func emit_to_host(event_type: String, data: Dictionary) -> void:
	if not OS.has_feature("web"):
		return
	var payload := JSON.stringify({"event": event_type, "data": data})
	var escaped := payload.replace("\\", "\\\\").replace("'", "\\'")
	JavaScriptBridge.eval("if(window.MindClockHost){window.MindClockHost.emitToNative('%s');}" % escaped)


func _setup_web_bridge() -> void:
	if not OS.has_feature("web"):
		return
	_js_callback_ref = JavaScriptBridge.create_callback(_on_js_host_state)
	var win := JavaScriptBridge.get_interface("window")
	if win != null:
		win._godotReceiveHostState = _js_callback_ref
		var pending = JavaScriptBridge.eval("window.MindClockHost && window.MindClockHost.pendingState ? JSON.stringify(window.MindClockHost.pendingState) : ''")
		if pending is String and not pending.is_empty():
			apply_host_json(pending)
	emit_to_host("godotReady", {"version": "godot-4.3-cafe-v1"})


func _on_js_host_state(args: Array) -> void:
	if args.size() > 0:
		apply_host_json(str(args[0]))

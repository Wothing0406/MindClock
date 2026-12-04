class_name CafeStateModel
extends Node

## Autoload `CafeState` (`T133`) — Đúng bản chất MindClock:
## Kết nối Online thực 100%, Ví chung Xu/Sao, Kênh Học Nhóm 24 người/kênh,
## Đồng hồ Pixel Tập Trung -> Chốt 3 Câu Chẩn Đoán Lỗi Sai & Thách Đấu Đề Học Nhóm.

signal state_updated
signal burn_clock_ticked(remaining_seconds: int, running: bool, completed: bool)
signal toast_requested(message_vi: String)
signal channel_peers_changed
signal chat_bubble_received(peer_id: String, alias: String, text_vi: String)
signal voice_signal_received(from_peer_id: String, speaking_level: float)
signal speech_recognized(question_vi: String)

const SUBJECT_NAMES_VI: Dictionary = {
	"TOAN": "Toán",
	"VAT_LY": "Vật lí",
	"VAT_LI": "Vật lí",
	"HOA_HOC": "Hóa học",
	"TIENG_ANH": "Tiếng Anh",
	"NGU_VAN": "Ngữ văn",
	"SINH_HOC": "Sinh học",
	"LICH_SU": "Lịch sử",
	"DIA_LY": "Địa lí",
	"TIN_HOC": "Tin học",
	"DGNL": "ĐGNL",
}

const WORLD_CHANNELS: Array[Dictionary] = [
	{"id": "channel_01", "label": "Kênh #01 · Sôi nổi", "desc": "Học nhóm đông vui (tối đa 24 bạn)"},
	{"id": "channel_02", "label": "Kênh #02 · Yên tĩnh", "desc": "Tập trung sâu · Ít tiếng ồn"},
	{"id": "channel_friends", "label": "Kênh Bạn Bè", "desc": "Vào chung bàn cùng bạn thân"},
]

const HERO_ROSTER: Array[Dictionary] = [
	{"id": "an-nhien", "name": "An Nhiên", "role": "Học sinh Chuyên cần", "subject": "TOAN"},
	{"id": "gia-huy", "name": "Gia Huy", "role": "Bạn Học Kỷ Luật", "subject": "VAT_LY"},
	{"id": "minh-barista", "name": "Minh Barista", "role": "Chủ Quán Cafe", "subject": "HOA_HOC"},
	{"id": "linh-ban-hoc", "name": "Linh Bạn Học", "role": "Bạn Cùng Bàn", "subject": "TIENG_ANH"},
	{"id": "thay-kien-toan", "name": "Thầy Kiên Toán", "role": "Cố vấn Toán", "subject": "TOAN"},
	{"id": "anh-hai-ly", "name": "Anh Hải Lý", "role": "Cố vấn Vật lí", "subject": "VAT_LY"},
	{"id": "chi-trang-hoa", "name": "Chị Trang Hóa", "role": "Cố vấn Hóa học", "subject": "HOA_HOC"},
	{"id": "ms-vy-anh", "name": "Ms Vy Anh", "role": "Cố vấn Tiếng Anh", "subject": "TIENG_ANH"},
	{"id": "ong-hoa-ngu-van", "name": "Ông Hòa Văn", "role": "Cố vấn Ngữ văn", "subject": "NGU_VAN"},
	{"id": "anh-nam-sinh", "name": "Anh Nam Sinh", "role": "Cố vấn Sinh học", "subject": "SINH_HOC"},
	{"id": "bac-minh-su", "name": "Bác Minh Sử", "role": "Cố vấn Lịch sử", "subject": "LICH_SU"},
	{"id": "co-ha-dia", "name": "Cô Hà Địa", "role": "Cố vấn Địa lí", "subject": "DIA_LY"},
	{"id": "anh-khoa-it", "name": "Anh Khoa IT", "role": "Cố vấn Tin học", "subject": "TIN_HOC"},
	{"id": "coach-an-dgnl", "name": "Coach An", "role": "Chiến lược ĐGNL", "subject": "TOAN"},
]

# Thực đơn Quầy Nước gắn liền góc học tập (bỏ hoàn toàn chỉ số HP/Công rối mắt)
const MENU_ITEMS: Array[Dictionary] = [
	{"id": "tra-dao-cam-sa", "name": "Trà đào cam sả", "cost": 10, "desc": "Thanh mát tỉnh ngủ · Đặt lên góc bàn học"},
	{"id": "ca-phe-sua-da", "name": "Cà phê sữa đá", "cost": 12, "desc": "Tỉnh táo giải đề · Mời bạn cùng bàn"},
	{"id": "soda-viet-quat", "name": "Soda việt quất", "cost": 14, "desc": "Khởi động phiên mới tươi mới"},
	{"id": "banh-mi-cafe", "name": "Bánh mì giòn", "cost": 15, "desc": "Bữa sáng kỷ luật sau báo thức"},
	{"id": "tiramisu-cup", "name": "Bánh Tiramisu", "cost": 18, "desc": "Thưởng ngọt sau phiên 45 phút"},
	{"id": "combo-morning-tray", "name": "Combo Bình Minh", "cost": 25, "desc": "Trọn bộ góc học tập Chuyên cần"},
]

# Ngân hàng câu hỏi Chẩn Đoán Lỗi Sai chuẩn THPT GDPT 2018 dùng cho Chốt Phiên & Thách Đấu Nhóm
const DIAGNOSTIC_QUIZ_BANK: Array[Dictionary] = [
	{
		"id": "diag_toan12_tiem_can_01",
		"subject": "TOAN",
		"grade": "Lớp 12",
		"topic_id": "toan12_tiem_can",
		"topic_title": "Tiệm cận đồ thị hàm phân thức",
		"q": "Đồ thị hàm số y = (2x - 1)/(x + 3) có đường tiệm cận ngang là:",
		"options": ["y = 2", "x = -3", "y = -3", "y = -1/3"],
		"correct": 0,
		"errors": [
			"Chính xác: lấy tỉ số hệ số của x trên tử và mẫu (2/1 = 2).",
			"Lỗi nhầm khái niệm: x = -3 là tiệm cận ĐỨNG (nghiệm mẫu số), không phải tiệm cận ngang!",
			"Lỗi gán nhầm nghiệm mẫu số (-3) sang tung độ y.",
			"Lỗi lấy tỉ số hệ số tự do (-1/3) thay vì xét giới hạn khi x tiến ra vô cực."
		],
		"fix": "Ghi nhớ: Hàm y = (ax + b)/(cx + d) có Tiệm cận ngang y = a/c = 2 và Tiệm cận đứng x = -d/c = -3."
	},
	{
		"id": "diag_toan12_oxyz_02",
		"subject": "TOAN",
		"grade": "Lớp 12",
		"topic_id": "toan12_oxyz",
		"topic_title": "Khoảng cách trong không gian Oxyz",
		"q": "Trong không gian Oxyz, khoảng cách giữa A(1; 2; 2) và B(3; 5; 8) bằng:",
		"options": ["7", "49", "11", "5"],
		"correct": 0,
		"errors": [
			"Chính xác: AB = căn((3-1)² + (5-2)² + (8-2)²) = căn(4 + 9 + 36) = 7.",
			"Lỗi quên lấy căn bậc hai: 49 là AB², cần khai căn √49 = 7!",
			"Lỗi cộng trực tiếp |2| + |3| + |6| = 11 thay vì bình phương từng tọa độ.",
			"Lỗi tính thiếu tọa độ cao độ z."
		],
		"fix": "Sửa lỗi: Tính vectơ AB = (2; 3; 6) -> AB² = 4 + 9 + 36 = 49 -> nhớ khai căn AB = 7."
	},
	{
		"id": "diag_toan12_bayes_03",
		"subject": "TOAN",
		"grade": "Lớp 12",
		"topic_id": "toan12_xac_suat_dk",
		"topic_title": "Xác suất có điều kiện P(A|B)",
		"q": "Cho P(B) = 0,4 và P(A giao B) = 0,12. Xác suất có điều kiện P(A | B) bằng:",
		"options": ["0,3", "0,048", "0,52", "0,28"],
		"correct": 0,
		"errors": [
			"Chính xác: P(A | B) = P(A giao B) / P(B) = 0,12 / 0,4 = 0,3.",
			"Lỗi nhân nhầm 0,12 × 0,4 = 0,048 (định nghĩa P(A|B) phải là phép CHIA cho P(B)!).",
			"Lỗi cộng hai xác suất 0,4 + 0,12 = 0,52.",
			"Lỗi lấy hiệu 0,4 - 0,12 = 0,28."
		],
		"fix": "Sửa lỗi: Biến cố đứng sau dấu | là điều kiện làm mẫu số -> P(A | B) = 0,12 / 0,4 = 0,3."
	},
	{
		"id": "diag_ly12_khi_ly_tuong_01",
		"subject": "VAT_LY",
		"grade": "Lớp 12",
		"topic_id": "ly12_khi_ly_tuong",
		"topic_title": "Khí lý tưởng & Nhiệt độ Kelvin",
		"q": "Khí lý tưởng đẳng tích ở 27°C có p1 = 2 atm. Đun tới 177°C thì áp suất p2 bằng:",
		"options": ["3 atm", "13,1 atm", "2,5 atm", "1,33 atm"],
		"correct": 0,
		"errors": [
			"Chính xác: T1 = 300 K, T2 = 450 K -> p2 = 2 × (450 / 300) = 3 atm.",
			"Lỗi kinh điển quên đổi °C sang Kelvin: bạn lấy thẳng 2 × (177 / 27) = 13,1 atm!",
			"Lỗi ước lượng nhẩm sai tỉ lệ nhiệt độ tuyệt đối.",
			"Lỗi chia ngược tỉ lệ: đẳng tích p tỉ lệ thuận với T, không phải tỉ lệ nghịch."
		],
		"fix": "Sửa lỗi: Bắt buộc cộng 273 đổi ra Kelvin trước (T1=300K, T2=450K) rồi dùng p1/T1 = p2/T2."
	},
	{
		"id": "diag_hoa12_este_01",
		"subject": "HOA_HOC",
		"grade": "Lớp 12",
		"topic_id": "hoa12_este_lipit",
		"topic_title": "Phản ứng Xà phòng hóa Este",
		"q": "Thủy phân hoàn toàn 0,1 mol CH3COOC2H5 trong NaOH dư thu được bao nhiêu gam muối?",
		"options": ["8,2 gam", "6,8 gam", "4,6 gam", "8,8 gam"],
		"correct": 0,
		"errors": [
			"Chính xác: tạo 0,1 mol muối CH3COONa (M = 82) -> m = 8,2 gam.",
			"Lỗi nhầm gốc axit: 6,8 gam là HCOONa (M = 68), còn đề cho CH3COOC2H5 tạo CH3COONa (M = 82)!",
			"Lỗi tính nhầm ancol: 4,6 gam là khối lượng C2H5OH, trong khi đề hỏi MUỐI.",
			"Lỗi lấy nguyên khối lượng este ban đầu (8,8 gam)."
		],
		"fix": "Sửa lỗi: CH3COOC2H5 + NaOH -> CH3COONa (M=82) + C2H5OH -> m(muối) = 0,1 × 82 = 8,2g."
	},
	{
		"id": "diag_anh12_dao_ngu_01",
		"subject": "TIENG_ANH",
		"grade": "Lớp 12",
		"topic_id": "anh12_inversion",
		"topic_title": "Đảo ngữ phủ định Hardly...when",
		"q": "Chọn đáp án đúng: Hardly ____ the classroom when the bell rang.",
		"options": ["had we entered", "we had entered", "did we entered", "had we enter"],
		"correct": 0,
		"errors": [
			"Chính xác: Hardly đứng đầu câu bắt buộc đảo ngữ 'had + S + V3/ed'.",
			"Lỗi quên đảo ngữ: giữ nguyên trật tự 'we had entered' là sai khi Hardly đứng đầu câu!",
			"Lỗi chia sai sau trợ động từ did và sai thì quá khứ hoàn thành.",
			"Lỗi quên chia phân từ V3/ed sau trợ động từ had ('entered')."
		],
		"fix": "Sửa lỗi: Hardly + had + S + V3/ed + when + S + V2/ed -> chọn 'had we entered'."
	},
]

var hero_id: String = "an-nhien"
var player_alias: String = "Học sinh"
var user_id: String = ""
var grade_level: String = "Lớp 12"
var coins: int = 30
var stars: int = 0
var break_tickets: int = 0
var xp: int = 0
var streak: int = 0
var stage_level: int = 1
var total_practiced_in_cafe: int = 0
var fixed_mistakes_in_cafe: int = 0
var current_zone: String = "cafe-main"
var api_base_url: String = ""
var auth_token: String = ""

var lobby_completed: bool = false
var peer_id: String = ""
var current_channel_id: String = "channel_01"
var current_channel_label: String = "Kênh #01 · Sôi nổi"
var mic_permission_granted: bool = false
var mic_active: bool = false
var voice_tts_enabled: bool = true
var muted_peer_ids: Dictionary = {}
var friend_peer_ids: Dictionary = {}
var remote_peers: Dictionary = {}
var online_channel_counts: Dictionary = {}
var npc_recent_turns: Dictionary = {}

var _ws: WebSocketPeer = null
var _ws_connected: bool = false
var _ws_move_accum: float = 0.0
var _ws_reconnect_accum: float = 0.0
var _pending_move_pos: Vector2 = Vector2(610, 490)
var _pending_move_pose: String = "idle"
var _pending_sitting_table: String = ""
var _pending_move_dirty: bool = false

var _channels_http: HTTPRequest = null
var _wallet_http: HTTPRequest = null
var _wallet_mut_http: HTTPRequest = null

var served_drink_id: String = "ca-phe-sua-da"
var owned_drinks: Dictionary = {"ca-phe-sua-da": true}

# Đồng hồ Pixel Tập Trung thực
var burn_clock_skin: String = "alarm_teal"
var burn_subject: String = "TOAN"
var burn_goal: String = "Ôn chuyên đề & sửa lỗi sai"
var burn_duration_minutes: int = 25
var burn_remaining_seconds: int = 25 * 60
var burn_running: bool = false
var burn_completed_unclaimed: bool = false
var _sec_accum: float = 0.0
var _js_callback_ref = null


static func subject_label_vi(code: String) -> String:
	var clean: String = code.strip_edges().to_upper()
	if SUBJECT_NAMES_VI.has(clean):
		return str(SUBJECT_NAMES_VI[clean])
	return code if not code.is_empty() else "Tổng hợp"


func _ready() -> void:
	randomize()
	peer_id = "mc_%06d" % (randi() % 900000 + 100000)
	_setup_http_nodes()
	_setup_web_bridge()


func _setup_http_nodes() -> void:
	_channels_http = HTTPRequest.new()
	_channels_http.timeout = 8.0
	add_child(_channels_http)
	_channels_http.request_completed.connect(_on_channels_http_completed)

	_wallet_http = HTTPRequest.new()
	_wallet_http.timeout = 8.0
	add_child(_wallet_http)
	_wallet_http.request_completed.connect(_on_wallet_http_completed)

	_wallet_mut_http = HTTPRequest.new()
	_wallet_mut_http.timeout = 8.0
	add_child(_wallet_mut_http)
	_wallet_mut_http.request_completed.connect(_on_wallet_http_completed)


func is_online_connected() -> bool:
	return _ws_connected


func resolve_effective_api_base() -> String:
	var base: String = api_base_url.strip_edges().trim_suffix("/")
	if base.is_empty() and OS.has_feature("web"):
		var origin = JavaScriptBridge.eval("window.location && window.location.origin ? window.location.origin : ''")
		if origin is String and origin.begins_with("http") and not origin.contains("cafe.mindclock.local"):
			base = str(origin).trim_suffix("/")
	return base


func _auth_headers(extra_idem_key: String = "") -> PackedStringArray:
	var h := PackedStringArray(["Content-Type: application/json"])
	if not auth_token.is_empty():
		h.append("Authorization: Bearer " + auth_token)
	if not extra_idem_key.is_empty():
		h.append("Idempotency-Key: " + extra_idem_key)
	return h


func fetch_online_channels() -> void:
	var base: String = resolve_effective_api_base()
	if base.is_empty() or auth_token.is_empty() or _channels_http == null:
		return
	if _channels_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_channels_http.request(base + "/v1/cafe/channels", _auth_headers(), HTTPClient.METHOD_GET)


func fetch_online_wallet() -> void:
	var base: String = resolve_effective_api_base()
	if base.is_empty() or auth_token.is_empty() or _wallet_http == null:
		return
	if _wallet_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_wallet_http.request(base + "/v1/wallet", _auth_headers(), HTTPClient.METHOD_GET)


func _post_online_wallet_earn(source_type: String, source_id: String, minutes: int = 0) -> void:
	var base: String = resolve_effective_api_base()
	if base.is_empty() or auth_token.is_empty() or _wallet_mut_http == null:
		return
	if _wallet_mut_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var idem: String = "godot_%s_%s" % [source_type, source_id]
	var body := JSON.stringify({
		"sourceType": source_type,
		"sourceId": source_id,
		"durationMinutes": minutes,
		"idempotencyKey": idem,
	})
	_wallet_mut_http.request(base + "/v1/wallet/earn", _auth_headers(idem), HTTPClient.METHOD_POST, body)


func _post_online_cafe_buy(item_id: String, item_name: String, cost: int) -> void:
	var base: String = resolve_effective_api_base()
	if base.is_empty() or auth_token.is_empty() or _wallet_mut_http == null:
		return
	if _wallet_mut_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var idem: String = "godot_buy_%s_%d" % [item_id, Time.get_unix_time_from_system()]
	var body := JSON.stringify({
		"itemType": "cafe_item",
		"payWith": "coins",
		"costOverride": cost,
		"itemName": item_name,
		"idempotencyKey": idem,
	})
	_wallet_mut_http.request(base + "/v1/wallet/buy-item", _auth_headers(idem), HTTPClient.METHOD_POST, body)


func _on_channels_http_completed(_res: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code < 200 or code >= 300:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary and parsed.get("channels") is Array:
		for ch in parsed["channels"]:
			if ch is Dictionary and ch.has("channelId"):
				online_channel_counts[str(ch["channelId"])] = int(ch.get("peerCount", 0))
		state_updated.emit()


func _on_wallet_http_completed(_res: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code < 200 or code >= 300:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var w: Dictionary = parsed.get("wallet", parsed) if parsed.get("wallet") is Dictionary else parsed
	if w.has("coins"):
		coins = int(w["coins"])
	if w.has("stars"):
		stars = int(w["stars"])
	if w.has("breakTickets"):
		break_tickets = int(w["breakTickets"])
	state_updated.emit()


func append_npc_turn(npc_slug: String, role: String, content_vi: String) -> void:
	var clean: String = content_vi.strip_edges()
	if clean.is_empty():
		return
	if not npc_recent_turns.has(npc_slug):
		npc_recent_turns[npc_slug] = []
	var arr: Array = npc_recent_turns[npc_slug]
	arr.append({"role": role, "contentVi": clean.substr(0, 260)})
	while arr.size() > 6:
		arr.pop_front()
	npc_recent_turns[npc_slug] = arr


func get_npc_recent_turns(npc_slug: String) -> Array:
	if npc_recent_turns.has(npc_slug) and npc_recent_turns[npc_slug] is Array:
		return npc_recent_turns[npc_slug]
	return []


func record_diagnostic_answer(q_item: Dictionary, chosen_idx: int) -> Dictionary:
	var opts: Array = q_item.get("options", [])
	var errs: Array = q_item.get("errors", [])
	var safe_idx: int = clampi(chosen_idx, 0, maxi(0, opts.size() - 1))
	var correct_idx: int = clampi(int(q_item.get("correct", 0)), 0, maxi(0, opts.size() - 1))
	var is_ok: bool = (safe_idx == correct_idx)
	var chosen_txt: String = str(opts[safe_idx]) if safe_idx < opts.size() else ""
	var correct_txt: String = str(opts[correct_idx]) if correct_idx < opts.size() else ""
	var diag_txt: String = str(errs[safe_idx]) if safe_idx < errs.size() else ""
	var fix_txt: String = str(q_item.get("fix", ""))

	total_practiced_in_cafe += 1
	emit_to_host("learningAttempt", {
		"questionId": str(q_item.get("id", "cafe_diag")),
		"subjectCode": str(q_item.get("subject", burn_subject)),
		"gradeBand": grade_level,
		"topicId": str(q_item.get("topic_id", "cafe_topic")),
		"topicTitleVi": str(q_item.get("topic_title", "Chuyên đề THPT")),
		"prompt": str(q_item.get("q", "")),
		"isCorrect": is_ok,
		"studentAnswerText": chosen_txt,
		"correctAnswerText": correct_txt,
		"detectedMisconceptionVi": diag_txt,
		"stepByStepFixVi": fix_txt,
	})
	state_updated.emit()
	return {
		"is_correct": is_ok,
		"diagnosis_vi": diag_txt,
		"fix_vi": fix_txt,
		"correct_text": correct_txt,
	}


func get_questions_for_subject(subject_code: String, count: int = 3) -> Array[Dictionary]:
	var clean: String = subject_code.strip_edges().to_upper()
	var matched: Array[Dictionary] = []
	for item in DIAGNOSTIC_QUIZ_BANK:
		if str(item["subject"]) == clean:
			matched.append(item)
	for item in DIAGNOSTIC_QUIZ_BANK:
		if matched.size() >= count:
			break
		if not matched.has(item):
			matched.append(item)
	return matched.slice(0, count)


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

	_poll_websocket(delta)
	if lobby_completed and _ws == null and not resolve_effective_api_base().is_empty():
		_ws_reconnect_accum += delta
		if _ws_reconnect_accum >= 3.0:
			_ws_reconnect_accum = 0.0
			_connect_ws_if_available()


func join_world_channel(channel_id: String, channel_label: String = "") -> void:
	current_channel_id = channel_id if not channel_id.is_empty() else "channel_01"
	if not channel_label.is_empty():
		current_channel_label = channel_label
	else:
		for ch in WORLD_CHANNELS:
			if str(ch["id"]) == current_channel_id:
				current_channel_label = str(ch["label"])
				break
	remote_peers.clear()
	emit_to_host("channelSelected", {"channelId": current_channel_id})
	_connect_ws_if_available()
	fetch_online_channels()
	state_updated.emit()
	channel_peers_changed.emit()


func _connect_ws_if_available() -> void:
	if _ws != null:
		_ws.close()
		_ws = null
	_ws_connected = false
	var base: String = resolve_effective_api_base()
	if base.is_empty():
		return
	var ws_base: String = base.replace("https://", "wss://").replace("http://", "ws://")
	var ws_url: String = "%s/v1/cafe/ws/%s?peer_id=%s&alias=%s&hero_id=%s&grade=%s&user_id=%s" % [
		ws_base,
		current_channel_id.uri_encode(),
		peer_id.uri_encode(),
		player_alias.uri_encode(),
		hero_id.uri_encode(),
		grade_level.uri_encode(),
		user_id.uri_encode(),
	]
	_ws = WebSocketPeer.new()
	var err: int = _ws.connect_to_url(ws_url)
	if err != OK:
		_ws = null


func _poll_websocket(delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var st: int = _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _ws_connected:
			_ws_connected = true
			state_updated.emit()
		while _ws.get_available_packet_count() > 0:
			var raw: String = _ws.get_packet().get_string_from_utf8()
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary:
				_handle_ws_packet(parsed)
		_ws_move_accum += delta
		if _pending_move_dirty and _ws_move_accum >= 0.10:
			_ws_move_accum = 0.0
			_pending_move_dirty = false
			_ws_send_json({
				"type": "move",
				"x": snappedf(_pending_move_pos.x, 0.5),
				"y": snappedf(_pending_move_pos.y, 0.5),
				"zone": current_zone,
				"pose": _pending_move_pose,
				"sittingTable": _pending_sitting_table,
				"heroId": hero_id,
				"alias": player_alias,
				"micActive": mic_active,
			})
	elif st == WebSocketPeer.STATE_CLOSED:
		var was_conn: bool = _ws_connected
		_ws_connected = false
		_ws = null
		remote_peers.clear()
		if was_conn:
			channel_peers_changed.emit()
			state_updated.emit()


func _ws_send_json(payload: Dictionary) -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(payload))


func _handle_ws_packet(pkt: Dictionary) -> void:
	var ptype: String = str(pkt.get("type", ""))
	if ptype == "channel_welcome":
		remote_peers.clear()
		var arr = pkt.get("peers", [])
		if arr is Array:
			for p in arr:
				if p is Dictionary and str(p.get("peerId", "")) != peer_id:
					remote_peers[str(p["peerId"])] = p
		online_channel_counts[current_channel_id] = remote_peers.size() + 1
		channel_peers_changed.emit()
		state_updated.emit()
	elif ptype == "peer_joined" or ptype == "peer_state":
		var peer = pkt.get("peer")
		if peer is Dictionary:
			var pid: String = str(peer.get("peerId", ""))
			if not pid.is_empty() and pid != peer_id:
				remote_peers[pid] = peer
				online_channel_counts[current_channel_id] = remote_peers.size() + 1
				channel_peers_changed.emit()
				state_updated.emit()
	elif ptype == "peer_left":
		var pid_left: String = str(pkt.get("peerId", ""))
		if remote_peers.erase(pid_left):
			online_channel_counts[current_channel_id] = remote_peers.size() + 1
			channel_peers_changed.emit()
			state_updated.emit()
	elif ptype == "chat_bubble":
		var spk_id: String = str(pkt.get("peerId", ""))
		if muted_peer_ids.has(spk_id):
			return
		var spk_alias: String = str(pkt.get("alias", "Bạn học"))
		var text_vi: String = str(pkt.get("textVi", ""))
		if spk_id != peer_id and not text_vi.is_empty():
			if remote_peers.has(spk_id):
				remote_peers[spk_id]["lastChatVi"] = text_vi
			chat_bubble_received.emit(spk_id, spk_alias, text_vi)
	elif ptype == "voice_signal":
		var from_id: String = str(pkt.get("fromPeerId", ""))
		if not muted_peer_ids.has(from_id):
			voice_signal_received.emit(from_id, float(pkt.get("speakingLevel", 0.6)))
	elif ptype == "friend_invite":
		toast_requested.emit("%s vừa gửi lời mời Kết bạn với bạn!" % str(pkt.get("fromAlias", "Một bạn học")))
	elif ptype == "table_invite":
		toast_requested.emit("%s mời bạn vào chung Phòng Học Nhóm!" % str(pkt.get("fromAlias", "Một bạn học")))
	elif ptype == "whisper":
		var from_a: String = str(pkt.get("fromAlias", "Bạn học"))
		toast_requested.emit("[Nhắn riêng từ %s]: %s" % [from_a, str(pkt.get("textVi", ""))])


func queue_player_move(world_pos: Vector2, pose: String, sitting_table: String = "") -> void:
	_pending_move_pos = world_pos
	_pending_move_pose = pose
	_pending_sitting_table = sitting_table
	_pending_move_dirty = true


func send_cafe_chat(raw_text: String) -> void:
	var clean: String = raw_text.strip_edges().substr(0, 100)
	if clean.is_empty():
		return
	chat_bubble_received.emit("self", player_alias, clean)
	_ws_send_json({"type": "chat", "text": clean})


func request_or_toggle_mic() -> void:
	if mic_active:
		mic_active = false
		emit_to_host("toggleMicState", {"active": false})
		if OS.has_feature("web"):
			JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.stopBrowserMic){window.MindClockHost.stopBrowserMic();}")
		_ws_send_json({"type": "voice_signal", "micActive": false, "speakingLevel": 0.0})
		toast_requested.emit("Đã tắt Mic Bàn học.")
		state_updated.emit()
		return

	if mic_permission_granted:
		mic_active = true
		emit_to_host("toggleMicState", {"active": true})
		if OS.has_feature("web"):
			JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.startBrowserMic){window.MindClockHost.startBrowserMic();}")
		_ws_send_json({"type": "voice_signal", "micActive": true, "speakingLevel": 0.7})
		toast_requested.emit("Mic Bàn học đang BẬT (chỉ truyền tới bạn cùng bàn <= 4m).")
		state_updated.emit()
		return

	if OS.has_feature("web"):
		emit_to_host("requestMicPermission", {})
		JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.startBrowserMic){window.MindClockHost.startBrowserMic();}")
		toast_requested.emit("Đang xin quyền Microphone để trao đổi bài...")
	else:
		mic_permission_granted = true
		mic_active = true
		toast_requested.emit("Đã bật Mic Bàn học (truyền tới bạn đứng gần <= 4m).")
		state_updated.emit()


func send_peer_social_action(action_type: String, target_peer_id: String, target_alias: String, text_vi: String = "") -> void:
	if action_type == "mute_peer":
		if muted_peer_ids.has(target_peer_id):
			muted_peer_ids.erase(target_peer_id)
			_ws_send_json({"type": "mute_peer", "targetPeerId": target_peer_id, "muted": false})
			toast_requested.emit("Đã mở lại âm thanh & chat của %s." % target_alias)
		else:
			muted_peer_ids[target_peer_id] = true
			_ws_send_json({"type": "mute_peer", "targetPeerId": target_peer_id, "muted": true})
			toast_requested.emit("Đã tắt tiếng (Mute) %s." % target_alias)
		channel_peers_changed.emit()
		return

	if action_type == "friend_invite":
		friend_peer_ids[target_peer_id] = true
		_ws_send_json({"type": "friend_invite", "targetPeerId": target_peer_id})
		toast_requested.emit("Đã gửi lời mời Kết bạn học tập tới %s!" % target_alias)
	elif action_type == "table_invite":
		_ws_send_json({"type": "table_invite", "targetPeerId": target_peer_id})
		toast_requested.emit("Đã mời %s cùng thi giải đề học nhóm!" % target_alias)
	elif action_type == "whisper":
		var msg: String = text_vi if not text_vi.is_empty() else "Chào cậu, cùng ôn đề sửa lỗi nhé!"
		_ws_send_json({"type": "whisper", "targetPeerId": target_peer_id, "text": msg})
		toast_requested.emit("Đã gửi lời nhắn riêng tới %s." % target_alias)


func speak_npc_line(text_vi: String, audio_wav_b64: String = "") -> void:
	if not voice_tts_enabled or text_vi.strip_edges().is_empty():
		return
	var clean: String = text_vi.strip_edges()
	emit_to_host("npcSpeakVi", {"textVi": clean, "audioWavBase64": audio_wav_b64})
	if OS.has_feature("web"):
		var esc: String = clean.replace("\\", "\\\\").replace("'", "\\'").replace("\n", " ")
		JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.speakWebVi){window.MindClockHost.speakWebVi('%s');}" % esc)


func stop_npc_voice() -> void:
	emit_to_host("npcStopSpeak", {})
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.stopWebSpeak){window.MindClockHost.stopWebSpeak();}")


func request_voice_question() -> void:
	emit_to_host("npcVoiceRecognize", {})
	toast_requested.emit("Hãy nói câu hỏi bài tập của bạn vào Microphone...")


func start_burn_clock(minutes: int, skin: String, subject_code: String, goal_text: String) -> void:
	burn_duration_minutes = clampi(minutes, 1, 120)
	burn_clock_skin = skin if not skin.is_empty() else "alarm_teal"
	burn_subject = subject_code if not subject_code.is_empty() else "TOAN"
	burn_goal = goal_text if not goal_text.is_empty() else "Tập trung ôn chuyên đề"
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


func finish_focus_for_checkup() -> void:
	burn_running = false
	burn_completed_unclaimed = true
	burn_clock_ticked.emit(0, false, true)
	state_updated.emit()


func claim_burn_clock_reward() -> int:
	if not burn_completed_unclaimed:
		return 0
	burn_completed_unclaimed = false
	var reward_coins := 15 if burn_duration_minutes < 25 else (20 if burn_duration_minutes < 45 else 40)
	coins += reward_coins
	xp += 12
	burn_remaining_seconds = burn_duration_minutes * 60
	_post_online_wallet_earn("burn_clock", "%s_%d" % [peer_id, Time.get_unix_time_from_system()], burn_duration_minutes)
	emit_to_host("burnClockClaim", {
		"rewardCoins": reward_coins,
		"durationMinutes": burn_duration_minutes,
		"coins": coins,
	})
	toast_requested.emit("Hoàn thành phiên Tập trung & Chốt bài! +%d Xu · Ghi nhận +%d phút MindClock" % [reward_coins, burn_duration_minutes])
	burn_clock_ticked.emit(burn_remaining_seconds, false, false)
	state_updated.emit()
	return reward_coins


func order_menu_item(item_id: String) -> bool:
	for item in MENU_ITEMS:
		if item["id"] == item_id:
			var cost := int(item["cost"])
			if coins < cost:
				toast_requested.emit("Chưa đủ Xu (%d/%d Xu) — vào Phòng Tập Trung hoặc Thách Đấu Đề để nhận thêm Xu nhé!" % [coins, cost])
				return false
			coins -= cost
			served_drink_id = item_id
			owned_drinks[item_id] = true
			_post_online_cafe_buy(item_id, str(item["name"]), cost)
			emit_to_host("orderDrink", {
				"itemId": item_id,
				"cost": cost,
				"coins": coins,
				"itemName": item["name"],
			})
			toast_requested.emit("Đã mua %s (-%d Xu) & đặt lên bàn học của bạn!" % [item["name"], cost])
			state_updated.emit()
			return true
	return false


func award_boss_victory(stage: int) -> int:
	var reward := 25
	coins += reward
	xp += 15
	stage_level = stage + 1
	_post_online_wallet_earn("boss_victory", "group_match_%d_%d" % [stage, Time.get_unix_time_from_system()], 0)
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
	if d.has("userId") and str(d["userId"]).length() > 0:
		user_id = str(d["userId"])
	if d.has("gradeLevel") and str(d["gradeLevel"]).length() > 0:
		grade_level = str(d["gradeLevel"])
	if d.has("coins"):
		coins = int(d["coins"])
	if d.has("stars"):
		stars = int(d["stars"])
	if d.has("breakTickets"):
		break_tickets = int(d["breakTickets"])
	if d.has("xp"):
		xp = int(d["xp"])
	if d.has("streak"):
		streak = int(d["streak"])
	var should_refresh_online: bool = false
	if d.has("apiBaseUrl") and str(d["apiBaseUrl"]).length() > 0:
		var next_api := str(d["apiBaseUrl"])
		if next_api != api_base_url:
			api_base_url = next_api
			should_refresh_online = true
	if d.has("authToken") and str(d["authToken"]) != auth_token:
		auth_token = str(d["authToken"])
		should_refresh_online = true
	if d.has("channelId") and str(d["channelId"]).length() > 0:
		current_channel_id = str(d["channelId"])
	if d.has("micPermissionGranted"):
		mic_permission_granted = bool(d["micPermissionGranted"])
	if d.has("micActive"):
		mic_active = bool(d["micActive"])
	if d.has("recognizedQuestionVi") and str(d["recognizedQuestionVi"]).strip_edges().length() > 0:
		speech_recognized.emit(str(d["recognizedQuestionVi"]).strip_edges())
	if d.has("activeBurnSeconds") and int(d["activeBurnSeconds"]) > 0:
		burn_remaining_seconds = int(d["activeBurnSeconds"])
		burn_running = bool(d.get("activeBurnRunning", false))
		burn_completed_unclaimed = bool(d.get("activeBurnCompleted", false))
	if should_refresh_online:
		fetch_online_channels()
		fetch_online_wallet()
		if lobby_completed:
			_connect_ws_if_available()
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
	emit_to_host("godotReady", {"version": "godot-4.3-mindclock-t133"})


func _on_js_host_state(args: Array) -> void:
	if args.size() > 0:
		apply_host_json(str(args[0]))

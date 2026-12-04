class_name CafeStateModel
extends Node

## Autoload `CafeState` — Trạng thái Game Cafe Online 100%:
## Ví chung Xu/Sao đồng bộ máy chủ, Sảnh Chờ & Kênh Quán (World Channel Sharding 24 người/kênh),
## WebSocket 10Hz tự kết nối lại, Bong bóng Chat, Mic Bàn học, Lịch sử Hội thoại NPC nhiều lượt & Boss THPT.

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
	{"id": "channel_01", "label": "Kênh Quán #01 · Sôi nổi", "desc": "Đông bạn ôn bài · Tối đa 24 người"},
	{"id": "channel_02", "label": "Kênh Quán #02 · Yên tĩnh", "desc": "Tập trung sâu · Ít tiếng ồn"},
	{"id": "channel_friends", "label": "Kênh Bạn Bè · Bàn Nhóm", "desc": "Nhảy nhanh sang bàn có bạn bè"},
]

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
var user_id: String = ""
var grade_level: String = "Lớp 12"
var coins: int = 30
var stars: int = 0
var break_tickets: int = 0
var xp: int = 0
var streak: int = 0
var stage_level: int = 1
var current_zone: String = "cafe-main"
var api_base_url: String = ""
var auth_token: String = ""

# Trạng thái Sảnh Chờ, Kênh Thế Giới Online (KHÔNG tạo bot giả offline) & Mic Bàn học (Mặc định TẮT)
var lobby_completed: bool = false
var peer_id: String = ""
var current_channel_id: String = "channel_01"
var current_channel_label: String = "Kênh Quán #01 · Sôi nổi"
var mic_permission_granted: bool = false
var mic_active: bool = false
var voice_tts_enabled: bool = true
var muted_peer_ids: Dictionary = {}
var friend_peer_ids: Dictionary = {}
var remote_peers: Dictionary = {}
var online_channel_counts: Dictionary = {}
var npc_recent_turns: Dictionary = {} # npc_slug -> Array[Dictionary]

# WebSocket Multiplayer 10Hz + HTTP Online Sync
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
		toast_requested.emit("%s mời bạn ngồi chung Bàn Đốt Giờ!" % str(pkt.get("fromAlias", "Một bạn học")))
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
		toast_requested.emit("Mic Bàn học đang BẬT (chỉ truyền tới bạn cùng bàn / đứng gần <= 4m).")
		state_updated.emit()
		return

	if OS.has_feature("web"):
		emit_to_host("requestMicPermission", {})
		JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.startBrowserMic){window.MindClockHost.startBrowserMic();}")
		toast_requested.emit("Đang xin quyền Microphone để trò chuyện bàn học...")
	else:
		mic_permission_granted = true
		mic_active = true
		toast_requested.emit("Đã bật Mic Bàn học (chỉ truyền tới bạn cùng bàn / đứng gần <= 4m).")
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
		toast_requested.emit("Đã gửi lời mời Kết bạn tới %s!" % target_alias)
	elif action_type == "table_invite":
		_ws_send_json({"type": "table_invite", "targetPeerId": target_peer_id})
		toast_requested.emit("Đã mời %s ngồi chung Bàn Đốt Giờ!" % target_alias)
	elif action_type == "whisper":
		var msg: String = text_vi if not text_vi.is_empty() else "Chào cậu, cùng ôn đề THPT nhé!"
		_ws_send_json({"type": "whisper", "targetPeerId": target_peer_id, "text": msg})
		toast_requested.emit("Đã gửi lời chào riêng tới %s." % target_alias)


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
	toast_requested.emit("Hoàn thành phiên Đốt giờ! +%d Xu · +12 EXP" % reward_coins)
	burn_clock_ticked.emit(burn_remaining_seconds, false, false)
	state_updated.emit()
	return reward_coins


func order_menu_item(item_id: String) -> bool:
	for item in MENU_ITEMS:
		if item["id"] == item_id:
			var cost := int(item["cost"])
			if coins < cost:
				toast_requested.emit("Chưa đủ Xu (%d/%d Xu) — ngồi bàn Đốt giờ hoặc dậy đúng Báo thức Chính để nhận Xu!" % [coins, cost])
				return false
			coins -= cost
			served_drink_id = item_id
			bonus_atk = maxi(bonus_atk, int(item["atk_bonus"]))
			player_hp = mini(player_max_hp, player_hp + int(item["heal"]))
			_post_online_cafe_buy(item_id, str(item["name"]), cost)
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
	var reward := 25
	coins += reward
	xp += 15
	stage_level = stage + 1
	_post_online_wallet_earn("boss_victory", "boss_stage_%d_%d" % [stage, Time.get_unix_time_from_system()], 0)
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
	emit_to_host("godotReady", {"version": "godot-4.3-cafe-v2-online"})


func _on_js_host_state(args: Array) -> void:
	if args.size() > 0:
		apply_host_json(str(args[0]))

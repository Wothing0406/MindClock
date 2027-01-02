class_name CafeStateModel
extends Node

## Autoload `CafeState` (`T135`) — Thế giới MindClock Cafe Online:
## 1. Đề chuẩn THPT GDPT 2018 đủ 3 Phần rõ chữ (Phần I A-D · Phần II Đúng/Sai a,b,c,d · Phần III Trả lời ngắn),
##    bám sát phân phối chương trình thực tế Tháng 12 (Vectơ không gian & Oxyz, bài ôn cũ nâng lên Vận dụng).
## 2. Mã Phòng Bạn Bè (`#MC-XXXX` -> `room_MCXXXX`) tự đồng bộ khu vực (`hostZone`) để bạn bè vào đúng phòng đang ngồi.
## 3. Xóa Cache Phòng (`clear_cafe_room_cache`) dọn dẹp bóng ma kết nối, dữ liệu tạm cũ & làm mới phiên ngay.

signal state_updated
signal burn_clock_ticked(remaining_seconds: int, running: bool, completed: bool)
signal burn_clock_completed(duration_minutes: int, mode_id: String)
signal deep_focus_checkin_due(subject_code: String, elapsed_minutes: int)
signal toast_requested(message_vi: String)
signal channel_peers_changed
signal chat_bubble_received(peer_id: String, alias: String, text_vi: String)
signal voice_signal_received(from_peer_id: String, speaking_level: float)
signal speech_recognized(question_vi: String)
signal host_zone_synced(target_zone: String)
signal native_http_completed(req_id: String, status_code: int, body_str: String)
signal external_action_requested(action_name: String)
signal external_joy_moved(vec: Vector2)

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
	"GDKT_PL": "GDKT&PL",
	"TIN_HOC": "Tin học",
	"CONG_NGHE_CN": "Công nghệ (Công nghiệp)",
	"CONG_NGHE_NN": "Công nghệ (Nông nghiệp)",
	"DGNL": "ĐGNL",
}

const WORLD_CHANNELS: Array[Dictionary] = [
	{"id": "channel_01", "label": "Kênh #01 · Sôi nổi", "desc": "Học nhóm đông vui (tối đa 24 bạn)"},
	{"id": "channel_02", "label": "Kênh #02 · Yên tĩnh", "desc": "Tập trung sâu · Ít tiếng ồn"},
	{"id": "channel_friends", "label": "Kênh Bạn Bè", "desc": "Nhập hoặc Tạo Mã Phòng #MC-XXXX cùng bạn thân"},
]

const HERO_ROSTER: Array[Dictionary] = [
	{"id": "an-nhien", "name": "An Nhiên", "role": "Học sinh Chuyên cần", "subject": "TOAN"},
	{"id": "gia-huy", "name": "Gia Huy", "role": "Bạn Học Kỷ Luật", "subject": "VAT_LY"},
	{"id": "minh-barista", "name": "Minh Barista", "role": "Chủ Quán Cafe", "subject": ""},
	{"id": "linh-ban-hoc", "name": "Linh Bạn Học", "role": "Bạn Dẫn Đường", "subject": ""},
	{"id": "thay-kien-toan", "name": "Thầy Kiên Toán", "role": "Bạn học Toán", "subject": "TOAN"},
	{"id": "anh-hai-ly", "name": "Anh Hải Lý", "role": "Bạn học Vật lí", "subject": "VAT_LY"},
	{"id": "chi-trang-hoa", "name": "Chị Trang Hóa", "role": "Bạn học Hóa học", "subject": "HOA_HOC"},
	{"id": "ms-vy-anh", "name": "Ms Vy Anh", "role": "Bạn học Tiếng Anh", "subject": "TIENG_ANH"},
	{"id": "ong-hoa-ngu-van", "name": "Ông Hòa Văn", "role": "Bạn học Ngữ văn", "subject": "NGU_VAN"},
	{"id": "anh-nam-sinh", "name": "Anh Nam Sinh", "role": "Bạn học Sinh học", "subject": "SINH_HOC"},
	{"id": "bac-minh-su", "name": "Bác Minh Sử", "role": "Bạn học Lịch sử", "subject": "LICH_SU"},
	{"id": "co-ha-dia", "name": "Cô Hà Địa", "role": "Bạn học Địa lí", "subject": "DIA_LY"},
	{"id": "anh-khoa-it", "name": "Anh Khoa Tin", "role": "Bạn học Tin học", "subject": "TIN_HOC"},
	{"id": "coach-an-dgnl", "name": "Coach An", "role": "Chiến lược ĐGNL", "subject": "TOAN"},
]

const MENU_ITEMS: Array[Dictionary] = [
	{"id": "tra-dao-cam-sa", "name": "Trà đào cam sả", "cost": 10, "desc": "Hiểu bản chất +15% sát thương Lí thuyết / Bẫy"},
	{"id": "ca-phe-sua-da", "name": "Cà phê sữa đá", "cost": 12, "desc": "+3s khung Đòn Mạnh (21s) khi đấu Boss"},
	{"id": "soda-viet-quat", "name": "Soda việt quất", "cost": 14, "desc": "Chạm chuỗi x3 hồi +12 Thể lực cả đội"},
	{"id": "banh-mi-cafe", "name": "Bánh mì giòn", "cost": 15, "desc": "Giảm 50% sát thương đòn phản đầu tiên"},
	{"id": "tiramisu-cup", "name": "Bánh Tiramisu", "cost": 18, "desc": "+10 Nội lực mỗi câu trả lời đúng"},
	{"id": "combo-morning-tray", "name": "Combo Bình Minh", "cost": 25, "desc": "+5 Xu thưởng thêm khi thắng Boss"},
]

const STREAK_SHIELD_COST_COINS: int = 45
const DECOR_CATALOG: Array[Dictionary] = [
	{"id": "den_am_sunset", "name": "Nến Hoàng Hôn Ấm", "cost": 25, "desc": "Nến sáp pixel tỏa ánh ấm góc bàn học"},
	{"id": "chau_sen_da", "name": "Chậu Cây Mini", "cost": 20, "desc": "Chậu cây nhỏ đặt gọn cạnh mép trái bàn"},
	{"id": "dia_lofi_vinyl", "name": "Tai Nghe Lo-Fi", "cost": 30, "desc": "Tai nghe chill đặt trên góc bàn Solo"},
	{"id": "meo_ngu_ban", "name": "Bánh Croissant Ấm", "cost": 45, "desc": "Đĩa bánh sáng pixel đặt cạnh ly nước"},
	{"id": "bo_sach_thu_khoa", "name": "Bút Máy Hoàng Kim", "cost": 35, "desc": "Bút máy vàng đặt sẵn trên trang vở"},
]

# Biên Niên Quán Học Bình Minh — 3 Chương giải phóng 12 cột trụ tri thức khỏi Sương Mù Trì Hoãn
const STORY_ACTS: Array[Dictionary] = [
	{
		"act": 1,
		"title": "Chương I · Thức Tỉnh Bình Minh",
		"summary": "Sương Mù Trì Hoãn phủ lên 4 cột trụ Tự nhiên. Giải phóng Toán, Lí, Hóa, Sinh để thắp lại chuông sáng.",
		"subjects": ["TOAN", "VAT_LY", "HOA_HOC", "SINH_HOC"],
	},
	{
		"act": 2,
		"title": "Chương II · Giữ Lửa Ngôn Ngữ & Sử Địa",
		"summary": "Trang sách và bản đồ bị đảo ngữ nghĩa. Nắm chắc lí thuyết và đọc hiểu để đánh bật màn sương.",
		"subjects": ["NGU_VAN", "TIENG_ANH", "LICH_SU", "DIA_LY"],
	},
	{
		"act": 3,
		"title": "Chương III · Khai Phá Công Nghệ & Đời Sống",
		"summary": "Chặng cuối trước mùa thi — làm chủ thuật toán, luật kinh tế, mạch 3 pha và đất trồng bền vững.",
		"subjects": ["TIN_HOC", "GDKT_PL", "CONG_NGHE_CN", "CONG_NGHE_NN"],
	},
]

# Danh mục Đầy Đủ 12 Boss Môn Học THPT (3 Chương · 2 Pha · Nội tại riêng từng môn)
const SUBJECT_BOSS_ROSTER: Dictionary = {
	"TOAN": {"act": 1, "boss_id": "boss_toan", "name": "Thống Lĩnh Không Gian Oxyz", "sprite": "boss-dao-ham", "mentor": "thay-kien-toan", "mentor_name": "Thầy Kiên Toán", "skill": "Lưới Tọa Độ Oxyz & Laze Cực Trị", "mechanic_id": "crit_rush", "mechanic_label": "Nhịp Nhanh: Vòng AoE tụ nhanh ở Pha 2", "p1_bark": "Sương mù đã khóa trục Oxyz! Chứng minh tư duy nhanh gọn mới phá được khiên ta!", "p2_bark": "Đủ giỏi đấy! Pha 2 bật lưới cực trị — vòng đỏ giáng xuống nhanh hơn!"},
	"VAT_LY": {"act": 1, "boss_id": "boss_ly", "name": "Lõi Cảm Ứng Từ Cao Áp", "sprite": "boss-vat-ly", "mentor": "anh-hai-ly", "mentor_name": "Anh Hải Lý", "skill": "Xung Từ Thông Faraday & Khí Áp", "mechanic_id": "high_voltage", "mechanic_label": "Xung Cao Áp: Trả lời sai bị phản đòn +5", "p1_bark": "Đổi sai đơn vị SI hay nhầm độ C sang Kelvin là ăn trọn xung cao áp đấy!", "p2_bark": "Quá tải 50%! Từ thông biến thiên cực đại — cẩn thận góc pháp tuyến!"},
	"HOA_HOC": {"act": 1, "boss_id": "boss_hoa", "name": "Giả Kim Đại Sư Phản Ứng", "sprite": "boss-phan-ung", "mentor": "chi-trang-hoa", "mentor_name": "Chị Trang Hóa", "skill": "Bão Thủy Phân Este & Điện Phân", "mechanic_id": "armor_regen", "mechanic_label": "Ăn Mòn: Sai Bẫy dễ nhầm khiến Boss hồi +8 HP", "p1_bark": "Chỉ cần sập bẫy tỉ lệ 1:2 hoặc quên hiệu suất H%, dung dịch của ngươi sẽ kết tủa ngay!", "p2_bark": "Bình phản ứng sôi trào! Pha 2 tự hồi giáp nếu ngươi vướng câu Bẫy!"},
	"SINH_HOC": {"act": 1, "boss_id": "boss_sinh", "name": "Chúa Tể Mã Di Truyền Operon", "sprite": "boss-sinh-hoc", "mentor": "anh-nam-sinh", "mentor_name": "Anh Nam Sinh", "skill": "Xoắn Kép Phiên Mã & Lưới Phả Hệ", "mechanic_id": "high_voltage", "mechanic_label": "Xung Cao Áp: Trả lời sai bị phản đòn +5", "p1_bark": "Nhầm chiều 5'→3' hay quên thay T bằng U là đứt gãy toàn bộ chuỗi tổng hợp!", "p2_bark": "Operon mở toàn phần! Đột biến đang tăng tốc — tập trung đọc kỹ đề!"},
	"NGU_VAN": {"act": 2, "boss_id": "boss_van", "name": "Mê Cung Điển Tích Văn Chương", "sprite": "boss-ngu-van", "mentor": "ong-hoa-ngu-van", "mentor_name": "Ông Hòa Văn", "skill": "Trường Ngữ Nghĩa Ẩn Dụ & Phản Biện", "mechanic_id": "insight_weak", "mechanic_label": "Điểm Yếu Bản Chất: Câu Lí thuyết gây x1.3", "p1_bark": "Đọc lướt cực đoan là lạc lối giữa mê cung ẩn dụ! Hãy bắt đúng ý lõi của ngữ liệu.", "p2_bark": "Trang giấy bừng sáng! Pha 2 chỉ khuất phục trước lập luận sâu sắc!"},
	"LICH_SU": {"act": 2, "boss_id": "boss_su", "name": "Chiến Thần Biên Niên Sử", "sprite": "boss-lich-su", "mentor": "bac-minh-su", "mentor_name": "Bác Minh Sử", "skill": "Dấu Ấn Ngoại Giao & Thế Trận Dân Tộc", "mechanic_id": "insight_weak", "mechanic_label": "Điểm Yếu Bản Chất: Câu Lí thuyết gây x1.3", "p1_bark": "Nhầm bối cảnh hay đảo vế nhân–quả là sụp đổ cả dòng biên niên sử!", "p2_bark": "Bước ngoặt lịch sử! Giữ vững tư liệu gốc để tung đòn quyết định!"},
	"DIA_LY": {"act": 2, "boss_id": "boss_dia", "name": "Đế Chế Khí Áp & Vùng Kinh Tế", "sprite": "boss-dia-ly", "mentor": "co-ha-dia", "mentor_name": "Cô Hà Địa", "skill": "Ma Trận Bảng Số Liệu & Xoáy Thuận", "mechanic_id": "insight_weak", "mechanic_label": "Điểm Yếu Bản Chất: Câu Lí thuyết gây x1.3", "p1_bark": "Bảng chỉ cho tỉ trọng % mà suy ra sản lượng giảm là mắc bẫy khí áp ngay!", "p2_bark": "Áp thấp mạnh dần! Soi chuẩn đơn vị trước khi chốt phương án!"},
	"TIN_HOC": {"act": 3, "boss_id": "boss_tin", "name": "Kiến Trúc Sư Tư Duy Số", "sprite": "boss-tin-hoc", "mentor": "anh-khoa-it", "mentor_name": "Anh Khoa Tin", "skill": "Tường Lửa Chia Đôi & Lưới Bảng Dữ Liệu", "mechanic_id": "crit_rush", "mechanic_label": "Nhịp Nhanh: Vòng AoE tụ nhanh ở Pha 2", "p1_bark": "Quên cộng 1 bước biên hay chọn sai khóa chính là tường lửa khóa chặt!", "p2_bark": "Hệ thống tăng tốc! Kiểm tra điều kiện biên trước khi bấm gửi!"},
	"TIENG_ANH": {"act": 2, "boss_id": "boss_anh", "name": "Pháp Sư Học Thuật Ngữ Pháp", "sprite": "boss-ngu-phap", "mentor": "ms-vy-anh", "mentor_name": "Ms Vy Anh", "skill": "Mê Cung Leaflet Cloze & Đảo Ngữ", "mechanic_id": "insight_weak", "mechanic_label": "Điểm Yếu Bản Chất: Câu Lí thuyết gây x1.3", "p1_bark": "Sai một liên từ hay đại từ sau dấu phẩy là cả đoạn văn sụp đổ!", "p2_bark": "Mực vàng bùng cháy! Nắm mạch liên kết đoạn để phá vỡ phong ấn!"},
	"GDKT_PL": {"act": 3, "boss_id": "boss_gdkt_pl", "name": "Hội Đồng Kinh Tế & Luật", "sprite": "boss-gdkt-pl", "mentor": "bac-minh-su", "mentor_name": "Bác Minh GDKT", "skill": "Cung Cầu Thị Trường & Quyền Hiến Định", "mechanic_id": "insight_weak", "mechanic_label": "Điểm Yếu Bản Chất: Câu Lí thuyết gây x1.3", "p1_bark": "Quyền luôn đi cùng nghĩa vụ! Phân biệt rạch ròi tăng trưởng và phát triển kinh tế!", "p2_bark": "Phiên chất vấn căng thẳng! Bám sát quy định pháp luật để vượt ải!"},
	"CONG_NGHE_CN": {"act": 3, "boss_id": "boss_cn_cn", "name": "Kỹ Sư Điện 3 Pha", "sprite": "boss-cong-nghe-cn", "mentor": "anh-hai-ly", "mentor_name": "Anh Hải Điện", "skill": "Mạch Ba Pha & Bản Vẽ Cơ Khí", "mechanic_id": "armor_regen", "mechanic_label": "Ăn Mòn: Sai Bẫy dễ nhầm khiến Boss hồi +8 HP", "p1_bark": "Nhầm nối sao (Y) sang tam giác (Δ) hay đảo cổng logic là sập cầu dao cả hệ thống!", "p2_bark": "Quá tải pha 2! Cân bằng lại điện áp √3 và cổng AND/OR ngay!"},
	"CONG_NGHE_NN": {"act": 3, "boss_id": "boss_cong_nghe_nn", "name": "Thủ Lĩnh Đất & Cây Trồng", "sprite": "boss-cong-nghe-nn", "mentor": "anh-nam-sinh", "mentor_name": "Anh Nam Nông", "skill": "Cân Bằng pH Đất & Dinh Dưỡng Cây", "mechanic_id": "insight_weak", "mechanic_label": "Điểm Yếu Bản Chất: Câu Lí thuyết gây x1.3", "p1_bark": "Đọc sai chỉ số pH hay lơ là phòng cháy mùa khô là hỏng cả vụ mùa!", "p2_bark": "Mùa khô khắc nghiệt! Áp dụng đúng quy trình sinh thái bền vững để thắng!"},
}

const CORE_9_BOSS_SUBJECTS: Array[String] = [
	"TOAN", "VAT_LY", "HOA_HOC", "SINH_HOC", "NGU_VAN", "LICH_SU", "DIA_LY", "TIN_HOC", "TIENG_ANH",
	"GDKT_PL", "CONG_NGHE_CN", "CONG_NGHE_NN"
]

# --- T138: Hệ thống Tính cách NPC Sống Động (Persona Engine 4 Archetypes) ---
const NPC_PERSONA_ARCHETYPES: Dictionary = {
	"minh-barista": {"arch": "CHEERFUL_ENTHUSIAST", "label": "Vui vẻ nhiệt huyết · Chủ quán"},
	"linh-ban-hoc": {"arch": "CHEERFUL_ENTHUSIAST", "label": "Vui vẻ nhiệt huyết · Bạn đồng hành"},
	"ms-vy-anh": {"arch": "CHEERFUL_ENTHUSIAST", "label": "Vui vẻ nhiệt huyết · Cố vấn Anh"},
	"chi-trang-hoa": {"arch": "CHEERFUL_ENTHUSIAST", "label": "Vui vẻ nhiệt huyết · Cố vấn Hóa"},
	"bao-thach-thuc": {"arch": "GRUFF_WARMHEART", "label": "Bộc trực càu nhàu nhưng tốt bụng · Giao nhiệm vụ"},
	"anh-hai-ly": {"arch": "GRUFF_WARMHEART", "label": "Bộc trực càu nhàu nhưng tốt bụng · Cố vấn Lý"},
	"anh-khoa-it": {"arch": "GRUFF_WARMHEART", "label": "Bộc trực càu nhàu nhưng tốt bụng · Cố vấn Tin"},
	"khoi-chuyen-sinh": {"arch": "CALM_SCHOLAR", "label": "Trầm tĩnh uyên bác · Gác Cổng Raid"},
	"ong-hoa-ngu-van": {"arch": "CALM_SCHOLAR", "label": "Trầm tĩnh uyên bác · Cố vấn Văn"},
	"bac-minh-su": {"arch": "CALM_SCHOLAR", "label": "Trầm tĩnh uyên bác · Cố vấn Sử"},
	"anh-nam-sinh": {"arch": "CALM_SCHOLAR", "label": "Trầm tĩnh uyên bác · Cố vấn Sinh"},
	"co-ha-dia": {"arch": "CALM_SCHOLAR", "label": "Trầm tĩnh uyên bác · Cố vấn Địa"},
	"thay-kien-toan": {"arch": "STRICT_MASTER", "label": "Nghiêm khắc kiểu sư phụ · Đại sư Toán"},
	"coach-an-dgnl": {"arch": "STRICT_MASTER", "label": "Nghiêm khắc kiểu sư phụ · Chiến lược gia"},
}

# Ngân hàng Đề Chuẩn THPT GDPT 2018 đủ 3 Phần rõ chữ (Phần I · Phần II Đúng/Sai a,b,c,d · Phần III Trả lời ngắn)
# Bám sát tiến độ Tháng 12 (Vectơ không gian & Oxyz, Cảm ứng điện từ, Este phenol/Tinh bột, Phân từ hoàn thành)
# Xóa bỏ hoàn toàn câu tiệm cận cơ bản 1 bước y = (2x - 1)/(x + 3)!
const DIAGNOSTIC_QUIZ_BANK: Array[Dictionary] = [
	# ==================== TOÁN 12 (3 PHẦN THÁNG 12: VECTƠ KHÔNG GIAN & OXYZ) ====================
	{
		"id": "diag_toan12_oxyz_hop_p1",
		"subject": "TOAN",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "toan12_vecto_khong_gian_oxyz",
		"topic_title": "Vectơ không gian & Tọa độ đỉnh hình hộp Oxyz (Trọng tâm Tháng 12 · Vận dụng)",
		"q": "Trong không gian Oxyz, cho hình hộp ABCD.A'B'C'D' có A(1; 0; 1), B(2; 1; 2), D(1; -1; 1) và A'(3; 2; 0). Tọa độ đỉnh C' của hình hộp là:",
		"options": ["(4; 2; 1)", "(6; 2; 3)", "(5; 2; 2)", "(2; 0; 1)"],
		"correct": 0,
		"errors": [
			"Chính xác: Theo quy tắc hình hộp AC' = AB + AD + AA' => C' = B + D + A' - 2A = (4; 2; 1).",
			"Lỗi quên trừ 2 lần tọa độ gốc A: bạn đã lấy B + D + A' = (6; 2; 3) mà quên trừ 2A khi đổi từ đẳng thức vectơ sang tọa độ điểm!",
			"Lỗi nhầm sang quy tắc hình bình hành phẳng: bạn mới trừ 1 lần điểm A (B + D + A' - A) thay vì trừ 2A cho 3 vectơ chung gốc A.",
			"Lỗi dừng ở mặt đáy: (2; 0; 1) mới là đỉnh C = B + D - A ở đáy ABCD, quên cộng vectơ cạnh bên AA'!"
		],
		"fix": "Ghi nhớ quy tắc hình hộp xuất phát từ A: C' = B + D + A' - 2A = (2+1+3-2; 1-1+2-0; 2+1+0-2) = (4; 2; 1)."
	},
	{
		"id": "diag_toan12_oxyz_uav_p2",
		"subject": "TOAN",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — TRẮC NGHIỆM ĐÚNG / SAI (4 MỆNH ĐỀ a, b, c, d)",
		"format": "true_false_4",
		"topic_id": "toan12_vecto_khong_gian_oxyz",
		"topic_title": "Chuyển động UAV & Hình chiếu trong không gian Oxyz (Thang điểm 0,1 · 0,25 · 0,5 · 1,0đ)",
		"q": "Trong không gian Oxyz (đơn vị: mét, mặt phẳng (Oxy) là mặt đất), thiết bị bay UAV xuất phát từ M(2; 1; 3) chuyển động thẳng đều với vectơ vận tốc v = (1; 2; -1) (m/s). Xét tính Đúng / Sai của 4 mệnh đề:",
		"statements": [
			{"key": "a", "text": "Sau t = 2 giây kể từ lúc ở M, UAV bay tới vị trí N(4; 5; 1).", "is_true": true, "why": "a) Đúng: r(2) = M + 2v = (2+2; 1+4; 3-2) = (4; 5; 1)."},
			{"key": "b", "text": "Tốc độ chuyển động của UAV bằng 4 m/s.", "is_true": false, "why": "b) Sai: Tốc độ |v| = căn(1² + 2² + (-1)²) = căn(6) ≈ 2,45 m/s (bẫy cộng trị tuyệt đối 1+2+1 = 4!)."},
			{"key": "c", "text": "Tại thời điểm t = 3 giây, UAV chạm mặt đất (Oxy).", "is_true": true, "why": "c) Đúng: Cao độ z(t) = 3 - t = 0 <=> t = 3 giây."},
			{"key": "d", "text": "Khoảng cách từ M(2; 1; 3) đến trục cao độ Oz bằng 3 m.", "is_true": false, "why": "d) Sai: Hình chiếu lên Oz là H(0; 0; 3) => d(M, Oz) = căn(2² + 1²) = căn(5) m (3 m là khoảng cách tới mặt phẳng (Oxy)!)."}
		],
		"fix": "Ghi nhớ: d(M, Oz) = căn(xM² + yM²); còn d(M, (Oxy)) = |zM| — tuyệt đối không nhầm chiếu lên trục và chiếu lên mặt phẳng!"
	},
	{
		"id": "diag_toan12_oxyz_cuctri_p3",
		"subject": "TOAN",
		"grade": "Lớp 12",
		"exam_part": 3,
		"part_label": "PHẦN III — TRẮC NGHIỆM TRẢ LỜI NGẮN (TỰ TÍNH & ĐIỀN ĐÁP SỐ)",
		"format": "short_answer",
		"topic_id": "toan12_cuc_tri_vecto_oxyz",
		"topic_title": "Cực trị Vectơ tâm tỉ cự trên mặt phẳng (Oxy) (Vận dụng cao)",
		"q": "Trong không gian Oxyz, cho A(1; 2; 3) và B(4; -1; 6). Gọi M(a; b; 0) thuộc mặt phẳng (Oxy) sao cho độ dài vectơ |MA + 2MB| đạt giá trị nhỏ nhất. Tính giá trị biểu thức T = a + b + |MA + 2MB|_min.",
		"answer": "18",
		"accepted": ["18", "18,0", "18.0"],
		"unit_hint": "Tự tính và nhập đáp số (chấp nhận cả dấu phẩy ',' và dấu chấm '.'):",
		"traps": {
			"8": "Lỗi bỏ quên hệ số tổng tâm tỉ cự k = 1 + 2 = 3: bạn đã lấy MI_min = 5 thay vì |MA + 2MB|_min = 3 × MI_min = 15 (nên ra 3 + 0 + 5 = 8 thay vì 18)!",
			"15": "Bạn mới tính đúng |MA + 2MB|_min = 15 nhưng quên cộng a + b = 3 + 0 của điểm hình chiếu M(3; 0; 0)!"
		},
		"fix": "Tâm tỉ cự I = (A + 2B)/3 = (3; 0; 5). Hình chiếu của I lên (Oxy) là M(3; 0; 0) => MI_min = 5 => |MA + 2MB|_min = 3 × 5 = 15 => T = 3 + 0 + 15 = 18."
	},
	{
		"id": "diag_toan12_tiem_can_review_b3",
		"subject": "TOAN",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — ÔN TẬP CHUYÊN ĐỀ CŨ NÂNG ĐỘ KHÓ (VẬN DỤNG)",
		"format": "mcq",
		"topic_id": "toan12_tiem_can_nang_cao",
		"topic_title": "Ôn tập Vận dụng: Bẫy triệt tiêu căn thức khi đếm Tiệm cận",
		"q": "[Ôn tập Vận dụng] Tổng số đường tiệm cận đứng và tiệm cận ngang của đồ thị hàm số y = [căn(x² + 9) - 3] / (x² - 4x) là:",
		"options": ["2", "3", "1", "4"],
		"correct": 0,
		"errors": [
			"Chính xác: Có 1 TCN y = 0 và chỉ có 1 TCĐ x = 4 (nghiệm x = 0 bị triệt tiêu dạng 0/0 sau khi nhân liên hợp).",
			"Lỗi sập bẫy đếm luôn nghiệm mẫu x = 0: tại x = 0 tử cũng bằng 0, nhân liên hợp khử mất x nên x = 0 KHÔNG là tiệm cận đứng!",
			"Lỗi bỏ sót tiệm cận ngang y = 0 khi x tiến ra vô cực.",
			"Lỗi đếm thừa cả tiệm cận ngang và nghiệm mẫu bị triệt tiêu."
		],
		"fix": "Khi ôn tập Tiệm cận nâng cao: nghiệm mẫu làm tử bằng 0 bắt buộc nhân liên hợp kiểm tra khử dạng 0/0 trước khi kết luận TCĐ!"
	},

	# ==================== VẬT LÍ 12 (3 PHẦN) ====================
	{
		"id": "diag_ly12_tu_thong_p1",
		"subject": "VAT_LY",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "ly12_cam_ung_dien_tu",
		"topic_title": "Cảm ứng điện từ Faraday & Bẫy góc mặt phẳng khung (Tháng 12)",
		"q": "Cuộn dây N = 100 vòng, diện tích mỗi vòng S = 20 cm² đặt trong từ trường đều B hợp với MẶT PHẲNG khung góc 30°. Cho B giảm đều từ 0,4 T về 0 trong 0,05 s. Độ lớn suất điện động cảm ứng là:",
		"options": ["0,8 V", "1,39 V", "8000 V", "1,6 V"],
		"correct": 0,
		"errors": [
			"Chính xác: S = 0,002 m², góc pháp tuyến α = 90° - 30° = 60° => |ec| = 100 × 0,4 × 0,002 × cos60° / 0,05 = 0,8 V.",
			"Lỗi sập bẫy góc 30°: bạn thay thẳng cos30° thay vì góc hợp với vectơ pháp tuyến α = 90° - 30° = 60°!",
			"Lỗi quên đổi 20 cm² sang 0,002 m² (1 cm² = 10^-4 m²).",
			"Lỗi bỏ quên hệ số cos60° = 0,5."
		],
		"fix": "Đề cho góc β hợp với MẶT PHẲNG khung => bắt buộc lấy góc pháp tuyến α = 90° - β = 60°!"
	},
	{
		"id": "diag_ly12_luc_tu_p2",
		"subject": "VAT_LY",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — TRẮC NGHIỆM ĐÚNG / SAI (4 MỆNH ĐỀ a, b, c, d)",
		"format": "true_false_4",
		"topic_id": "ly12_tu_truong",
		"topic_title": "Lực từ tác dụng lên đoạn dây dẫn mang dòng điện",
		"q": "Đoạn dây dẫn thẳng dài L = 50 cm mang dòng điện I = 4 A đặt trong từ trường đều B = 0,2 T, hợp với đường sức từ góc α = 30°. Xét 4 mệnh đề:",
		"statements": [
			{"key": "a", "text": "Chiều dài đoạn dây theo đơn vị SI là L = 0,5 m.", "is_true": true, "why": "a) Đúng: 50 cm = 0,5 m."},
			{"key": "b", "text": "Độ lớn lực từ tác dụng lên đoạn dây là F = 0,2 N.", "is_true": true, "why": "b) Đúng: F = B·I·L·sin30° = 0,2 × 4 × 0,5 × 0,5 = 0,2 N."},
			{"key": "c", "text": "Khi xoay dây song song với đường sức từ (α = 0°), lực từ đạt cực đại 0,4 N.", "is_true": false, "why": "c) Sai: Khi α = 0° thì sin0° = 0 => F = 0 N!"},
			{"key": "d", "text": "Vectơ lực từ nằm trong mặt phẳng chứa dòng điện và vectơ B.", "is_true": false, "why": "d) Sai: Lực từ F vuông góc với mặt phẳng chứa dây dẫn và vectơ B!"}
		],
		"fix": "F = B·I·L·sin(α) vuông góc mặt phẳng (I, B); song song từ trường thì F = 0."
	},
	{
		"id": "diag_ly12_khi_kelvin_p3",
		"subject": "VAT_LY",
		"grade": "Lớp 12",
		"exam_part": 3,
		"part_label": "PHẦN III — TRẮC NGHIỆM TRẢ LỜI NGẮN (TỰ TÍNH & ĐIỀN ĐÁP SỐ)",
		"format": "short_answer",
		"topic_id": "ly12_khi_ly_tuong",
		"topic_title": "Định luật Charles đẳng tích đổi nhiệt độ Kelvin (Ôn tập Vận dụng)",
		"q": "Một khối khí lý tưởng trong bình kín dung tích không đổi ở 27°C có áp suất 1,8 atm. Đun nóng khối khí tới 177°C thì áp suất bằng bao nhiêu atm?",
		"answer": "2,7",
		"accepted": ["2,7", "2.7", "2,70", "2.70"],
		"unit_hint": "Điền đáp số theo đơn vị atm (VD: 2,7):",
		"traps": {
			"11.8": "Lỗi quên đổi °C sang Kelvin: bạn lấy 1,8 × (177/27) = 11,8 thay vì T1 = 300 K và T2 = 450 K!",
			"11,8": "Lỗi quên đổi °C sang Kelvin: bạn lấy 1,8 × (177/27) = 11,8 thay vì T1 = 300 K và T2 = 450 K!"
		},
		"fix": "T1 = 27 + 273 = 300 K, T2 = 177 + 273 = 450 K => p2 = 1,8 × (450 / 300) = 2,7 atm."
	},

	# ==================== HÓA HỌC 12 (3 PHẦN) ====================
	{
		"id": "diag_hoa12_tinh_bot_p1",
		"subject": "HOA_HOC",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "hoa12_carbohydrate_polymer",
		"topic_title": "Lên men Tinh bột có hiệu suất H = 75%",
		"q": "Lên men 324 gam tinh bột thành ancol etylic (C2H5OH) với hiệu suất toàn quá trình đạt 75%. Khối lượng C2H5OH thu được là:",
		"options": ["138 gam", "184 gam", "69 gam", "245,3 gam"],
		"correct": 0,
		"errors": [
			"Chính xác: n(C6H10O5) = 324/162 = 2 mol => n(ancol) = 2 × 2 × 0,75 = 3 mol => m = 3 × 46 = 138 gam.",
			"Lỗi quên nhân hiệu suất 75% (184 gam là khi H = 100%).",
			"Lỗi quên hệ số 2 phân tử C2H5OH sinh ra từ 1 mắt xích tinh bột!",
			"Lỗi chia cho hiệu suất 0,75 thay vì nhân 0,75."
		],
		"fix": "1 mắt xích C6H10O5 (162) -> 2 C2H5OH (46); tính sản phẩm thuận chiều nhớ NHÂN hiệu suất H%."
	},
	{
		"id": "diag_hoa12_este_phenol_p2",
		"subject": "HOA_HOC",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — TRẮC NGHIỆM ĐÚNG / SAI (4 MỆNH ĐỀ a, b, c, d)",
		"format": "true_false_4",
		"topic_id": "hoa12_ester_phenol",
		"topic_title": "Bẫy tỉ lệ mol 1:2 của Este của Phenol với NaOH dư",
		"q": "Cho 0,1 mol phenyl axetat (CH3COOC6H5) tác dụng hoàn toàn với dung dịch chứa 0,25 mol NaOH đun nóng, cô cạn dung dịch sau phản ứng. Xét 4 mệnh đề:",
		"statements": [
			{"key": "a", "text": "Phenyl axetat phản ứng với NaOH theo tỉ lệ mol 1 : 2 tạo hai muối và nước.", "is_true": true, "why": "a) Đúng: CH3COOC6H5 + 2NaOH -> CH3COONa + C6H5ONa + H2O."},
			{"key": "b", "text": "Phản ứng sinh ra ancol benzylic.", "is_true": false, "why": "b) Sai: Este của phenol không sinh ra ancol!"},
			{"key": "c", "text": "Số mol NaOH còn dư sau phản ứng là 0,05 mol.", "is_true": true, "why": "c) Đúng: n(NaOH pư) = 0,20 mol => dư 0,25 - 0,20 = 0,05 mol."},
			{"key": "d", "text": "Khối lượng chất rắn khan sau cô cạn là 19,8 gam.", "is_true": false, "why": "d) Sai: m(rắn khan) = 19,8 g muối + 2,0 g NaOH dư = 21,8 gam!"}
		],
		"fix": "Cô cạn dung dịch kiềm dư: m(rắn khan) = m(các muối) + m(kiềm dư) = 21,8 gam."
	},
	{
		"id": "diag_hoa12_xa_phong_p3",
		"subject": "HOA_HOC",
		"grade": "Lớp 12",
		"exam_part": 3,
		"part_label": "PHẦN III — TRẮC NGHIỆM TRẢ LỜI NGẮN (TỰ TÍNH & ĐIỀN ĐÁP SỐ)",
		"format": "short_answer",
		"topic_id": "hoa12_lipid_xa_phong",
		"topic_title": "Xà phòng hóa Triolein thu muối Natri oleat",
		"q": "Xà phòng hóa hoàn toàn 88,4 gam triolein (M = 884) bằng dung dịch NaOH vừa đủ. Tính khối lượng muối natri oleat (M = 304) thu được (theo gam).",
		"answer": "91,2",
		"accepted": ["91,2", "91.2"],
		"unit_hint": "Điền khối lượng muối theo đơn vị gam (VD: 91,2):",
		"traps": {
			"30.4": "Lỗi quên hệ số 3 gốc axit béo: 1 mol triolein tạo ra 3 mol muối!",
			"30,4": "Lỗi quên hệ số 3 gốc axit béo: 1 mol triolein tạo ra 3 mol muối!"
		},
		"fix": "n(triolein) = 0,1 mol => n(muối) = 3 × 0,1 = 0,3 mol => m = 0,3 × 304 = 91,2 gam."
	},

	# ==================== LỊCH SỬ 12 (CHUẨN QĐ 764 KHXH: CHỈ 2 PHẦN + ĐOẠN TƯ LIỆU) ====================
	{
		"id": "diag_su12_hiep_dinh_p1",
		"subject": "LICH_SU",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 ĐÁP ÁN",
		"format": "mcq",
		"topic_id": "su12_ngoai_giao_khang_chien",
		"topic_title": "So sánh Hiệp định Giơ-ne-vơ 1954 & Hiệp định Pa-ri 1973",
		"q": "Điểm tương đồng có tính nguyên tắc giữa Hiệp định Giơ-ne-vơ năm 1954 và Hiệp định Pa-ri năm 1973 là các nước tham dự đều cam kết:",
		"options": [
			"Tôn trọng các quyền dân tộc cơ bản: độc lập, chủ quyền, thống nhất và toàn vẹn lãnh thổ của Việt Nam",
			"Rút toàn bộ quân đội nước ngoài và lực lượng vũ trang cách mạng ra khỏi miền Nam",
			"Lấy vĩ tuyến 17 làm biên giới quốc gia lâu dài giữa hai nhà nước riêng biệt",
			"Giao quyền tổ chức tổng tuyển cử cho Hội đồng Bảo an Liên hợp quốc"
		],
		"correct": 0,
		"errors": [
			"Chính xác: Cả hai văn kiện pháp lý quốc tế đều công nhận 4 quyền dân tộc cơ bản của Việt Nam.",
			"Lỗi đánh đồng bố trí lực lượng: năm 1973 quân Mỹ rút về nước nhưng quân ta giữ nguyên vị trí ở miền Nam!",
			"Lỗi sai bản chất lịch sử: vĩ tuyến 17 chỉ là giới tuyến quân sự tạm thời.",
			"Lỗi sai chủ thể thực thi tổng tuyển cử."
		],
		"fix": "Bước 1: Đối chiếu điều khoản pháp lý mở đầu 1954 & 1973 => cùng công nhận 4 quyền dân tộc cơ bản.\nBước 2: Phân biệt điểm tiến bộ 1973 (quân ta ở lại miền Nam) để loại các phương án nhiễu."
	},
	{
		"id": "diag_su12_doi_moi_p2",
		"subject": "LICH_SU",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — ĐÚNG / SAI CÓ ĐOẠN TƯ LIỆU",
		"format": "true_false_4",
		"topic_id": "su12_cong_cuoc_doi_moi",
		"topic_title": "Đường lối Đổi mới đất nước từ tháng 12-1986",
		"context_passage": "ĐOẠN TƯ LIỆU: \"Đại hội VI của Đảng (12-1986) khẳng định: Đổi mới không phải là thay đổi mục tiêu chủ nghĩa xã hội mà làm cho mục tiêu ấy được thực hiện có hiệu quả bằng những hình thức, bước đi và biện pháp thích hợp; lấy đổi mới kinh tế làm trọng tâm, đồng thời từng bước đổi mới chính trị.\"",
		"q": "Đọc đoạn tư liệu trên và xét tính Đúng / Sai của 4 nhận định lịch sử:",
		"statements": [
			{"key": "a", "text": "Công cuộc Đổi mới từ 1986 kiên định mục tiêu chủ nghĩa xã hội bằng bước đi phù hợp.", "is_true": true, "why": "a) Đúng: Khớp trực tiếp luận điểm mở đầu trong tư liệu."},
			{"key": "b", "text": "Đường lối Đổi mới lấy cải tổ triệt để chính trị làm điều kiện đi trước đổi mới kinh tế.", "is_true": false, "why": "b) Sai: Tư liệu nêu rõ 'lấy đổi mới kinh tế làm trọng tâm, đồng thời từng bước đổi mới chính trị'!"},
			{"key": "c", "text": "Việt Nam xóa bỏ cơ chế tập trung bao cấp, phát triển kinh tế hàng hóa nhiều thành phần.", "is_true": true, "why": "c) Đúng: Nội dung cốt lõi của trọng tâm đổi mới kinh tế."},
			{"key": "d", "text": "Công cuộc Đổi mới chỉ bắt nguồn từ sức ép bên ngoài, không do nhu cầu trong nước.", "is_true": false, "why": "d) Sai: Khắc phục khủng hoảng kinh tế - xã hội trong nước là nguyên nhân quyết định."}
		],
		"fix": "Đổi mới 1986: Giữ vững mục tiêu CNXH + Trọng tâm là Đổi mới Kinh tế (chú ý các từ 'trọng tâm / đi trước' rất hay gài bẫy đảo vế!)."
	},

	# ==================== TIẾNG ANH 12 (CHUẨN QĐ 764: CHỈ MULTIPLE CHOICE MỚI) ====================
	{
		"id": "diag_anh12_leaflet_p1",
		"subject": "TIENG_ANH",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I · Đọc hiểu điền từ tờ rơi",
		"format": "mcq",
		"topic_id": "anh12_leaflet_cloze",
		"topic_title": "Điền khuyết Tờ rơi Sống Xanh",
		"context_passage": "GREEN CAMPUS INITIATIVE — Join our student-led campaign to (1) ____ unnecessary plastic waste! Students bringing reusable bottles to the cafe will receive a 15% discount, ____ (2) encourages everyone to build sustainable daily routines.",
		"q": "Choose the option that best fits BOTH blanks (1) and (2) in the leaflet above:",
		"options": [
			"(1) cut down on  |  (2) which",
			"(1) put up with  |  (2) that",
			"(1) look forward to  |  (2) who",
			"(1) run out of  |  (2) what"
		],
		"correct": 0,
		"errors": [
			"Chính xác: 'cut down on' = cắt giảm rác thải nhựa; sau dấu phẩy thay cho cả mệnh đề trước bắt buộc dùng 'which'.",
			"Lỗi đôi: 'put up with' = chịu đựng, và sau dấu phẩy TUYỆT ĐỐI KHÔNG dùng 'that'!",
			"Lỗi nghĩa & đại từ: 'look forward to' = mong đợi; 'who' không thay cho cả mệnh đề.",
			"Lỗi ngữ pháp: 'what' không làm đại từ quan hệ nối tiếp sau dấu phẩy."
		],
		"fix": "Ghi nhớ: cut down on sth = reduce sth; cấu trúc '[Mệnh đề], which + V_số_ít' thay cho toàn bộ ý phía trước."
	},
	{
		"id": "diag_anh12_arrangement_p1",
		"subject": "TIENG_ANH",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I · Sắp xếp thứ tự đoạn văn",
		"format": "mcq",
		"topic_id": "anh12_paragraph_arrangement",
		"topic_title": "Sắp xếp Đoạn văn Học thuật a–b–c–d–e",
		"context_passage": "a. Moreover, digital flashcards space out reviews automatically.\nb. Consequently, students retain complex formulas far longer without late-night cramming.\nc. Active recall has proven far more effective than passively re-reading chapters.\nd. Instead of highlighting pages, learners test themselves on key questions.\ne. Combined with a morning routine, this method builds lasting confidence.",
		"q": "Choose the correct logical sequence of sentences (a–e):",
		"options": ["c - d - a - b - e", "c - a - b - d - e", "d - c - b - a - e", "a - c - d - e - b"],
		"correct": 0,
		"errors": [
			"Chính xác: c (Topic sentence) -> d (Instead of...) -> a (Moreover...) -> b (Consequently...) -> e (Kết đoạn).",
			"Lỗi đứt mạch liên kết: đặt Moreover/Consequently trước câu giải thích d.",
			"Lỗi thiếu câu chủ đề c mở đầu trước 'Instead of...'.",
			"Lỗi mở đoạn bằng từ nối bổ sung 'Moreover'."
		],
		"fix": "Khoanh từ nối đầu câu: Topic sentence (c) -> Contrast/Detail (Instead of - d) -> Addition (Moreover - a) -> Result (Consequently - b)."
	},
	# ==================== SINH HỌC / NGỮ VĂN / ĐỊA LÍ / TIN HỌC (ĐỦ 9 MÔN BOSS THPT — T137) ====================
	{
		"id": "diag_sinh12_operon_p1",
		"subject": "SINH_HOC",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "sinh12_di_truyen_phan_tu",
		"topic_title": "Mạch bổ sung 5'->3' & Phiên mã mARN thực nghiệm",
		"q": "Trong thí nghiệm giải trình tự gene vi khuẩn, đoạn MẠCH BỔ SUNG (không làm khuôn) có trình tự 5' - A T G X G T - 3'. Phân tử mARN phiên mã từ đoạn gene này có trình tự là:",
		"options": ["5' - A U G X G U - 3'", "5' - U A X G X A - 3'", "3' - A U G X G U - 5'", "5' - A T G X G T - 3'"],
		"correct": 0,
		"errors": [
			"Chính xác: Mạch bổ sung 5'->3' có trình tự giống hệt mARN 5'->3' khi thay T bằng U!",
			"Lỗi sập bẫy đề bài: tưởng đề cho mạch gốc 3'->5' nên đem bắt cặp bổ sung một lần nữa!",
			"Lỗi ghi ngược chiều 3'->5' của mARN.",
			"Lỗi quên thay Timin (T) bằng Uraxin (U)."
		],
		"fix": "Bước 1: Đề cho MẠCH BỔ SUNG 5'->3' => mạch gốc là 3'-TAXGXA-5'.\nBước 2: Phiên mã ra mARN 5'-AUGXGU-3' (chỉ thay T -> U trên mạch bổ sung)."
	},
	{
		"id": "diag_van12_nghi_luan_p1",
		"subject": "NGU_VAN",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — ĐỌC HIỂU NGỮ LIỆU NGHỊ LUẬN",
		"format": "mcq",
		"topic_id": "van12_doc_hieu_nghi_luan",
		"topic_title": "Giải mã Ẩn dụ nghị luận & Lập luận bác bỏ",
		"context_passage": "NGỮ LIỆU: \"Kỷ luật tự giác không phải chiếc lồng giam hãm tự do sáng tạo, mà chính là đường ray giúp đoàn tàu khát vọng không trật bánh trước những xao nhãng ngắn hạn của đời sống số.\"",
		"q": "Hiệu quả nổi bật của phép lập luận kết hợp ẩn dụ 'đường ray – đoàn tàu khát vọng' trong ngữ liệu trên là:",
		"options": [
			"Bác bỏ định kiến về kỷ luật và cụ thể hóa vai trò dẫn đường bảo vệ mục tiêu dài hạn",
			"Khuyên người trẻ từ bỏ hoàn toàn công nghệ số để sống khép kín",
			"Miêu tả quy trình kỹ thuật vận hành đường sắt đô thị hiện đại",
			"Phủ nhận vai trò của tự do sáng tạo trong học tập"
		],
		"correct": 0,
		"errors": [
			"Chính xác: Cấu trúc 'không phải A mà là B' bác bỏ định kiến và khẳng định vai trò nâng đỡ của kỷ luật.",
			"Lỗi cực đoan hóa thông điệp: văn bản nói vượt qua xao nhãng số chứ không phủ nhận công nghệ.",
			"Lỗi hiểu theo nghĩa đen vật lý mà bỏ qua nghĩa biểu trưng.",
			"Lỗi đọc ngược ý tác giả."
		],
		"fix": "Bám sát cấu trúc 'Không phải A, mà chính là B' = Bác bỏ nhận thức sai lệch + Khẳng định bản chất bằng hình ảnh giàu sức gợi."
	},
	{
		"id": "diag_van12_nghi_luan_p2",
		"subject": "NGU_VAN",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — PHÂN TÍCH NGỮ LIỆU ĐỌC HIỂU (ĐÚNG / SAI)",
		"format": "true_false_4",
		"topic_id": "van12_doc_hieu_nghi_luan",
		"topic_title": "Thao tác lập luận & Ngôn ngữ nghị luận hiện đại",
		"context_passage": "NGỮ LIỆU: \"Trong kỷ nguyên AI, dữ kiện tra cứu chỉ mất một giây, nhưng năng lực tự vấn và sự thấu cảm lại như mạch nước ngầm âm thầm nuôi dưỡng cội rễ nhân cách người trẻ.\"",
		"q": "Đọc ngữ liệu trên và xét tính Đúng / Sai của 4 nhận định:",
		"statements": [
			{"key": "a", "text": "Tác giả đặt phép đối sánh giữa tốc độ tra cứu công nghệ và chiều sâu bồi đắp nhân cách.", "is_true": true, "why": "a) Đúng: Đối lập 'chỉ mất một giây' với 'âm thầm nuôi dưỡng cội rễ'."},
			{"key": "b", "text": "Hình ảnh so sánh 'như mạch nước ngầm' khẳng định AI hoàn toàn vô dụng cần loại bỏ.", "is_true": false, "why": "b) Sai: Tác giả đề cao chiều sâu nội tâm chứ không phủ nhận giá trị công cụ của AI."},
			{"key": "c", "text": "Từ láy 'âm thầm' nhấn mạnh tính bền bỉ, lâu dài của quá trình rèn luyện bản lĩnh và thấu cảm.", "is_true": true, "why": "c) Đúng: Gợi sự tích lũy sâu lắng bên trong."},
			{"key": "d", "text": "Phương thức biểu đạt chính của đoạn trích là hành chính - công vụ.", "is_true": false, "why": "d) Sai: Phương thức biểu đạt chính là Nghị luận."}
		],
		"fix": "Đọc kỹ cặp liên từ đối lập 'nhưng' để nắm đúng trọng tâm luận điểm mà không rơi vào bẫy cực đoan hóa."
	},
	{
		"id": "diag_dia12_dbscl_p1",
		"subject": "DIA_LY",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 ĐÁP ÁN",
		"format": "mcq",
		"topic_id": "dia12_vung_kinh_te",
		"topic_title": "Nông nghiệp bền vững thích ứng hạn mặn vùng ĐBSCL",
		"q": "Giải pháp trọng tâm nhằm nâng cao giá trị gia tăng và thích ứng biến đổi khí hậu cho nông nghiệp vùng ĐBSCL hiện nay là:",
		"options": [
			"Chuyển đổi cơ cấu cây trồng – thủy sản thuận thiên gắn với chế biến sâu và giảm phát thải",
			"Mở rộng tối đa diện tích độc canh lúa 3 vụ trên toàn vùng ven biển",
			"Phá rừng ngập mặn tự nhiên để trồng cây công nghiệp ngắn ngày",
			"Chỉ sản xuất nông sản thô tiêu thụ nội vùng, ngừng xuất khẩu"
		],
		"correct": 0,
		"errors": [
			"Chính xác: Chuyển đổi thuận thiên + chế biến sâu vừa thích ứng xâm nhập mặn vừa tăng giá trị xuất khẩu.",
			"Lỗi chạy theo sản lượng thô dễ thiệt hại nặng khi hạn mặn.",
			"Lỗi phá vỡ hệ sinh thái phòng hộ ven biển.",
			"Lỗi đi ngược xu thế kinh tế hàng hóa."
		],
		"fix": "Gặp từ khóa 'nâng cao giá trị gia tăng' ở Địa lí kinh tế => luôn gắn với 'chế biến sâu + công nghệ cao + chuỗi giá trị'."
	},
	{
		"id": "diag_dia12_dien_p2",
		"subject": "DIA_LY",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — ĐÚNG / SAI CÓ BẢNG SỐ LIỆU",
		"format": "true_false_4",
		"topic_id": "dia12_nang_luong",
		"topic_title": "Phân tích Bảng số liệu cơ cấu nguồn điện Việt Nam",
		"context_passage": "BẢNG SỐ LIỆU CƠ CẤU ĐIỆN PHÁT RA VIỆT NAM (%): Năm 2015: Thủy điện 37,2% | Nhiệt điện 60,4% | Tái tạo 0,4% | Khác 2,0%. Năm 2024: Thủy điện 28,5% | Nhiệt điện 55,0% | Tái tạo 14,8% | Khác 1,7%.",
		"q": "Căn cứ bảng số liệu trên, xét tính Đúng / Sai của 4 nhận định:",
		"statements": [
			{"key": "a", "text": "Tỉ trọng năng lượng tái tạo tăng thêm 14,4 điểm phần trăm giai đoạn 2015–2024.", "is_true": true, "why": "a) Đúng: 14,8% - 0,4% = +14,4 điểm %."},
			{"key": "b", "text": "Sản lượng thủy điện thực tế (tỉ kWh) năm 2024 chắc chắn giảm vì tỉ trọng giảm từ 37,2% xuống 28,5%.", "is_true": false, "why": "b) Sai: Bảng chỉ cho tỉ trọng %, không có tổng sản lượng nên không được suy diễn lượng tuyệt đối giảm!"},
			{"key": "c", "text": "Xu hướng tăng điện tái tạo phù hợp chuyển dịch năng lượng xanh giảm phát thải ròng.", "is_true": true, "why": "c) Đúng: Khớp định hướng chuyển dịch năng lượng bền vững."},
			{"key": "d", "text": "Biểu đồ thích hợp nhất thể hiện cơ cấu nguồn điện 2 năm 2015 và 2024 là biểu đồ đường.", "is_true": false, "why": "d) Sai: Cơ cấu (%) của 2 năm phải vẽ biểu đồ Tròn hoặc Cột chồng."}
		],
		"fix": "Nhìn đơn vị bảng ngay đầu tiên: bảng chỉ cho `%` => bác bỏ mọi ý kết luận sản lượng tuyệt đối tăng/giảm."
	},
	{
		"id": "diag_tin12_thuat_toan_p1",
		"subject": "TIN_HOC",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "tin12_thuat_toan_html_sql",
		"topic_title": "Tìm kiếm chia đôi trong Hệ thống Kho vận",
		"q": "Hệ thống điều phối kho vận tự động tra cứu mã kiện hàng bằng cách chia đôi liên tiếp trên danh sách đã sắp xếp gồm 4.096 mã. Trong trường hợp xấu nhất, cần tối đa bao nhiêu phép so sánh?",
		"options": ["13", "12", "2048", "64"],
		"correct": 0,
		"errors": [
			"Chính xác: Với N = 4096 = 2^12, số bước so sánh tối đa của tìm kiếm chia đôi là log2(4096) + 1 = 12 + 1 = 13 bước!",
			"Lỗi quên cộng 1 bước kiểm tra mục cuối cùng khi thu hẹp đoạn tìm kiếm về 1 mục (log2(4096) = 12, nhưng số phép so sánh tối đa là 12 + 1 = 13)!",
			"Lỗi nhầm sang chia đôi một lần N/2.",
			"Lỗi nhầm sang căn bậc hai √4096 = 64."
		],
		"fix": "Ghi nhớ công thức số lần so sánh tối đa khi chia đôi danh sách N phần tử: phần nguyên log2(N) + 1. Với N = 2^12 => 12 + 1 = 13."
	},
	{
		"id": "diag_tin12_html_sql_p2",
		"subject": "TIN_HOC",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — ĐÚNG / SAI TỔ CHỨC BẢNG & KHÓA LIÊN KẾT",
		"format": "true_false_4",
		"topic_id": "tin12_html_sql",
		"topic_title": "Tổ chức Bảng tra cứu điểm thi & Khóa liên kết dữ liệu",
		"q": "Một nhóm học sinh thiết kế cổng tra cứu điểm thi THPT gồm hai bảng liên kết: bảng Hồ sơ thí sinh (Số báo danh, Họ tên) và bảng Kết quả thi (Số báo danh, Mã môn, Điểm số). Xét tính Đúng / Sai của 4 mệnh đề:",
		"statements": [
			{"key": "a", "text": "Bảng hiển thị điểm thi cần tách riêng hàng tiêu đề cột với các hàng dữ liệu học sinh để người xem dễ dò thông tin.", "is_true": true, "why": "a) Đúng: Tách hàng tiêu đề cột giúp cấu trúc bảng rõ ràng."},
			{"key": "b", "text": "Trong bảng Kết quả thi, một mình cột Số báo danh đủ làm khóa chính duy nhất khi mỗi thí sinh dự thi 4 môn.", "is_true": false, "why": "b) Sai: 1 thí sinh thi nhiều môn nên Số báo danh lặp lại; khóa chính phải là cặp (Số báo danh, Mã môn)!"},
			{"key": "c", "text": "Gộp viền đôi giữa các ô liền kề thành 1 nét liền giúp bảng điểm gọn gàng, dễ đọc trên màn hình nhỏ.", "is_true": true, "why": "c) Đúng: Gộp viền ô liền kề giúp bảng thanh thoát, không rối mắt."},
			{"key": "d", "text": "Khi ghép hai bảng Hồ sơ thí sinh và Kết quả thi, không cần đối chiếu trùng Số báo danh mà vẫn lấy đúng điểm của từng người.", "is_true": false, "why": "d) Sai: Thiếu điều kiện khớp Số báo danh sẽ ghép chéo điểm sai lệch giữa các thí sinh!"}
		],
		"fix": "Khóa chính bảng điểm nhiều môn luôn là khóa ghép (Số báo danh, Mã môn); khi liên kết hai bảng luôn phải đối chiếu trùng khóa chung."
	},
	{
		"id": "diag_tin12_mang_p3",
		"subject": "TIN_HOC",
		"grade": "Lớp 12",
		"exam_part": 3,
		"part_label": "PHẦN III — TRẢ LỜI NGẮN",
		"format": "short_answer",
		"topic_id": "tin12_mang_may_tinh",
		"topic_title": "Quy hoạch số máy trong nhánh mạng phòng thực hành",
		"q": "Phòng máy thực hành của trường được chia một nhánh mạng dành 5 bit cho phần đánh số máy (tổng 2^5 = 32 địa chỉ). Sau khi trừ 1 địa chỉ định danh nhánh mạng và 1 địa chỉ phát thông báo chung, có tối đa bao nhiêu địa chỉ hợp lệ cấp được cho máy tính học sinh?",
		"canonical_answer": "30",
		"accepted_answers": ["30"],
		"unit_hint": "Điền số lượng máy tính tối đa (tối đa 4 ký tự).",
		"traps": {
			"32": "Lỗi quên trừ 2 địa chỉ đặc biệt (1 địa chỉ định danh mạng và 1 địa chỉ phát chung): 2^5 - 2 = 30!",
			"62": "Lỗi tính nhầm số bit host của /27 thành 32 - 26 = 6 bit."
		},
		"fix": "Bước 1: Tiền tố /27 còn lại 32 - 27 = 5 bit phần host => tổng 2^5 = 32 địa chỉ.\nBước 2: Trừ địa chỉ Network và Broadcast => 32 - 2 = 30 máy trạm."
	},
	# ==================== GDKT&PL 12 (QĐ 764: 2 PHẦN I + II) ====================
	{
		"id": "diag_gdktpl12_cungcau_p1",
		"subject": "GDKT_PL",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "gdktpl12_cung_cau_tang_truong",
		"topic_title": "Tăng trưởng & Phát triển kinh tế",
		"q": "Chỉ tiêu nào phản ánh trực tiếp sự phát triển kinh tế (vượt lên trên tăng trưởng kinh tế thuần túy)?",
		"options": ["Cơ cấu kinh tế chuyển dịch tiến bộ và chất lượng cuộc sống tăng", "Chỉ tốc độ tăng GDP danh nghĩa theo quý", "Tổng kim ngạch nhập khẩu hàng tiêu dùng", "Lượng tiền mặt lưu hành trong ngân hàng"],
		"correct": 0,
		"errors": [
			"Chính xác: Phát triển kinh tế gồm tăng trưởng gắn với chuyển dịch cơ cấu tiến bộ và tiến bộ xã hội.",
			"Lỗi nhầm tăng trưởng ngắn hạn với phát triển bền vững.",
			"Nhập khẩu cao không tự đồng nghĩa với phát triển kinh tế.",
			"Lượng tiền mặt lưu hành liên quan chính sách tiền tệ, không phải thước đo phát triển."
		],
		"fix": "Phát triển kinh tế = Tăng trưởng kinh tế + Chuyển dịch cơ cấu tiến bộ + Tiến bộ, công bằng xã hội."
	},
	{
		"id": "diag_gdktpl12_phapche_p2",
		"subject": "GDKT_PL",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — ĐÚNG / SAI (4 MỆNH ĐỀ a, b, c, d)",
		"format": "true_false_4",
		"topic_id": "gdktpl12_quyen_nghia_vu_cong_dan",
		"topic_title": "Quyền và nghĩa vụ công dân về kinh doanh & nộp thuế",
		"q": "Chị M đăng ký hộ kinh doanh hợp pháp và đóng thuế đúng hạn theo quy định. Xét tính Đúng / Sai của 4 mệnh đề:",
		"statements": [
			{"key": "a", "text": "Công dân có quyền tự do kinh doanh những ngành nghề pháp luật không cấm.", "is_true": true, "why": "a) Đúng theo Hiến pháp."},
			{"key": "b", "text": "Nộp thuế đầy đủ là nghĩa vụ bắt buộc của chủ thể kinh doanh.", "is_true": true, "why": "b) Đúng."},
			{"key": "c", "text": "Hộ kinh doanh nhỏ có thể tự ý buôn bán hàng giả vì quy mô ít.", "is_true": false, "why": "c) Sai: Mọi quy mô đều bị cấm kinh doanh hàng giả."},
			{"key": "d", "text": "Nhà nước dùng nguồn thu thuế để chi cho hạ tầng, y tế, giáo dục công.", "is_true": true, "why": "d) Đúng."}
		],
		"fix": "Quyền tự do kinh doanh luôn đi kèm nghĩa vụ tuân thủ pháp luật và nộp thuế đúng hạn."
	},
	# ==================== CÔNG NGHỆ CÔNG NGHIỆP 12 (QĐ 764: 2 PHẦN I + II) ====================
	{
		"id": "diag_cncn12_3pha_p1",
		"subject": "CONG_NGHE_CN",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "ky_thuat_dien_ba_pha",
		"topic_title": "Mạch điện xoay chiều 3 pha đối xứng",
		"q": "Trong mạch điện 3 pha đối xứng nối hình sao (Y) có điện áp dây Ud = 380 V, điện áp pha Up có giá trị xấp xỉ:",
		"options": ["220 V", "380 V", "660 V", "190 V"],
		"correct": 0,
		"errors": [
			"Chính xác: Nối sao có Up = Ud / √3 = 380 / 1,732 ≈ 220 V.",
			"Lỗi nhầm sang nối tam giác (Δ): chỉ khi nối Δ mới có Up = Ud.",
			"Lỗi nhân thay vì chia cho √3.",
			"Lỗi chia đôi Ud/2 thay vì chia √3."
		],
		"fix": "Nối sao (Y): Ud = √3 · Up và Id = Ip. Nối tam giác (Δ): Ud = Up và Id = √3 · Ip."
	},
	{
		"id": "diag_cncn12_dientu_p2",
		"subject": "CONG_NGHE_CN",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — ĐÚNG / SAI (4 MỆNH ĐỀ a, b, c, d)",
		"format": "true_false_4",
		"topic_id": "dien_tu_so_vi_dieu_khien",
		"topic_title": "Điện tử số & Cổng logic cơ bản",
		"q": "Một mạch báo động dùng cổng logic AND hai ngõ vào A (cảm biến cửa mở = 1) và B (công tắc bật hệ thống = 1). Xét 4 mệnh đề:",
		"statements": [
			{"key": "a", "text": "Ngõ ra của cổng AND bằng 1 khi và chỉ khi cả A = 1 và B = 1.", "is_true": true, "why": "a) Đúng định nghĩa cổng AND."},
			{"key": "b", "text": "Khi cửa đóng (A = 0) nhưng hệ thống đang bật (B = 1), còi báo động kêu.", "is_true": false, "why": "b) Sai: 0 AND 1 = 0."},
			{"key": "c", "text": "Nếu muốn còi kêu khi ít nhất 1 trong 2 điều kiện xảy ra, phải thay bằng cổng OR.", "is_true": true, "why": "c) Đúng."},
			{"key": "d", "text": "Cổng NOT làm giữ nguyên mức logic ngõ vào.", "is_true": false, "why": "d) Sai: Cổng NOT đảo mức 0 ↔ 1."}
		],
		"fix": "AND: tích logic (chỉ 1 khi tất cả = 1). OR: tổng logic. NOT: đảo trạng thái."
	},
	# ==================== CÔNG NGHỆ NÔNG NGHIỆP 12 (QĐ 764: 2 PHẦN I + II) ====================
	{
		"id": "diag_cnnn12_lamnghiep_p1",
		"subject": "CONG_NGHE_NN",
		"grade": "Lớp 12",
		"exam_part": 1,
		"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN LỰA CHỌN",
		"format": "mcq",
		"topic_id": "lam_nghiep_ben_vung",
		"topic_title": "Bảo vệ rừng & Lâm nghiệp bền vững",
		"q": "Biện pháp nào ưu tiên phòng cháy chữa cháy rừng bền vững theo phương châm 4 tại chỗ?",
		"options": ["Làm đường băng cản lửa, dọn thực bì khô và tuần tra mùa khô", "Đốt toàn bộ thực bì khi có gió mạnh", "Trồng thuần một loài cây gỗ khô liên tục không xen đai xanh", "Chặt bỏ toàn bộ tầng cây bụi giữ ẩm"],
		"correct": 0,
		"errors": [
			"Chính xác: Đường băng cản lửa và giảm vật liệu cháy là biện pháp phòng ngừa cốt lõi.",
			"Đốt khi gió mạnh cực kỳ dễ gây cháy lan ngoài tầm kiểm soát.",
			"Rừng thuần loài dễ bùng cháy và sâu bệnh hàng loạt.",
			"Mất lớp giữ ẩm khiến đất khô hạn và dễ phát lửa."
		],
		"fix": "Phòng là chính: làm đường băng cản lửa, canh gác mùa hanh khô và đa dạng sinh học rừng."
	},
	{
		"id": "diag_cnnn12_thuysan_p2",
		"subject": "CONG_NGHE_NN",
		"grade": "Lớp 12",
		"exam_part": 2,
		"part_label": "PHẦN II — ĐÚNG / SAI (4 MỆNH ĐỀ a, b, c, d)",
		"format": "true_false_4",
		"topic_id": "thuy_san_cong_nghe_cao",
		"topic_title": "Quản lý môi trường pH ao nuôi thủy sản",
		"q": "Một ao nuôi tôm ghi nhận chỉ số pH nước sáng sớm giảm xuống mức 5,8 (môi trường hơi chua). Xét 4 mệnh đề:",
		"statements": [
			{"key": "a", "text": "Mức pH 5,8 thấp hơn ngưỡng thích hợp thường gặp cho ao nuôi tôm (khoảng 7,5 – 8,5).", "is_true": true, "why": "a) Đúng."},
			{"key": "b", "text": "Bón vôi nông nghiệp đúng liều lượng là giải pháp phổ biến giúp nâng dần pH ao nuôi.", "is_true": true, "why": "b) Đúng."},
			{"key": "c", "text": "Khi pH đang thấp 5,8 nên bổ sung thêm axit hữu cơ mạnh để hạ tiếp xuống 4,0.", "is_true": false, "why": "c) Sai: Hạ thêm pH làm sốc tôm và độc hại hơn."},
			{"key": "d", "text": "Cần theo dõi oxy hòa tan (DO) và độ kiềm cùng với pH để ổn định môi trường nước.", "is_true": true, "why": "d) Đúng."}
		],
		"fix": "Ao nuôi chua (pH thấp) cần nâng pH từ từ bằng vôi theo hướng dẫn kỹ thuật, kết hợp theo dõi DO."
	},
]

var hero_id: String = "an-nhien"
var player_alias: String = "Học sinh"
var user_id: String = ""
var grade_level: String = "Lớp 12"
var coins: int = 30
var stars: int = 0
var break_tickets: int = 0
var streak_shields: int = 0
var xp: int = 0
var streak: int = 0
var owned_decor_ids: Array[String] = []
var equipped_decor_ids: Array[String] = []
var cleared_boss_subjects: Array[String] = []
var raid_phase: int = 1
var _raid_opening_shield_used: bool = false
var stage_level: int = 1
var active_boss_subject: String = "TOAN"
var total_practiced_in_cafe: int = 0
var fixed_mistakes_in_cafe: int = 0
var current_zone: String = "cafe-main"

# --- Hệ thống Độ khó 4 bậc + Shifted-Logistic Elo (Pelánek, 2016) + Nhiệm vụ ngày ---
const DIFFICULTY_TIER_LABELS: Dictionary = {
	1: "Cơ bản",
	2: "Hiểu bài",
	3: "Vận dụng",
	4: "Chinh phục",
}
const DIFFICULTY_TIER_ELOS: Dictionary = {
	1: 880,
	2: 1000,
	3: 1140,
	4: 1280,
}
const MATCH_LEDGER_PATH: String = "user://match_ledger.jsonl"
const DAILY_QUESTS_DEF: Array[Dictionary] = [
	{"id": "practice_3", "title": "Làm 3 câu luyện hoặc chuông sáng", "target": 3, "reward": 15},
	{"id": "solo_focus", "title": "Chốt 1 ca học tập trung", "target": 1, "reward": 25},
	{"id": "arena_match", "title": "Chơi 1 trận Đua nhóm hoặc Boss", "target": 1, "reward": 20},
]

var mastery_elo: Dictionary = {}
var subject_attempt_counts: Dictionary = {}
var pvp_elo: int = 1000
var pvp_matches_count: int = 0
var synced_ledger_keys: Array[String] = []
var daily_quest_date: String = ""
var daily_quest_progress: Dictionary = {"practice_3": 0, "solo_focus": 0, "arena_match": 0}
var daily_quest_claimed: Dictionary = {"practice_3": false, "solo_focus": false, "arena_match": false}
var target_bedtime_hour: int = 23
var debug_hour_override: int = -1
var api_base_url: String = ""
var auth_token: String = ""

var lobby_completed: bool = false
var peer_id: String = ""
var current_channel_id: String = "channel_01"
var current_channel_label: String = "Kênh #01 · Sôi nổi"
var mic_permission_granted: bool = false
var mic_active: bool = false
var voice_tts_enabled: bool = true
var audio_muted: bool = false
var bgm_volume: float = 0.65
var sfx_volume: float = 0.80
var voice_volume: float = 0.85
var reduce_motion: bool = false
var today_focus_minutes: int = 0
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
var _room_cache_http: HTTPRequest = null
var _matrix_http: HTTPRequest = null
var _matrix_submit_http: HTTPRequest = null
var _matrix_fetch_scope: String = "personal"

# Ma trận đề cương đang kích hoạt (cá nhân / nhóm)
var active_matrix_id: String = ""
var active_matrix_title: String = ""
var active_matrix_subject: String = ""
var active_matrix_topics: Array[String] = []
var active_matrix_topic_titles: Dictionary = {}
var active_matrix_cell_ids: Dictionary = {}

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
var _burn_end_unix: float = 0.0
var _deep_focus_check_at_unix: float = 0.0
var _deep_focus_check_done: bool = false
var pending_auto_zone: String = ""
# Vòng lặp thích ứng trong ca: lưu chủ đề sai đầu buổi -> kiểm tra lại giữa buổi -> tổng hợp cuối buổi.
var session_weak_topics: Array[String] = []
var session_mid_check_resolved: int = 0


func record_session_weak_topic(topic_title: String) -> void:
	var clean_t: String = topic_title.strip_edges()
	if not clean_t.is_empty() and not session_weak_topics.has(clean_t):
		session_weak_topics.append(clean_t)


func get_adaptive_weak_summary_vi() -> String:
	if session_weak_topics.is_empty():
		return ""
	return "Chủ đề cần bám sát: %s (đã gỡ %d lượt giữa ca)" % [", ".join(session_weak_topics.slice(0, 2)), session_mid_check_resolved]
var _js_callback_ref = null

# --- T138: Trạng thái Persona Ngữ Cảnh Động, Tổ Đội Boss Raid 16-Bit (1..4) & Đấu Nhóm PvP (1v1/2v2/3v3) ---
var combat_win_streak: int = 0
var consecutive_wrong_answers: int = 0
var days_inactive: int = 0
var just_defeated_boss_level: int = 0
var last_battle_result: String = ""

const RPG_TACTICAL_ITEMS_GD: Array[Dictionary] = [
	{"id": "shield", "label": "Khiên thần", "mp": 25},
	{"id": "swap_turn", "label": "Đảo lượt", "mp": 20},
	{"id": "fifty_fifty", "label": "50/50", "mp": 20},
]

var raid_mode: String = "solo" # solo | coop
var raid_target_party_size: int = 1
var raid_include_ai_allies: bool = false
var raid_room_code: String = "RAID-8824"
var raid_status: String = "LOBBY" # LOBBY | IN_BATTLE | VICTORY | DEFEAT
var raid_boss_hp: int = 240
var raid_boss_max_hp: int = 240
var raid_shield_active: bool = false
var raid_inventory: Dictionary = {"shield": 0, "swap_turn": 0, "fifty_fifty": 0}
var raid_party_combo: int = 0
var raid_max_combo: int = 0
var raid_members: Array[Dictionary] = []
var raid_last_bark_vi: String = ""

var team_pvp_format: String = "2v2" # 1v1 | 2v2 | 3v3
var team_pvp_code: String = "PVP-4096"
var team_pvp_status: String = "LOBBY" # LOBBY | IN_PROGRESS | FINISHED
var team_alpha_members: Array[Dictionary] = []
var team_omega_members: Array[Dictionary] = []
var team_pvp_winner: String = ""
var team_pvp_last_reward_vi: String = ""

# --- T140: Phòng Solo 1 Mình (Học Ngắt Quãng Pomodoro 25p/5p vs Học Chuyên Sâu Deep Work 45/60/90p) & Kho Động VNHSGE ---
var solo_study_mode: String = "spaced_pomodoro" # spaced_pomodoro | deep_work
var pomodoro_phase: String = "FOCUS" # FOCUS | BREAK
var pomodoro_cycle: int = 1
var deep_focus_topic_id: String = "nguyen_ham_tich_phan"
var _dyn_exam_serial: int = 0
var _js_native_http_ref: Variant = null
var _js_joy_ref: Variant = null
var _js_action_ref: Variant = null
var external_joy_vector: Vector2 = Vector2.ZERO

# --- T149: Real NPC TTS Player + Mutual-Exclusion Bridge ---
var _npc_tts_player: AudioStreamPlayer = null
var npc_tts_active: bool = false
var _native_http_bridge_override: Variant = null
var last_host_event_name: String = ""
var last_host_event_data: Dictionary = {}
var host_event_log: Array[Dictionary] = []

const DEEP_WORK_TOPICS_BY_SUBJECT: Dictionary = {
	"TOAN": [
		{"id": "nguyen_ham_tich_phan", "label": "Nguyên hàm – Tích phân"},
		{"id": "khao_sat_ham_so", "label": "Đạo hàm & Cực trị"},
		{"id": "xac_suat_co_dieu_kien", "label": "Xác suất & Bayes"},
		{"id": "mau_so_lieu_ghep_nhom", "label": "Thống kê ghép nhóm"},
		{"id": "vecto_khong_gian_oxyz", "label": "Mặt phẳng & Oxyz"},
	],
	"VAT_LY": [
		{"id": "vat_ly_nhiet", "label": "Vật lí nhiệt"},
		{"id": "khi_ly_tuong", "label": "Khí lý tưởng"},
		{"id": "tu_truong_cam_ung", "label": "Cảm ứng điện từ"},
	],
	"HOA_HOC": [
		{"id": "este_lipid", "label": "Ester – Lipid"},
		{"id": "carbohydrate", "label": "Carbohydrate"},
		{"id": "dien_hoa_kim_loai", "label": "Pin điện & Điện phân"},
	],
	"TIENG_ANH": [
		{"id": "grammar_inversion", "label": "Đảo ngữ & Phân từ"},
		{"id": "leaflet_cloze", "label": "Đọc điền thông báo"},
	],
}

static func topic_label_vi(subject_code: String, topic_id: String) -> String:
	var clean: String = subject_code.strip_edges().to_upper()
	var arr: Array = DEEP_WORK_TOPICS_BY_SUBJECT.get(clean, [])
	for item in arr:
		if str(item.get("id", "")) == topic_id:
			return str(item.get("label", ""))
	if not arr.is_empty():
		return str(arr[0].get("label", "Chuyên đề ôn tập"))
	return "Chuyên đề ôn tập"


static func subject_label_vi(code: String) -> String:
	var clean: String = code.strip_edges().to_upper()
	if SUBJECT_NAMES_VI.has(clean):
		return str(SUBJECT_NAMES_VI[clean])
	return code if not code.is_empty() else "Tổng hợp"


static func get_boss_for_subject(code: String) -> Dictionary:
	var clean: String = code.strip_edges().to_upper()
	if SUBJECT_BOSS_ROSTER.has(clean):
		return SUBJECT_BOSS_ROSTER[clean]
	return SUBJECT_BOSS_ROSTER["TOAN"]


static func normalize_numeric_answer(raw_str: String) -> String:
	var s: String = raw_str.strip_edges().to_lower().replace(" ", "").replace(",", ".")
	for p in ["x=", "y=", "t=", "p=", "s=", "m="]:
		if s.begins_with(p):
			s = s.substr(p.length())
	if s.ends_with(".0"):
		s = s.substr(0, s.length() - 2)
	return s


const _CHEM_ELEMENTS_GD: Array[String] = [
	"He", "Li", "Be", "Ne", "Na", "Mg", "Al", "Si", "Cl", "Ar", "Ca", "Cr", "Mn",
	"Fe", "Co", "Ni", "Cu", "Zn", "Br", "Ag", "Cd", "Sn", "Sb", "Ba", "Pt", "Au",
	"Hg", "Pb", "H", "B", "C", "N", "O", "F", "P", "S", "K", "I",
]

const _SUB_DIGITS_GD: Dictionary = {
	"0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄",
	"5": "₅", "6": "₆", "7": "₇", "8": "₈", "9": "₉",
	"+": "₊", "-": "₋", "a": "ₐ", "e": "ₑ", "i": "ᵢ",
	"k": "ₖ", "m": "ₘ", "n": "ₙ", "o": "ₒ", "p": "ₚ",
	"r": "ᵣ", "s": "ₛ", "t": "ₜ", "u": "ᵤ", "v": "ᵥ", "x": "ₓ",
}

const _SUP_CHARS_GD: Dictionary = {
	"0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
	"5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
	"+": "⁺", "-": "⁻", "n": "ⁿ", "x": "ˣ", "y": "ʸ",
}


static func _to_sub_gd(raw: String) -> String:
	var out: String = ""
	for i in range(raw.length()):
		var c: String = raw.substr(i, 1)
		out += str(_SUB_DIGITS_GD.get(c, c))
	return out


static func _to_sup_gd(raw: String) -> String:
	var out: String = ""
	for i in range(raw.length()):
		var c: String = raw.substr(i, 1)
		if not _SUP_CHARS_GD.has(c):
			return "^" + raw
		out += str(_SUP_CHARS_GD[c])
	return out


static func _is_chem_token_gd(tok: String) -> bool:
	if tok.length() < 2 or tok.length() > 28:
		return false
	var has_digit: bool = false
	for i in range(tok.length()):
		var cu: int = tok.unicode_at(i)
		if cu >= 48 and cu <= 57:
			has_digit = true
			break
	if not has_digit:
		return false
	var first_cu: int = tok.unicode_at(0)
	if not ((first_cu >= 65 and first_cu <= 90) or tok.begins_with("(") or tok.begins_with("[")):
		return false
	var idx: int = 0
	var elem_cnt: int = 0
	while idx < tok.length():
		var ch: String = tok.substr(idx, 1)
		var cu: int = tok.unicode_at(idx)
		if ch in ["(", ")", "[", "]"] or (cu >= 48 and cu <= 57):
			idx += 1
			continue
		if cu >= 65 and cu <= 90:
			var two: String = tok.substr(idx, 2)
			if two.length() == 2 and _CHEM_ELEMENTS_GD.has(two):
				elem_cnt += 1
				idx += 2
				continue
			if _CHEM_ELEMENTS_GD.has(ch):
				elem_cnt += 1
				idx += 1
				continue
			return false
		return false
	return elem_cnt >= 1


static var _MATH_RX_READY: bool = false
static var _MATH_RX: Dictionary = {}
const _MATH_REP_PAIRS: Array = [
	["^{\\circ}", "°"], ["^\\circ", "°"], ["\\circ", "°"],
	["\\mathbb{R}", "R"], ["\\mathbb{Z}", "Z"], ["\\mathbb{N}", "N"], ["\\mathbb{Q}", "Q"], ["\\mathbb{C}", "C"],
	["ℝ", "R"], ["ℤ", "Z"], ["ℕ", "N"], ["ℚ", "Q"],
	["\\notin", " không thuộc "], ["∉", " không thuộc "], ["\\in", "∈"], ["\\subseteq", "⊆"], ["\\subset", "⊂"],
	["\\cup", "∪"], ["\\cap", "∩"], ["\\emptyset", "∅"], ["\\varnothing", "∅"],
	["\\forall", "∀"], ["\\exists", "∃"], ["\\partial", "∂"],
	["\\perp", "⊥"], ["\\parallel", "∥"], ["\\triangle", "△"],
	["\\leq", "≤"], ["\\geq", "≥"], ["\\neq", "≠"], ["\\approx", "≈"], ["\\equiv", "≡"],
	["\\rightleftharpoons", "⇌"], ["\\rightarrow", "→"], ["\\to", "→"], ["\\Rightarrow", "⇒"],
	["\\Leftrightarrow", "⇔"], ["\\iff", "⇔"], ["\\Delta", "Δ"], ["\\delta", "δ"],
	["\\alpha", "α"], ["\\beta", "β"], ["\\gamma", "γ"], ["\\omega", "ω"],
	["\\Omega", "Ω"], ["\\varphi", "φ"], ["\\phi", "φ"], ["\\lambda", "λ"],
	["\\mu", "μ"], ["\\pi", "π"], ["\\theta", "θ"], ["\\infty", "∞"],
	["\\int", "∫"], ["\\sum", "∑"], ["\\times", "×"], ["\\cdot", "·"], ["\\div", "÷"],
	["\\pm", "±"], ["\\mp", "∓"], ["\\le", "≤"], ["\\ge", "≥"], ["\\ne", "≠"],
	["\\sin", "sin"], ["\\cos", "cos"], ["\\tan", "tan"], ["\\ln", "ln"], ["\\lim", "lim"],
	["\\left", ""], ["\\right", ""], ["\\{", "{"], ["\\}", "}"], ["\\,", " "], ["\\;", " "], ["\\quad", "  "],
	["<=>", "⇔"], ["=>", "⇒"], ["->", "→"], ["<=", "≤"], [">=", "≥"], ["!=", "≠"], ["$", ""],
	["y_CT", "y(CT)"], ["y_CĐ", "y(CĐ)"], ["y_ct", "y(ct)"], ["y_cd", "y(cd)"],
]
const _GREEK_MAP: Dictionary = {"alpha": "α", "beta": "β", "gamma": "γ", "omega": "ω"}
const _ION_PAIRS: Array = [["H+", "H⁺"], ["OH-", "OH⁻"], ["Na+", "Na⁺"], ["Ag+", "Ag⁺"], ["Cu2+", "Cu²⁺"], ["Fe2+", "Fe²⁺"], ["Fe3+", "Fe³⁺"]]

const KNOWLEDGE_KIND_LABELS_VI: Dictionary = {
	"theory": "Lí thuyết",
	"concept_trap": "Bẫy dễ nhầm",
	"calculation": "Tính toán",
}


static func infer_knowledge_kind(q: Dictionary) -> String:
	var explicit_k: String = str(q.get("knowledge_kind", q.get("knowledgeKind", ""))).strip_edges().to_lower()
	if explicit_k in ["theory", "concept_trap", "calculation"]:
		return explicit_k
	var fmt: String = str(q.get("format", "mcq")).to_lower()
	var subj: String = str(q.get("subject", "TOAN")).to_upper()
	var blob: String = (str(q.get("topic_title", "")) + " " + str(q.get("q", ""))).to_lower()
	if fmt == "true_false_4" or blob.contains("bẫy") or blob.contains("triệt tiêu") or blob.contains("nhầm") or blob.contains("đúng / sai"):
		return "concept_trap"
	if subj in ["LICH_SU", "NGU_VAN", "TIENG_ANH", "GDKT_PL", "CONG_NGHE_NN"] and fmt != "short_answer":
		return "theory"
	if blob.contains("ý nghĩa") or blob.contains("chỉ tiêu") or blob.contains("biện pháp") or blob.contains("tương đồng") or blob.contains("ẩn dụ"):
		return "theory"
	return "calculation"


static func knowledge_kind_label_vi(kind: String) -> String:
	var clean_k: String = kind.strip_edges().to_lower()
	if KNOWLEDGE_KIND_LABELS_VI.has(clean_k):
		return str(KNOWLEDGE_KIND_LABELS_VI[clean_k])
	return "Tính toán"


static func _ensure_math_regexes() -> void:
	if _MATH_RX_READY:
		return
	var defs: Dictionary = {
		"frac": "\\\\[dt]?frac\\{([^{}]+)\\}\\{([^{}]+)\\}",
		"nth_sqrt": "\\\\sqrt\\[([^\\[\\]]+)\\]\\{([^{}]+)\\}",
		"sqrt": "\\\\sqrt\\{([^{}]+)\\}",
		"vi_sqrt": "(?i)(?:\\bcăn|\\bsqrt)\\(([^()]+)\\)",
		"floor": "(?i)\\bfloor\\(([^()]+(?:\\([^()]*\\)[^()]*)*)\\)",
		"log": "(?i)(?:\\\\log_(?:\\{([0-9a-z]+)\\}|([0-9a-z]))|\\blog_?([0-9]+))\\(",
		"vec": "\\\\(?:vec|overrightarrow)\\{([^{}]+)\\}",
		"text": "\\\\(?:mathrm|text|mathbf)\\{([^{}]*)\\}",
		"vi_vec": "(?i)(véc-tơ|vectơ)(\\s+(?:chỉ phương|pháp tuyến|đơn vị|vận tốc|gia tốc|lực|cảm ứng từ|điện trường))?\\s+([A-Za-z]{1,2})(?=\\s*(?:=|\\(|,|;|\\.|$))",
		"hat": "\\\\widehat\\{([^{}]+)\\}",
		"sci": "(\\d+(?:[.,]\\d+)?)\\s*[.·×]\\s*10\\s*\\^\\s*(?:\\{([0-9+-]+)\\}|(-?[0-9]+))",
		"greek": "\\b(alpha|beta|gamma|omega)\\b",
		"thuoc": "\\b([a-zA-Z])\\s+thuộc\\s+(\\[|\\(|ℝ|ℤ|ℕ|R\\b)",
		"var_idx": "\\b([xyzpTuvnI])([0-3])\\b",
		"sup": "\\^(?:\\{([0-9+-nxy]+)\\}|(-?[0-9]+|[nxy]))",
		"sub": "_(?:\\{([0-9a-zA-ZÀ-ỹ+-]+)\\}|([0-9]+))",
		"chem": "(^|[\\s(,;:])([A-Z][A-Za-z0-9()\\[\\]]{1,24})(?=$|[\\s).,;:?!])",
		"chem_num": "([A-Za-z)\\]])([0-9]+)",
	}
	for k in defs.keys():
		var rx := RegEx.new()
		rx.compile(str(defs[k]))
		_MATH_RX[k] = rx
	_MATH_RX_READY = true


static func format_math_chem_vi(raw: String) -> String:
	if raw.is_empty():
		return raw
	_ensure_math_regexes()
	var s: String = raw
	var rx_frac: RegEx = _MATH_RX["frac"]
	for _k in range(12):
		var m_f := rx_frac.search(s)
		if m_f == null:
			break
		var n_str: String = m_f.get_string(1)
		var d_str: String = m_f.get_string(2)
		var n_w: String = n_str if n_str.length() <= 2 else ("(" + n_str + ")")
		var d_w: String = d_str if d_str.length() <= 2 else ("(" + d_str + ")")
		s = s.substr(0, m_f.get_start()) + n_w + "⁄" + d_w + s.substr(m_f.get_end())

	var rx_nth_sqrt: RegEx = _MATH_RX["nth_sqrt"]
	for _k in range(4):
		var m_ns := rx_nth_sqrt.search(s)
		if m_ns == null:
			break
		var idx_s: String = _to_sup_gd(m_ns.get_string(1).strip_edges())
		var inner_ns: String = m_ns.get_string(2)
		var w_ns: String = (idx_s + "√" + inner_ns) if inner_ns.is_valid_int() else (idx_s + "√(" + inner_ns + ")")
		s = s.substr(0, m_ns.get_start()) + w_ns + s.substr(m_ns.get_end())

	var rx_sqrt: RegEx = _MATH_RX["sqrt"]
	for _k in range(12):
		var m_s := rx_sqrt.search(s)
		if m_s == null:
			break
		var inner_s: String = m_s.get_string(1)
		var wrapped_s: String = ("√" + inner_s) if inner_s.is_valid_int() else ("√(" + inner_s + ")")
		s = s.substr(0, m_s.get_start()) + wrapped_s + s.substr(m_s.get_end())

	var rx_vi_sqrt: RegEx = _MATH_RX["vi_sqrt"]
	for _k in range(6):
		var m_vs := rx_vi_sqrt.search(s)
		if m_vs == null:
			break
		var inner_vs: String = m_vs.get_string(1).strip_edges()
		var wrapped_vs: String = ("√" + inner_vs) if inner_vs.is_valid_int() else ("√(" + inner_vs + ")")
		s = s.substr(0, m_vs.get_start()) + wrapped_vs + s.substr(m_vs.get_end())

	var rx_floor: RegEx = _MATH_RX["floor"]
	for _k in range(4):
		var m_fl := rx_floor.search(s)
		if m_fl == null:
			break
		s = s.substr(0, m_fl.get_start()) + "⌊" + m_fl.get_string(1) + "⌋" + s.substr(m_fl.get_end())

	var rx_log: RegEx = _MATH_RX["log"]
	var off_lg: int = 0
	while true:
		var m_lg := rx_log.search(s, off_lg)
		if m_lg == null:
			break
		var b_lg: String = m_lg.get_string(1)
		if b_lg.is_empty():
			b_lg = m_lg.get_string(2)
		if b_lg.is_empty():
			b_lg = m_lg.get_string(3)
		var r_lg: String = "log" + _to_sub_gd(b_lg) + "("
		s = s.substr(0, m_lg.get_start()) + r_lg + s.substr(m_lg.get_end())
		off_lg = m_lg.get_start() + r_lg.length()

	var rx_vec: RegEx = _MATH_RX["vec"]
	for _k in range(4):
		var m_v := rx_vec.search(s)
		if m_v == null:
			break
		s = s.substr(0, m_v.get_start()) + m_v.get_string(1) + "⃗" + s.substr(m_v.get_end())

	var rx_text: RegEx = _MATH_RX["text"]
	for _k in range(12):
		var m_t := rx_text.search(s)
		if m_t == null:
			break
		s = s.substr(0, m_t.get_start()) + m_t.get_string(1) + s.substr(m_t.get_end())

	var rx_vi_vec: RegEx = _MATH_RX["vi_vec"]
	var offset_v: int = 0
	while true:
		var mv := rx_vi_vec.search(s, offset_v)
		if mv == null:
			break
		var repl_v: String = mv.get_string(1) + mv.get_string(2) + " " + mv.get_string(3) + "⃗"
		s = s.substr(0, mv.get_start()) + repl_v + s.substr(mv.get_end())
		offset_v = mv.get_start() + repl_v.length()

	var rx_hat: RegEx = _MATH_RX["hat"]
	for _k in range(4):
		var m_h := rx_hat.search(s)
		if m_h == null:
			break
		s = s.substr(0, m_h.get_start()) + "∠" + m_h.get_string(1) + s.substr(m_h.get_end())

	var rx_sci: RegEx = _MATH_RX["sci"]
	var off_sci: int = 0
	while true:
		var m_sc := rx_sci.search(s, off_sci)
		if m_sc == null:
			break
		var e_sc: String = m_sc.get_string(2) if not m_sc.get_string(2).is_empty() else m_sc.get_string(3)
		var r_sc: String = m_sc.get_string(1) + "·10" + _to_sup_gd(e_sc)
		s = s.substr(0, m_sc.get_start()) + r_sc + s.substr(m_sc.get_end())
		off_sci = m_sc.get_start() + r_sc.length()

	for pair in _MATH_REP_PAIRS:
		s = s.replace(str(pair[0]), str(pair[1]))

	var rx_greek: RegEx = _MATH_RX["greek"]
	var off_gr: int = 0
	while true:
		var mg := rx_greek.search(s, off_gr)
		if mg == null:
			break
		var rg: String = str(_GREEK_MAP.get(mg.get_string(1), mg.get_string(1)))
		s = s.substr(0, mg.get_start()) + rg + s.substr(mg.get_end())
		off_gr = mg.get_start() + rg.length()

	var rx_thuoc: RegEx = _MATH_RX["thuoc"]
	var off_th: int = 0
	while true:
		var mth := rx_thuoc.search(s, off_th)
		if mth == null:
			break
		var set_tok: String = "R" if mth.get_string(2) in ["R", "ℝ"] else mth.get_string(2)
		var r_th: String = mth.get_string(1) + " ∈ " + set_tok
		s = s.substr(0, mth.get_start()) + r_th + s.substr(mth.get_end())
		off_th = mth.get_start() + r_th.length()

	var rx_var_idx: RegEx = _MATH_RX["var_idx"]
	var off_vi: int = 0
	while true:
		var mvi := rx_var_idx.search(s, off_vi)
		if mvi == null:
			break
		var r_vi: String = mvi.get_string(1) + _to_sub_gd(mvi.get_string(2))
		s = s.substr(0, mvi.get_start()) + r_vi + s.substr(mvi.get_end())
		off_vi = mvi.get_start() + r_vi.length()

	for ion_pair in _ION_PAIRS:
		s = s.replace(str(ion_pair[0]), str(ion_pair[1]))

	var rx_sup: RegEx = _MATH_RX["sup"]
	var off_sup: int = 0
	while true:
		var ms := rx_sup.search(s, off_sup)
		if ms == null:
			break
		var val_s: String = ms.get_string(1) if not ms.get_string(1).is_empty() else ms.get_string(2)
		var r_sup: String = _to_sup_gd(val_s)
		s = s.substr(0, ms.get_start()) + r_sup + s.substr(ms.get_end())
		off_sup = ms.get_start() + r_sup.length()

	var rx_sub: RegEx = _MATH_RX["sub"]
	var off_sub: int = 0
	while true:
		var mb := rx_sub.search(s, off_sub)
		if mb == null:
			break
		var val_b: String = mb.get_string(1) if not mb.get_string(1).is_empty() else mb.get_string(2)
		var r_sub: String = _to_sub_gd(val_b)
		s = s.substr(0, mb.get_start()) + r_sub + s.substr(mb.get_end())
		off_sub = mb.get_start() + r_sub.length()

	var rx_chem: RegEx = _MATH_RX["chem"]
	var rx_chem_num: RegEx = _MATH_RX["chem_num"]
	var off_c: int = 0
	while true:
		var mc := rx_chem.search(s, off_c)
		if mc == null:
			break
		var cand: String = mc.get_string(2)
		if _is_chem_token_gd(cand):
			var c_out: String = cand
			var off_cn: int = 0
			while true:
				var mcn := rx_chem_num.search(c_out, off_cn)
				if mcn == null:
					break
				var r_cn: String = mcn.get_string(1) + _to_sub_gd(mcn.get_string(2))
				c_out = c_out.substr(0, mcn.get_start()) + r_cn + c_out.substr(mcn.get_end())
				off_cn = mcn.get_start() + r_cn.length()
			var full_rep: String = mc.get_string(1) + c_out
			s = s.substr(0, mc.get_start()) + full_rep + s.substr(mc.get_end())
			off_c = mc.get_start() + full_rep.length()
		else:
			off_c = mc.get_end()
	return s


static func normalize_room_code_to_channel(raw_input: String) -> Dictionary:
	var raw: String = raw_input.strip_edges()
	if raw == "channel_01":
		return {"channel_id": "channel_01", "label": "Kênh #01 · Sôi nổi", "share_code": "channel_01"}
	if raw == "channel_02":
		return {"channel_id": "channel_02", "label": "Kênh #02 · Yên tĩnh", "share_code": "channel_02"}
	if raw == "channel_friends":
		return {"channel_id": "channel_friends", "label": "Kênh Bạn Bè", "share_code": "channel_friends"}

	var stripped: String = raw.trim_prefix("#").trim_prefix("room_").trim_prefix("ROOM_").to_upper()
	var alnum: String = ""
	for i in range(stripped.length()):
		var ch: String = stripped.substr(i, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			alnum += ch
	if alnum.length() < 3:
		return {"channel_id": "", "label": "", "share_code": ""}
	alnum = alnum.substr(0, mini(12, alnum.length()))
	if not alnum.begins_with("MC"):
		alnum = "MC" + alnum.substr(0, mini(8, alnum.length()))
	var pretty_code: String = "MC-" + alnum.substr(2) if alnum.length() > 2 else alnum
	return {
		"channel_id": "room_" + alnum,
		"label": "Phòng Bạn Bè #%s" % pretty_code,
		"share_code": pretty_code,
	}


func get_shareable_room_code() -> String:
	if current_channel_id.begins_with("room_"):
		var core: String = current_channel_id.trim_prefix("room_").to_upper()
		if core.begins_with("MC") and core.length() > 2:
			return "MC-" + core.substr(2)
		return core
	return current_channel_id


func _ready() -> void:
	randomize()
	peer_id = "mc_%06d" % (randi() % 900000 + 100000)
	_load_local_meta()
	_setup_http_nodes()
	_setup_web_bridge()


const LOCAL_META_CFG_PATH: String = "user://mindclock_cafe_meta.cfg"


func _save_local_meta() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "streak_shields", streak_shields)
	cfg.set_value("meta", "owned_decor_ids", owned_decor_ids)
	cfg.set_value("meta", "equipped_decor_ids", equipped_decor_ids)
	cfg.set_value("meta", "cleared_boss_subjects", cleared_boss_subjects)
	cfg.set_value("meta", "owned_drinks", owned_drinks.keys())
	cfg.set_value("meta", "served_drink_id", served_drink_id)
	cfg.set_value("meta", "audio_muted", audio_muted)
	cfg.set_value("meta", "bgm_volume", bgm_volume)
	cfg.set_value("meta", "sfx_volume", sfx_volume)
	cfg.set_value("meta", "voice_volume", voice_volume)
	cfg.set_value("meta", "reduce_motion", reduce_motion)
	cfg.set_value("meta", "today_focus_minutes", today_focus_minutes)
	cfg.set_value("elo", "mastery_elo", mastery_elo)
	cfg.set_value("elo", "subject_attempt_counts", subject_attempt_counts)
	cfg.set_value("elo", "pvp_elo", pvp_elo)
	cfg.set_value("elo", "pvp_matches_count", pvp_matches_count)
	cfg.set_value("elo", "stage_level", stage_level)
	if synced_ledger_keys.size() > 400:
		synced_ledger_keys = synced_ledger_keys.slice(synced_ledger_keys.size() - 400)
	cfg.set_value("elo", "synced_ledger_keys", synced_ledger_keys)
	cfg.set_value("quests", "date", daily_quest_date)
	cfg.set_value("quests", "progress", daily_quest_progress)
	cfg.set_value("quests", "claimed", daily_quest_claimed)
	cfg.set_value("meta", "target_bedtime_hour", target_bedtime_hour)
	cfg.save(LOCAL_META_CFG_PATH)


func _load_local_meta() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LOCAL_META_CFG_PATH) != OK:
		return
	streak_shields = int(cfg.get_value("meta", "streak_shields", streak_shields))
	var raw_owned = cfg.get_value("meta", "owned_decor_ids", [])
	if raw_owned is Array:
		owned_decor_ids.clear()
		for it in raw_owned:
			var s := str(it).strip_edges()
			if not s.is_empty() and not owned_decor_ids.has(s):
				owned_decor_ids.append(s)
	var raw_eq = cfg.get_value("meta", "equipped_decor_ids", [])
	if raw_eq is Array:
		equipped_decor_ids.clear()
		for it in raw_eq:
			var s := str(it).strip_edges()
			if not s.is_empty() and owned_decor_ids.has(s) and not equipped_decor_ids.has(s):
				equipped_decor_ids.append(s)
	var raw_cleared = cfg.get_value("meta", "cleared_boss_subjects", [])
	if raw_cleared is Array:
		cleared_boss_subjects.clear()
		for cb in raw_cleared:
			var cbs := str(cb).strip_edges().to_upper()
			if not cbs.is_empty() and not cleared_boss_subjects.has(cbs):
				cleared_boss_subjects.append(cbs)
	var saved_drinks = cfg.get_value("meta", "owned_drinks", [])
	if saved_drinks is Array:
		owned_drinks.clear()
		for d in saved_drinks:
			var ds := str(d).strip_edges()
			if not ds.is_empty():
				owned_drinks[ds] = true
	var saved_drink := str(cfg.get_value("meta", "served_drink_id", "")).strip_edges()
	if not saved_drink.is_empty():
		served_drink_id = saved_drink
	audio_muted = bool(cfg.get_value("meta", "audio_muted", audio_muted))
	bgm_volume = clampf(float(cfg.get_value("meta", "bgm_volume", bgm_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("meta", "sfx_volume", sfx_volume)), 0.0, 1.0)
	voice_volume = clampf(float(cfg.get_value("meta", "voice_volume", voice_volume)), 0.0, 1.0)
	reduce_motion = bool(cfg.get_value("meta", "reduce_motion", reduce_motion))
	today_focus_minutes = maxi(0, int(cfg.get_value("meta", "today_focus_minutes", today_focus_minutes)))
	var saved_m_elo = cfg.get_value("elo", "mastery_elo", {})
	if saved_m_elo is Dictionary:
		mastery_elo = saved_m_elo.duplicate()
	var saved_s_cnt = cfg.get_value("elo", "subject_attempt_counts", {})
	if saved_s_cnt is Dictionary:
		subject_attempt_counts = saved_s_cnt.duplicate()
	pvp_elo = clampi(int(cfg.get_value("elo", "pvp_elo", 1000)), 400, 2600)
	pvp_matches_count = maxi(0, int(cfg.get_value("elo", "pvp_matches_count", 0)))
	stage_level = clampi(int(cfg.get_value("elo", "stage_level", 1)), 1, 20)
	var saved_sync_keys = cfg.get_value("elo", "synced_ledger_keys", [])
	if saved_sync_keys is Array:
		synced_ledger_keys.clear()
		for sk in saved_sync_keys:
			var sks := str(sk).strip_edges()
			if not sks.is_empty() and not synced_ledger_keys.has(sks):
				synced_ledger_keys.append(sks)
	daily_quest_date = str(cfg.get_value("quests", "date", ""))
	var saved_qp = cfg.get_value("quests", "progress", {})
	if saved_qp is Dictionary:
		daily_quest_progress = saved_qp.duplicate()
	var saved_qc = cfg.get_value("quests", "claimed", {})
	if saved_qc is Dictionary:
		daily_quest_claimed = saved_qc.duplicate()
	target_bedtime_hour = clampi(int(cfg.get_value("meta", "target_bedtime_hour", 23)), 20, 26)
	ensure_daily_quests_fresh()


func get_subject_elo(subject_code: String) -> int:
	var clean: String = subject_code.strip_edges().to_upper()
	if clean.is_empty():
		clean = burn_subject
	return clampi(int(mastery_elo.get(clean, 1000)), 400, 2600)


static func circadian_tint_for_hour(hour_val: int) -> Dictionary:
	var h: int = posmod(hour_val, 24)
	if h >= 5 and h < 9:
		return {
			"phase": "dawn",
			"label_vi": "Bình minh",
			"color": Color(1.0, 0.84, 0.56, 0.09),
			"ray_color": Color(1.0, 0.90, 0.58, 0.11),
		}
	if h >= 9 and h < 16:
		return {
			"phase": "day",
			"label_vi": "Ban ngày",
			"color": Color(0.95, 0.98, 1.0, 0.02),
			"ray_color": Color(1.0, 0.97, 0.82, 0.075),
		}
	if h >= 16 and h < 19:
		return {
			"phase": "dusk",
			"label_vi": "Chiều vàng",
			"color": Color(0.95, 0.58, 0.28, 0.10),
			"ray_color": Color(1.0, 0.74, 0.42, 0.10),
		}
	return {
		"phase": "night",
		"label_vi": "Đêm yên",
		"color": Color(0.10, 0.16, 0.34, 0.13),
		"ray_color": Color(0.66, 0.78, 1.0, 0.06),
	}


func get_active_circadian_state() -> Dictionary:
	var h: int = debug_hour_override if debug_hour_override >= 0 else int(Time.get_time_dict_from_system().get("hour", 12))
	return circadian_tint_for_hour(h)


static func elo_rank_label_vi(elo_val: int) -> String:
	if elo_val < 920:
		return "Khởi đầu"
	if elo_val < 1060:
		return "Đồng"
	if elo_val < 1200:
		return "Bạc"
	if elo_val < 1350:
		return "Vàng"
	return "Bạch kim"


static func difficulty_label_vi(tier: int) -> String:
	return str(DIFFICULTY_TIER_LABELS.get(clampi(tier, 1, 4), "Hiểu bài"))


func compute_target_difficulty_tier(subject_code: String) -> int:
	var s_elo: int = get_subject_elo(subject_code)
	var base_t: int = 1
	if s_elo >= 1220 or stage_level >= 5:
		base_t = 4
	elif s_elo >= 1080 or stage_level >= 3:
		base_t = 3
	elif s_elo >= 950 or stage_level >= 2:
		base_t = 2
	if combat_win_streak >= 3:
		base_t += 1
	if consecutive_wrong_answers >= 2:
		base_t -= 1
	return clampi(base_t, 1, 4)


func tag_question_difficulty(q: Dictionary, target_tier: int) -> Dictionary:
	var out: Dictionary = q
	var tier: int = int(out.get("difficultyTier", out.get("difficulty_tier", 0)))
	if tier < 1 or tier > 4:
		var ep: int = int(out.get("exam_part", 1))
		if ep <= 1:
			tier = clampi(target_tier - 1, 1, 3)
		elif ep == 2:
			tier = clampi(target_tier, 2, 4)
		else:
			tier = clampi(target_tier + 1, 2, 4)
	out["difficulty_tier"] = tier
	out["difficulty_label_vi"] = difficulty_label_vi(tier)
	out["item_elo"] = int(out.get("item_elo", DIFFICULTY_TIER_ELOS.get(tier, 1000)))
	return out


static func apply_shifted_logistic_elo(student_elo: int, item_elo: int, is_correct: bool, guessing_floor: float, k_factor: float) -> Dictionary:
	# Shifted-logistic Elo (Pelánek, 2016) tính đến sàn đoán mò g (0.25 MCQ 4 đáp án, 0.50 Đúng/Sai)
	var g: float = clampf(guessing_floor, 0.0, 0.5)
	var expected: float = g + (1.0 - g) / (1.0 + pow(10.0, float(item_elo - student_elo) / 400.0))
	var actual: float = 1.0 if is_correct else 0.0
	var delta: int = int(round(k_factor * (actual - expected)))
	var after: int = clampi(student_elo + delta, 400, 2600)
	return {"expected": expected, "delta": delta, "after": after}


func _append_match_ledger(entry: Dictionary) -> void:
	var f := FileAccess.open(MATCH_LEDGER_PATH, FileAccess.READ_WRITE if FileAccess.file_exists(MATCH_LEDGER_PATH) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(entry))
	f.close()


func record_elo_turn(q: Dictionary, is_correct: bool, mode: String, elapsed_ms: int, assisted: bool = false) -> Dictionary:
	var subj: String = str(q.get("subject", burn_subject)).strip_edges().to_upper()
	if subj.is_empty():
		subj = "TOAN"
	var q_fmt: String = str(q.get("format", "mcq"))
	var g_floor: float = 0.25 if q_fmt == "mcq" else (0.50 if q_fmt == "true_false_4" else 0.0)
	var min_read_ms: int = 2500 if q_fmt == "mcq" else 4500
	var is_rapid: bool = elapsed_ms < min_read_ms
	var before: int = get_subject_elo(subj)
	var item_elo: int = int(q.get("item_elo", DIFFICULTY_TIER_ELOS.get(int(q.get("difficulty_tier", 2)), 1000)))
	var tries: int = int(subject_attempt_counts.get(subj, 0))
	var k_val: float = 32.0 if tries < 12 else 24.0
	var frozen_reason: String = ""
	var delta: int = 0
	var after: int = before
	if assisted:
		frozen_reason = "assisted_50_50"
	elif is_rapid:
		frozen_reason = "rapid_guess"
	else:
		var res: Dictionary = apply_shifted_logistic_elo(before, item_elo, is_correct, g_floor, k_val)
		delta = int(res["delta"])
		after = int(res["after"])
		mastery_elo[subj] = after
		subject_attempt_counts[subj] = tries + 1
	bump_daily_quest("practice_3", 1)
	var ts_now: int = int(Time.get_unix_time_from_system())
	var item_id_str: String = str(q.get("id", "item")).strip_edges()
	if item_id_str.is_empty():
		item_id_str = "item"
	var idem_key: String = ("mc_%d_%s_%s" % [ts_now, mode, item_id_str]).substr(0, 120)
	_append_match_ledger({
		"idempotency_key": idem_key,
		"ts": ts_now,
		"subject": subj,
		"mode": mode,
		"item_id": item_id_str.substr(0, 120),
		"tier": int(q.get("difficulty_tier", 2)),
		"assisted": assisted,
		"elapsed_ms": elapsed_ms,
		"rapid_guess": is_rapid,
		"correct": is_correct,
		"delta_elo": delta,
		"elo_after": after,
	})
	_save_local_meta()
	return {
		"subject": subj,
		"before": before,
		"after": after,
		"delta": delta,
		"frozen_reason": frozen_reason,
		"rank_vi": elo_rank_label_vi(after),
	}


func build_rank_ledger_sync_payload(max_entries: int = 50) -> Dictionary:
	var cap: int = clampi(max_entries, 1, 200)
	var entries: Array[Dictionary] = []
	var seen_batch: Dictionary = {}
	if not FileAccess.file_exists(MATCH_LEDGER_PATH):
		return {"entries": entries}
	var f := FileAccess.open(MATCH_LEDGER_PATH, FileAccess.READ)
	if f == null:
		return {"entries": entries}
	while not f.eof_reached() and entries.size() < cap:
		var ln: String = f.get_line().strip_edges()
		if ln.is_empty():
			continue
		var parsed = JSON.parse_string(ln)
		if not (parsed is Dictionary):
			continue
		var d: Dictionary = parsed
		var mode_s: String = str(d.get("mode", "quick_practice")).strip_edges().substr(0, 48)
		if mode_s.is_empty():
			mode_s = "quick_practice"
		var item_s: String = str(d.get("item_id", "")).strip_edges().substr(0, 120)
		var ts_i: int = int(d.get("ts", 0))
		var idem_k: String = str(d.get("idempotency_key", "")).strip_edges()
		if idem_k.length() < 4:
			idem_k = ("mc_%d_%s_%s" % [ts_i, mode_s, item_s if not item_s.is_empty() else "item"]).substr(0, 120)
		if idem_k.length() < 4:
			idem_k = "mc_row_%d" % ts_i
		if synced_ledger_keys.has(idem_k) or seen_batch.has(idem_k):
			continue
		seen_batch[idem_k] = true
		entries.append({
			"idempotencyKey": idem_k,
			"subject": str(d.get("subject", "TOAN")).strip_edges().to_upper().substr(0, 32),
			"mode": mode_s,
			"itemId": item_s,
			"tier": clampi(int(d.get("tier", 2)), 1, 4),
			"assisted": bool(d.get("assisted", false)),
			"rapidGuess": bool(d.get("rapid_guess", false)),
			"correct": bool(d.get("correct", false)),
			"elapsedMs": clampi(int(d.get("elapsed_ms", 0)), 0, 3600000),
			"deltaElo": clampi(int(d.get("delta_elo", 0)), -200, 200),
			"eloAfter": clampi(int(d.get("elo_after", 1000)), 400, 2600),
		})
	f.close()
	return {"entries": entries}


func mark_rank_ledger_synced(keys: Array) -> void:
	var changed: bool = false
	for k in keys:
		var ks: String = str(k).strip_edges()
		if not ks.is_empty() and not synced_ledger_keys.has(ks):
			synced_ledger_keys.append(ks)
			changed = true
	if changed:
		if synced_ledger_keys.size() > 400:
			synced_ledger_keys = synced_ledger_keys.slice(synced_ledger_keys.size() - 400)
		_save_local_meta()


func ensure_daily_quests_fresh() -> void:
	var dt: Dictionary = Time.get_date_dict_from_system()
	var today_key: String = "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]
	if daily_quest_date != today_key:
		daily_quest_date = today_key
		daily_quest_progress = {"practice_3": 0, "solo_focus": 0, "arena_match": 0}
		daily_quest_claimed = {"practice_3": false, "solo_focus": false, "arena_match": false}


func bump_daily_quest(qid: String, amount: int = 1) -> void:
	ensure_daily_quests_fresh()
	var cur: int = int(daily_quest_progress.get(qid, 0))
	daily_quest_progress[qid] = cur + maxi(0, amount)


func claim_daily_quest(qid: String) -> int:
	ensure_daily_quests_fresh()
	if bool(daily_quest_claimed.get(qid, false)):
		return 0
	for qdef in DAILY_QUESTS_DEF:
		if str(qdef["id"]) == qid:
			var tgt: int = int(qdef["target"])
			if int(daily_quest_progress.get(qid, 0)) < tgt:
				return 0
			var reward: int = int(qdef["reward"])
			daily_quest_claimed[qid] = true
			coins += reward
			_save_local_meta()
			state_updated.emit()
			return reward
	return 0


func get_caffeine_cutoff_text() -> String:
	# Gardiner et al. (2023): cà phê chuẩn (~107 mg) cần cách giờ ngủ >= 8,8 giờ
	var cut_min_total: int = int(round((float(target_bedtime_hour) - 8.8) * 60.0)) % (24 * 60)
	if cut_min_total < 0:
		cut_min_total += 24 * 60
	return "%02d:%02d" % [int(cut_min_total / 60), cut_min_total % 60]


func is_caffeine_cutoff_hour() -> bool:
	var tm: Dictionary = Time.get_time_dict_from_system()
	var now_min: int = int(tm.get("hour", 8)) * 60 + int(tm.get("minute", 0))
	var cut_min_total: int = int(round((float(target_bedtime_hour) - 8.8) * 60.0)) % (24 * 60)
	if cut_min_total < 0:
		cut_min_total += 24 * 60
	return now_min >= cut_min_total


func toggle_chill_bgm() -> bool:
	audio_muted = not audio_muted
	_save_local_meta()
	emit_to_host("cafeAudioToggled", {"audioMuted": audio_muted})
	state_updated.emit()
	return not audio_muted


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

	_room_cache_http = HTTPRequest.new()
	_room_cache_http.timeout = 6.0
	add_child(_room_cache_http)

	_matrix_http = HTTPRequest.new()
	_matrix_http.timeout = 8.0
	add_child(_matrix_http)
	_matrix_http.request_completed.connect(_on_matrix_http_completed)

	_matrix_submit_http = HTTPRequest.new()
	_matrix_submit_http.timeout = 8.0
	add_child(_matrix_submit_http)


func is_online_connected() -> bool:
	return _ws_connected


func resolve_effective_api_base() -> String:
	var base: String = api_base_url.strip_edges().trim_suffix("/")
	if base.is_empty():
		var env_base: String = OS.get_environment("MINDCLOCK_API_BASE").strip_edges().trim_suffix("/")
		if env_base.begins_with("http"):
			base = env_base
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
	if w.has("streakShields"):
		streak_shields = int(w["streakShields"])
	state_updated.emit()


func clear_active_matrix() -> void:
	active_matrix_id = ""
	active_matrix_title = ""
	active_matrix_subject = ""
	active_matrix_topics.clear()
	active_matrix_topic_titles.clear()
	active_matrix_cell_ids.clear()


func apply_active_matrix(m: Dictionary) -> void:
	var mid: String = str(m.get("matrixId", m.get("id", ""))).strip_edges()
	var subj: String = str(m.get("subjectCode", m.get("subject", ""))).strip_edges().to_upper()
	if mid.is_empty() or subj.is_empty():
		return
	active_matrix_id = mid
	active_matrix_title = str(m.get("titleVi", m.get("title", "Ma trận ôn tập"))).strip_edges()
	active_matrix_subject = subj
	active_matrix_topics.clear()
	active_matrix_topic_titles.clear()
	active_matrix_cell_ids.clear()
	var raw_topics = m.get("topics", m.get("cells", []))
	if raw_topics is Array:
		for item in raw_topics:
			if item is Dictionary:
				var tid: String = str(item.get("topicId", item.get("topic_id", ""))).strip_edges().to_lower()
				if tid.is_empty() or tid == "general":
					continue
				if not active_matrix_topics.has(tid):
					active_matrix_topics.append(tid)
				var tlbl: String = str(item.get("topicTitleVi", item.get("topic_title_vi", ""))).strip_edges()
				if not tlbl.is_empty():
					active_matrix_topic_titles[tid] = tlbl
				var cid: String = str(item.get("cellId", item.get("id", ""))).strip_edges()
				if not cid.is_empty():
					active_matrix_cell_ids[tid] = cid
			elif item is String:
				var tid_s: String = item.strip_edges().to_lower()
				if not tid_s.is_empty() and tid_s != "general" and not active_matrix_topics.has(tid_s):
					active_matrix_topics.append(tid_s)
	if active_matrix_subject == burn_subject and not active_matrix_topics.is_empty():
		deep_focus_topic_id = active_matrix_topics[0]


func resolve_matrix_cell_id_for_topic(subject_code: String, topic_id: String) -> String:
	var clean: String = subject_code.strip_edges().to_upper()
	if active_matrix_id.is_empty() or active_matrix_subject != clean or active_matrix_cell_ids.is_empty():
		return ""
	var t_clean: String = topic_id.strip_edges().to_lower()
	if active_matrix_cell_ids.has(t_clean):
		return str(active_matrix_cell_ids[t_clean])
	for k in active_matrix_cell_ids.keys():
		var ks: String = str(k)
		if not t_clean.is_empty() and (ks in t_clean or t_clean in ks):
			return str(active_matrix_cell_ids[k])
	for tid in active_matrix_topics:
		if active_matrix_cell_ids.has(tid):
			return str(active_matrix_cell_ids[tid])
	return ""


func build_matrix_checkpoint_submit_payload(subject_code: String, topic_id: String, is_ok: bool) -> Dictionary:
	var cid: String = resolve_matrix_cell_id_for_topic(subject_code, topic_id)
	if cid.is_empty():
		return {}
	return {
		"cellId": cid,
		"correctCount": 1 if is_ok else 0,
		"totalCount": 1,
	}


func _post_matrix_armor_hit(subject_code: String, topic_id: String, is_ok: bool) -> void:
	var base: String = resolve_effective_api_base()
	if base.is_empty() or auth_token.is_empty() or _matrix_submit_http == null:
		return
	var payload: Dictionary = build_matrix_checkpoint_submit_payload(subject_code, topic_id, is_ok)
	if payload.is_empty():
		return
	if _matrix_submit_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var url: String = base + "/v1/matrices/" + active_matrix_id + "/checkpoint-submit"
	_matrix_submit_http.request(url, _auth_headers(), HTTPClient.METHOD_POST, JSON.stringify(payload))


func get_active_matrix_id_for_subject(subject_code: String) -> String:
	var clean: String = subject_code.strip_edges().to_upper()
	if not active_matrix_id.is_empty() and active_matrix_subject == clean:
		return active_matrix_id
	return ""


func get_active_matrix_topic_for_subject(subject_code: String) -> String:
	var clean: String = subject_code.strip_edges().to_upper()
	if active_matrix_id.is_empty() or active_matrix_subject != clean or active_matrix_topics.is_empty():
		return ""
	var idx: int = _dyn_exam_serial % active_matrix_topics.size()
	return active_matrix_topics[idx]


func get_active_matrix_badge_for_subject(subject_code: String) -> String:
	var clean: String = subject_code.strip_edges().to_upper()
	if active_matrix_id.is_empty() or active_matrix_subject != clean or active_matrix_title.is_empty():
		return ""
	if active_matrix_title.length() > 30:
		return active_matrix_title.substr(0, 29) + "…"
	return active_matrix_title


func fetch_online_active_matrix(scope_override: String = "personal") -> void:
	var base: String = resolve_effective_api_base()
	if base.is_empty() or auth_token.is_empty() or _matrix_http == null:
		return
	if _matrix_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_matrix_fetch_scope = scope_override if scope_override == "group" else "personal"
	_matrix_http.request(base + "/v1/matrices/vault?scope=" + _matrix_fetch_scope, _auth_headers(), HTTPClient.METHOD_GET)


func _on_matrix_http_completed(_res: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code < 200 or code >= 300:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var items_arr = parsed.get("items", [])
	var picked: Dictionary = {}
	if items_arr is Array:
		var first_active: Dictionary = {}
		for raw_m in items_arr:
			if not (raw_m is Dictionary):
				continue
			if str(raw_m.get("status", "")) != "active":
				continue
			var cells_arr = raw_m.get("cells", [])
			if not (cells_arr is Array) or cells_arr.is_empty():
				continue
			if first_active.is_empty():
				first_active = raw_m
			if str(raw_m.get("subjectCode", "")).to_upper() == burn_subject.to_upper():
				picked = raw_m
				break
		if picked.is_empty() and not first_active.is_empty():
			picked = first_active
	if not picked.is_empty():
		var sorted_cells: Array = []
		var raw_cells: Array = picked.get("cells", [])
		for c in raw_cells:
			if c is Dictionary and bool(c.get("userConfirmed", true)):
				sorted_cells.append(c)
		sorted_cells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ar_a: int = int(a.get("armorRemaining", 0))
			var ar_b: int = int(b.get("armorRemaining", 0))
			if (ar_a > 0) != (ar_b > 0):
				return ar_a > 0
			return ar_a > ar_b
		)
		apply_active_matrix({
			"matrixId": str(picked.get("id", "")),
			"titleVi": str(picked.get("titleVi", "")),
			"subjectCode": str(picked.get("subjectCode", "")),
			"topics": sorted_cells,
		})
		state_updated.emit()
		return
	if _matrix_fetch_scope == "personal":
		fetch_online_active_matrix("group")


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


func _emit_learning_attempt(q_item: Dictionary, is_ok: bool, student_txt: String, correct_txt: String, diag_txt: String, fix_txt: String) -> void:
	total_practiced_in_cafe += 1
	emit_to_host("learningAttempt", {
		"questionId": str(q_item.get("id", "cafe_diag")),
		"subjectCode": str(q_item.get("subject", burn_subject)),
		"gradeBand": grade_level,
		"topicId": str(q_item.get("topic_id", "cafe_topic")),
		"topicTitleVi": str(q_item.get("topic_title", "Chuyên đề THPT")),
		"prompt": str(q_item.get("q", "")),
		"isCorrect": is_ok,
		"studentAnswerText": student_txt,
		"correctAnswerText": correct_txt,
		"detectedMisconceptionVi": diag_txt,
		"stepByStepFixVi": fix_txt,
	})
	_post_matrix_armor_hit(str(q_item.get("subject", burn_subject)), str(q_item.get("topic_id", "cafe_topic")), is_ok)
	state_updated.emit()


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
	_emit_learning_attempt(q_item, is_ok, chosen_txt, correct_txt, diag_txt, fix_txt)
	return {
		"is_correct": is_ok,
		"student_text": chosen_txt,
		"diagnosis_vi": diag_txt,
		"fix_vi": fix_txt,
		"correct_text": correct_txt,
		"score_label": "0,25 / 0,25 điểm (Phần I)" if is_ok else "0,00 / 0,25 điểm (Phần I)",
	}


func evaluate_true_false_4(q_item: Dictionary, choices: Array) -> Dictionary:
	var stmts: Array = q_item.get("statements", [])
	var matched: int = 0
	var wrong_lines: Array[String] = []
	var chosen_parts: Array[String] = []
	var correct_parts: Array[String] = []
	var per_stmt: Array[Dictionary] = []

	for i in range(stmts.size()):
		var s: Dictionary = stmts[i]
		var skey: String = str(s.get("key", ["a", "b", "c", "d"][i]))
		var expect_t: bool = bool(s.get("is_true", false))
		var picked_t: bool = bool(choices[i]) if i < choices.size() and choices[i] != null else false
		var right_i: bool = (i < choices.size() and choices[i] != null and picked_t == expect_t)
		chosen_parts.append("%s) %s" % [skey, "Đúng" if picked_t else "Sai"])
		correct_parts.append("%s) %s" % [skey, "Đúng" if expect_t else "Sai"])
		per_stmt.append({
			"key": skey,
			"picked": picked_t,
			"expected": expect_t,
			"is_right": right_i,
			"why": str(s.get("why", "")),
		})
		if right_i:
			matched += 1
		else:
			wrong_lines.append("• %s" % str(s.get("why", "")))

	var pts_str: String = "0,00"
	if matched == 4:
		pts_str = "1,00"
	elif matched == 3:
		pts_str = "0,50"
	elif matched == 2:
		pts_str = "0,25"
	elif matched == 1:
		pts_str = "0,10"

	var total_n: int = maxi(1, stmts.size())
	var acc_pts: int = int(round(float(matched) * 100.0 / float(total_n)))
	var all_ok: bool = (matched == stmts.size() and stmts.size() > 0)
	var score_lbl: String = "%s / 1,00 điểm (Đúng %d/%d ý)" % [pts_str, matched, stmts.size()]
	var diag_txt: String = "Đúng trọn 4/4 ý (1,00 điểm)!" if all_ok else ("Đạt %s. Các ý cần lưu ý:\n%s" % [score_lbl, "\n".join(wrong_lines)])
	var fix_txt: String = str(q_item.get("fix", ""))
	var correct_txt: String = " · ".join(correct_parts)
	var student_joined: String = " · ".join(chosen_parts)
	_emit_learning_attempt(q_item, all_ok, student_joined, correct_txt, diag_txt, fix_txt)
	return {
		"is_correct": all_ok,
		"matched_count": matched,
		"total_count": stmts.size(),
		"accuracy_pts": acc_pts,
		"per_statement": per_stmt,
		"student_text": student_joined,
		"diagnosis_vi": diag_txt,
		"fix_vi": fix_txt,
		"correct_text": correct_txt,
		"score_label": score_lbl,
	}


func evaluate_short_answer(q_item: Dictionary, raw_text: String) -> Dictionary:
	var norm_user: String = normalize_numeric_answer(raw_text)
	var canonical: String = str(q_item.get("canonical_answer", q_item.get("answer", "")))
	var accepted_arr: Array = q_item.get("accepted_answers", q_item.get("accepted", [canonical]))
	if accepted_arr.is_empty() and not canonical.is_empty():
		accepted_arr = [canonical]
	var is_ok: bool = false
	for acc in accepted_arr:
		var norm_acc: String = normalize_numeric_answer(str(acc))
		if not norm_user.is_empty() and norm_user == norm_acc:
			is_ok = true
			break
		if norm_user.is_valid_float() and norm_acc.is_valid_float():
			if absf(norm_user.to_float() - norm_acc.to_float()) <= 0.001:
				is_ok = true
				break

	var traps: Dictionary = q_item.get("traps", {}) if q_item.get("traps") is Dictionary else {}
	var diag_txt: String = ""
	if is_ok:
		diag_txt = "Chính xác tuyệt đối! Đáp số %s khớp chuẩn Phần III Trả lời ngắn." % canonical
	elif traps.has(raw_text.strip_edges()):
		diag_txt = str(traps[raw_text.strip_edges()])
	elif traps.has(norm_user):
		diag_txt = str(traps[norm_user])
	else:
		diag_txt = "Đáp số '%s' lệch bước biến đổi trung gian hoặc thiếu hệ số/đơn vị chuẩn." % raw_text.strip_edges()

	var fix_txt: String = str(q_item.get("fix", ""))
	_emit_learning_attempt(q_item, is_ok, raw_text.strip_edges(), canonical, diag_txt, fix_txt)
	return {
		"is_correct": is_ok,
		"student_text": raw_text.strip_edges(),
		"diagnosis_vi": diag_txt,
		"fix_vi": fix_txt,
		"correct_text": canonical,
		"score_label": "0,50 / 0,50 điểm (Phần III)" if is_ok else "0,00 / 0,50 điểm (Phần III)",
	}


func _shuffle_mcq_dict(rng: RandomNumberGenerator, opts: Array[String], errs: Array[String], orig_correct: int = 0) -> Dictionary:
	# Chống trùng phương án (VD: hai đáp án cùng bằng "2"): chỉ dịch phương án sai trùng, giữ nguyên đáp án đúng
	var clean_opts: Array[String] = opts.duplicate()
	var seen_opt: Dictionary = {}
	if orig_correct >= 0 and orig_correct < clean_opts.size():
		seen_opt[clean_opts[orig_correct].strip_edges()] = true
	for k in range(clean_opts.size()):
		if k == orig_correct:
			continue
		var cand_s: String = clean_opts[k].strip_edges()
		if seen_opt.has(cand_s):
			if cand_s.is_valid_int():
				var base_n: int = cand_s.to_int()
				var step: int = 2
				while seen_opt.has(str(base_n + step)):
					step += 1
				clean_opts[k] = str(base_n + step)
			elif cand_s.is_valid_float():
				var base_f: float = cand_s.to_float()
				clean_opts[k] = "%.1f" % (base_f + 1.5)
			else:
				clean_opts[k] = cand_s + " (nhầm dấu)"
		seen_opt[clean_opts[k].strip_edges()] = true

	var order: Array[int] = [0, 1, 2, 3]
	for i in range(3, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var new_opts: Array[String] = []
	var new_errs: Array[String] = []
	var new_c: int = 0
	for pos in range(4):
		var oi: int = order[pos]
		new_opts.append(clean_opts[oi])
		new_errs.append(errs[oi])
		if oi == orig_correct:
			new_c = pos
	return {"options": new_opts, "errors": new_errs, "correct": new_c}


func _build_scope_badge_vi(subj_code: String, topic_title_vi: String) -> String:
	var clean_s: String = subj_code.strip_edges().to_upper()
	var short_s: String = "Toán"
	match clean_s:
		"HOA_HOC": short_s = "Hóa"
		"VAT_LY": short_s = "Lí"
		"SINH_HOC": short_s = "Sinh"
		"NGU_VAN": short_s = "Văn"
		"LICH_SU": short_s = "Sử"
		"DIA_LY": short_s = "Địa"
		"TIN_HOC": short_s = "Tin"
		"TIENG_ANH": short_s = "Anh"
		"GDKT_PL": short_s = "GDKT&PL"
		"CONG_NGHE_CN": short_s = "CN Công nghiệp"
		"CONG_NGHE_NN": short_s = "CN Nông nghiệp"
		_: short_s = "Toán"
	var grade_n: String = "10" if grade_level.contains("10") else ("11" if grade_level.contains("11") else "12")
	var clean_t: String = topic_title_vi
	var p_idx: int = clean_t.find("(")
	if p_idx > 0:
		clean_t = clean_t.substr(0, p_idx).strip_edges()
	if clean_t.is_empty():
		clean_t = "Trọng tâm chương trình"
	var clean_chap: String = clean_t.replace("Chương ", "").replace(" - ", " & ").strip_edges()
	return "%s %s • %s" % [short_s, grade_n, clean_chap]


static func _visible_mcq_option_key(raw: String) -> String:
	var text := format_math_chem_vi(raw).strip_edges().to_lower().replace("−", "-")
	var rx := RegEx.new()
	rx.compile("^([+-]?\\s*\\d+(?:[.,]\\d+)?)\\s*([^\\d]*)$")
	var match_result := rx.search(text)
	if match_result != null:
		var number := match_result.get_string(1).replace(" ", "").replace(",", ".")
		var negative := number.begins_with("-")
		number = number.trim_prefix("-").trim_prefix("+")
		var parts := number.split(".", false, 1)
		var whole: String = parts[0]
		while whole.length() > 1 and whole.begins_with("0"):
			whole = whole.substr(1)
		var fraction: String = parts[1] if parts.size() > 1 else ""
		while fraction.ends_with("0"):
			fraction = fraction.substr(0, fraction.length() - 1)
		var canon := whole + ("." + fraction if not fraction.is_empty() else "")
		if negative and canon != "0":
			canon = "-" + canon
		return "number:" + canon + ":" + match_result.get_string(2).replace(" ", "").strip_edges()
	var whitespace := RegEx.new()
	whitespace.compile("\\s+")
	return "text:" + whitespace.sub(text, " ", true)


static func has_safe_mcq_options(question: Dictionary) -> bool:
	if str(question.get("format", "mcq")).to_lower() != "mcq":
		return true
	var options = question.get("options", [])
	if not (options is Array) or options.size() != 4:
		return false
	var seen: Dictionary = {}
	for option in options:
		var display: String = format_math_chem_vi(str(option)).strip_edges()
		if display.is_empty():
			return false
		var key := _visible_mcq_option_key(display)
		if seen.has(key):
			return false
		seen[key] = true
	return true


func get_questions_for_subject(subject_code: String, count: int = 3, exclude_ids: Array = []) -> Array[Dictionary]:
	var clean: String = subject_code.strip_edges().to_upper()
	_dyn_exam_serial += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_usec()) ^ (_dyn_exam_serial * 7919) ^ clean.hash()
	var excl_dict: Dictionary = {}
	for ex_id in exclude_ids:
		excl_dict[str(ex_id)] = true

	if count > 3:
		var batch_out: Array[Dictionary] = []
		var seen_batch_ids: Dictionary = {}
		var seen_stems: Dictionary = {}
		var iter_guard: int = 0
		while batch_out.size() < count and iter_guard < count * 8:
			iter_guard += 1
			var sub_arr: Array[Dictionary] = get_questions_for_subject(clean, 3, exclude_ids)
			for cand in sub_arr:
				if batch_out.size() >= count:
					break
				var cid: String = str(cand.get("id", ""))
				if excl_dict.has(cid) or seen_batch_ids.has(cid):
					cid = "%s_v%d_%d" % [cid, iter_guard, batch_out.size()]
					cand["id"] = cid
				var cstem: String = str(cand.get("q", ""))
				if seen_stems.has(cstem) and str(cand.get("format", "")) == "mcq":
					var tag_i: int = batch_out.size() + iter_guard * 3
					if clean == "HOA_HOC":
						var mol_c: float = [0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5][rng.randi_range(0, 6)]
						var m_in_c: float = snappedf(mol_c * 88.0, 0.1)
						var m_salt_c: float = snappedf(mol_c * 82.0, 0.1)
						var sh_c: Dictionary = _shuffle_mcq_dict(rng, ["%.1f gam" % m_salt_c, "%.1f gam" % (m_in_c + mol_c * 40.0), "%.1f gam" % (m_salt_c * 0.5), "%.1f gam" % (mol_c * 60.0)], ["Đúng: n_ester = %.2f mol => m_CH3COONa = %.1f gam." % [mol_c, m_salt_c], "Sai: Cộng thẳng NaOH mà quên ancol bay hơi!", "Sai: Chia đôi số mol phản ứng 1:1!", "Sai: Nhầm M(CH3COOH) = 60!"])
						cand = {
							"id": "dyn_hoa_est_%d_%d" % [_dyn_exam_serial, tag_i],
							"subject": "HOA_HOC",
							"grade": grade_level,
							"exam_part": 1,
							"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (Ester - Xà phòng hóa)",
							"format": "mcq",
							"topic_id": "ester_lipid_12",
							"topic_title": "Ester - Xà phòng hóa",
							"source_label": "Bộ đề Hóa 12",
							"scope_badge": _build_scope_badge_vi("HOA_HOC", "Ester - Xà phòng hóa"),
							"q": "Đun nóng hoàn toàn %.1f gam ethyl acetate (CH₃COOC₂H₅, M = 88) với NaOH vừa đủ. Cô cạn thu được bao nhiêu gam muối CH₃COONa (M = 82)?" % m_in_c,
							"options": sh_c["options"],
							"correct": sh_c["correct"],
							"errors": sh_c["errors"],
							"fix": "n = %.1f / 88 = %.2f mol => m(CH₃COONa) = %.2f × 82 = %.1f gam." % [m_in_c, mol_c, mol_c, m_salt_c],
						}
					elif clean == "VAT_LY":
						var p_i: float = [1.2, 1.5, 2.0, 2.5, 3.0][rng.randi_range(0, 4)]
						var t_k1: int = [300, 320, 350, 400][rng.randi_range(0, 3)]
						var sh_p: Dictionary = _shuffle_mcq_dict(rng, ["%.2f atm" % (p_i * 2.0), "%.2f atm" % p_i, "%.2f atm" % (p_i * 0.5), "%.2f atm" % (p_i * 3.0)], ["Đúng: Đẳng tích p₂ = p₁·(T₂/T₁) = %.2f atm." % (p_i * 2.0), "Sai: Quên thay đổi nhiệt độ Kelvin!", "Sai: Chia đôi áp suất!", "Sai: Nhầm tỉ lệ 3 lần!"])
						cand = {
							"id": "dyn_ly_gas_%d_%d" % [_dyn_exam_serial, tag_i],
							"subject": "VAT_LY",
							"grade": grade_level,
							"exam_part": 1,
							"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (Khí lý tưởng)",
							"format": "mcq",
							"topic_id": "khi_ly_tuong",
							"topic_title": "Khí lý tưởng",
							"source_label": "Bộ đề Vật lí 12",
							"scope_badge": _build_scope_badge_vi("VAT_LY", "Khí lý tưởng"),
							"q": "Bình kín đẳng tích chứa khí lý tưởng ở %d°C, áp suất %.1f atm. Khi tăng nhiệt độ lên %d°C thì áp suất khí bằng:" % [t_k1 - 273, p_i, t_k1 * 2 - 273],
							"options": sh_p["options"],
							"correct": sh_p["correct"],
							"errors": sh_p["errors"],
							"fix": "Đổi sang Kelvin T₁ = %d K, T₂ = %d K => p₂ = 2·p₁ = %.2f atm." % [t_k1, t_k1 * 2, p_i * 2.0],
						}
					else:
						var p0_g: int = rng.randi_range(120, 480)
						var r_g: int = [5, 8, 10, 12][rng.randi_range(0, 3)]
						var ok_g: float = snappedf(float(p0_g) * pow(1.0 + float(r_g) / 100.0, 2.0), 0.1)
						var sh_g: Dictionary = _shuffle_mcq_dict(rng, ["%.1f" % ok_g, "%.1f" % (float(p0_g) * (1.0 + float(r_g) * 0.02)), "%.1f" % (ok_g + 12.5), "%.1f" % (float(p0_g) * 1.05)], ["Đúng: Áp dụng lũy thừa qua 2 chu kỳ = %.1f." % ok_g, "Sai: Cộng tuyến tính thay vì lũy thừa!", "Sai: Cộng sai hệ số biên!", "Sai: Chỉ tính 1 chu kỳ!"])
						cand = {
							"id": "dyn_%s_var_%d_%d" % [clean.to_lower(), _dyn_exam_serial, tag_i],
							"subject": clean,
							"grade": grade_level,
							"exam_part": 1,
							"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (Tổng hợp %s)" % subject_label_vi(clean),
							"format": "mcq",
							"topic_id": "tong_hop_nang_cao",
							"topic_title": "Trọng tâm %s GDPT 2018" % subject_label_vi(clean),
							"source_label": "Bộ đề %s" % subject_label_vi(clean),
							"scope_badge": _build_scope_badge_vi(clean, "Trọng tâm %s GDPT 2018" % subject_label_vi(clean)),
							"q": "[%s · Mẫu #%d] Giá trị chuẩn ban đầu đạt %d đơn vị, tốc độ biến đổi gộp +%d%%/chu kỳ. Sau 2 chu kỳ đạt mức:" % [subject_label_vi(clean), tag_i, p0_g, r_g],
							"options": sh_g["options"],
							"correct": sh_g["correct"],
							"errors": sh_g["errors"],
							"fix": "%d × (1 + %d%%)² = %.1f." % [p0_g, r_g, ok_g],
						}
					cid = str(cand.get("id", ""))
					cstem = str(cand.get("q", ""))
				if not seen_stems.has(cstem) and not excl_dict.has(cid):
					if str(cand.get("scope_badge", "")).is_empty():
						cand["scope_badge"] = _build_scope_badge_vi(clean, str(cand.get("topic_title", "")))
					if str(cand.get("knowledge_kind", "")).is_empty():
						var ckk: String = infer_knowledge_kind(cand)
						cand["knowledge_kind"] = ckk
						cand["knowledge_kind_label"] = knowledge_kind_label_vi(ckk)
					seen_batch_ids[cid] = true
					seen_stems[cstem] = true
					batch_out.append(cand)
		if not batch_out.is_empty():
			return batch_out

	# 1. Môn TOÁN: Bộ Sinh Đề Đa Chuyên Đề Động dựa trên Khuôn Mẫu VNHSGE (2.550 mẫu Toán) — xóa bỏ khóa cứng ở mỗi Vectơ Oxyz!
	if clean == "TOAN":
		var bp_src: String = "Bộ đề Toán THPT"
		var topics_order: Array[String] = [
			"nguyen_ham_tich_phan",
			"khao_sat_ham_so",
			"xac_suat_co_dieu_kien",
			"mau_so_lieu_ghep_nhom",
			"vecto_khong_gian_oxyz",
		]
		var chosen_t: String = deep_focus_topic_id if (current_zone == "solo-study-room" and solo_study_mode == "deep_work" and topics_order.has(deep_focus_topic_id)) else topics_order[(_dyn_exam_serial - 1) % topics_order.size()]
		var matrix_t_hint: String = get_active_matrix_topic_for_subject(clean)
		if not matrix_t_hint.is_empty():
			for cand_t in topics_order:
				if cand_t == matrix_t_hint or cand_t in matrix_t_hint or matrix_t_hint in cand_t:
					chosen_t = cand_t
					break
		var mode_tag: String = "Chuyên sâu 8,0–9,5đ" if (current_zone == "solo-study-room" and solo_study_mode == "deep_work") else "Ôn đa chương"

		var p1: Dictionary = {}
		if chosen_t == "nguyen_ham_tich_phan":
			var a_c: int = [3, 6, 9, 12][rng.randi_range(0, 3)]
			var b_c: int = [2, 4, 6, 8][rng.randi_range(0, 3)]
			var f0: int = rng.randi_range(1, 7)
			var xe: int = rng.randi_range(1, 3)
			var ans: int = int(a_c / 3) * (xe * xe * xe) - int(b_c / 2) * (xe * xe) + f0
			var sh: Dictionary = _shuffle_mcq_dict(
				rng,
				[str(ans), str(a_c * xe * xe * xe - b_c * xe * xe + f0), str(int(a_c / 3) * xe * xe * xe + int(b_c / 2) * xe * xe + f0), str(ans - f0)],
				[
					"PHÁT HIỆN ĐÚNG: F(x) = %dx³ - %sx² + %d => F(%d) = %d." % [int(a_c / 3), ("" if int(b_c / 2) == 1 else str(int(b_c / 2))), f0, xe, ans],
					"PHÁT HIỆN CHỖ NHẦM: Quên chia số mũ mới khi lấy nguyên hàm của x² và x!",
					"PHÁT HIỆN CHỖ NHẦM: Đổi nhầm dấu trừ thành dấu cộng ở hạng tử bậc hai!",
					"PHÁT HIỆN CHỖ NHẦM: Bỏ quên hằng số tích phân C = F(0) = %d!" % f0,
				]
			)
			p1 = {
				"id": "dyn_toan_int_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 1,
				"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (%s · Nguyên hàm)" % mode_tag,
				"format": "mcq",
				"topic_id": "nguyen_ham_tich_phan",
				"topic_title": "Nguyên hàm – Tích phân & Giá trị biên (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Biết F(x) là một nguyên hàm của hàm số f(x) = %dx² - %dx trên R thỏa mãn F(0) = %d. Giá trị của F(%d) bằng:" % [a_c, b_c, f0, xe],
				"options": sh["options"],
				"correct": sh["correct"],
				"errors": sh["errors"],
				"fix": "Bước 1: F(x) = %dx³ - %dx² + C. Bước 2: F(0) = %d => C = %d => F(%d) = %d." % [int(a_c / 3), int(b_c / 2), f0, f0, xe, ans],
			}
		elif chosen_t == "khao_sat_ham_so":
			if (_dyn_exam_serial % 2) == 0:
				var ac_r: int = rng.randi_range(2, 4)
				var cc_r: int = rng.randi_range(1, 3)
				var bc_r: int = -(ac_r * cc_r - 1)
				var sh_r: Dictionary = _shuffle_mcq_dict(
					rng,
					["I(%d; %d)" % [cc_r, ac_r], "I(%d; %d)" % [ac_r, cc_r], "I(%d; %d)" % [-cc_r, ac_r], "I(%d; %d)" % [cc_r, -ac_r]],
					[
						"PHÁT HIỆN ĐÚNG: TCĐ x = %d, TCN y = %d => I(%d; %d)." % [cc_r, ac_r, cc_r, ac_r],
						"PHÁT HIỆN CHỖ NHẦM: Đảo ngược hoành độ và tung độ của giao điểm tiệm cận!",
						"PHÁT HIỆN CHỖ NHẦM: Đổi sai dấu nghiệm mẫu số khi tìm TCĐ!",
						"PHÁT HIỆN CHỖ NHẦM: Đổi sai dấu tiệm cận ngang y = a/c!",
					]
				)
				p1 = {
					"id": "dyn_toan_rat_%d" % _dyn_exam_serial,
					"subject": "TOAN",
					"grade": grade_level,
					"exam_part": 1,
					"difficulty_tier": 2,
					"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (%s · Đồ thị phân thức)" % mode_tag,
					"format": "mcq",
					"topic_id": "khao_sat_ham_so",
					"topic_title": "Đồ thị hàm phân thức & Tiệm cận (%s)" % bp_src,
					"source_label": bp_src,
					"q": "Cho hàm số y = (%dx %s %d) / (x − %d) có đồ thị như hình trên. Giao điểm I của hai đường tiệm cận là:" % [ac_r, "+" if bc_r >= 0 else "−", abs(bc_r), cc_r],
					"options": sh_r["options"],
					"correct": sh_r["correct"],
					"errors": sh_r["errors"],
					"fix": "TCĐ là x = %d (nghiệm mẫu), TCN là y = %d (tỉ số hệ số x) => I(%d; %d)." % [cc_r, ac_r, cc_r, ac_r],
					"diagram_spec": {
						"kind": "function_graph",
						"titleVi": "y = (%dx %s %d) / (x − %d)" % [ac_r, "+" if bc_r >= 0 else "−", abs(bc_r), cc_r],
						"params": {"graphType": "rational", "a": float(ac_r), "b": float(bc_r), "c": 1.0, "d": float(-cc_r), "xAsym": float(cc_r), "yAsym": float(ac_r)},
					},
				}
			else:
				var mr: int = rng.randi_range(2, 5)
				var cv: int = rng.randi_range(1, 6)
				var x_ct: int = 2 * mr
				var y_ct: int = (x_ct * x_ct * x_ct) - 3 * mr * (x_ct * x_ct) + cv
				var sh2: Dictionary = _shuffle_mcq_dict(
					rng,
					[str(y_ct), str(cv), str(x_ct), str(-y_ct)],
					[
						"PHÁT HIỆN ĐÚNG: y' = 3x² - %dx = 0 => x_CT = %d => y_CT = %d." % [6 * mr, x_ct, y_ct],
						"PHÁT HIỆN CHỖ NHẦM: Nhầm giá trị CỰC ĐẠI y(0) = %d thành giá trị cực tiểu!" % cv,
						"PHÁT HIỆN CHỖ NHẦM: Nhầm ĐIỂM cực tiểu x = %d với GIÁ TRỊ cực tiểu y_CT = %d!" % [x_ct, y_ct],
						"PHÁT HIỆN CHỖ NHẦM: Đổi sai dấu khi thay x_CT vào hàm bậc ba!",
					]
				)
				p1 = {
					"id": "dyn_toan_ks_%d" % _dyn_exam_serial,
					"subject": "TOAN",
					"grade": grade_level,
					"exam_part": 1,
					"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (%s · Bảng biến thiên)" % mode_tag,
					"format": "mcq",
					"topic_id": "khao_sat_ham_so",
					"topic_title": "Ứng dụng đạo hàm & Cực trị hàm số (%s)" % bp_src,
					"source_label": bp_src,
					"q": "Dựa vào bảng biến thiên của hàm số y = x³ − %dx² + %d, giá trị cực tiểu y_CT bằng:" % [3 * mr, cv],
					"options": sh2["options"],
					"correct": sh2["correct"],
					"errors": sh2["errors"],
					"fix": "Giải y' = 3x² - %dx = 0 => x = 0 (CĐ), x = %d (CT) => y_CT = y(%d) = %d." % [6 * mr, x_ct, x_ct, y_ct],
					"diagram_spec": {
						"kind": "variation_table",
						"titleVi": "Bảng biến thiên y = x³ − %dx² + %d" % [3 * mr, cv],
						"params": {"aSign": 1, "x1": "0", "x2": str(x_ct), "y1": str(cv), "y2": str(y_ct)},
					},
				}
		elif chosen_t == "xac_suat_co_dieu_kien":
			var pm1: int = [60, 70, 80][rng.randi_range(0, 2)]
			var pm2: int = 100 - pm1
			var d1: int = rng.randi_range(2, 4)
			var d2: int = rng.randi_range(5, 8)
			var p_tot: float = float(pm1 * d1 + pm2 * d2) / 10000.0
			var sh3: Dictionary = _shuffle_mcq_dict(
				rng,
				["%.4f" % p_tot, "%.4f" % (float(d1 + d2) / 100.0), "%.4f" % (float(pm1 * d1) / 10000.0), "%.4f" % (float(d1 + d2) / 200.0)],
				[
					"PHÁT HIỆN ĐÚNG: P(B) = %d%%·%d%% + %d%%·%d%% = %.4f." % [pm1, d1, pm2, d2, p_tot],
					"PHÁT HIỆN CHỖ NHẦM: Cộng trực tiếp 2 tỷ lệ phế phẩm mà quên nhân trọng số sản lượng!",
					"PHÁT HIỆN CHỖ NHẦM: Chỉ tính nhánh dây chuyền I mà bỏ sót dây chuyền II!",
					"PHÁT HIỆN CHỖ NHẦM: Lấy trung bình cộng giản đơn khi 2 dây chuyền khác tỷ trọng!",
				]
			)
			p1 = {
				"id": "dyn_toan_xs_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 1,
				"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (%s · Xác suất toàn phần)" % mode_tag,
				"format": "mcq",
				"topic_id": "xac_suat_co_dieu_kien",
				"topic_title": "Xác suất có điều kiện & Công thức Bayes (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Nhà máy có 2 dây chuyền: dây chuyền I chiếm %d%% sản lượng (lỗi %d%%), dây chuyền II chiếm %d%% sản lượng (lỗi %d%%). Chọn ngẫu nhiên 1 sản phẩm, xác suất gặp sản phẩm lỗi là:" % [pm1, d1, pm2, d2],
				"options": sh3["options"],
				"correct": sh3["correct"],
				"errors": sh3["errors"],
				"fix": "Áp dụng xác suất toàn phần: P(B) = P(A1)P(B|A1) + P(A2)P(B|A2) = %.4f." % p_tot,
			}
		elif chosen_t == "mau_so_lieu_ghep_nhom":
			if (_dyn_exam_serial % 2) == 0:
				var labels_tk: Array[String] = ["[0;20)", "[20;40)", "[40;60)", "[60;80)"]
				var freqs: Array[int] = [rng.randi_range(4, 9), rng.randi_range(12, 18), rng.randi_range(7, 11), rng.randi_range(2, 6)]
				var mode_i: int = 1
				var bars_tk: Array[Dictionary] = []
				for bi in range(4):
					bars_tk.append({"label": labels_tk[bi], "value": freqs[bi]})
				var sh_tk: Dictionary = _shuffle_mcq_dict(
					rng,
					[labels_tk[mode_i] + " phút", labels_tk[0] + " phút", labels_tk[2] + " phút", labels_tk[3] + " phút"],
					[
						"PHÁT HIỆN ĐÚNG: Nhóm %s có tần số lớn nhất (%d học sinh)." % [labels_tk[mode_i], freqs[mode_i]],
						"PHÁT HIỆN CHỖ NHẦM: Nhóm %s chỉ có %d học sinh." % [labels_tk[0], freqs[0]],
						"PHÁT HIỆN CHỖ NHẦM: Nhóm %s chỉ có %d học sinh." % [labels_tk[2], freqs[2]],
						"PHÁT HIỆN CHỖ NHẦM: Nhóm %s có tần số thấp nhất (%d học sinh)." % [labels_tk[3], freqs[3]],
					]
				)
				p1 = {
					"id": "dyn_toan_tk_bar_%d" % _dyn_exam_serial,
					"subject": "TOAN",
					"grade": grade_level,
					"exam_part": 1,
					"difficulty_tier": 1,
					"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (%s · Biểu đồ tần số)" % mode_tag,
					"format": "mcq",
					"topic_id": "mau_so_lieu_ghep_nhom",
					"topic_title": "Đọc biểu đồ tần số ghép nhóm (%s)" % bp_src,
					"source_label": bp_src,
					"q": "Biểu đồ trên thống kê thời gian tự học (phút) mỗi tối của một lớp THPT. Nhóm chứa mốt (có tần số lớn nhất) là:",
					"options": sh_tk["options"],
					"correct": sh_tk["correct"],
					"errors": sh_tk["errors"],
					"fix": "Nhóm chứa mốt là nhóm có cột cao nhất: %s phút với %d học sinh." % [labels_tk[mode_i], freqs[mode_i]],
					"diagram_spec": {
						"kind": "bar_chart",
						"titleVi": "Tần số thời gian tự học (phút) — Số học sinh theo nhóm",
						"params": {"bars": bars_tk},
					},
				}
			else:
				# Bảng tần số ghép nhóm THẬT (n = 40, h = 20) — bắt buộc nội suy Q₁, Q₃ rồi mới tính ΔQ = Q₃ − Q₁!
				var stat_presets := [
					{"f": [6, 10, 16, 8], "q1": 28.0, "q3": 57.5, "dq": 29.5},
					{"f": [5, 10, 20, 5], "q1": 30.0, "q3": 55.0, "dq": 25.0},
					{"f": [4, 12, 16, 8], "q1": 30.0, "q3": 57.5, "dq": 27.5},
				]
				var stp: Dictionary = stat_presets[rng.randi_range(0, stat_presets.size() - 1)]
				var fa: Array = stp["f"]
				var q1_f: float = float(stp["q1"])
				var q3_f: float = float(stp["q3"])
				var dq_f: float = float(stp["dq"])
				var fmt_vn := func(v: float) -> String:
					return ("%d" % int(round(v))) if absf(v - round(v)) < 0.01 else ("%.1f" % v).replace(".", ",")
				var dq_s: String = str(fmt_vn.call(dq_f))
				var q1_s: String = str(fmt_vn.call(q1_f))
				var q3_s: String = str(fmt_vn.call(q3_f))
				var bars_q: Array[Dictionary] = [
					{"label": "[0;20)", "value": int(fa[0])},
					{"label": "[20;40)", "value": int(fa[1])},
					{"label": "[40;60)", "value": int(fa[2])},
					{"label": "[60;80)", "value": int(fa[3])},
				]
				var sh4: Dictionary = _shuffle_mcq_dict(
					rng,
					["%s phút" % dq_s, "%s phút" % str(fmt_vn.call(q3_f + q1_f)), "%s phút" % q3_s, "%s phút" % q1_s],
					[
						"PHÁT HIỆN ĐÚNG: Q₁ = 20 + ((10−%d)/%d)×20 = %s; Q₃ = 40 + ((30−%d)/%d)×20 = %s => ΔQ = %s phút." % [int(fa[0]), int(fa[1]), q1_s, int(fa[0]) + int(fa[1]), int(fa[2]), q3_s, dq_s],
						"PHÁT HIỆN CHỖ NHẦM: Cộng Q₃ + Q₁ thay vì lấy hiệu Q₃ − Q₁!",
						"PHÁT HIỆN CHỖ NHẦM: Dừng ở giá trị tứ phân vị thứ ba Q₃ mà quên trừ Q₁!",
						"PHÁT HIỆN CHỖ NHẦM: Nhầm Q₁ là khoảng tứ phân vị ΔQ!",
					]
				)
				p1 = {
					"id": "dyn_toan_tk_%d" % _dyn_exam_serial,
					"subject": "TOAN",
					"grade": grade_level,
					"exam_part": 1,
					"difficulty_tier": 3,
					"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (%s · Nội suy tứ phân vị)" % mode_tag,
					"format": "mcq",
					"topic_id": "mau_so_lieu_ghep_nhom",
					"topic_title": "Nội suy Q₁, Q₃ & Khoảng tứ phân vị ΔQ (%s)" % bp_src,
					"source_label": bp_src,
					"q": "Khảo sát thời gian tự học (phút) của 40 học sinh: [0;20): %d em; [20;40): %d em; [40;60): %d em; [60;80): %d em (biểu đồ trên). Khoảng tứ phân vị ΔQ của mẫu số liệu ghép nhóm bằng:" % [int(fa[0]), int(fa[1]), int(fa[2]), int(fa[3])],
					"options": sh4["options"],
					"correct": sh4["correct"],
					"errors": sh4["errors"],
					"fix": "n = 40 ⇒ n/4 = 10 thuộc [20;40): Q₁ = %s phút; 3n/4 = 30 thuộc [40;60): Q₃ = %s phút ⇒ ΔQ = Q₃ − Q₁ = %s phút." % [q1_s, q3_s, dq_s],
					"diagram_spec": {
						"kind": "bar_chart",
						"titleVi": "Tần số thời gian tự học (phút) — n = 40 học sinh",
						"params": {"bars": bars_q},
					},
				}
		else:
			var nx: int = rng.randi_range(1, 3)
			var ny: int = rng.randi_range(1, 3)
			var nz: int = rng.randi_range(1, 3)
			var mx: int = rng.randi_range(1, 4)
			var my: int = rng.randi_range(1, 3)
			var mz: int = rng.randi_range(1, 4)
			var d_abs: int = nx * mx + ny * my + nz * mz
			var sh5: Dictionary = _shuffle_mcq_dict(
				rng,
				[
					"%dx + %dy + %dz - %d = 0" % [nx, ny, nz, d_abs],
					"%dx + %dy + %dz + %d = 0" % [nx, ny, nz, d_abs],
					"%dx + %dy + %dz - %d = 0" % [mx, my, mz, d_abs],
					"%dx + %dy - %dz - %d = 0" % [nx, ny, nz, d_abs],
				],
				[
					"PHÁT HIỆN ĐÚNG: %d(x - %d) + %d(y - %d) + %d(z - %d) = 0 <=> %dx + %dy + %dz - %d = 0." % [nx, mx, ny, my, nz, mz, nx, ny, nz, d_abs],
					"PHÁT HIỆN CHỖ NHẦM: Ngược dấu hằng số tự do D khi khai triển mặt phẳng!",
					"PHÁT HIỆN CHỖ NHẦM: Gắn nhầm tọa độ điểm M làm vectơ pháp tuyến!",
					"PHÁT HIỆN CHỖ NHẦM: Đổi sai dấu thành phần cao độ z!",
				]
			)
			p1 = {
				"id": "dyn_toan_mp_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 1,
				"part_label": "PHẦN I — TRẮC NGHIỆM 4 PHƯƠNG ÁN (%s · Mặt phẳng Oxyz)" % mode_tag,
				"format": "mcq",
				"topic_id": "vecto_khong_gian_oxyz",
				"topic_title": "Phương trình Mặt phẳng Oxyz (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Trong không gian Oxyz, phương trình mặt phẳng đi qua M(%d; %d; %d) và có vectơ pháp tuyến n⃗ = (%d; %d; %d) là:" % [mx, my, mz, nx, ny, nz],
				"options": sh5["options"],
				"correct": sh5["correct"],
				"errors": sh5["errors"],
				"fix": "Áp dụng A(x - x0) + B(y - y0) + C(z - z0) = 0 => %dx + %dy + %dz - %d = 0." % [nx, ny, nz, d_abs],
				"diagram_spec": {
					"kind": "oxyz_axes",
					"titleVi": "Hệ trục Oxyz với điểm M(%d; %d; %d)" % [mx, my, mz],
					"params": {"points": [{"x": float(mx), "y": float(my), "z": float(mz), "label": "M(%d;%d;%d)" % [mx, my, mz]}]},
				},
			}

		var p2: Dictionary = {}
		var p2_kind: int = _dyn_exam_serial % 3
		if p2_kind == 0:
			var q_opt: int = rng.randi_range(2, 5) * 10
			var p_max: int = q_opt * q_opt - 100
			var p_10: int = -100 + 20 * q_opt - 100
			p2 = {
				"id": "dyn_toan_tf_opt_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 2,
				"part_label": "PHẦN II — TRẮC NGHIỆM ĐÚNG / SAI (4 MỆNH ĐỀ · Tối ưu đạo hàm)",
				"format": "true_false_4",
				"topic_id": "khao_sat_ham_so",
				"topic_title": "Ứng dụng đạo hàm tối ưu lợi nhuận (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Xưởng chế tạo thiết bị có hàm lợi nhuận ròng P(x) = -x² + %dx - 100 (triệu đồng) với x thuộc [1; 80] là số lô sản xuất. Xét 4 mệnh đề:" % (2 * q_opt),
				"statements": [
					{"key": "a", "text": "Đạo hàm lợi nhuận biên theo sản lượng là P'(x) = -2x + %d." % (2 * q_opt), "is_true": true, "why": "a) Đúng: P'(x) = -2x + %d." % (2 * q_opt)},
					{"key": "b", "text": "Khi sản xuất x = 10 lô thì lợi nhuận ròng đạt %d triệu đồng." % (p_10 + 40), "is_true": false, "why": "b) Sai: P(10) = %d triệu đồng!" % p_10},
					{"key": "c", "text": "Lợi nhuận của xưởng đạt cực đại khi sản xuất đúng %d lô." % q_opt, "is_true": true, "why": "c) Đúng: P'(x) = 0 <=> x = %d." % q_opt},
					{"key": "d", "text": "Lợi nhuận ròng tối đa đạt được là %d triệu đồng." % (q_opt * q_opt), "is_true": false, "why": "d) Sai: Quên trừ chi phí cố định 100 => P_max = %d triệu đồng!" % p_max},
				],
				"fix": "P'(x) = -2x + %d = 0 <=> x = %d => P_max = P(%d) = %d triệu đồng." % [2 * q_opt, q_opt, q_opt, p_max],
			}
		elif p2_kind == 1:
			p2 = {
				"id": "dyn_toan_tf_cubic_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 2,
				"part_label": "PHẦN II — TRẮC NGHIỆM ĐÚNG / SAI (4 MỆNH ĐỀ · Bảng biến thiên)",
				"format": "true_false_4",
				"topic_id": "khao_sat_ham_so",
				"topic_title": "Đọc bảng biến thiên hàm bậc ba (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Cho hàm số y = x³ − 3x có bảng biến thiên như hình trên. Xét tính đúng/sai của 4 mệnh đề:",
				"statements": [
					{"key": "a", "text": "Hàm số đồng biến trên khoảng (−1; 1).", "is_true": false, "why": "a) Sai: y' = 3x² − 3 < 0 trên (−1; 1) nên hàm nghịch biến."},
					{"key": "b", "text": "Hàm số đạt cực đại tại x = −1 với giá trị cực đại y_CĐ = 2.", "is_true": true, "why": "b) Đúng: y(−1) = −1 + 3 = 2."},
					{"key": "c", "text": "Hàm số đạt cực tiểu tại x = 1 với giá trị cực tiểu y_CT = −2.", "is_true": true, "why": "c) Đúng: y(1) = 1 − 3 = −2."},
					{"key": "d", "text": "Phương trình y = 3 có đúng 3 nghiệm thực phân biệt.", "is_true": false, "why": "d) Sai: 3 > y_CĐ = 2 nên chỉ cắt đồ thị tại 1 điểm (1 nghiệm)."},
				],
				"fix": "Từ BBT: hàm tăng trên (−∞;−1) và (1;+∞), giảm trên (−1;1), y_CĐ = 2, y_CT = −2.",
				"diagram_spec": {
					"kind": "variation_table",
					"titleVi": "Bảng biến thiên hàm số y = x³ − 3x",
					"params": {"aSign": 1, "x1": "−1", "x2": "1", "y1": "2", "y2": "−2"},
				},
			}
		else:
			var ax: int = rng.randi_range(1, 3)
			var by: int = rng.randi_range(1, 3)
			var cz: int = rng.randi_range(1, 3)
			p2 = {
				"id": "dyn_toan_tf_oxyz_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 2,
				"part_label": "PHẦN II — TRẮC NGHIỆM ĐÚNG / SAI (4 MỆNH ĐỀ · Không gian Oxyz)",
				"format": "true_false_4",
				"topic_id": "vecto_khong_gian_oxyz",
				"topic_title": "Tọa độ điểm & Mặt cầu Oxyz (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Trong không gian Oxyz, cho điểm M(%d; %d; %d). Xét 4 mệnh đề sau:" % [ax, by, cz],
				"statements": [
					{"key": "a", "text": "Hình chiếu vuông góc của M lên mặt phẳng (Oxy) là H(%d; %d; 0)." % [ax, by], "is_true": true, "why": "a) Đúng: chiếu lên (Oxy) giữ x, y và đặt z = 0."},
					{"key": "b", "text": "Khoảng cách từ M đến trục Oz là %d." % cz, "is_true": false, "why": "b) Sai: d(M, Oz) = √(x² + y²) chứ không phải |z|."},
					{"key": "c", "text": "Điểm đối xứng của M qua gốc tọa độ O là M'(−%d; −%d; −%d)." % [ax, by, cz], "is_true": true, "why": "c) Đúng: đổi dấu cả ba tọa độ."},
					{"key": "d", "text": "Vectơ OM⃗ có bình phương độ dài bằng %d." % (ax * ax + by * by + cz * cz), "is_true": true, "why": "d) Đúng: |OM⃗|² = %d² + %d² + %d² = %d." % [ax, by, cz, ax * ax + by * by + cz * cz]},
				],
				"fix": "Ghi nhớ: chiếu (Oxy) đặt z = 0; đối xứng qua O đổi dấu cả 3 tọa độ; |OM⃗|² = x² + y² + z².",
				"diagram_spec": {
					"kind": "oxyz_axes",
					"titleVi": "Điểm M(%d; %d; %d) trong không gian Oxyz" % [ax, by, cz],
					"params": {"points": [{"x": float(ax), "y": float(by), "z": float(cz), "label": "M(%d;%d;%d)" % [ax, by, cz]}]},
				},
			}

		var p3: Dictionary = {}
		var p3_kind: int = _dyn_exam_serial % 3
		if p3_kind == 0:
			var v0: int = [12, 16, 20, 24][rng.randi_range(0, 3)]
			var dec: int = 2 if rng.randi_range(0, 1) == 0 else 4
			var t_st: int = int(v0 / dec)
			var dist: int = v0 * t_st - int((dec * t_st * t_st) / 2)
			p3 = {
				"id": "dyn_toan_sa_vel_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 3,
				"part_label": "PHẦN III — TRẢ LỜI NGẮN (Ứng dụng tích phân quãng đường)",
				"format": "short_answer",
				"topic_id": "nguyen_ham_tich_phan",
				"topic_title": "Tích phân chuyển động chậm dần (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Một ô tô điện đang chạy với vận tốc %d m/s thì hãm phanh chậm dần theo hàm vận tốc v(t) = %d - %dt (m/s). Từ lúc đạp phanh đến khi dừng hẳn, xe đi thêm bao nhiêu mét?" % [v0, v0, dec],
				"answer": str(dist),
				"accepted": [str(dist), "%d,0" % dist, "%d.0" % dist],
				"unit_hint": "Điền số nguyên theo đơn vị mét (tối đa 4 ký tự):",
				"traps": {
					str(v0 * t_st): "Lỗi quên trừ phần giảm tốc (1/2)at² khi tính tích phân quãng đường!",
				},
				"fix": "Xe dừng khi v(t) = 0 <=> t = %d s => Quãng đường s = ∫(%d - %dt)dt từ 0 đến %d = %d m." % [t_st, v0, dec, t_st, dist],
			}
		elif p3_kind == 1:
			var b_half: int = [3, 6][rng.randi_range(0, 1)]
			var hp_m: int = 3 if b_half == 3 else 4
			var area_p: int = int((4 * b_half * hp_m) / 3)
			p3 = {
				"id": "dyn_toan_sa_arch_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 3,
				"part_label": "PHẦN III — TRẢ LỜI NGẮN (Diện tích cổng vòm parabol)",
				"format": "short_answer",
				"topic_id": "ung_dung_tich_phan",
				"topic_title": "Tích phân diện tích cổng vòm parabol (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Cổng vòm trang trí dạng parabol (như hình trên) có bề rộng chân cổng %d m và chiều cao đỉnh vòm %d m. Diện tích phần cửa vòm bên dưới bằng bao nhiêu m²?" % [2 * b_half, hp_m],
				"answer": str(area_p),
				"accepted": [str(area_p), "%d,0" % area_p, "%d.0" % area_p],
				"unit_hint": "Điền số nguyên theo đơn vị m²:",
				"traps": {
					str(2 * b_half * hp_m): "Lỗi tính nhầm cả hình chữ nhật bao ngoài mà quên hệ số 2/3 của parabol!",
				},
				"fix": "Diện tích hình parabol = (2/3) × bề rộng × chiều cao = (2/3) × %d × %d = %d m²." % [2 * b_half, hp_m, area_p],
				"diagram_spec": {
					"kind": "shaded_region",
					"titleVi": "Cổng vòm parabol rộng %dm, cao %dm" % [2 * b_half, hp_m],
					"params": {"shape": "wall_semicircle_parabola", "width": float(2 * b_half), "height": float(hp_m), "halfSpan": float(b_half), "parabolaHeight": float(hp_m)},
				},
			}
		else:
			var triples := [[1, 2, 2, 3], [2, 3, 6, 7], [2, 4, 4, 6]]
			var tp: Array = triples[rng.randi_range(0, triples.size() - 1)]
			p3 = {
				"id": "dyn_toan_sa_dist_%d" % _dyn_exam_serial,
				"subject": "TOAN",
				"grade": grade_level,
				"exam_part": 3,
				"part_label": "PHẦN III — TRẢ LỜI NGẮN (Khoảng cách trong không gian Oxyz)",
				"format": "short_answer",
				"topic_id": "vecto_khong_gian_oxyz",
				"topic_title": "Khoảng cách điểm đến gốc Oxyz (%s)" % bp_src,
				"source_label": bp_src,
				"q": "Trong không gian Oxyz (như hình trên), khoảng cách từ gốc tọa độ O đến điểm M(%d; %d; %d) bằng bao nhiêu?" % [int(tp[0]), int(tp[1]), int(tp[2])],
				"answer": str(int(tp[3])),
				"accepted": [str(int(tp[3]))],
				"unit_hint": "Điền số nguyên:",
				"traps": {
					str(int(tp[0]) + int(tp[1]) + int(tp[2])): "Lỗi cộng trực tiếp tọa độ thay vì dùng công thức căn tổng bình phương!",
				},
				"fix": "OM = √(%d² + %d² + %d²) = √%d = %d." % [int(tp[0]), int(tp[1]), int(tp[2]), int(tp[3]) * int(tp[3]), int(tp[3])],
				"diagram_spec": {
					"kind": "oxyz_axes",
					"titleVi": "Khoảng cách OM trong Oxyz với M(%d; %d; %d)" % [int(tp[0]), int(tp[1]), int(tp[2])],
					"params": {"points": [{"x": float(tp[0]), "y": float(tp[1]), "z": float(tp[2]), "label": "M(%d;%d;%d)" % [int(tp[0]), int(tp[1]), int(tp[2])]}]},
				},
			}
		var math_arr: Array[Dictionary] = [p1, p2, p3]
		var target_t_m: int = compute_target_difficulty_tier("TOAN")
		for mq in math_arr:
			var mk: String = infer_knowledge_kind(mq)
			mq["knowledge_kind"] = mk
			mq["knowledge_kind_label"] = knowledge_kind_label_vi(mk)
			tag_question_difficulty(mq, target_t_m)
		return math_arr.slice(0, mini(count, 3))

	var subj_pool: Array[Dictionary] = []
	for item in DIAGNOSTIC_QUIZ_BANK:
		if str(item["subject"]) == clean:
			var cloned: Dictionary = item.duplicate(true)
			cloned["source_label"] = "Bộ đề %s" % subject_label_vi(clean)
			if str(cloned.get("format", "")) == "mcq" and (cloned.get("options") is Array) and (cloned["options"] as Array).size() == 4:
				var opts_in: Array[String] = []
				var errs_in: Array[String] = []
				for k_i in range(4):
					opts_in.append(str(cloned["options"][k_i]))
					var orig_e: String = str(cloned["errors"][k_i]) if (cloned.get("errors") is Array and k_i < (cloned["errors"] as Array).size()) else ""
					if k_i != int(cloned.get("correct", 0)) and not orig_e.begins_with("PHÁT HIỆN"):
						orig_e = "PHÁT HIỆN CHỖ NHẦM: " + orig_e
					errs_in.append(orig_e)
				var sh_other: Dictionary = _shuffle_mcq_dict(rng, opts_in, errs_in, int(cloned.get("correct", 0)))
				cloned["options"] = sh_other["options"]
				cloned["errors"] = sh_other["errors"]
				cloned["correct"] = sh_other["correct"]
			subj_pool.append(cloned)
	if subj_pool.is_empty():
		return get_questions_for_subject("TOAN", count)

	var target_t_s: int = compute_target_difficulty_tier(clean)
	var dyn_item: Dictionary = _build_dynamic_subject_item(clean, rng)
	if not dyn_item.is_empty():
		subj_pool.insert(0, dyn_item)
	for item_k in subj_pool:
		var kk: String = infer_knowledge_kind(item_k)
		item_k["knowledge_kind"] = kk
		item_k["knowledge_kind_label"] = knowledge_kind_label_vi(kk)
		tag_question_difficulty(item_k, target_t_s)

	# Tuân thủ chuẩn QĐ 764/QĐ-BGDĐT theo nhóm môn:
	# - LICH_SU / DIA_LY / GDKT_PL: đúng 2 phần [1, 2] (không có Phần III)
	# - TIENG_ANH: các câu MULTIPLE_CHOICE chuẩn đề mới
	# - TOAN / VAT_LY / HOA_HOC / SINH_HOC / TIN_HOC: đủ 3 phần [1, 2, 3]
	if clean in ["LICH_SU", "GDKT_PL", "CONG_NGHE_CN", "CONG_NGHE_NN", "NGU_VAN"]:
		var soc_ordered: Array[Dictionary] = []
		for part_num in [1, 2]:
			for item in subj_pool:
				if int(item.get("exam_part", 1)) == part_num and not soc_ordered.has(item):
					soc_ordered.append(item)
					break
		return soc_ordered
	if clean == "TIENG_ANH":
		return subj_pool.slice(0, mini(2, subj_pool.size()))

	var ordered: Array[Dictionary] = []
	for part_num in [1, 2, 3]:
		for item in subj_pool:
			if int(item.get("exam_part", 1)) == part_num and not ordered.has(item):
				ordered.append(item)
				break
	for part_num in [1, 2, 3]:
		if ordered.size() >= count:
			break
		var has_p: bool = false
		for x in ordered:
			if int(x.get("exam_part", 1)) == part_num:
				has_p = true
				break
		if not has_p:
			for item in DIAGNOSTIC_QUIZ_BANK:
				if int(item.get("exam_part", 1)) == part_num and not ordered.has(item):
					ordered.append(item)
					break
	for item in subj_pool:
		if ordered.size() >= count:
			break
		if not ordered.has(item):
			ordered.append(item)
	return ordered.slice(0, count)


func _build_dynamic_subject_item(clean: String, rng: RandomNumberGenerator) -> Dictionary:
	var src_lbl: String = "Bộ đề %s" % subject_label_vi(clean)
	var alt: bool = ((_dyn_exam_serial % 2) == 0)
	if clean == "VAT_LY":
		var ly_slot: int = _dyn_exam_serial % 5
		if ly_slot == 0:
			var amp: int = [4, 5, 6, 8][rng.randi_range(0, 3)]
			var omega: int = [2, 4, 5, 10][rng.randi_range(0, 3)]
			var vmax: int = amp * omega
			var sh_v: Dictionary = _shuffle_mcq_dict(rng, ["%d cm/s" % vmax, "%d cm/s" % (amp + omega), "%d cm/s" % (amp * omega * 2), "%d cm/s" % amp], ["Đúng: v_max = ωA = %d×%d = %d cm/s." % [omega, amp, vmax], "Sai: Cộng ω + A thay vì nhân ω·A!", "Sai: Nhân dư hệ số 2!", "Sai: Nhầm biên độ A với tốc độ cực đại!"])
			return {"id": "dyn_ly_wave_%d" % _dyn_exam_serial, "subject": "VAT_LY", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Dao động điều hòa)", "format": "mcq", "topic_id": "dao_dong_dieu_hoa", "topic_title": "Biên độ & Tốc độ cực đại", "source_label": src_lbl, "q": "Một vật dao động điều hòa với đồ thị x(t) như hình trên, biên độ A = %d cm và tần số góc ω = %d rad/s. Tốc độ cực đại của vật là:" % [amp, omega], "options": sh_v["options"], "correct": sh_v["correct"], "errors": sh_v["errors"], "fix": "v_max = ω·A = %d × %d = %d cm/s." % [omega, amp, vmax], "diagram_spec": {"kind": "harmonic_wave", "titleVi": "Dao động điều hòa x(t) với A = %d cm" % amp, "params": {"amplitudeLabel": "+%d cm" % amp, "negAmplitudeLabel": "−%d cm" % amp}}}
		elif ly_slot == 1:
			var t1_c: int = [27, 77, 127][rng.randi_range(0, 2)]
			var t1_k: int = t1_c + 273
			var t2_k: int = t1_k * 2
			var p1_a: int = rng.randi_range(1, 3)
			var p2_a: int = p1_a * 2
			var sh_g: Dictionary = _shuffle_mcq_dict(rng, ["%d atm" % p2_a, "%d atm" % (p1_a * 3), "%.1f atm" % (float(p1_a) * 0.5), "%d atm" % p1_a], ["Đúng: p₂ = p₁·(T₂/T₁) = %d atm." % p2_a, "Sai: Chưa đổi °C sang Kelvin!", "Sai: Chia đôi áp suất thay vì nhân!", "Sai: Áp suất phải tỉ lệ thuận với nhiệt độ tuyệt đối!"])
			return {"id": "dyn_ly_gas_%d" % _dyn_exam_serial, "subject": "VAT_LY", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Khí lí tưởng đẳng tích)", "format": "mcq", "topic_id": "khi_ly_tuong", "topic_title": "Định luật Charles / Đẳng tích", "source_label": src_lbl, "q": "Bình kín khí lí tưởng ở t₁ = %d °C có áp suất p₁ = %d atm. Khi đun đẳng tích đến T₂ = %d K, áp suất p₂ bằng:" % [t1_c, p1_a, t2_k], "options": sh_g["options"], "correct": sh_g["correct"], "errors": sh_g["errors"], "fix": "T₁ = %d + 273 = %d K; p₁/T₁ = p₂/T₂ => p₂ = %d atm." % [t1_c, t1_k, p2_a], "diagram_spec": {"kind": "pv_diagram", "titleVi": "Giản đồ p–V (Đẳng tích V = const)", "params": {"process": "isochoric", "p1": float(p1_a), "p2": null, "pUnit": "atm", "v1": 4.0, "v2": 4.0, "vUnit": "L", "t1K": float(t1_k), "t2K": float(t2_k), "askP2": true, "askV2": false}}}
		elif ly_slot == 2:
			var m_w: int = [1, 2][rng.randi_range(0, 1)]
			var t_s: int = [20, 25][rng.randi_range(0, 1)]
			var q1_kj: int = int(m_w * 4200 * (100 - t_s) / 1000)
			var sh_hc: Dictionary = _shuffle_mcq_dict(rng, ["%d kJ" % q1_kj, "%d kJ" % (q1_kj * 2), "%d kJ" % int(q1_kj / 2), "%d kJ" % (m_w * 4200 * 100 / 1000)], ["Đúng: Q₁ = m·c·(100 − %d) = %d kJ." % [t_s, q1_kj], "Sai: Nhân đôi hệ số!", "Sai: Chia đôi khối lượng!", "Sai: Quên trừ nhiệt độ ban đầu t₁ = %d°C!" % t_s])
			return {"id": "dyn_ly_heat_%d" % _dyn_exam_serial, "subject": "VAT_LY", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Đường cong đun nóng T–Q)", "format": "mcq", "topic_id": "vat_ly_nhiet", "topic_title": "Nhiệt lượng tăng nhiệt độ & Sôi", "source_label": src_lbl, "q": "Quan sát đường cong T–Q trên: đun nóng %d kg nước từ %d°C lên 100°C trước khi hóa hơi (c = 4200 J/(kg·K)). Nhiệt lượng giai đoạn Q₁ bằng:" % [m_w, t_s], "options": sh_hc["options"], "correct": sh_hc["correct"], "errors": sh_hc["errors"], "fix": "Q₁ = %d · 4200 · (100 − %d) = %d kJ." % [m_w, t_s, q1_kj], "diagram_spec": {"kind": "heating_curve", "titleVi": "Đường cong đun nóng & hóa hơi %d kg nước" % m_w, "params": {"tStart": float(t_s), "tEnd": 100.0, "mKg": float(m_w), "hasBoiling": true, "phaseLabel": "Hóa hơi (Lm)"}}}
		elif ly_slot == 3:
			var b_m: float = [0.2, 0.4, 0.5][rng.randi_range(0, 2)]
			var s_m: float = [0.04, 0.05, 0.1][rng.randi_range(0, 2)]
			var phi_ok: float = b_m * s_m * 0.5
			var phi_s: String = ("%.3f Wb" % phi_ok).replace(".", ",")
			var phi_w1: String = ("%.3f Wb" % (b_m * s_m)).replace(".", ",")
			var phi_w2: String = ("%.3f Wb" % (b_m * s_m * 0.866)).replace(".", ",")
			var phi_w3: String = ("%.3f Wb" % (phi_ok * 2.5)).replace(".", ",")
			var sh_fl: Dictionary = _shuffle_mcq_dict(rng, [phi_s, phi_w2, phi_w1, phi_w3], ["Đúng: α = 90° − 30° = 60° => Φ = B·S·cos60° = %s." % phi_s, "Sai: Dùng nhầm cos30° (góc với mặt phẳng) thay vì cos60°!", "Sai: Quên nhân cos(α)!", "Sai: Nhân sai tích B·S!"])
			return {"id": "dyn_ly_flux_%d" % _dyn_exam_serial, "subject": "VAT_LY", "grade": grade_level, "exam_part": 1, "difficulty_tier": 3, "part_label": "PHẦN I — TRẮC NGHIỆM (Từ thông qua khung dây)", "format": "mcq", "topic_id": "tu_truong_cam_ung", "topic_title": "Góc giữa pháp tuyến và cảm ứng từ", "source_label": src_lbl, "q": "Khung dây phẳng S = %s m² đặt trong từ trường đều B = %s T sao cho đường sức từ hợp với mặt phẳng khung dây góc 30° (hình trên). Từ thông Φ bằng:" % [("%.2f" % s_m).replace(".", ","), ("%.1f" % b_m).replace(".", ",")], "options": sh_fl["options"], "correct": sh_fl["correct"], "errors": sh_fl["errors"], "fix": "α = 90° − 30° = 60° => Φ = B·S·cos60° = %s." % phi_s, "diagram_spec": {"kind": "magnetic_loop", "titleVi": "Khung dây trong từ trường đều B = %s T" % ("%.1f" % b_m).replace(".", ","), "params": {"bVal": b_m, "sVal": s_m, "sUnit": "m²", "givenDeg": 30.0, "alphaDeg": 60.0, "angleRef": "plane"}}}
		else:
			var r_ohm: int = [30, 40, 60][rng.randi_range(0, 2)]
			var zl_ohm: int = [80, 90, 100][rng.randi_range(0, 2)]
			var zc_ohm: int = zl_ohm - (40 if r_ohm == 30 else (30 if r_ohm == 40 else 80))
			var z_ok: int = int(round(sqrt(float(r_ohm * r_ohm + (zl_ohm - zc_ohm) * (zl_ohm - zc_ohm)))))
			var sh_rlc: Dictionary = _shuffle_mcq_dict(rng, ["%d Ω" % z_ok, "%d Ω" % (r_ohm + zl_ohm + zc_ohm), "%d Ω" % (r_ohm + abs(zl_ohm - zc_ohm)), "%d Ω" % abs(zl_ohm - zc_ohm)], ["Đúng: Z = √(R² + (Z_L − Z_C)²) = %d Ω." % z_ok, "Sai: Cộng đại số cả ba đại lượng R + Z_L + Z_C!", "Sai: Cộng thẳng R + |Z_L − Z_C| thay vì định lý Pythagore!", "Sai: Quên điện trở thuần R!"])
			return {"id": "dyn_ly_rlc_%d" % _dyn_exam_serial, "subject": "VAT_LY", "grade": grade_level, "exam_part": 1, "difficulty_tier": 3, "part_label": "PHẦN I — TRẮC NGHIỆM (Mạch RLC nối tiếp)", "format": "mcq", "topic_id": "dien_xoay_chieu", "topic_title": "Tổng trở đoạn mạch R–L–C nối tiếp", "source_label": src_lbl, "q": "Đoạn mạch R–L–C mắc nối tiếp như hình trên gồm R = %d Ω, cảm kháng Z_L = %d Ω và dung kháng Z_C = %d Ω. Tổng trở Z của đoạn mạch bằng:" % [r_ohm, zl_ohm, zc_ohm], "options": sh_rlc["options"], "correct": sh_rlc["correct"], "errors": sh_rlc["errors"], "fix": "Z = √(R² + (Z_L − Z_C)²) = √(%d² + (%d − %d)²) = %d Ω." % [r_ohm, zl_ohm, zc_ohm, z_ok], "diagram_spec": {"kind": "wave_circuit", "titleVi": "Sơ đồ đoạn mạch điện xoay chiều R–L–C nối tiếp", "params": {"rTex": "R = %d Ω" % r_ohm, "lTex": "L (Z_L=%dΩ)" % zl_ohm, "cTex": "C (Z_C=%dΩ)" % zc_ohm, "uTex": "u = U₀cos(ωt + φ)"}}}
	elif clean == "HOA_HOC":
		var hh_slot: int = _dyn_exam_serial % 3
		if hh_slot == 0:
			var ph_v: int = [2, 3, 7, 11, 12][rng.randi_range(0, 4)]
			var env_ok: String = "Môi trường trung tính" if ph_v == 7 else ("Môi trường acid (pH < 7)" if ph_v < 7 else "Môi trường kiềm (pH > 7)")
			var sh_ph: Dictionary = _shuffle_mcq_dict(rng, [env_ok, "Môi trường trung tính" if ph_v != 7 else "Môi trường acid (pH < 7)", "Môi trường kiềm (pH > 7)" if ph_v <= 7 else "Môi trường acid (pH < 7)", "Không xác định được"], ["Đúng: pH = %d thuộc %s." % [ph_v, env_ok], "Sai: Nhầm mốc pH = 7!", "Sai: Đảo ngược vùng acid (<7) và kiềm (>7)!", "Sai: Giá trị pH cho biết trực tiếp tính acid/kiềm!"])
			return {"id": "dyn_hoa_ph_%d" % _dyn_exam_serial, "subject": "HOA_HOC", "grade": grade_level, "exam_part": 1, "difficulty_tier": 1, "part_label": "PHẦN I — TRẮC NGHIỆM (Thang pH dung dịch)", "format": "mcq", "topic_id": "can_bang_dung_dich", "topic_title": "Thang pH & Môi trường dung dịch", "source_label": src_lbl, "q": "Quan sát vạch đo pH = %d trên thang trên. Dung dịch đang xét có tính chất nào?" % ph_v, "options": sh_ph["options"], "correct": sh_ph["correct"], "errors": sh_ph["errors"], "fix": "Ở 25 °C: pH < 7 là acid, pH = 7 là trung tính, pH > 7 là kiềm (base).", "diagram_spec": {"kind": "ph_scale_bar", "titleVi": "Thang pH của dung dịch (pH = %d)" % ph_v, "params": {"phValue": float(ph_v)}}}
		elif hh_slot == 1:
			var pairs_ec: Array = [
				["Zn", -0.76, "Cu", 0.34],
				["Fe", -0.44, "Cu", 0.34],
				["Al", -1.66, "Ag", 0.80],
				["Mg", -2.37, "Cu", 0.34],
			]
			var pe: Array = pairs_ec[rng.randi_range(0, pairs_ec.size() - 1)]
			var m_a: String = str(pe[0])
			var e_a: float = float(pe[1])
			var m_c: String = str(pe[2])
			var e_c: float = float(pe[3])
			var emf_v: float = e_c - e_a
			var emf_s: String = ("%.2f V" % emf_v).replace(".", ",")
			var wrong_s: String = ("%.2f V" % absf(e_c + e_a)).replace(".", ",")
			if wrong_s == emf_s:
				wrong_s = ("%.2f V" % (emf_v + 0.30)).replace(".", ",")
			var sh_ec: Dictionary = _shuffle_mcq_dict(rng, [emf_s, wrong_s, ("%.2f V" % -emf_v).replace(".", ","), ("%.2f V" % (emf_v * 0.5)).replace(".", ",")], ["Đúng: E°pin = E°(%s) − E°(%s) = %s." % [m_c, m_a, emf_s], "Sai: Cộng đại số hai thế điện cực thay vì lấy hiệu!", "Sai: Đảo ngược cathode và anode!", "Sai: Chia đôi suất điện động!"])
			return {"id": "dyn_hoa_ec_%d" % _dyn_exam_serial, "subject": "HOA_HOC", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Pin điện hóa Galvani)", "format": "mcq", "topic_id": "dien_hoa_kim_loai", "topic_title": "Suất điện động chuẩn của pin điện hóa", "source_label": src_lbl, "q": "Quan sát sơ đồ pin %s–%s trên: E°(%s) = %s V và E°(%s) = %s V. Suất điện động chuẩn E°pin bằng:" % [m_a, m_c, m_a, ("%.2f" % e_a).replace(".", ","), m_c, ("%.2f" % e_c).replace(".", ",")], "options": sh_ec["options"], "correct": sh_ec["correct"], "errors": sh_ec["errors"], "fix": "E°pin = E°(cathode) − E°(anode) = %s V." % emf_s, "diagram_spec": {"kind": "electrochem_cell", "titleVi": "Sơ đồ pin điện hóa %s–%s" % [m_a, m_c], "params": {"anodeMetal": m_a, "anodePot": e_a, "cathodeMetal": m_c, "cathodePot": e_c, "hideEmf": true, "hidePolarity": false}}}
		var mol_h: float = [0.1, 0.2, 0.3, 0.4][rng.randi_range(0, 3)]
		var m_s: String = ("%.1f gam" % (mol_h * 82.0)).replace(".", ",")
		var m_e: String = ("%.1f gam" % (mol_h * 88.0)).replace(".", ",")
		var m_a: String = ("%.1f gam" % (mol_h * 60.0)).replace(".", ",")
		var m_w: String = ("%.1f gam" % (mol_h * 128.0)).replace(".", ",")
		var sh_e: Dictionary = _shuffle_mcq_dict(rng, [m_s, m_e, m_a, m_w], ["Đúng: n(CH₃COONa) = %.1f mol => m = %s." % [mol_h, m_s], "Sai: Nhầm khối lượng ester ban đầu!", "Sai: Nhầm M(CH₃COOH) = 60!", "Sai: Cộng thẳng NaOH quên trừ ethanol C₂H₅OH!"])
		return {"id": "dyn_hoa_est_%d" % _dyn_exam_serial, "subject": "HOA_HOC", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Xà phòng hóa ester)", "format": "mcq", "topic_id": "ester_lipid_12", "topic_title": "Thủy phân ethyl acetate trong NaOH", "source_label": src_lbl, "q": "Thủy phân hoàn toàn %.1f mol CH₃COOC₂H₅ bằng dung dịch NaOH vừa đủ. Khối lượng muối CH₃COONa thu được là:" % mol_h, "options": sh_e["options"], "correct": sh_e["correct"], "errors": sh_e["errors"], "fix": "M(CH₃COONa) = 82 g/mol => m = %.1f × 82 = %s." % [mol_h, m_s]}
	elif clean == "CONG_NGHE_CN":
		var is_star: bool = alt
		var u_p: int = 220
		var u_d: String = "380 V" if is_star else "220 V"
		var sh_cn: Dictionary = _shuffle_mcq_dict(rng, [u_d, "220 V" if is_star else "380 V", "440 V", "110 V"], ["Đúng: Nối %s có U_d = %s." % ["sao (Y)" if is_star else "tam giác (Δ)", u_d], "Sai: Nhầm quan hệ điện áp dây và pha giữa Y và Δ!", "Sai: Nhân 2 thay vì √3!", "Sai: Chia đôi điện áp pha!"] )
		return {"id": "dyn_cncn_3p_%d" % _dyn_exam_serial, "subject": "CONG_NGHE_CN", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Mạch điện ba pha)", "format": "mcq", "topic_id": "mach_dien_ba_pha", "topic_title": "Quan hệ điện áp dây và pha", "source_label": src_lbl, "q": "Sơ đồ tải ba pha đối xứng nối %s như hình trên có điện áp pha U_p = %d V. Điện áp dây U_d xấp xỉ:" % ["sao (Y)" if is_star else "tam giác (Δ)", u_p], "options": sh_cn["options"], "correct": sh_cn["correct"], "errors": sh_cn["errors"], "fix": "Nối sao (Y): U_d = √3·U_p ≈ 380 V. Nối tam giác (Δ): U_d = U_p = 220 V.", "diagram_spec": {"kind": "three_phase_circuit", "titleVi": "Sơ đồ nối tải 3 pha (%s)" % ("sao Y" if is_star else "tam giác Δ"), "params": {"connection": "star" if is_star else "delta"}}}
	elif clean == "CONG_NGHE_NN":
		var ph_soil: int = [4, 5, 7, 8][rng.randi_range(0, 3)]
		var act_ok: String = "Bón vôi cải tạo giảm chua" if ph_soil < 6 else ("Giữ bón cân đối phân hữu cơ" if ph_soil <= 7 else "Bón phân hữu cơ, lưu huỳnh giảm kiềm")
		var sh_nn: Dictionary = _shuffle_mcq_dict(rng, [act_ok, "Tưới thêm dung dịch axit mạnh" if ph_soil < 6 else "Bón thật nhiều vôi sống", "Ngưng tưới nước hoàn toàn", "Không cần theo dõi pH đất"], ["Đúng: Đất pH = %d nên %s." % [ph_soil, act_ok], "Sai: Làm độ pH lệch nặng hơn!", "Sai: Gây khô hạn và suy giảm dinh dưỡng!", "Sai: pH quyết định khả năng hút khoáng của rễ!"])
		return {"id": "dyn_cnnn_ph_%d" % _dyn_exam_serial, "subject": "CONG_NGHE_NN", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Độ chua pH đất trồng)", "format": "mcq", "topic_id": "dat_trong_ph", "topic_title": "Cải tạo đất theo chỉ số pH", "source_label": src_lbl, "q": "Kết quả đo pH đất ruộng đạt pH = %d như thang trên. Biện pháp xử lý phù hợp nhất là:" % ph_soil, "options": sh_nn["options"], "correct": sh_nn["correct"], "errors": sh_nn["errors"], "fix": "Đất chua (pH < 6) bón vôi; đất trung tính (6–7) giữ bón cân đối; đất kiềm giảm kiềm bằng hữu cơ.", "diagram_spec": {"kind": "ph_scale_bar", "titleVi": "Thang đo pH đất trồng (pH = %d)" % ph_soil, "params": {"phValue": float(ph_soil)}}}
	elif clean == "SINH_HOC":
		var n_pairs: int = [1000, 1500, 2000, 3000][rng.randi_range(0, 3)]
		var l_ang: int = int(n_pairs * 34 / 10)
		var sh_si: Dictionary = _shuffle_mcq_dict(rng, ["%d Å" % l_ang, "%d Å" % (l_ang * 2), "%d Å" % int(l_ang / 2), "%d Å" % n_pairs], ["Đúng: L = %d × 3,4 = %d Å." % [n_pairs, l_ang], "Sai: Nhân N thay vì N/2 số cặp nuclêôtit!", "Sai: Chia đôi thêm một lần không cần thiết!", "Sai: Quên nhân chiều dài 1 cặp nu là 3,4 Å!"])
		return {"id": "dyn_sinh_dna_%d" % _dyn_exam_serial, "subject": "SINH_HOC", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Cấu trúc ADN)", "format": "mcq", "topic_id": "cau_truc_adn", "topic_title": "Chiều dài phân tử ADN", "source_label": src_lbl, "q": "Một đoạn phân tử ADN gồm %d cặp nuclêôtit (N = %d). Chiều dài của đoạn ADN này là:" % [n_pairs, n_pairs * 2], "options": sh_si["options"], "correct": sh_si["correct"], "errors": sh_si["errors"], "fix": "L = (N / 2) × 3,4 Å = %d × 3,4 = %d Å." % [n_pairs, l_ang]}
	elif clean == "TIN_HOC":
		var pow_k: int = [6, 7, 8, 10][rng.randi_range(0, 3)]
		var n_sz: int = int(pow(2.0, float(pow_k)))
		var sh_it: Dictionary = _shuffle_mcq_dict(rng, ["%d bước" % pow_k, "%d bước" % n_sz, "%d bước" % (pow_k * 2), "%d bước" % (pow_k - 1)], ["Đúng: Tìm kiếm nhị phân cần tối đa log₂(%d) = %d bước." % [n_sz, pow_k], "Sai: Nhầm với tìm kiếm tuần tự O(N)!", "Sai: Nhân đôi log₂(N) không đúng!", "Sai: Thiếu 1 bước chia đôi!"])
		return {"id": "dyn_tin_bin_%d" % _dyn_exam_serial, "subject": "TIN_HOC", "grade": grade_level, "exam_part": 1, "difficulty_tier": 2, "part_label": "PHẦN I — TRẮC NGHIỆM (Tìm kiếm nhị phân)", "format": "mcq", "topic_id": "thuat_toan_tim_kiem", "topic_title": "Số bước chia đôi tối đa", "source_label": src_lbl, "q": "Trên danh sách đã sắp xếp gồm %d phần tử, thuật toán tìm kiếm nhị phân cần khoảng bao nhiêu phép so sánh ở trường hợp xấu nhất?" % n_sz, "options": sh_it["options"], "correct": sh_it["correct"], "errors": sh_it["errors"], "fix": "Số bước tối đa theo cấp số nhân đôi: log₂(%d) = %d bước." % [n_sz, pow_k]}
	elif clean == "DIA_LY" or clean == "GDKT_PL":
		var lbls_d: Array[String] = ["2021", "2022", "2023", "2024"]
		var v_base: int = rng.randi_range(12, 20)
		var vals_d: Array[int] = [v_base, v_base + rng.randi_range(2, 6), v_base + rng.randi_range(8, 13), v_base + rng.randi_range(15, 22)]
		var bars_d: Array[Dictionary] = []
		for i in range(4):
			bars_d.append({"label": lbls_d[i], "value": vals_d[i]})
		var metric_lbl: String = "Sản lượng lúa (triệu tấn)" if clean == "DIA_LY" else "Quy mô GDP vùng (tỉ USD)"
		var sh_d: Dictionary = _shuffle_mcq_dict(rng, ["Năm 2024", "Năm 2023", "Năm 2022", "Năm 2021"], ["Đúng: Năm 2024 cao nhất (%d)." % vals_d[3], "Sai: Năm 2023 đạt %d." % vals_d[2], "Sai: Năm 2022 đạt %d." % vals_d[1], "Sai: Năm 2021 thấp nhất (%d)." % vals_d[0]])
		return {"id": "dyn_%s_bar_%d" % [clean.to_lower(), _dyn_exam_serial], "subject": clean, "grade": grade_level, "exam_part": 1, "difficulty_tier": 1, "part_label": "PHẦN I — TRẮC NGHIỆM (Đọc biểu đồ số liệu)", "format": "mcq", "topic_id": "bieu_do_so_lieu", "topic_title": metric_lbl, "source_label": src_lbl, "q": "Dựa vào biểu đồ %s từ năm 2021 đến 2024, năm nào đạt giá trị cao nhất?" % metric_lbl.to_lower(), "options": sh_d["options"], "correct": sh_d["correct"], "errors": sh_d["errors"], "fix": "So sánh cột cao nhất trên biểu đồ: Năm 2024 đạt %d." % vals_d[3], "diagram_spec": {"kind": "bar_chart", "titleVi": metric_lbl, "params": {"bars": bars_d}}}
	elif clean == "NGU_VAN":
		var van_pool: Array[Dictionary] = [
			{"q": "Từ nào sau đây viết SAI chính tả tiếng Việt?", "opts": ["Chuẩn đoán bệnh", "Xán lạn", "Xuất sắc", "Vô hình trung"], "errs": ["Đúng: phải viết là 'chẩn đoán' (không có u).", "Sai: 'xán lạn' viết đúng (có nghĩa rực rỡ).", "Sai: 'xuất sắc' viết đúng.", "Sai: 'vô hình trung' viết đúng (dùng 'trung', không phải 'chung')."], "fix": "Từ đúng là 'chẩn đoán' (chẩn = khám xét).", "topic": "Chính tả tiếng Việt"},
			{"q": "Từ nào sau đây viết SAI chính tả tiếng Việt?", "opts": ["Sáng lạn", "Bàng quan", "Dành dụm", "Chỉnh chu"], "errs": ["Đúng: chuẩn chính tả là 'xán lạn' (trời xán lạn, tương lai xán lạn).", "Sai: 'bàng quan' (thờ ơ) viết đúng.", "Sai: 'dành dụm' viết đúng.", "Sai: 'chỉnh chu' vẫn thường được ghi nhận, tuy nhiên từ gốc chuẩn nhất là 'chỉn chu'."], "fix": "Chuẩn từ điển: 'xán lạn' (xán = sáng rực, lạn = chói lọi).", "topic": "Chính tả tiếng Việt"},
			{"q": "Trong câu \"Dòng sông lặng lẽ chở bao nỗi buồn\", tác dụng chính của biện pháp nhân hóa là:", "opts": ["Làm hình ảnh dòng sông trở nên có hồn, giàu cảm xúc", "Chỉ liệt kê tên các sự vật tự nhiên", "Cung cấp số liệu địa lí chính xác", "Rút gọn độ dài câu văn"], "errs": ["Đúng: nhân hóa gắn hành động/tâm trạng người cho sự vật để tăng sức gợi hình, gợi cảm.", "Sai: liệt kê không tạo tâm trạng cho dòng sông.", "Sai: không có số liệu địa lí.", "Sai: không phải mục đích rút gọn."], "fix": "Nhân hóa (lặng lẽ chở bao nỗi buồn) giúp thiên nhiên trở nên gần gũi, mang tâm trạng.", "topic": "Biện pháp tu từ & Tác dụng"},
			{"q": "Biện pháp điệp ngữ trong thơ văn thường mang tác dụng nổi bật nào?", "opts": ["Nhấn mạnh ý, tạo nhịp điệu và tăng sức gợi cảm", "Thay thế tên riêng của nhân vật", "Chuyển lời thoại trực tiếp sang gián tiếp", "Giải thích nghĩa từ Hán Việt"], "errs": ["Đúng: lặp từ/cụm từ có chủ đích giúp nhấn ý và tạo âm hưởng.", "Sai: đó là đại từ thay thế.", "Sai: đó là thuật tường thuật.", "Sai: đó là chú thích từ ngữ."], "fix": "Điệp ngữ tạo nhịp điệu, xoáy sâu cảm xúc và nhấn mạnh hình ảnh trung tâm.", "topic": "Biện pháp tu từ & Tác dụng"},
		]
		var vp: Dictionary = van_pool[_dyn_exam_serial % van_pool.size()]
		var v_opts: Array[String] = []
		var v_errs: Array[String] = []
		v_opts.assign(vp["opts"])
		v_errs.assign(vp["errs"])
		var sh_vn: Dictionary = _shuffle_mcq_dict(rng, v_opts, v_errs)
		return {"id": "dyn_van_%d" % _dyn_exam_serial, "subject": "NGU_VAN", "grade": grade_level, "exam_part": 1, "difficulty_tier": 1, "part_label": "PHẦN I — TRẮC NGHIỆM NHANH (%s)" % str(vp["topic"]), "format": "mcq", "topic_id": "ngon_ngu_van", "topic_title": str(vp["topic"]), "source_label": src_lbl, "q": str(vp["q"]), "options": sh_vn["options"], "correct": sh_vn["correct"], "errors": sh_vn["errors"], "fix": str(vp["fix"])}
	elif clean == "TIENG_ANH":
		var en_pool: Array[Dictionary] = [
			{"q": "Choose the correct structure for inversion: 'Hardly ___ finished her revision when the alarm rang.'", "opts": ["had she", "she had", "did she", "she has"], "errs": ["Đúng: Hardly + had + S + V₃/ed + when + S + V₂/ed.", "Sai: thiếu đảo trợ động từ 'had' lên trước chủ ngữ!", "Sai: mệnh đề sau dùng 'when' + quá khứ đơn, vế trước dùng quá khứ hoàn thành.", "Sai: sai thì và thiếu đảo ngữ."], "fix": "Công thức đảo ngữ: Hardly + had + S + V₃/ed + when + S + V₂/ed.", "topic": "Công thức Ngữ pháp"},
			{"q": "The word 'sustainable' in 'sustainable development' is closest in meaning to:", "opts": ["long-lasting and eco-friendly", "temporary and fragile", "expensive and wasteful", "noisy and crowded"], "errs": ["Đúng: 'sustainable' = bền vững, duy trì lâu dài không hại môi trường.", "Sai: trái nghĩa (tạm thời, mong manh).", "Sai: trái nghĩa (lãng phí).", "Sai: không liên quan nghĩa."], "fix": "sustainable (adj) = bền vững (VD: sustainable energy / development).", "topic": "Từ vựng THPT"},
			{"q": "Choose the correct collocation: 'Students should ___ a clear study plan before finals.'", "opts": ["make", "do", "take", "play"], "errs": ["Đúng: cụm cố định 'make a plan' (lập kế hoạch).", "Sai: 'do' đi với homework/exercises.", "Sai: 'take' đi với notes/an exam.", "Sai: 'play' dùng cho thể thao/nhạc cụ."], "fix": "Collocation: make a plan / make a decision / make progress.", "topic": "Cấu trúc & Collocation"},
			{"q": "Choose the correct form: 'She is used to ___ early for her morning quiz.'", "opts": ["waking up", "wake up", "woke up", "to wake up"], "errs": ["Đúng: 'be used to + V-ing' = đã quen với việc gì.", "Sai: nhầm với 'used to + V' (đã từng trong quá khứ).", "Sai: sai dạng động từ sau giới từ 'to'.", "Sai: lặp 'to'."], "fix": "Phân biệt: used to + V (đã từng) vs be/get used to + V-ing (quen với).", "topic": "Công thức Ngữ pháp"},
		]
		var ep: Dictionary = en_pool[_dyn_exam_serial % en_pool.size()]
		var e_opts: Array[String] = []
		var e_errs: Array[String] = []
		e_opts.assign(ep["opts"])
		e_errs.assign(ep["errs"])
		var sh_en: Dictionary = _shuffle_mcq_dict(rng, e_opts, e_errs)
		return {"id": "dyn_anh_%d" % _dyn_exam_serial, "subject": "TIENG_ANH", "grade": grade_level, "exam_part": 1, "difficulty_tier": 1, "part_label": "PART I — MULTIPLE CHOICE (%s)" % str(ep["topic"]), "format": "mcq", "topic_id": "tieng_anh_nhanh", "topic_title": str(ep["topic"]), "source_label": src_lbl, "q": str(ep["q"]), "options": sh_en["options"], "correct": sh_en["correct"], "errors": sh_en["errors"], "fix": str(ep["fix"])}
	elif clean == "LICH_SU":
		var su_pool: Array[Dictionary] = [
			{"q": "Ý nghĩa lịch sử quan trọng nhất của Chiến thắng Điện Biên Phủ (7/5/1954) là:", "opts": ["Giáng đòn quyết định, buộc Pháp ký Hiệp định Genève", "Mở đầu công cuộc Đổi mới kinh tế đất nước", "Kết thúc hoàn toàn chiến tranh chống Mỹ", "Thành lập nước Việt Nam Dân chủ Cộng hòa"], "errs": ["Đúng: Điện Biên Phủ tạo bước ngoặt quyết định dẫn tới Hiệp định Genève 1954.", "Sai: Đổi mới bắt đầu từ Đại hội VI (12/1986).", "Sai: kháng chiến chống Mỹ kết thúc năm 1975.", "Sai: đó là kết quả Cách mạng tháng Tám năm 1945."], "fix": "1954: Điện Biên Phủ → Hiệp định Genève, chấm dứt ách thống trị của thực dân Pháp.", "topic": "Ý nghĩa sự kiện"},
			{"q": "Công cuộc Đổi mới ở Việt Nam được chính thức đề ra tại sự kiện nào?", "opts": ["Đại hội đại biểu toàn quốc lần thứ VI (12/1986)", "Hiệp định Paris (1/1973)", "Cách mạng tháng Tám (8/1945)", "Phong trào Đồng khởi (1960)"], "errs": ["Đúng: Đại hội VI (12/1986) khởi xướng đường lối Đổi mới toàn diện.", "Sai: Hiệp định Paris (1973) buộc Mỹ rút quân.", "Sai: năm 1945 giành độc lập dân tộc.", "Sai: Đồng khởi 1960 ở miền Nam chống Mỹ–Diệm."], "fix": "Ghi nhớ trục mốc: 1945 → 1954 → 1973 → 1975 → 1986 (Đổi mới).", "topic": "Mốc thời gian trọng tâm"},
			{"q": "Tác dụng trực tiếp của Hiệp định Paris về Việt Nam (27/1/1973) là:", "opts": ["Buộc Mỹ chấm dứt chiến tranh, rút hết quân về nước", "Đánh đổ hoàn toàn chế độ phong kiến", "Bắt đầu phong trào Đông Du", "Hoàn tất thống nhất hai miền ngay trong ngày ký"], "errs": ["Đúng: Hiệp định Paris tạo thời cơ 'đánh cho Mỹ cút', tiến tới 'đánh cho ngụy nhào'.", "Sai: chế độ phong kiến sụp đổ năm 1945.", "Sai: Đông Du diễn ra đầu thế kỉ XX.", "Sai: thống nhất đất nước hoàn thành sau 30/4/1975."], "fix": "Hiệp định Paris 1973 buộc Mỹ công nhận độc lập, chủ quyền và rút quân.", "topic": "Tác dụng Hiệp định"},
		]
		var sp: Dictionary = su_pool[_dyn_exam_serial % su_pool.size()]
		var s_opts: Array[String] = []
		var s_errs: Array[String] = []
		s_opts.assign(sp["opts"])
		s_errs.assign(sp["errs"])
		var sh_su: Dictionary = _shuffle_mcq_dict(rng, s_opts, s_errs)
		return {"id": "dyn_su_%d" % _dyn_exam_serial, "subject": "LICH_SU", "grade": grade_level, "exam_part": 1, "difficulty_tier": 1, "part_label": "PHẦN I — TRẮC NGHIỆM (%s)" % str(sp["topic"]), "format": "mcq", "topic_id": "lich_su_moc", "topic_title": str(sp["topic"]), "source_label": src_lbl, "q": str(sp["q"]), "options": sh_su["options"], "correct": sh_su["correct"], "errors": sh_su["errors"], "fix": str(sp["fix"])}
	return {}


func debug_rewind_wall_clock_seconds(delta_sec: float) -> void:
	# Dùng trong test / đồng bộ: lùi mốc _burn_end_unix để mô phỏng thiết bị bị khóa màn hình thực tế.
	if _burn_end_unix > 0.0:
		_burn_end_unix -= delta_sec
	_process(0.05)


func _process(delta: float) -> void:
	if burn_running and burn_remaining_seconds > 0:
		var now_unix: float = Time.get_unix_time_from_system()
		if _burn_end_unix <= 0.0:
			_burn_end_unix = now_unix + float(burn_remaining_seconds)
		var wall_rem: int = maxi(0, int(ceil(_burn_end_unix - now_unix)))
		if wall_rem != burn_remaining_seconds:
			burn_remaining_seconds = wall_rem
			# Kiểm tra đột xuất ngẫu nhiên giữa ca Học Chuyên Sâu (35%-65% thời lượng ca).
			if (
				solo_study_mode == "deep_work"
				and not _deep_focus_check_done
				and _deep_focus_check_at_unix > 0.0
				and now_unix >= _deep_focus_check_at_unix
				and burn_remaining_seconds > 30
			):
				_deep_focus_check_done = true
				_deep_focus_check_at_unix = 0.0
				var elapsed_m: int = maxi(1, int((burn_duration_minutes * 60 - burn_remaining_seconds) / 60))
				deep_focus_checkin_due.emit(burn_subject, elapsed_m)
			if burn_remaining_seconds == 0:
				_burn_end_unix = 0.0
				_deep_focus_check_at_unix = 0.0
				if solo_study_mode == "spaced_pomodoro" and pomodoro_phase == "FOCUS":
					burn_running = false
					burn_completed_unclaimed = true
					emit_to_host("burnClockFinished", {"durationMinutes": burn_duration_minutes, "mode": "spaced_pomodoro"})
					burn_clock_completed.emit(burn_duration_minutes, "spaced_pomodoro")
				elif solo_study_mode == "spaced_pomodoro" and pomodoro_phase == "BREAK":
					pomodoro_phase = "FOCUS"
					pomodoro_cycle += 1
					burn_running = false
					burn_remaining_seconds = 25 * 60
					toast_requested.emit("Đã hết 5 phút nghỉ! Bắt đầu Chu kỳ Pomodoro #%d tươi tỉnh nhé!" % pomodoro_cycle)
				else:
					burn_running = false
					burn_completed_unclaimed = true
					emit_to_host("burnClockFinished", {"durationMinutes": burn_duration_minutes, "mode": "deep_work"})
					burn_clock_completed.emit(burn_duration_minutes, "deep_work")
			burn_clock_ticked.emit(burn_remaining_seconds, burn_running, burn_completed_unclaimed)

	_poll_websocket(delta)
	if lobby_completed and _ws == null and not resolve_effective_api_base().is_empty():
		_ws_reconnect_accum += delta
		if _ws_reconnect_accum >= 3.0:
			_ws_reconnect_accum = 0.0
			_connect_ws_if_available()


func create_friend_room_code(custom_suffix: String = "") -> String:
	var raw: String = custom_suffix.strip_edges()
	if raw.is_empty():
		raw = "MC-%04d" % (randi() % 9000 + 1000)
	var info: Dictionary = normalize_room_code_to_channel(raw)
	if str(info["channel_id"]).is_empty():
		info = normalize_room_code_to_channel("MC-8899")
	join_world_channel(str(info["channel_id"]), str(info["label"]))
	return str(info["share_code"])


func join_friend_room_by_code(raw_code: String) -> bool:
	var info: Dictionary = normalize_room_code_to_channel(raw_code)
	var cid: String = str(info.get("channel_id", ""))
	if cid.is_empty():
		toast_requested.emit("Mã phòng chưa hợp lệ! Hãy nhập ít nhất 3 ký tự chữ/số (VD: MC-8899).")
		return false
	join_world_channel(cid, str(info.get("label", cid)))
	toast_requested.emit("Đã vào %s cùng bạn bè!" % current_channel_label)
	return true


func copy_current_room_code() -> String:
	var code: String = get_shareable_room_code()
	if code.begins_with("channel_"):
		code = create_friend_room_code()
	if not OS.has_feature("headless"):
		DisplayServer.clipboard_set(code)
	emit_to_host("copyRoomCode", {"roomCode": code, "channelId": current_channel_id})
	toast_requested.emit("Đã sao chép Mã Phòng %s! Gửi cho bạn bè nhập vào để ngồi học chung bàn ngay." % code)
	return code


func clear_cafe_room_cache() -> void:
	# 1. Xóa sạch dữ liệu tạm trên client Godot (bóng ma peer cũ, lịch sử chat NPC tạm, mute cũ)
	remote_peers.clear()
	online_channel_counts.erase(current_channel_id)
	npc_recent_turns.clear()
	muted_peer_ids.clear()
	_pending_move_dirty = true

	# 2. Gửi lệnh dọn dẹp phòng lên WebSocket & HTTP API
	_ws_send_json({"type": "clear_room_cache"})
	var base: String = resolve_effective_api_base()
	if not base.is_empty() and _room_cache_http != null and _room_cache_http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		var url: String = "%s/v1/cafe/rooms/%s/clear-cache" % [base, current_channel_id.uri_encode()]
		_room_cache_http.request(url, _auth_headers(), HTTPClient.METHOD_POST, "{}")

	# 3. Yêu cầu Android WebView xóa cache tài nguyên tạm & tái kết nối sạch WebSocket
	emit_to_host("clearCafeRoomCache", {"channelId": current_channel_id})
	_connect_ws_if_available()
	fetch_online_channels()
	channel_peers_changed.emit()
	state_updated.emit()
	toast_requested.emit("Đã làm mới phòng (%s)!" % get_shareable_room_code())


func join_world_channel(channel_id: String, channel_label: String = "") -> void:
	current_channel_id = channel_id if not channel_id.is_empty() else "channel_01"
	if not channel_label.is_empty():
		current_channel_label = channel_label
	else:
		var found: bool = false
		for ch in WORLD_CHANNELS:
			if str(ch["id"]) == current_channel_id:
				current_channel_label = str(ch["label"])
				found = true
				break
		if not found:
			current_channel_label = "Phòng Bạn Bè #%s" % get_shareable_room_code()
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
	var ws_url: String = "%s/v1/cafe/ws/%s?peer_id=%s&alias=%s&hero_id=%s&grade=%s&user_id=%s&zone=%s" % [
		ws_base,
		current_channel_id.uri_encode(),
		peer_id.uri_encode(),
		player_alias.uri_encode(),
		hero_id.uri_encode(),
		grade_level.uri_encode(),
		user_id.uri_encode(),
		current_zone.uri_encode(),
	]
	if not auth_token.strip_edges().is_empty():
		ws_url += "&token=%s" % auth_token.strip_edges().uri_encode()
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
		# Nếu vào bằng Mã Phòng bạn bè và trong phòng đã có bạn đang ngồi học -> tự chuyển sang đúng khu vực bạn đang ngồi!
		var host_z: String = str(pkt.get("hostZone", ""))
		if bool(pkt.get("isPrivateRoom", false)) and remote_peers.size() > 0 and not host_z.is_empty() and host_z != current_zone:
			host_zone_synced.emit(host_z)
		channel_peers_changed.emit()
		state_updated.emit()
	elif ptype == "room_cache_cleared":
		remote_peers.clear()
		var fresh_arr = pkt.get("peers", [])
		if fresh_arr is Array:
			for p in fresh_arr:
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
		var inv_room: String = str(pkt.get("roomCode", get_shareable_room_code()))
		toast_requested.emit("%s mời bạn vào chung Phòng Học Nhóm (%s)!" % [str(pkt.get("fromAlias", "Một bạn học")), inv_room])
	elif ptype == "whisper":
		var from_a: String = str(pkt.get("fromAlias", "Bạn học"))
		toast_requested.emit("[Nhắn riêng từ %s]: %s" % [from_a, str(pkt.get("textVi", ""))])


func queue_player_move(world_pos: Vector2, pose: String, sitting_table: String = "") -> void:
	_pending_move_pos = world_pos
	_pending_move_pose = pose
	_pending_sitting_table = sitting_table
	_pending_move_dirty = true


func is_chat_locked_by_focus() -> bool:
	return burn_running and pomodoro_phase != "BREAK"


func send_cafe_chat(raw_text: String) -> void:
	if is_chat_locked_by_focus():
		toast_requested.emit("Đang trong ca tập trung — khung chat mở lại khi tạm nghỉ hoặc chốt ca.")
		return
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
		_ws_send_json({"type": "table_invite", "targetPeerId": target_peer_id, "roomCode": get_shareable_room_code()})
		toast_requested.emit("Đã mời %s cùng thi giải đề học nhóm!" % target_alias)
	elif action_type == "whisper":
		var msg: String = text_vi if not text_vi.is_empty() else "Chào cậu, cùng ôn đề 3 Phần sửa lỗi nhé!"
		_ws_send_json({"type": "whisper", "targetPeerId": target_peer_id, "text": msg})
		toast_requested.emit("Đã gửi lời nhắn riêng tới %s." % target_alias)


func _ensure_npc_tts_player() -> AudioStreamPlayer:
	if _npc_tts_player == null or not is_instance_valid(_npc_tts_player):
		_npc_tts_player = AudioStreamPlayer.new()
		_npc_tts_player.name = "NpcTtsPlayer"
		_npc_tts_player.volume_db = 0.0
		_npc_tts_player.finished.connect(func() -> void:
			npc_tts_active = false
		)
		add_child(_npc_tts_player)
	return _npc_tts_player


func parse_wav_bytes_to_stream(wav_bytes: PackedByteArray) -> AudioStreamWAV:
	if wav_bytes.size() < 12:
		return null
	if wav_bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	if wav_bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null

	var found_fmt: bool = false
	var found_data: bool = false
	var audio_format: int = 0
	var channels: int = 0
	var sample_rate: int = 0
	var bits_per_sample: int = 0
	var pcm_data := PackedByteArray()

	var offset: int = 12
	var total_size: int = wav_bytes.size()
	while offset + 8 <= total_size:
		var chunk_id: String = wav_bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size: int = wav_bytes.decode_u32(offset + 4)
		var data_start: int = offset + 8
		if chunk_size < 0 or data_start + chunk_size > total_size:
			return null
		if chunk_id == "fmt ":
			if chunk_size < 16:
				return null
			audio_format = wav_bytes.decode_u16(data_start)
			channels = wav_bytes.decode_u16(data_start + 2)
			sample_rate = wav_bytes.decode_u32(data_start + 4)
			bits_per_sample = wav_bytes.decode_u16(data_start + 14)
			found_fmt = true
		elif chunk_id == "data":
			pcm_data = wav_bytes.slice(data_start, data_start + chunk_size)
			found_data = true

		var padded_size: int = chunk_size + (chunk_size & 1)
		var next_offset: int = data_start + padded_size
		if next_offset <= offset:
			return null
		offset = next_offset

	if not found_fmt or not found_data or pcm_data.is_empty():
		return null
	if audio_format != 1 or channels <= 0 or sample_rate <= 0:
		return null
	if bits_per_sample != 16 and bits_per_sample != 8:
		return null

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS if bits_per_sample == 16 else AudioStreamWAV.FORMAT_8_BITS
	stream.stereo = channels >= 2
	stream.mix_rate = sample_rate
	stream.data = pcm_data
	return stream


func speak_npc_line(text_vi: String, audio_wav_b64: String = "", voice_profile: Dictionary = {}, vietsub_segments: Array = []) -> bool:
	if _npc_tts_player != null and is_instance_valid(_npc_tts_player):
		_npc_tts_player.stop()
	var clean: String = text_vi.strip_edges()
	var clean_b64: String = audio_wav_b64.strip_edges()
	if not voice_tts_enabled or audio_muted or clean.is_empty():
		npc_tts_active = false
		return false

	if not has_native_http_bridge():
		if not clean_b64.is_empty():
			var raw_wav: PackedByteArray = Marshalls.base64_to_raw(clean_b64)
			var wav_stream: AudioStreamWAV = parse_wav_bytes_to_stream(raw_wav)
			if wav_stream != null:
				var tts_player: AudioStreamPlayer = _ensure_npc_tts_player()
				tts_player.volume_db = linear_to_db(clampf(voice_volume, 0.05, 1.0))
				tts_player.stream = wav_stream
				tts_player.play()
				npc_tts_active = true
				return true
		npc_tts_active = false
		if OS.has_feature("web"):
			var esc: String = clean.replace("\\", "\\\\").replace("'", "\\'").replace("\n", " ")
			JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.speakWebVi){window.MindClockHost.speakWebVi('%s');}" % esc)
		return false

	# Android APK host bridge: ủy quyền phát âm thanh độc quyền qua Flutter/Kotlin, không phát song song _npc_tts_player.
	emit_to_host("npcSpeakVi", {
		"textVi": clean,
		"audioWavBase64": clean_b64,
		"wavBase64": clean_b64,
		"voiceProfile": voice_profile,
		"vietsubSegments": vietsub_segments,
	})
	npc_tts_active = not clean_b64.is_empty()
	return npc_tts_active


func stop_npc_voice() -> void:
	npc_tts_active = false
	if _npc_tts_player != null and is_instance_valid(_npc_tts_player):
		_npc_tts_player.stop()
	emit_to_host("npcStopSpeak", {})
	emit_to_host("stopNpcVoice", {})
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(window.MindClockHost&&window.MindClockHost.stopWebSpeak){window.MindClockHost.stopWebSpeak();}")


func request_voice_question() -> void:
	emit_to_host("npcVoiceRecognize", {})
	toast_requested.emit("Hãy nói câu hỏi bài tập của bạn vào Microphone...")


func set_solo_study_mode(mode_id: String) -> void:
	solo_study_mode = "deep_work" if mode_id == "deep_work" else "spaced_pomodoro"
	pomodoro_phase = "FOCUS"
	burn_running = false
	burn_completed_unclaimed = false
	if solo_study_mode == "spaced_pomodoro":
		burn_clock_skin = "pomodoro_rose"
		burn_duration_minutes = 25
	else:
		burn_clock_skin = "deep_gold"
		burn_duration_minutes = 45
	burn_remaining_seconds = burn_duration_minutes * 60
	burn_clock_ticked.emit(burn_remaining_seconds, false, false)
	state_updated.emit()


var pomodoro_break_minutes: int = 5


func start_pomodoro_break_5m(break_mins: int = -1) -> void:
	var eff_break: int = clampi(break_mins if break_mins > 0 else pomodoro_break_minutes, 1, 20)
	pomodoro_break_minutes = eff_break
	solo_study_mode = "spaced_pomodoro"
	pomodoro_phase = "BREAK"
	burn_duration_minutes = eff_break
	burn_remaining_seconds = eff_break * 60
	burn_running = true
	burn_completed_unclaimed = false
	_sec_accum = 0.0
	_burn_end_unix = Time.get_unix_time_from_system() + float(burn_remaining_seconds)
	_deep_focus_check_done = false
	if solo_study_mode == "deep_work" and burn_remaining_seconds >= 180:
		var frac: float = randf_range(0.35, 0.65)
		_deep_focus_check_at_unix = Time.get_unix_time_from_system() + float(burn_remaining_seconds) * frac
	else:
		_deep_focus_check_at_unix = 0.0
	burn_clock_ticked.emit(burn_remaining_seconds, true, false)
	state_updated.emit()


func has_native_http_bridge() -> bool:
	if _native_http_bridge_override != null:
		return bool(_native_http_bridge_override)
	if not OS.has_feature("web"):
		return false
	var res = JavaScriptBridge.eval("window.MindClockHost && window.MindClockHost.hasNativeHttp ? window.MindClockHost.hasNativeHttp() : false")
	return bool(res)


func post_api_json_cors_safe(req_id: String, full_url: String, body_json: String) -> bool:
	if not has_native_http_bridge():
		return false
	var esc_id: String = req_id.replace("\\", "\\\\").replace("'", "\\'")
	var esc_url: String = full_url.replace("\\", "\\\\").replace("'", "\\'")
	var esc_tok: String = auth_token.replace("\\", "\\\\").replace("'", "\\'")
	var esc_body: String = body_json.replace("\\", "\\\\").replace("'", "\\'")
	var ok = JavaScriptBridge.eval("window.MindClockHost.postBackendJson('%s','%s','%s','%s')" % [esc_id, esc_url, esc_tok, esc_body])
	return bool(ok)


func start_burn_clock(minutes: int, skin: String, subject_code: String, goal_text: String) -> void:
	burn_duration_minutes = clampi(minutes, 1, 120)
	burn_clock_skin = skin if not skin.is_empty() else "alarm_teal"
	burn_subject = subject_code if not subject_code.is_empty() else "TOAN"
	burn_goal = goal_text if not goal_text.is_empty() else "Tập trung ôn chuyên đề"
	burn_remaining_seconds = burn_duration_minutes * 60
	burn_running = true
	burn_completed_unclaimed = false
	_sec_accum = 0.0
	_burn_end_unix = Time.get_unix_time_from_system() + float(burn_remaining_seconds)
	_deep_focus_check_done = false
	if solo_study_mode == "deep_work" and burn_remaining_seconds >= 180:
		var frac: float = randf_range(0.35, 0.65)
		_deep_focus_check_at_unix = Time.get_unix_time_from_system() + float(burn_remaining_seconds) * frac
	else:
		_deep_focus_check_at_unix = 0.0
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
	if burn_running:
		_burn_end_unix = Time.get_unix_time_from_system() + float(burn_remaining_seconds)
	else:
		if _burn_end_unix > 0.0:
			burn_remaining_seconds = maxi(0, int(ceil(_burn_end_unix - Time.get_unix_time_from_system())))
		_burn_end_unix = 0.0
	emit_to_host("burnClockToggle", {
		"running": burn_running,
		"remainingSeconds": burn_remaining_seconds,
	})
	burn_clock_ticked.emit(burn_remaining_seconds, burn_running, burn_completed_unclaimed)
	state_updated.emit()


var npc_annoy_active: bool = false


func resolve_break_check_fee_or_annoy(pay_coin_fee: bool) -> Dictionary:
	# Hình thức nhắc nhở vui bằng Xu Cafe trong game (0 trừ tiền thật, 0 trừ EXP/Chuỗi) & đồng bộ về host.
	if pay_coin_fee and coins >= 5:
		coins -= 5
		npc_annoy_active = false
		emit_to_host("spendCafeCoins", {"cost": 5, "reasonVi": "Mời Cố vấn trà bánh lúc tạm dừng/nghỉ"})
		_save_local_meta()
		state_updated.emit()
		return {"paid": true, "cost": 5, "annoying": false, "coins": coins}
	npc_annoy_active = true
	state_updated.emit()
	return {"paid": false, "cost": 0, "annoying": true, "coins": coins}


func buy_streak_shield() -> Dictionary:
	if coins < STREAK_SHIELD_COST_COINS:
		toast_requested.emit("Cần %d Xu để mua 1 Thẻ Bảo Lưu Chuỗi (hiện có %d Xu)." % [STREAK_SHIELD_COST_COINS, coins])
		return {"ok": false, "streak_shields": streak_shields, "coins": coins}
	coins -= STREAK_SHIELD_COST_COINS
	streak_shields += 1
	emit_to_host("buyStreakShield", {"cost": STREAK_SHIELD_COST_COINS, "streakShields": streak_shields, "coins": coins})
	_save_local_meta()
	toast_requested.emit("Đã mua 1 Thẻ Bảo Lưu Chuỗi (-%d Xu)! Đang giữ: %d Khiên." % [STREAK_SHIELD_COST_COINS, streak_shields])
	state_updated.emit()
	return {"ok": true, "streak_shields": streak_shields, "coins": coins}


func order_decor_item(decor_id: String) -> Dictionary:
	var target: Dictionary = {}
	for d in DECOR_CATALOG:
		if str(d.get("id", "")) == decor_id:
			target = d
			break
	if target.is_empty():
		return {"ok": false, "owned": false, "equipped": false}
	var item_name: String = str(target.get("name", "Decor"))
	var cost: int = int(target.get("cost", 20))
	if owned_decor_ids.has(decor_id):
		var now_eq: bool = false
		if equipped_decor_ids.has(decor_id):
			equipped_decor_ids.erase(decor_id)
		else:
			equipped_decor_ids.append(decor_id)
			now_eq = true
		emit_to_host("buyOrToggleDecor", {"decorId": decor_id, "itemName": item_name, "cost": 0, "equipped": now_eq})
		_save_local_meta()
		toast_requested.emit("%s: %s!" % [("Đã đặt lên bàn Solo" if now_eq else "Đã cất gọn"), item_name])
		state_updated.emit()
		return {"ok": true, "owned": true, "equipped": now_eq}

	if coins < cost:
		toast_requested.emit("Cần %d Xu để mở khóa %s (hiện có %d Xu)." % [cost, item_name, coins])
		return {"ok": false, "owned": false, "equipped": false}
	coins -= cost
	owned_decor_ids.append(decor_id)
	equipped_decor_ids.append(decor_id)
	if not has_native_http_bridge():
		_post_online_cafe_buy(decor_id, "Decor: " + item_name, cost)
	emit_to_host("buyOrToggleDecor", {"decorId": decor_id, "itemName": item_name, "cost": cost, "equipped": true})
	_save_local_meta()
	toast_requested.emit("Đã mở khóa & đặt %s lên bàn học (-%d Xu)!" % [item_name, cost])
	state_updated.emit()
	return {"ok": true, "owned": true, "equipped": true}


func finish_focus_for_checkup() -> void:
	burn_running = false
	burn_completed_unclaimed = true
	burn_clock_ticked.emit(0, false, true)
	state_updated.emit()


func complete_focus_checkout(correct_count: int, elapsed_sec: int) -> Dictionary:
	if not burn_completed_unclaimed:
		return {"reward_coins": 0, "awarded_minutes": 0, "ratio": 0.0}
	burn_running = false
	burn_completed_unclaimed = false
	var ratio: float = 0.0
	if elapsed_sec <= 90 and correct_count >= 2:
		ratio = 1.0
	elif elapsed_sec <= 90 and correct_count == 1:
		ratio = 0.5
	var full_coins: int = 15 if burn_duration_minutes < 25 else (20 if burn_duration_minutes < 45 else 40)
	var reward_coins: int = int(round(float(full_coins) * ratio))
	var awarded_minutes: int = int(round(float(burn_duration_minutes) * ratio))
	coins += reward_coins
	if ratio >= 1.0:
		xp += 12
	elif ratio > 0.0:
		xp += 6
	today_focus_minutes += awarded_minutes
	var bonus_solo: int = 2 if (awarded_minutes > 0 and served_drink_id == "combo-morning-tray") else 0
	if awarded_minutes > 0:
		coins += bonus_solo
		reward_coins += bonus_solo
		bump_daily_quest("solo_focus", 1)
	burn_remaining_seconds = burn_duration_minutes * 60
	_save_local_meta()
	if awarded_minutes > 0:
		_post_online_wallet_earn("burn_clock", "%s_%d" % [peer_id, Time.get_unix_time_from_system()], awarded_minutes)
	emit_to_host("burnClockClaim", {
		"rewardCoins": reward_coins,
		"durationMinutes": awarded_minutes,
		"awardedMinutes": awarded_minutes,
		"correctCount": correct_count,
		"elapsedSeconds": elapsed_sec,
		"coins": coins,
	})
	if reward_coins > 0:
		toast_requested.emit("Chốt ca %d/3 câu! +%d Xu · +%d phút học thật" % [correct_count, reward_coins, awarded_minutes])
	else:
		toast_requested.emit("Chưa đạt bài chốt ca 90 giây nên ca này không cộng phút học thật và Xu.")
	burn_clock_ticked.emit(burn_remaining_seconds, false, false)
	state_updated.emit()
	return {
		"reward_coins": reward_coins,
		"awarded_minutes": awarded_minutes,
		"ratio": ratio,
	}


func claim_burn_clock_reward() -> int:
	return int(complete_focus_checkout(3, 30).get("reward_coins", 0))


func order_menu_item(item_id: String) -> bool:
	for item in MENU_ITEMS:
		if item["id"] == item_id:
			var cost := int(item["cost"])
			if coins < cost:
				toast_requested.emit("Chưa đủ Xu (%d/%d Xu) — vào Phòng Tập Trung hoặc Thách Đấu Đề 3 Phần để nhận thêm Xu nhé!" % [coins, cost])
				return false
			coins -= cost
			served_drink_id = item_id
			owned_drinks[item_id] = true
			_save_local_meta()
			if not has_native_http_bridge():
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


func get_active_drink_buff() -> Dictionary:
	match served_drink_id:
		"ca-phe-sua-da":
			return {"label": "Cà phê (+3s Đòn Mạnh)", "crit_window_ms": 21000, "insight_bonus": 0.0, "combo3_heal": 0, "opening_shield": false, "mp_bonus": 0, "coin_bonus": 0}
		"tra-dao-cam-sa":
			return {"label": "Trà đào (+15% Lí thuyết)", "crit_window_ms": 18000, "insight_bonus": 0.15, "combo3_heal": 0, "opening_shield": false, "mp_bonus": 0, "coin_bonus": 0}
		"soda-viet-quat":
			return {"label": "Soda (x3 hồi +12 TL)", "crit_window_ms": 18000, "insight_bonus": 0.0, "combo3_heal": 12, "opening_shield": false, "mp_bonus": 0, "coin_bonus": 0}
		"banh-mi-cafe":
			return {"label": "Bánh mì (Khiên đòn đầu)", "crit_window_ms": 18000, "insight_bonus": 0.0, "combo3_heal": 0, "opening_shield": true, "mp_bonus": 0, "coin_bonus": 0}
		"tiramisu-cup":
			return {"label": "Tiramisu (+10 Nội lực)", "crit_window_ms": 18000, "insight_bonus": 0.0, "combo3_heal": 0, "opening_shield": false, "mp_bonus": 10, "coin_bonus": 0}
		"combo-morning-tray":
			return {"label": "Combo (+5 Xu thắng)", "crit_window_ms": 18000, "insight_bonus": 0.0, "combo3_heal": 0, "opening_shield": false, "mp_bonus": 0, "coin_bonus": 5}
		_:
			return {"label": "", "crit_window_ms": 18000, "insight_bonus": 0.0, "combo3_heal": 0, "opening_shield": false, "mp_bonus": 0, "coin_bonus": 0}


func award_boss_victory(stage: int) -> int:
	var clamped_stage := clampi(stage, 0, 10)
	var buff: Dictionary = get_active_drink_buff()
	var reward := 25 + clamped_stage * 4 + int(buff.get("coin_bonus", 0))
	coins += reward
	xp += 20 + clamped_stage * 5
	just_defeated_boss_level = stage
	bump_daily_quest("arena_match", 1)
	last_battle_result = "victory"
	combat_win_streak += 1
	consecutive_wrong_answers = 0
	var clean_subj := active_boss_subject.strip_edges().to_upper()
	if not clean_subj.is_empty() and not cleared_boss_subjects.has(clean_subj):
		cleared_boss_subjects.append(clean_subj)
	_save_local_meta()
	stage_level = stage + 1
	_post_online_wallet_earn("boss_victory", "group_match_%d_%d" % [stage, Time.get_unix_time_from_system()], clamped_stage)
	emit_to_host("bossVictory", {
		"stageCleared": stage,
		"rewardCoins": reward,
		"coins": coins,
	})
	state_updated.emit()
	return reward


# ==================== T138: PERSONA ENGINE, RAID PARTY 1..4 & TEAM PVP 1v1/2v2/3v3 ====================

func get_npc_persona_badge_vi(slug: String) -> String:
	var meta: Dictionary = NPC_PERSONA_ARCHETYPES.get(slug, {"label": "Cố vấn đồng hành"})
	return str(meta.get("label", "Cố vấn đồng hành"))


func get_player_persona_context_payload() -> Dictionary:
	return {
		"winStreak": maxi(combat_win_streak, streak),
		"studyStreakDays": streak,
		"consecutiveWrong": consecutive_wrong_answers,
		"daysInactive": days_inactive,
		"justDefeatedBossLevel": just_defeated_boss_level,
		"activePartySize": maxi(1, raid_members.size()),
		"lastBattleResult": last_battle_result if not last_battle_result.is_empty() else null,
	}


func get_npc_contextual_greeting(slug: String, fallback_default: String = "") -> String:
	var meta: Dictionary = NPC_PERSONA_ARCHETYPES.get(slug, {"arch": "CHEERFUL_ENTHUSIAST"})
	var arch: String = str(meta.get("arch", "CHEERFUL_ENTHUSIAST"))
	var cleared_n: int = cleared_boss_subjects.size()

	if just_defeated_boss_level >= 1 or last_battle_result == "victory":
		match arch:
			"GRUFF_WARMHEART":
				return "Qua được Boss Cấp %d rồi đấy (%d/12 môn sáng). Nghỉ tay tí rồi đi tiếp!" % [maxi(1, just_defeated_boss_level), cleared_n]
			"CALM_SCHOLAR":
				return "Boss Cấp %d đã hạ (%d/12 môn sáng). Nhịp học đang ổn định lắm." % [maxi(1, just_defeated_boss_level), cleared_n]
			"STRICT_MASTER":
				return "Tốt! Xong Boss Cấp %d (%d/12 môn sáng). Giữ kỷ luật này sang bài mới." % [maxi(1, just_defeated_boss_level), cleared_n]
			_:
				return "Xong Boss Cấp %d rồi (%d/12 môn sáng)! Vào Quầy Nước nghỉ một nhịp nha." % [maxi(1, just_defeated_boss_level), cleared_n]

	if consecutive_wrong_answers >= 2:
		match arch:
			"GRUFF_WARMHEART":
				return "Sai liền %d câu là do vội đấy. Chậm lại, xem lại bước 1 nhé." % consecutive_wrong_answers
			"CALM_SCHOLAR":
				return "Vấp %d câu để lộ đúng chỗ hổng. Ta gỡ từ điều kiện gốc trước." % consecutive_wrong_answers
			"STRICT_MASTER":
				return "Dừng lại! Sai %d câu rồi — đọc kỹ giả thiết trước khi chọn." % consecutive_wrong_answers
			_:
				return "Vấp %d câu không sao đâu. Hít sâu một nhịp rồi gỡ từng bước nhé." % consecutive_wrong_answers

	if days_inactive >= 3:
		match arch:
			"GRUFF_WARMHEART":
				return "Vắng %d ngày rồi đấy. Khởi động 1 câu nhẹ để vào guồng lại nào." % days_inactive
			"CALM_SCHOLAR":
				return "%d ngày tạm nghỉ — một câu trọng tâm sẽ khơi lại mạch nhớ ngay." % days_inactive
			"STRICT_MASTER":
				return "Nghỉ %d ngày hơi lâu rồi. Hôm nay ngồi đúng giờ, làm 15 phút trước." % days_inactive
			_:
				return "Mừng bạn quay lại sau %d ngày! Chạy gọn 1 ca 15 phút khởi động nha." % days_inactive

	var eff_streak: int = maxi(combat_win_streak, streak)
	if eff_streak >= 3:
		match arch:
			"GRUFF_WARMHEART":
				return "Chuỗi %d rồi đấy. Coi chừng sập bẫy đơn vị ở câu kế!" % eff_streak
			"CALM_SCHOLAR":
				return "Mạch %d lượt chuẩn. Giữ nhịp này, sương mù sẽ tan dần." % eff_streak
			"STRICT_MASTER":
				return "Chuỗi %d — đừng chủ quan ở bước biến đổi cuối." % eff_streak
			_:
				return "Chuỗi %d đẹp lắm! Giữ nhịp vào Solo hoặc Sân Boss nhé." % eff_streak

	return fallback_default


func _load_boss_balance_config() -> Dictionary:
	const FALLBACK := {
		"baseHp": 160,
		"hpPerBossLevel": 34,
		"partyMultipliers": {"1": 1.0, "2": 1.5, "3": 1.9, "4": 2.25},
		"counterBase": 14,
		"counterPerLevelCap10": 2,
		"counterPerLevelAbove10": 1,
		"highVoltageBonus": 5,
	}
	const CFG_PATH := "res://data/boss_balance_config.json"
	if FileAccess.file_exists(CFG_PATH):
		var raw: String = FileAccess.get_file_as_string(CFG_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			return parsed as Dictionary
	return FALLBACK


func toggle_raid_ai_allies(force_val = null) -> bool:
	raid_include_ai_allies = bool(force_val) if force_val != null else (not raid_include_ai_allies)
	setup_raid_lobby(raid_mode, raid_target_party_size, active_boss_subject, raid_include_ai_allies)
	return raid_include_ai_allies


func setup_raid_lobby(mode_str: String, party_size: int, subject_code: String, include_ai = null) -> void:
	raid_mode = "solo" if mode_str == "solo" else "coop"
	raid_target_party_size = 1 if raid_mode == "solo" else clampi(party_size, 2, 4)
	if include_ai != null:
		raid_include_ai_allies = bool(include_ai)
	active_boss_subject = subject_code.strip_edges().to_upper()
	if not SUBJECT_BOSS_ROSTER.has(active_boss_subject):
		active_boss_subject = "TOAN"
	raid_room_code = "RAID-%04d" % (1000 + ( abs(active_boss_subject.hash() + stage_level * 137) % 8999 ))
	raid_status = "LOBBY"
	raid_party_combo = 0
	raid_max_combo = 0

	var bal: Dictionary = _load_boss_balance_config()
	var base_hp: int = int(bal.get("baseHp", 160)) + (stage_level - 1) * int(bal.get("hpPerBossLevel", 34))
	var mult_map: Dictionary = bal.get("partyMultipliers", {}) if bal.get("partyMultipliers", null) is Dictionary else {}
	var party_mult: float = float(mult_map.get(str(clampi(raid_target_party_size, 1, 4)), 1.0))
	raid_boss_max_hp = int(round(base_hp * party_mult))
	raid_boss_hp = raid_boss_max_hp
	raid_shield_active = false
	raid_inventory = {"shield": 0, "swap_turn": 0, "fifty_fifty": 0}

	var bspec: Dictionary = get_boss_for_subject(active_boss_subject)
	raid_last_bark_vi = "%s: \"Muốn vượt ải Cấp %d môn %s thì hãy điểm danh và thử tốc độ giải đề xem nào!\"" % [
		str(bspec.get("name", "Boss THPT")),
		stage_level,
		subject_label_vi(active_boss_subject),
	]

	raid_members.clear()
	raid_members.append({
		"alias": player_alias,
		"hero_id": hero_id,
		"role": "Đội trưởng",
		"hp": 100,
		"max_hp": 100,
		"mp": 40,
		"max_mp": 100,
		"atk": 42 + stage_level * 3,
		"is_ready": raid_mode == "solo",
		"is_bot": false,
		"is_empty_slot": false,
		"total_damage": 0,
	})

	if raid_mode == "coop":
		var preset_allies: Array[Dictionary] = [
			{"alias": "Gia Huy", "hero_id": "gia-huy", "role": "Hộ Vệ Giáp Sắt", "hp": 115, "atk": 32},
			{"alias": "Linh Bạn Học", "hero_id": "linh-ban-hoc", "role": "Pháp Sư Giải Đề", "hp": 95, "atk": 38},
			{"alias": "Minh Khôi", "hero_id": "khoi-chuyen-sinh", "role": "Chiến Thuật Gia", "hp": 105, "atk": 35},
		]
		for idx in range(raid_target_party_size - 1):
			if raid_include_ai_allies:
				var p: Dictionary = preset_allies[idx % preset_allies.size()]
				raid_members.append({
					"alias": "%s [AI]" % str(p["alias"]),
					"hero_id": str(p["hero_id"]),
					"role": "%s · Đồng hành AI" % str(p["role"]),
					"hp": int(p["hp"]),
					"max_hp": int(p["hp"]),
					"mp": 35,
					"max_mp": 100,
					"atk": int(p["atk"]) + stage_level * 2,
					"is_ready": true,
					"is_bot": true,
					"is_empty_slot": false,
					"total_damage": 0,
				})
			else:
				raid_members.append({
					"alias": "Vị trí #%d · Trống" % (idx + 2),
					"hero_id": "",
					"role": "Chờ bạn bè nhập mã #%s\n(Hoặc bấm + Ghép AI)" % raid_room_code,
					"hp": 100,
					"max_hp": 100,
					"mp": 0,
					"max_mp": 100,
					"atk": 0,
					"is_ready": false,
					"is_bot": false,
					"is_empty_slot": true,
					"total_damage": 0,
				})
	state_updated.emit()


func use_local_raid_item(item_id: String) -> Dictionary:
	if raid_status != "IN_BATTLE" or raid_members.is_empty():
		return {"ok": false, "msg": "Chỉ dùng trợ giúp khi đang trong trận."}
	var owned: int = int(raid_inventory.get(item_id, 0))
	if owned <= 0:
		return {"ok": false, "msg": "Chưa có trợ giúp này (đạt 3 câu đúng liên tiếp để nhận)."}
	var mp_cost: int = 20
	var item_label: String = item_id
	for s in RPG_TACTICAL_ITEMS_GD:
		if str(s.get("id", "")) == item_id:
			mp_cost = int(s.get("mp", 20))
			item_label = str(s.get("label", item_id))
			break
	var leader: Dictionary = raid_members[0]
	if int(leader.get("mp", 0)) < mp_cost:
		return {"ok": false, "msg": "Cần %d Nội lực để dùng %s." % [mp_cost, item_label]}
	raid_inventory[item_id] = owned - 1
	leader["mp"] = int(leader.get("mp", 0)) - mp_cost
	var note: String = ""
	if item_id == "shield":
		raid_shield_active = true
		note = "Khiên thần bật! Chặn 1 lần trả lời sai."
	elif item_id == "swap_turn":
		note = "Đảo lượt sang câu tiếp theo (không mất thể lực)."
	elif item_id == "fifty_fifty":
		note = "Đã loại bỏ 2 phương án sai!"
	raid_last_bark_vi = "[Trợ giúp] %s: %s" % [item_label, note]
	state_updated.emit()
	return {"ok": true, "item_id": item_id, "label": item_label, "msg": note}


func toggle_player_raid_ready() -> bool:
	if raid_members.is_empty():
		setup_raid_lobby("solo", 1, active_boss_subject)
	raid_members[0]["is_ready"] = not bool(raid_members[0]["is_ready"])
	state_updated.emit()
	return bool(raid_members[0]["is_ready"])


func can_start_raid_battle() -> bool:
	if raid_members.is_empty():
		return false
	for m in raid_members:
		if bool(m.get("is_empty_slot", false)):
			return false
		if not bool(m.get("is_ready", false)):
			return false
	return true


func start_raid_battle() -> bool:
	if not can_start_raid_battle():
		return false
	raid_status = "IN_BATTLE"
	raid_party_combo = 0
	raid_phase = 1
	_raid_opening_shield_used = false
	raid_boss_hp = raid_boss_max_hp
	var bspec: Dictionary = get_boss_for_subject(active_boss_subject)
	var buff: Dictionary = get_active_drink_buff()
	var p1_line: String = str(bspec.get("p1_bark", "Giải đúng & nhanh để phá lá chắn!"))
	var buff_note: String = (" · Mang: %s" % str(buff["label"])) if not str(buff["label"]).is_empty() else ""
	raid_last_bark_vi = "[Pha 1] %s: \"%s\"%s" % [str(bspec.get("name", "Đối thủ THPT")), p1_line, buff_note]
	state_updated.emit()
	return true


func resolve_raid_combat_turn(is_correct: bool, accuracy_pts: int, elapsed_ms: int, use_ultimate: bool = false, knowledge_kind: String = "calculation") -> Dictionary:
	if raid_members.is_empty():
		setup_raid_lobby("solo", 1, active_boss_subject)
		raid_status = "IN_BATTLE"

	var leader: Dictionary = raid_members[0]
	var bspec: Dictionary = get_boss_for_subject(active_boss_subject)
	var buff: Dictionary = get_active_drink_buff()
	var mech_id: String = str(bspec.get("mechanic_id", ""))
	var is_insight_q: bool = (knowledge_kind in ["theory", "concept_trap"])
	var is_crit: bool = false
	var did_ult: bool = false
	var total_dmg: int = 0
	var counter_dmg: int = 0
	var phase_changed: bool = false
	var boss_healed: int = 0

	var hit_boss: bool = is_correct or accuracy_pts >= 75
	var shield_blocked: bool = false
	var dropped_item_label: String = ""
	if hit_boss:
		raid_party_combo += 1
		raid_max_combo = maxi(raid_max_combo, raid_party_combo)
		combat_win_streak += 1
		consecutive_wrong_answers = 0
		is_crit = (elapsed_ms <= int(buff.get("crit_window_ms", 18000)) and accuracy_pts >= 100)
		var acc_scale: float = clampf(float(accuracy_pts) / 100.0, 0.65, 1.0)

		if use_ultimate and int(leader["mp"]) >= 100:
			did_ult = true
			leader["mp"] = 0
			for m in raid_members:
				if int(m["hp"]) > 0:
					m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + 12)
		else:
			leader["mp"] = mini(100, int(leader["mp"]) + (35 if is_crit else 25) + int(buff.get("mp_bonus", 0)))

		if int(buff.get("combo3_heal", 0)) > 0 and raid_party_combo > 0 and (raid_party_combo % 3) == 0:
			for m in raid_members:
				if int(m["hp"]) > 0:
					m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + int(buff["combo3_heal"]))

		# Đúng 3 câu liên tiếp rơi 1 trợ giúp làm đề (Khiên thần / Đảo lượt / 50/50)
		if raid_party_combo > 0 and (raid_party_combo % 3) == 0:
			var pick_i: int = (raid_party_combo + elapsed_ms) % RPG_TACTICAL_ITEMS_GD.size()
			var picked_item: Dictionary = RPG_TACTICAL_ITEMS_GD[pick_i]
			var pid: String = str(picked_item["id"])
			raid_inventory[pid] = int(raid_inventory.get(pid, 0)) + 1
			dropped_item_label = str(picked_item["label"])

		var crit_mult: float = 1.5 if is_crit else 1.0
		var ult_mult: float = 2.0 if did_ult else 1.0
		var insight_mult: float = 1.0 + (0.30 if (is_insight_q and mech_id == "insight_weak") else 0.0) + (float(buff.get("insight_bonus", 0.0)) if is_insight_q else 0.0)
		var combo_mult: float = 1.0 + float(mini(raid_party_combo - 1, 8)) * 0.14
		var player_hit: int = int(round(float(leader["atk"]) * acc_scale * crit_mult * ult_mult * insight_mult * combo_mult))
		var ally_chain: int = 0
		for i in range(1, raid_members.size()):
			var ally: Dictionary = raid_members[i]
			if int(ally["hp"]) > 0:
				var c_hit: int = int(round(float(ally["atk"]) * 0.45))
				ally["total_damage"] = int(ally["total_damage"]) + c_hit
				ally["mp"] = mini(100, int(ally["mp"]) + 20)
				ally_chain += c_hit

		total_dmg = player_hit + ally_chain
		leader["total_damage"] = int(leader["total_damage"]) + player_hit
		raid_boss_hp = maxi(0, raid_boss_hp - total_dmg)

		var drop_note: String = (" · Nhận %s!" % dropped_item_label) if not dropped_item_label.is_empty() else ""
		if raid_boss_hp <= 0:
			raid_status = "VICTORY"
			raid_last_bark_vi = "%s đã được giải phóng khỏi Sương Mù Trì Hoãn! Tiến độ Chương: %d/12 môn." % [str(bspec.get("name", "Đối thủ")), mini(12, cleared_boss_subjects.size() + (0 if cleared_boss_subjects.has(active_boss_subject) else 1))]
		elif raid_phase == 1 and float(raid_boss_hp) / maxf(1.0, float(raid_boss_max_hp)) <= 0.50:
			raid_phase = 2
			phase_changed = true
			raid_last_bark_vi = "[PHA 2 · CUỒNG NỘ] %s: \"%s\"%s" % [str(bspec.get("name", "Đối thủ")), str(bspec.get("p2_bark", "Cẩn thận! Ta tăng tốc đây!")), drop_note]
		elif is_crit or did_ult:
			raid_last_bark_vi = "%s: \"Đòn %s vừa rồi xuyên qua lá chắn rồi!\"%s" % [
				str(bspec.get("name", "Đối thủ")),
				"TUYỆT KỸ 2.0x" if did_ult else "MẠNH 1.5x",
				drop_note,
			]
		elif is_insight_q and insight_mult > 1.05:
			raid_last_bark_vi = "HIỂU BẢN CHẤT! Đánh trúng điểm yếu lí thuyết (-%d TL · x%d)%s!" % [total_dmg, raid_party_combo, drop_note]
		else:
			raid_last_bark_vi = "Liên kích chuẩn xác (-%d TL · Chuỗi x%d)%s!" % [total_dmg, raid_party_combo, drop_note]
	elif raid_shield_active:
		raid_shield_active = false
		shield_blocked = true
		raid_last_bark_vi = "Khiên thần chặn đứng phản đòn! Giữ nguyên Thể lực & Chuỗi x%d." % raid_party_combo
	else:
		var lost_combo: int = raid_party_combo
		raid_party_combo = 0
		combat_win_streak = 0
		consecutive_wrong_answers += 1
		var bal_c: Dictionary = _load_boss_balance_config()
		counter_dmg = int(bal_c.get("counterBase", 14)) + mini(stage_level, 10) * int(bal_c.get("counterPerLevelCap10", 2)) + maxi(0, stage_level - 10) * int(bal_c.get("counterPerLevelAbove10", 1)) + (int(bal_c.get("highVoltageBonus", 5)) if mech_id == "high_voltage" else 0)
		if bool(buff.get("opening_shield", false)) and not _raid_opening_shield_used:
			_raid_opening_shield_used = true
			counter_dmg = int(round(float(counter_dmg) * 0.5))
		if mech_id == "armor_regen" and raid_phase == 2 and knowledge_kind == "concept_trap":
			boss_healed = 8
			raid_boss_hp = mini(raid_boss_max_hp, raid_boss_hp + boss_healed)
		for m in raid_members:
			m["hp"] = maxi(0, int(m["hp"]) - counter_dmg)
		var regen_note: String = (" · Boss hồi +%d HP!" % boss_healed) if boss_healed > 0 else ""
		raid_last_bark_vi = "%s phản đòn! Gãy chuỗi x%d · -%d Thể lực%s" % [
			str(bspec.get("name", "Đối thủ")),
			lost_combo,
			counter_dmg,
			regen_note,
		]
		var all_down: bool = true
		for m in raid_members:
			if int(m["hp"]) > 0:
				all_down = false
				break
		if all_down:
			raid_status = "DEFEAT"
			last_battle_result = "defeat"

	state_updated.emit()
	return {
		"is_correct": is_correct,
		"is_crit": is_crit,
		"is_ultimate": did_ult,
		"shield_blocked": shield_blocked,
		"dropped_item": dropped_item_label,
		"total_damage": total_dmg,
		"counter_damage": counter_dmg,
		"boss_healed": boss_healed,
		"phase": raid_phase,
		"phase_changed": phase_changed,
		"combo": raid_party_combo,
		"boss_hp": raid_boss_hp,
		"boss_max_hp": raid_boss_max_hp,
		"raid_status": raid_status,
		"bark_vi": raid_last_bark_vi,
	}


func setup_team_pvp_lobby(fmt: String, subject_code: String) -> void:
	team_pvp_format = fmt if fmt in ["1v1", "2v2", "3v3"] else "2v2"
	var t_size: int = int(team_pvp_format.substr(0, 1))
	burn_subject = subject_code.strip_edges().to_upper()
	if not SUBJECT_BOSS_ROSTER.has(burn_subject):
		burn_subject = "TOAN"
	team_pvp_code = "PVP-%04d" % (1000 + (abs(burn_subject.hash() + t_size * 313) % 8999))
	team_pvp_status = "LOBBY"
	team_pvp_winner = ""
	team_pvp_last_reward_vi = ""

	team_alpha_members = [{
		"alias": player_alias,
		"hero_id": hero_id,
		"accuracy_pts": 0,
		"speed_pts": 0,
		"score": 0,
		"is_ready": true,
		"is_bot": false,
	}]
	var alpha_pool: Array[String] = ["Gia Huy", "Minh Khôi"]
	for i in range(t_size - 1):
		team_alpha_members.append({
			"alias": alpha_pool[i % alpha_pool.size()],
			"hero_id": "gia-huy",
			"accuracy_pts": 0,
			"speed_pts": 0,
			"score": 0,
			"is_ready": true,
			"is_bot": true,
		})

	team_omega_members.clear()
	var omega_pool: Array[String] = ["Bảo Trân", "Quốc Anh", "Thảo Vy"]
	for j in range(t_size):
		team_omega_members.append({
			"alias": omega_pool[j % omega_pool.size()],
			"hero_id": "linh-ban-hoc",
			"accuracy_pts": 0,
			"speed_pts": 0,
			"score": 0,
			"is_ready": true,
			"is_bot": true,
		})
	state_updated.emit()


func start_team_pvp_race() -> void:
	if team_alpha_members.is_empty() or team_omega_members.is_empty():
		setup_team_pvp_lobby(team_pvp_format, burn_subject)
	team_pvp_status = "IN_PROGRESS"
	for m in team_alpha_members:
		m["accuracy_pts"] = 0
		m["speed_pts"] = 0
		m["score"] = 0
	for m in team_omega_members:
		m["accuracy_pts"] = 0
		m["speed_pts"] = 0
		m["score"] = 0
	state_updated.emit()


func record_team_pvp_turn(q_idx: int, is_correct: bool, acc_pts: int, elapsed_ms: int) -> Dictionary:
	if team_alpha_members.is_empty() or team_omega_members.is_empty():
		setup_team_pvp_lobby(team_pvp_format, burn_subject)
		team_pvp_status = "IN_PROGRESS"

	var spd_pts: int = 0
	if acc_pts >= 50 and elapsed_ms >= 2500:
		spd_pts = maxi(6, int(round(40.0 * maxf(0.0, 1.0 - float(elapsed_ms) / 45000.0))))
	team_alpha_members[0]["accuracy_pts"] = int(team_alpha_members[0]["accuracy_pts"]) + acc_pts
	team_alpha_members[0]["speed_pts"] = int(team_alpha_members[0]["speed_pts"]) + spd_pts
	team_alpha_members[0]["score"] = int(team_alpha_members[0]["score"]) + acc_pts + spd_pts

	# Đồng đội Alpha & đối thủ Omega cùng giải đúng bộ đề chung ở nhịp thời gian thực
	var seed_base: int = abs((team_pvp_code + str(q_idx)).hash())
	for i in range(1, team_alpha_members.size()):
		var a_hit: bool = ((seed_base + i) % 4) != 0
		var a_gain: int = (100 + 22) if a_hit else 0
		team_alpha_members[i]["score"] = int(team_alpha_members[i]["score"]) + a_gain
	for j in range(team_omega_members.size()):
		var o_hit: bool = ((seed_base + j + 1) % 3) != 0
		var o_gain: int = (100 + 18) if o_hit else 0
		team_omega_members[j]["score"] = int(team_omega_members[j]["score"]) + o_gain

	state_updated.emit()
	return get_team_pvp_scoreboard()


func get_team_pvp_scoreboard() -> Dictionary:
	var a_total: int = 0
	for m in team_alpha_members:
		a_total += int(m.get("score", 0))
	var o_total: int = 0
	for m in team_omega_members:
		o_total += int(m.get("score", 0))
	return {
		"format": team_pvp_format,
		"code": team_pvp_code,
		"alpha_score": a_total,
		"omega_score": o_total,
		"alpha_count": team_alpha_members.size(),
		"omega_count": team_omega_members.size(),
	}


func finalize_team_pvp_result() -> Dictionary:
	var sb: Dictionary = get_team_pvp_scoreboard()
	var a_sc: int = int(sb["alpha_score"])
	var o_sc: int = int(sb["omega_score"])
	team_pvp_status = "FINISHED"
	var won: bool = a_sc >= o_sc
	team_pvp_winner = "ALPHA" if won else "OMEGA"
	var opp_elo: int = 1000 + (stage_level - 1) * 40
	var elo_before: int = pvp_elo
	var elo_res: Dictionary = apply_shifted_logistic_elo(pvp_elo, opp_elo, won, 0.0, 24.0)
	pvp_elo = int(elo_res["after"])
	var elo_delta: int = int(elo_res["delta"])
	pvp_matches_count += 1
	bump_daily_quest("arena_match", 1)
	var ts_pvp: int = int(Time.get_unix_time_from_system())
	var pvp_mode: String = "team_pvp_" + team_pvp_format
	var pvp_idem: String = ("mc_%d_%s_%s" % [ts_pvp, pvp_mode, team_pvp_code]).substr(0, 120)
	_append_match_ledger({
		"idempotency_key": pvp_idem,
		"ts": ts_pvp,
		"subject": burn_subject,
		"mode": pvp_mode,
		"item_id": team_pvp_code.substr(0, 120),
		"tier": compute_target_difficulty_tier(burn_subject),
		"assisted": false,
		"elapsed_ms": 0,
		"rapid_guess": false,
		"correct": won,
		"delta_elo": elo_delta,
		"elo_after": pvp_elo,
	})
	_save_local_meta()
	var reward_coins: int = 32 if won else 16
	var reward_xp: int = 55 if won else 25
	var item_vi: String = "Huy Hiệu Đồng Đội & Trà Đào Hồi Sức" if won else "Kẹo Bạc Hà Tỉnh Táo"
	coins += reward_coins
	xp += reward_xp
	if won:
		combat_win_streak += 1
		last_battle_result = "pvp_win"
	team_pvp_last_reward_vi = "ĐỘI THẮNG: %s (%d vs %d điểm) · Phong độ Nhóm: %d → %d (%+d · Bậc %s)\nThưởng: +%d EXP, +%d Xu & [%s]" % [
		"ĐỘI ĐỎ · ALPHA" if won else "ĐỘI XANH · OMEGA",
		a_sc,
		o_sc,
		elo_before,
		pvp_elo,
		elo_delta,
		elo_rank_label_vi(pvp_elo),
		reward_xp,
		reward_coins,
		item_vi,
	]
	state_updated.emit()
	return {
		"winner": team_pvp_winner,
		"alpha_score": a_sc,
		"omega_score": o_sc,
		"reward_coins": reward_coins,
		"reward_xp": reward_xp,
		"reward_item_vi": item_vi,
		"summary_vi": team_pvp_last_reward_vi,
	}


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
	if d.has("streakShields"):
		streak_shields = int(d["streakShields"])
	if d.get("ownedDecorIds") is Array:
		for did in d["ownedDecorIds"]:
			var sd := str(did).strip_edges()
			if not sd.is_empty() and not owned_decor_ids.has(sd):
				owned_decor_ids.append(sd)
	if d.get("equippedDecorIds") is Array:
		equipped_decor_ids.clear()
		for eid in d["equippedDecorIds"]:
			var se := str(eid).strip_edges()
			if not se.is_empty() and owned_decor_ids.has(se) and not equipped_decor_ids.has(se):
				equipped_decor_ids.append(se)
	if d.has("xp"):
		xp = int(d["xp"])
	if d.has("streak"):
		streak = int(d["streak"])
	if d.has("todayFocusMinutes"):
		today_focus_minutes = maxi(today_focus_minutes, int(d["todayFocusMinutes"]))
	if d.has("totalPracticedCount"):
		total_practiced_in_cafe = maxi(total_practiced_in_cafe, int(d["totalPracticedCount"]))
	if d.has("audioMuted"):
		audio_muted = bool(d["audioMuted"])
	if d.has("bgmVolume"):
		bgm_volume = clampf(float(d["bgmVolume"]), 0.0, 1.0)
	if d.has("sfxVolume"):
		sfx_volume = clampf(float(d["sfxVolume"]), 0.0, 1.0)
	if d.has("voiceVolume"):
		voice_volume = clampf(float(d["voiceVolume"]), 0.0, 1.0)
	if d.has("reduceMotion"):
		reduce_motion = bool(d["reduceMotion"])
	if d.has("fpsLimit"):
		Engine.max_fps = clampi(int(d["fpsLimit"]), 24, 120)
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
		var next_ch := str(d["channelId"])
		if next_ch != current_channel_id:
			current_channel_id = next_ch
			if lobby_completed:
				join_world_channel(next_ch)
	if d.has("subjectCode") and str(d["subjectCode"]).strip_edges().length() > 0:
		var incoming_subj := str(d["subjectCode"]).strip_edges().to_upper()
		if SUBJECT_BOSS_ROSTER.has(incoming_subj):
			burn_subject = incoming_subj
			if d.get("lockBossSubject", false):
				active_boss_subject = incoming_subj
	if d.has("initialZone") and str(d["initialZone"]).strip_edges().length() > 0:
		pending_auto_zone = str(d["initialZone"]).strip_edges()
	var host_set_matrix: bool = false
	if d.has("activeMatrixId") and str(d["activeMatrixId"]).strip_edges().length() > 0:
		apply_active_matrix({
			"matrixId": str(d.get("activeMatrixId", "")),
			"titleVi": str(d.get("activeMatrixTitle", "Ma trận ôn tập")),
			"subjectCode": str(d.get("activeMatrixSubject", burn_subject)),
			"topics": d.get("activeMatrixTopics", []),
		})
		host_set_matrix = true
	if d.get("autoEnterCafe", false) and not lobby_completed:
		external_action_requested.emit("enter_cafe")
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
		if not host_set_matrix:
			fetch_online_active_matrix("personal")
		if lobby_completed:
			_connect_ws_if_available()
	state_updated.emit()
	burn_clock_ticked.emit(burn_remaining_seconds, burn_running, burn_completed_unclaimed)


func emit_to_host(event_type: String, data: Dictionary) -> void:
	last_host_event_name = event_type
	last_host_event_data = data.duplicate(true)
	host_event_log.append({"event": event_type, "data": last_host_event_data})
	if host_event_log.size() > 16:
		host_event_log.pop_front()
	if not OS.has_feature("web"):
		return
	var payload := JSON.stringify({"event": event_type, "data": data})
	var escaped := payload.replace("\\", "\\\\").replace("'", "\\'")
	JavaScriptBridge.eval("if(window.MindClockHost){window.MindClockHost.emitToNative('%s');}" % escaped)


func _setup_web_bridge() -> void:
	if not OS.has_feature("web"):
		return
	_js_callback_ref = JavaScriptBridge.create_callback(_on_js_host_state)
	_js_native_http_ref = JavaScriptBridge.create_callback(_on_js_native_http)
	_js_joy_ref = JavaScriptBridge.create_callback(_on_js_set_joy)
	_js_action_ref = JavaScriptBridge.create_callback(_on_js_trigger_action)
	var win := JavaScriptBridge.get_interface("window")
	if win != null:
		win._godotReceiveHostState = _js_callback_ref
		win._godotReceiveNativeHttp = _js_native_http_ref
		win._godotSetJoy = _js_joy_ref
		win._godotTriggerAction = _js_action_ref
		var pending = JavaScriptBridge.eval("window.MindClockHost && window.MindClockHost.pendingState ? JSON.stringify(window.MindClockHost.pendingState) : ''")
		if pending is String and not pending.is_empty():
			apply_host_json(pending)
	emit_to_host("godotReady", {"version": "godot-4.3-mindclock-t169"})


func _on_js_set_joy(args: Array) -> void:
	if args.size() < 2:
		external_joy_vector = Vector2.ZERO
		return
	var jx: float = clampf(float(args[0]), -1.0, 1.0)
	var jy: float = clampf(float(args[1]), -1.0, 1.0)
	external_joy_vector = Vector2(jx, jy)
	if external_joy_vector.length_squared() > 0.02:
		external_joy_moved.emit(external_joy_vector)


func _on_js_trigger_action(args: Array) -> void:
	if args.is_empty():
		return
	external_action_requested.emit(str(args[0]))


func _on_js_native_http(args: Array) -> void:
	if args.is_empty():
		return
	var parsed = JSON.parse_string(str(args[0]))
	if parsed is Dictionary:
		native_http_completed.emit(
			str(parsed.get("reqId", "")),
			int(parsed.get("status", 0)),
			str(parsed.get("body", ""))
		)


func _on_js_host_state(args: Array) -> void:
	if args.size() > 0:
		apply_host_json(str(args[0]))

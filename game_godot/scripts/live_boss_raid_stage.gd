class_name LiveBossRaidStage
extends Node2D

## Sân khấu VFX Chiến Đấu Đại Boss 16-Bit Trực Tiếp Trên Bản Đồ (`T139`):
## Vẽ trực tiếp trên không gian bản đồ 2D (không che khuất màn hình):
## 1. Vòng Lửa Ma Pháp dưới thân Đại Boss Khổng Lồ (`Titan Boss`).
## 2. Vòng Cảnh Báo Đỏ AoE (`Boss Slam Telegraph`) dưới chân người chơi để di chuyển / lướt né hoặc giải đúng Phá Chiêu.
## 3. Tia Chưởng Năng Lượng / Đạn Hội Đồng từ Tổ đội 1–4 người bay thẳng vào tâm Boss & Cầu Lửa Phản Đòn từ Boss bay ngược về đội.
## 4. Vòng Sóng Chấn Động (`Shockwave Ring`) khi Boss đập đất & Thanh HP/MP mini ngay trên đầu từng nhân vật + Chữ Sát Thương Bay 16-Bit!

var active: bool = false
var aura_active: bool = false
var aura_color: Color = Color(0.28, 0.88, 0.78)
var orbit_count: int = 4
var boss_pos: Vector2 = Vector2(640, 236)
var boss_enraged: bool = false
var anim_time: float = 0.0

# Vòng Cảnh Báo Đỏ AoE Đập Đất của Boss
var aoe_active: bool = false
var aoe_center: Vector2 = Vector2(545, 405)
var aoe_radius: float = 92.0
var aoe_progress: float = 0.0 # 0.0 -> 1.0 (đầy 1.0 là Boss đập tay nổ sát thương!)

# Danh sách đạn chưởng / tia sáng bay trên sân: {from, to, t, duration, color, radius}
var projectiles: Array[Dictionary] = []

# Danh sách sóng chấn động tròn: {pos, t, duration, max_radius, color}
var shockwaves: Array[Dictionary] = []

# Chớp vòng sáng ngắn khi đòn đánh trúng / phá chiêu (gated bởi reduce_motion)
var impact_flash_t: float = 0.0
var impact_flash_color: Color = Color(1.0, 0.92, 0.48)
var impact_flash_pos: Vector2 = Vector2(640, 236)

# Danh sách chữ sát thương bay 16-bit: {pos, vel, t, duration, text, color, font_size}
var floating_texts: Array[Dictionary] = []

# Danh sách thanh máu mini trên đầu Tổ đội: {pos, alias, hp, max_hp, mp, max_mp, shield_active}
var party_markers: Array[Dictionary] = []


func clear_all() -> void:
	active = false
	aura_active = false
	aoe_active = false
	projectiles.clear()
	shockwaves.clear()
	floating_texts.clear()
	party_markers.clear()
	queue_redraw()


func set_subject_aura(enabled: bool, color: Color, orbs: int = 4) -> void:
	aura_active = enabled
	aura_color = color
	orbit_count = clampi(orbs, 2, 8)
	queue_redraw()


func spawn_projectile(from_pt: Vector2, to_pt: Vector2, col: Color, dur: float = 0.34, rad: float = 11.0, arc_h: float = -34.0) -> void:
	projectiles.append({
		"from": from_pt,
		"to": to_pt,
		"t": 0.0,
		"duration": maxf(0.08, dur),
		"color": col,
		"radius": rad,
		"arc_h": arc_h,
	})


func trigger_impact_flash(world_pt: Vector2, col: Color) -> void:
	impact_flash_pos = world_pt
	impact_flash_color = col
	impact_flash_t = 1.0


func spawn_shockwave(center_pt: Vector2, col: Color, max_r: float = 150.0, dur: float = 0.48) -> void:
	shockwaves.append({
		"pos": center_pt,
		"t": 0.0,
		"duration": maxf(0.12, dur),
		"max_radius": max_r,
		"color": col,
	})


func spawn_floating_text(world_pt: Vector2, txt: String, col: Color, fsize: int = 22) -> void:
	var spawn_pt: Vector2 = world_pt
	for existing in floating_texts:
		if float(existing["t"]) < 0.70 and (existing["pos"] as Vector2).distance_to(spawn_pt) < 120.0:
			spawn_pt.y -= 38.0
	floating_texts.append({
		"pos": spawn_pt,
		"vel": Vector2(0.0, -44.0),
		"t": 0.0,
		"duration": 1.45,
		"text": txt,
		"color": col,
		"font_size": fsize,
	})


func _process(delta: float) -> void:
	if not active and not aura_active and projectiles.is_empty() and shockwaves.is_empty() and floating_texts.is_empty() and impact_flash_t <= 0.0:
		return

	var st: Node = get_node_or_null("/root/CafeState")
	if st != null and bool(st.get("reduce_motion")) and projectiles.is_empty() and shockwaves.is_empty() and floating_texts.is_empty() and impact_flash_t <= 0.0:
		return

	anim_time += delta
	if impact_flash_t > 0.0:
		impact_flash_t = maxf(0.0, impact_flash_t - delta * 5.2)

	for i in range(projectiles.size() - 1, -1, -1):
		projectiles[i]["t"] = float(projectiles[i]["t"]) + delta
		if float(projectiles[i]["t"]) >= float(projectiles[i]["duration"]):
			projectiles.remove_at(i)

	for i in range(shockwaves.size() - 1, -1, -1):
		shockwaves[i]["t"] = float(shockwaves[i]["t"]) + delta
		if float(shockwaves[i]["t"]) >= float(shockwaves[i]["duration"]):
			shockwaves.remove_at(i)

	for i in range(floating_texts.size() - 1, -1, -1):
		floating_texts[i]["t"] = float(floating_texts[i]["t"]) + delta
		floating_texts[i]["pos"] = (floating_texts[i]["pos"] as Vector2) + (floating_texts[i]["vel"] as Vector2) * delta
		if float(floating_texts[i]["t"]) >= float(floating_texts[i]["duration"]):
			floating_texts.remove_at(i)

	queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font

	# 1. Vòng Lửa & Hào Quang Nguyên Tố Theo Môn (xoay mượt cả khi đứng chờ & khi vào trận)
	if active or aura_active:
		var pulse: float = 0.90 + 0.10 * sin(anim_time * 4.2)
		var base_center: Vector2 = boss_pos + Vector2(0.0, 126.0)
		var ring_col: Color = Color(1.0, 0.26, 0.14) if boss_enraged else aura_color
		var alpha_scale: float = 1.0 if active else 0.72
		draw_set_transform(base_center, 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, 134.0 * pulse, Color(ring_col.r, ring_col.g, ring_col.b, 0.26 * pulse * alpha_scale))
		draw_arc(Vector2.ZERO, 138.0 * pulse, 0.0, TAU, 48, Color(ring_col.r, ring_col.g, ring_col.b, 0.88 * alpha_scale), 4.2)
		draw_arc(Vector2.ZERO, 106.0, anim_time * 1.5, anim_time * 1.5 + PI * 1.4, 32, Color(1.0, 0.82, 0.38, 0.82 * alpha_scale), 3.2)
		for oi in range(orbit_count):
			var ang: float = anim_time * 1.9 + float(oi) * (TAU / float(orbit_count))
			var orb_p := Vector2(cos(ang) * 124.0, sin(ang) * 124.0)
			draw_circle(orb_p, 6.5 * pulse, Color(ring_col.r, ring_col.g, ring_col.b, 0.92 * alpha_scale))
			draw_circle(orb_p, 3.0, Color(1.0, 0.97, 0.86, 0.96 * alpha_scale))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Hào quang lơ lửng quanh thân Boss theo từng môn học
		var halo_center: Vector2 = boss_pos + Vector2(0.0, 4.0 * sin(anim_time * 3.1))
		draw_arc(halo_center, 86.0 + 5.0 * sin(anim_time * 3.8), anim_time * 0.9, anim_time * 0.9 + PI * 1.55, 36, Color(ring_col.r, ring_col.g, ring_col.b, 0.45 * alpha_scale), 2.8)

	# 2. Vòng Cảnh Báo Đỏ AoE Đập Đất Isometric trên mặt sàn đấu
	if active and aoe_active:
		var p: float = clampf(aoe_progress, 0.0, 1.0)
		var warn_alpha: float = 0.22 + 0.24 * p + 0.07 * sin(anim_time * 14.0)
		var ground_aoe: Vector2 = aoe_center + Vector2(0.0, 8.0)
		draw_set_transform(ground_aoe, 0.0, Vector2(1.0, 0.54))
		draw_circle(Vector2.ZERO, aoe_radius, Color(0.95, 0.12, 0.18, warn_alpha))
		draw_circle(Vector2.ZERO, aoe_radius * p, Color(1.0, 0.34, 0.16, 0.38))
		draw_arc(Vector2.ZERO, aoe_radius, 0.0, TAU, 44, Color(1.0, 0.22, 0.22, 0.98), 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if font != null:
			var warn_txt: String = "VÙNG ĐỎ SẮP GIÁNG XUỐNG (%d%%) — NÉ RA!" % int(round(p * 100.0))
			var w_sz: Vector2 = font.get_string_size(warn_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			var w_pos := Vector2(ground_aoe.x - w_sz.x * 0.5, ground_aoe.y + aoe_radius * 0.54 + 18.0)
			draw_rect(Rect2(w_pos.x - 6.0, w_pos.y - 14.0, w_sz.x + 12.0, 19.0), Color(0.14, 0.04, 0.06, 0.88), true)
			draw_string(font, w_pos, warn_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.88, 0.38))

	# 3. Vòng Sóng Chấn Động (Shockwave Rings)
	for sw in shockwaves:
		var k: float = clampf(float(sw["t"]) / float(sw["duration"]), 0.0, 1.0)
		var rad: float = lerpf(22.0, float(sw["max_radius"]), k)
		var c: Color = sw["color"] as Color
		c.a *= (1.0 - k * 0.85)
		draw_set_transform(sw["pos"] as Vector2, 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 44, c, lerpf(9.0, 2.5, k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4. Tia Sáng Parabol + Đuôi Hạt Nguyên Tố (Curved Arc Projectile + 3-layer Glow)
	for pr in projectiles:
		var k2: float = clampf(float(pr["t"]) / float(pr["duration"]), 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - k2, 2.0)
		var from_pt: Vector2 = pr["from"] as Vector2
		var to_pt: Vector2 = pr["to"] as Vector2
		var arc_h: float = float(pr.get("arc_h", -34.0))
		var cur_pt: Vector2 = from_pt.lerp(to_pt, eased) + Vector2(0.0, arc_h * sin(eased * PI))
		var pcol: Color = pr["color"] as Color
		var prad: float = float(pr["radius"])
		var prev_pt: Vector2 = from_pt.lerp(to_pt, maxf(0.0, eased - 0.50)) + Vector2(0.0, arc_h * sin(maxf(0.0, eased - 0.50) * PI))
		for seg_i in range(1, 5):
			var su: float = lerpf(maxf(0.0, eased - 0.50), eased, float(seg_i) / 4.0)
			var seg_pt: Vector2 = from_pt.lerp(to_pt, su) + Vector2(0.0, arc_h * sin(su * PI))
			draw_line(prev_pt, seg_pt, Color(pcol.r, pcol.g, pcol.b, 0.24 + 0.34 * (float(seg_i) / 4.0)), prad * (0.8 + 0.9 * (float(seg_i) / 4.0)))
			draw_line(prev_pt, seg_pt, Color(1.0, 0.98, 0.88, 0.50 + 0.45 * (float(seg_i) / 4.0)), prad * 0.52)
			prev_pt = seg_pt
		draw_circle(cur_pt, prad * 1.55, Color(pcol.r, pcol.g, pcol.b, 0.46))
		draw_circle(cur_pt, prad * 0.88, Color(1.0, 0.99, 0.92, 0.99))

	if impact_flash_t > 0.0:
		var fc: Color = impact_flash_color
		fc.a = impact_flash_t * 0.46
		draw_circle(impact_flash_pos, lerpf(118.0, 42.0, impact_flash_t), fc)
		fc.a = impact_flash_t * 0.92
		draw_arc(impact_flash_pos, lerpf(140.0, 36.0, impact_flash_t), 0.0, TAU, 36, fc, 4.0 * impact_flash_t + 1.0)

	# 5. Thanh HP & MP Mini trực tiếp trên đầu từng nhân vật Tổ Đội (không bao giờ cắt chữ!)
	if active:
		for pm in party_markers:
			var p_world: Vector2 = pm["pos"] as Vector2
			var hpos: Vector2 = p_world + Vector2(-38.0, -76.0)
			var hp_ratio: float = clampf(float(pm["hp"]) / maxf(1.0, float(pm["max_hp"])), 0.0, 1.0)
			var mp_ratio: float = clampf(float(pm["mp"]) / maxf(1.0, float(pm["max_mp"])), 0.0, 1.0)
			draw_rect(Rect2(hpos, Vector2(76.0, 13.0)), Color(0.06, 0.08, 0.12, 0.92), true)
			var hp_col: Color = Color(0.24, 0.92, 0.52) if hp_ratio > 0.35 else Color(0.96, 0.28, 0.28)
			draw_rect(Rect2(hpos + Vector2(1.0, 1.0), Vector2(74.0 * hp_ratio, 6.0)), hp_col, true)
			draw_rect(Rect2(hpos + Vector2(1.0, 8.0), Vector2(74.0 * mp_ratio, 4.0)), Color(0.28, 0.78, 1.0), true)
			if bool(pm.get("shield_active", false)):
				draw_arc(p_world + Vector2(0.0, -24.0), 38.0, 0.0, TAU, 32, Color(0.36, 0.96, 1.0, 0.94), 3.5)
				draw_circle(p_world + Vector2(0.0, -24.0), 36.0, Color(0.24, 0.88, 1.0, 0.18))
			if font != null:
				var tag_s: String = "%s (%d Thể lực)" % [str(pm["alias"]), int(pm["hp"])]
				var t_sz: Vector2 = font.get_string_size(tag_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
				var t_pt := Vector2(p_world.x - t_sz.x * 0.5, hpos.y - 4.0)
				draw_string(font, t_pt + Vector2(1.0, 1.0), tag_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.03, 0.04, 0.06, 0.95))
				draw_string(font, t_pt, tag_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.98, 0.90))

	# 6. Chữ Sát Thương Bay 16-Bit (Không giới hạn width, căn giữa chuẩn tuyệt đối, có nền pill mờ sắc nét)
	if font != null:
		for ft in floating_texts:
			var k3: float = clampf(float(ft["t"]) / float(ft["duration"]), 0.0, 1.0)
			var alpha: float = 1.0 if k3 < 0.68 else (1.0 - (k3 - 0.68) / 0.32)
			var fcol: Color = ft["color"] as Color
			fcol.a = alpha
			var fpos: Vector2 = ft["pos"] as Vector2
			var fsz: int = int(ft["font_size"])
			var ftxt: String = str(ft["text"])
			var sz: Vector2 = font.get_string_size(ftxt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
			var draw_pt := Vector2(clampf(fpos.x - sz.x * 0.5, 24.0, 1256.0 - sz.x), maxf(88.0, fpos.y))
			draw_rect(Rect2(draw_pt.x - 8.0, draw_pt.y - fsz, sz.x + 16.0, fsz + 8.0), Color(0.05, 0.06, 0.10, alpha * 0.78), true)
			draw_string(font, draw_pt + Vector2(2.0, 2.0), ftxt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.02, 0.02, 0.04, alpha * 0.98))
			draw_string(font, draw_pt, ftxt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, fcol)

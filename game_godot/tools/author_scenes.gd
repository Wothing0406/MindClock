extends SceneTree

## Công cụ biên tập dữ liệu game thực (`.tres` `SpriteFrames` & `.tscn` `PackedScene`)
## tuân thủ hợp đồng Direct Scene Placement của `Godot-MCP` (`sprite_handler.gd`, `character_handler.gd`).

const CHARACTER_SLUGS: Array[String] = [
	"an-nhien",
	"anh-hai-ly",
	"anh-khoa-it",
	"anh-nam-sinh",
	"bac-minh-su",
	"bao-thach-thuc",
	"boss-dao-ham",
	"boss-ngu-phap",
	"boss-phan-ung",
	"chi-trang-hoa",
	"co-ha-dia",
	"coach-an-dgnl",
	"gia-huy",
	"khoi-chuyen-sinh",
	"linh-ban-hoc",
	"minh-barista",
	"ms-vy-anh",
	"ong-hoa-ngu-van",
	"thay-kien-toan",
]

const CLOCK_SKINS: Array[String] = ["alarm_teal", "deep_gold", "pomodoro_rose"]
const FX_NAMES: Array[String] = [
	"slash_teal",
	"counter_amber",
	"heal_emerald",
	"victory_burst",
	"focus_halo",
	"walk_dust",
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/characters"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/clocks"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/fx"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes"))

	var char_ok: int = 0
	for slug in CHARACTER_SLUGS:
		if _build_character_frames(slug):
			char_ok += 1

	for skin in CLOCK_SKINS:
		_build_clock_frames(skin)

	for fx in FX_NAMES:
		_build_fx_frames(fx)

	_build_player_scene()
	_build_npc_scene()
	_build_main_game_scene()
	_build_test_runner_scene()

	print("AUTHOR_SCENES_OK chars=%d clocks=%d fx=%d" % [char_ok, CLOCK_SKINS.size(), FX_NAMES.size()])
	quit(0)


func _build_character_frames(slug: String) -> bool:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")

	var defs: Array[Dictionary] = [
		{"name": "idle", "files": ["idle-0.png", "idle-1.png", "idle-2.png", "idle-3.png"], "fps": 5.5, "loop": true},
		{"name": "walk", "files": ["walk-0.png", "walk-1.png", "walk-2.png", "walk-3.png"], "fps": 8.5, "loop": true},
		{"name": "sit", "files": ["sit-0.png", "sit-1.png"], "fps": 3.0, "loop": true},
		{"name": "talk", "files": ["talk-0.png", "talk-1.png"], "fps": 5.0, "loop": true},
		{"name": "cast", "files": ["cast-0.png", "cast-1.png"], "fps": 8.0, "loop": false},
		{"name": "cheer", "files": ["cheer-0.png", "cheer-1.png"], "fps": 6.0, "loop": true},
	]
	for d in defs:
		var anim_name := StringName(str(d["name"]))
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(d["fps"]))
		sf.set_animation_loop(anim_name, bool(d["loop"]))
		var file_list: Array = d["files"]
		for fname in file_list:
			var tex_path: String = "res://assets/cafe_v2/characters/%s/%s" % [slug, str(fname)]
			if ResourceLoader.exists(tex_path):
				var tex: Texture2D = load(tex_path)
				if tex != null:
					sf.add_frame(anim_name, tex)

	var out_path: String = "res://resources/characters/%s.tres" % slug
	return ResourceSaver.save(sf, out_path) == OK


func _build_clock_frames(skin: String) -> void:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")

	sf.add_animation(&"idle")
	sf.set_animation_speed(&"idle", 2.0)
	sf.set_animation_loop(&"idle", true)

	sf.add_animation(&"tick")
	sf.set_animation_speed(&"tick", 2.5)
	sf.set_animation_loop(&"tick", true)

	sf.add_animation(&"ring")
	sf.set_animation_speed(&"ring", 9.0)
	sf.set_animation_loop(&"ring", true)

	var base: String = "res://assets/cafe_v2/clocks/%s/" % skin
	var t12: Texture2D = load(base + "tick-12.png") if ResourceLoader.exists(base + "tick-12.png") else null
	var t3: Texture2D = load(base + "tick-3.png") if ResourceLoader.exists(base + "tick-3.png") else null
	var rl: Texture2D = load(base + "ring-l.png") if ResourceLoader.exists(base + "ring-l.png") else null
	var rr: Texture2D = load(base + "ring-r.png") if ResourceLoader.exists(base + "ring-r.png") else null

	if t12 != null:
		sf.add_frame(&"idle", t12)
		sf.add_frame(&"tick", t12)
	if t3 != null:
		sf.add_frame(&"tick", t3)
	if rl != null:
		sf.add_frame(&"ring", rl)
	if rr != null:
		sf.add_frame(&"ring", rr)

	ResourceSaver.save(sf, "res://resources/clocks/%s.tres" % skin)


func _build_fx_frames(fx_name: String) -> void:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	var is_loop: bool = fx_name in ["focus_halo", "walk_dust"]
	var anim_key: StringName = &"loop" if is_loop else &"burst"
	sf.add_animation(anim_key)
	sf.set_animation_speed(anim_key, 8.0 if is_loop else 12.0)
	sf.set_animation_loop(anim_key, is_loop)
	for idx in range(4):
		var p: String = "res://assets/cafe_v2/fx/%s/%d.png" % [fx_name, idx]
		if not ResourceLoader.exists(p):
			p = "res://assets/cafe_v2/fx/%s/frame-%d.png" % [fx_name, idx]
		if ResourceLoader.exists(p):
			var t: Texture2D = load(p)
			if t != null:
				sf.add_frame(anim_key, t)
	ResourceSaver.save(sf, "res://resources/fx/%s.tres" % fx_name)


func _build_player_scene() -> void:
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.set_script(load("res://scripts/player_controller.gd"))

	var dust := AnimatedSprite2D.new()
	dust.name = "WalkDust"
	dust.position = Vector2(0, 8)
	dust.scale = Vector2(0.8, 0.8)
	dust.visible = false
	if ResourceLoader.exists("res://resources/fx/walk_dust.tres"):
		dust.sprite_frames = load("res://resources/fx/walk_dust.tres")
	player.add_child(dust)
	dust.owner = player

	var halo := AnimatedSprite2D.new()
	halo.name = "FocusHalo"
	halo.position = Vector2(0, -34)
	halo.visible = false
	if ResourceLoader.exists("res://resources/fx/focus_halo.tres"):
		halo.sprite_frames = load("res://resources/fx/focus_halo.tres")
	player.add_child(halo)
	halo.owner = player

	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.position = Vector2(0, -36)
	spr.scale = Vector2(1.08, 1.08)
	if ResourceLoader.exists("res://resources/characters/an-nhien.tres"):
		spr.sprite_frames = load("res://resources/characters/an-nhien.tres")
	player.add_child(spr)
	spr.owner = player

	player.collision_layer = 1
	player.collision_mask = 2

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var circle := CircleShape2D.new()
	circle.radius = 15.0
	col.shape = circle
	player.add_child(col)
	col.owner = player

	var cam := Camera2D.new()
	cam.name = "FollowCamera2D"
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 1280
	cam.limit_bottom = 720
	player.add_child(cam)
	cam.owner = player

	var tag := Label.new()
	tag.name = "NameTag"
	tag.text = "Học sinh"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(-60, -96)
	tag.custom_minimum_size = Vector2(120, 22)
	tag.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	tag.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.05))
	tag.add_theme_constant_override("outline_size", 4)
	tag.add_theme_font_size_override("font_size", 14)
	player.add_child(tag)
	tag.owner = player

	var packed := PackedScene.new()
	packed.pack(player)
	ResourceSaver.save(packed, "res://scenes/player_actor.tscn")
	player.free()


func _build_npc_scene() -> void:
	var npc := CharacterBody2D.new()
	npc.name = "NpcActor"
	npc.set_script(load("res://scripts/npc_actor.gd"))
	npc.collision_layer = 4
	npc.collision_mask = 2

	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.position = Vector2(0, -36)
	spr.scale = Vector2(1.05, 1.05)
	if ResourceLoader.exists("res://resources/characters/minh-barista.tres"):
		spr.sprite_frames = load("res://resources/characters/minh-barista.tres")
	npc.add_child(spr)
	spr.owner = npc

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	col.shape = circle
	npc.add_child(col)
	col.owner = npc

	var tag := Label.new()
	tag.name = "NameTag"
	tag.text = "Minh Barista"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(-75, -94)
	tag.custom_minimum_size = Vector2(150, 22)
	tag.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	tag.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05))
	tag.add_theme_constant_override("outline_size", 4)
	tag.add_theme_font_size_override("font_size", 13)
	npc.add_child(tag)
	tag.owner = npc

	var badge := Label.new()
	badge.name = "PromptBadge"
	badge.text = "[Chạm / F]"
	badge.visible = false
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.position = Vector2(-50, -114)
	badge.custom_minimum_size = Vector2(100, 20)
	badge.add_theme_color_override("font_color", Color(1.0, 0.82, 0.32))
	badge.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	badge.add_theme_constant_override("outline_size", 4)
	badge.add_theme_font_size_override("font_size", 13)
	npc.add_child(badge)
	badge.owner = npc

	var packed := PackedScene.new()
	packed.pack(npc)
	ResourceSaver.save(packed, "res://scenes/npc_actor.tscn")
	npc.free()


func _build_main_game_scene() -> void:
	var root := Node2D.new()
	root.name = "MainGame"
	root.set_script(load("res://scripts/cafe_main_controller.gd"))

	var map_bg := Sprite2D.new()
	map_bg.name = "MapBackground"
	map_bg.centered = false
	if ResourceLoader.exists("res://assets/cafe_v2/maps/cafe-main.png"):
		var bg_tex: Texture2D = load("res://assets/cafe_v2/maps/cafe-main.png")
		map_bg.texture = bg_tex
		if bg_tex != null and bg_tex.get_width() > 0:
			map_bg.scale = Vector2(1280.0 / float(bg_tex.get_width()), 720.0 / float(bg_tex.get_height()))
	root.add_child(map_bg)
	map_bg.owner = root

	# Biên vật lý tường quán trực tiếp trong `.tscn`
	var walls := StaticBody2D.new()
	walls.name = "BoundaryWalls"
	root.add_child(walls)
	walls.owner = root
	var wall_rects: Array[Rect2] = [
		Rect2(0, 0, 1280, 102),
		Rect2(0, 692, 1280, 40),
		Rect2(0, 0, 56, 720),
		Rect2(1224, 0, 56, 720),
	]
	for idx in range(wall_rects.size()):
		var r: Rect2 = wall_rects[idx]
		var cs := CollisionShape2D.new()
		cs.name = "Wall_%d" % idx
		var shape := RectangleShape2D.new()
		shape.size = r.size
		cs.shape = shape
		cs.position = r.position + r.size * 0.5
		walls.add_child(cs)
		cs.owner = root

	# Tầng Y-Sort thật chứa nội thất quán, đồng hồ trên bàn, nhân vật và NPC
	var ysort := Node2D.new()
	ysort.name = "YSortWorld"
	ysort.y_sort_enabled = true
	root.add_child(ysort)
	ysort.owner = root

	var props_layer := Node2D.new()
	props_layer.name = "PropsLayer"
	props_layer.y_sort_enabled = true
	ysort.add_child(props_layer)
	props_layer.owner = root

	var actors_layer := Node2D.new()
	actors_layer.name = "ActorsLayer"
	actors_layer.y_sort_enabled = true
	ysort.add_child(actors_layer)
	actors_layer.owner = root

	var player_scene: PackedScene = load("res://scenes/player_actor.tscn")
	var player_inst: Node2D = player_scene.instantiate() as Node2D
	player_inst.position = Vector2(640, 460)
	actors_layer.add_child(player_inst)
	player_inst.owner = root

	var fx_layer := Node2D.new()
	fx_layer.name = "CombatFxLayer"
	root.add_child(fx_layer)
	fx_layer.owner = root

	var hud := CanvasLayer.new()
	hud.name = "HudLayer"
	hud.layer = 10
	root.add_child(hud)
	hud.owner = root

	var http_node := HTTPRequest.new()
	http_node.name = "NpcHttpRequest"
	root.add_child(http_node)
	http_node.owner = root

	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://scenes/main_game.tscn")
	root.free()


func _build_test_runner_scene() -> void:
	var runner := Node.new()
	runner.name = "TestRunner"
	runner.set_script(load("res://tests/test_cafe_headless.gd"))
	var packed := PackedScene.new()
	packed.pack(runner)
	ResourceSaver.save(packed, "res://tests/test_runner.tscn")
	runner.free()

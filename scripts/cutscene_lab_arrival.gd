extends CutsceneStage

## Lab arrival cutscene after Sector 30, played once before Sector 31. Eight animated shots:
## the dead matriarch, the squad suit in a cocoon, the map, its owner's memory
## of a figure at the far end of the corridor, the gallery where brick turns into panels, the doors that took a rocket, the control room and the corridor.

const DIR: String = "res://assets/sprites/lab_arrival/"
const NEST: String = "res://assets/sprites/metro/bg_metro_nest_%s.png"
const HERO_BIG: Texture2D = preload("res://assets/sprites/metro/cs21/hero.png")
const HERO_BACK: Texture2D = preload("res://assets/sprites/city_road/hero_back.png")
const HERO_TEX: Texture2D = preload("res://assets/sprites/player.png")
const EYES_TEX: Texture2D = preload("res://assets/sprites/metro/cs21/eyes.png")
const PLATFORM_TEX: Texture2D = preload("res://assets/sprites/metro/cs21/platform.png")
const MATRIARCH_TEX: Texture2D = preload("res://assets/sprites/metro/boss_broodmother.png")
const SHUTTER_TEX: Texture2D = preload("res://assets/sprites/intro/shutter.png")
const HERO_FEET := Vector2(44.0, 101.0)
## The route on the map, from the metro to the dome.
const ROUTE: Array[Vector2] = [Vector2(150.0, 104.0), Vector2(200.0, 124.0), Vector2(243.0, 92.0), Vector2(300.0, 132.0), Vector2(302.0, 210.0), Vector2(368.0, 182.0), Vector2(408.0, 200.0), Vector2(452.0, 252.0)]


func _ready() -> void:
	AudioManager.play_ambience("amb_metro")
	AudioManager.play_music("bgm_biome3_metro", 0.8)
	super._ready()


func _art_dir() -> String:
	return DIR


func _glow_tex() -> Texture2D:
	return load("res://assets/sprites/intro/glow.png") as Texture2D


func _shots() -> Array[Callable]:
	return [_shot_nest, _shot_suit, _shot_map, _shot_memory, _shot_gallery, _shot_gate, _shot_screens, _shot_maze]


func _nest() -> void:
	_spr(load(NEST % "sky") as Texture2D, Vector2.ZERO)
	_spr(load(NEST % "far") as Texture2D, Vector2(0.0, -180.0))
	_spr(load(NEST % "mid") as Texture2D, Vector2(0.0, -180.0))
	_spr(PLATFORM_TEX, Vector2(0.0, 300.0)).self_modulate = Color(0.78, 0.56, 0.56)


func _shot_nest() -> void:
	_nest()
	var queen := Sprite2D.new()
	queen.texture = MATRIARCH_TEX
	queen.hframes = 18
	queen.frame = 14
	queen.flip_h = true
	queen.position = Vector2(410.0, 244.0)
	stage.add_child(queen)
	_glow(Vector2(410.0, 250.0), Color(0.62, 0.26, 0.85, 0.5))
	var hero := _spr(HERO_TEX, Vector2(250.0, 284.0), 6)
	_say("lab_nest")
	await _fade_to(0.0, 0.7)
	await _wait(0.7)
	for f in range(15, 18):
		queen.frame = f
		_sfx("insect_die", -4.0, 0.2)
		await _wait(0.16)
	_sfx("land", 0.0)
	_shake = 0.4
	var dust := _fx(Vector2(410.0, 300.0), 40, 1.6, Vector2(0.0, -1.0), 50.0, 7.0, Color(0.52, 0.38, 0.38, 0.5), Vector2(90.0, 4.0))
	dust.one_shot = true
	# With nobody left to mend them, the webs come down.
	_fx(Vector2(320.0, -10.0), 46, 4.6, Vector2(0.1, 1.0), 80.0, 2.2, Color(0.80, 0.76, 0.84, 0.75), Vector2(330.0, 8.0)).preprocess = 0.0
	await _wait(1.5)
	_animate(hero, 1, 2, 0.13)
	_move(hero, Vector2(46.0, 0.0))
	await _wait(2.2)
	await _fade_to(1.0, 0.5)


func _shot_suit() -> void:
	_nest()
	_rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.02, 0.01, 0.03, 0.66))
	_rect(Rect2(441.0, -10.0, 3.0, 124.0), Color(0.50, 0.47, 0.54))
	var bag := _pic("cocoon", Vector2(350.0, 104.0), 2)
	var sway := _tw().set_loops().set_trans(Tween.TRANS_SINE)
	sway.tween_property(bag, "position:x", 353.0, 1.4)
	sway.tween_property(bag, "position:x", 350.0, 1.4)
	var hero := _spr(HERO_BIG, Vector2(60.0, 312.0 - HERO_FEET.y), 14)
	_animate(hero, 0, 8, 0.10)
	_move(hero, Vector2(62.0, 0.0))
	_cone(PackedVector2Array([Vector2(68.0, 46.0), Vector2(380.0, -80.0), Vector2(380.0, 90.0)]), Color(0.95, 0.92, 0.76, 0.42), hero)
	_say("lab_suit")
	await _fade_to(0.0, 0.5)
	await _wait(1.5)
	_move(hero, Vector2.ZERO)
	_still(hero, 8)
	await _wait(0.6)
	bag.frame = 1
	_sfx("web_cut", 0.0)
	_sfx("cargo_drop", -8.0)
	_shake = 0.18
	var rags := _fx(Vector2(440.0, 190.0), 26, 1.4, Vector2(0.0, 1.0), 90.0, 4.0, Color(0.72, 0.68, 0.76, 0.8), Vector2(40.0, 60.0))
	rags.preprocess = 0.0
	rags.one_shot = true
	await _wait(2.8)
	await _fade_to(1.0, 0.4)


func _shot_map() -> void:
	_pic("map")
	var route := Line2D.new()
	route.width = 3.0
	route.default_color = Color(0.72, 0.12, 0.10)
	route.joint_mode = Line2D.LINE_JOINT_BEVEL
	stage.add_child(route)
	var note := _text(Loc.t("lab_map_note"), Rect2(136.0, 266.0, 236.0, 44.0), 12, Color(0.50, 0.09, 0.08))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.rotation = -0.04
	note.modulate.a = 0.0
	_text("BIO-04", Rect2(408.0, 272.0, 90.0, 18.0), 13, Color(0.22, 0.20, 0.26))
	var aim: Callable = _lamp(ROUTE[0], 104.0, 0.86)
	_say("lab_map")
	_sfx("weapon_switch", -9.0)
	await _fade_to(0.0, 0.3)
	await _wait(0.5)
	var follow := func(t: float) -> void:
		var i: int = mini(int(t), ROUTE.size() - 2)
		var tip: Vector2 = ROUTE[i].lerp(ROUTE[i + 1], t - i)
		var pts := PackedVector2Array(ROUTE.slice(0, i + 1))
		pts.append(tip)
		route.points = pts
		aim.call(tip)
	_tw().tween_method(follow, 0.0, float(ROUTE.size() - 1), 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Rooms the squad never left are crossed out as the pencil passes them.
	for spot: Vector2 in [Vector2(228.0, 54.0), Vector2(288.0, 212.0), Vector2(394.0, 196.0)]:
		await _wait(1.0)
		_pic("cross", spot)
		stage.move_child(stage.get_child(-1), 1)
		_sfx("man2_bat_swing", -14.0, 0.1)
	await _wait(1.1)
	note.modulate.a = 1.0
	_tw().tween_method(aim, ROUTE[-1], Vector2(254.0, 286.0), 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(3.0)
	await _fade_to(1.0, 0.5)


## What the owner of the map saw on the day he closed the laboratory, and talked himself out of.
func _shot_memory() -> void:
	AudioManager.stop_music(0.8)
	# What he remembers happened inside the laboratory.
	AudioManager.play_ambience("amb_lab")
	_pic("maze")
	var far_lamp := _glow(Vector2(320.0, 132.0), Color(0.75, 0.95, 0.90, 0.40), true)
	# He stands at the open door on the left, too far away to have a face.
	var stranger := _pic("figure", Vector2(306.0, 143.0), 4)
	# Cold and faded: this is long ago.
	_rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.05, 0.10, 0.16, 0.45))
	var man := _pic("soldier_back", Vector2(372.0, 238.0), 6)
	_animate(man, 0, 4, 0.18)
	_tw().tween_property(man, "position:y", 206.0, 2.0)
	_fx(Vector2(320.0, 40.0), 20, 6.0, Vector2(0.1, 1.0), 60.0, 1.8, Color(0.72, 0.84, 0.86, 0.5), Vector2(260.0, 20.0))
	_say("lab_memory")
	await _fade_to(0.0, 0.8)
	for i in 3:
		_sfx("step_city", -10.0, 0.05)
		await _wait(0.5)
	_still(man, 4)
	await _wait(1.3)
	# Three calm steps into the side door. Nobody runs.
	_animate(stranger, 1, 2, 0.22)
	_tw().tween_property(stranger, "position:x", 262.0, 1.5)
	await _wait(1.5)
	_still(stranger, 3)
	await _wait(0.16)
	stranger.visible = false
	far_lamp.self_modulate.a = 0.0
	_sfx("ui_click", -8.0)
	_say("lab_figure")
	await _wait(0.5)
	man.frame = 5
	_cone(PackedVector2Array([Vector2(32.0, 16.0), Vector2(-90.0, -70.0), Vector2(-130.0, -6.0)]), Color(0.95, 0.94, 0.80, 0.55), man)
	_sfx("weapon_switch", -8.0)
	await _wait(2.2)
	_say("lab_doubt")
	await _wait(1.9)
	var plate := _spr(SHUTTER_TEX, Vector2(0.0, -360.0))
	_sfx("gate_open", -2.0)
	_tw().tween_property(plate, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.9)
	_sfx("cargo_drop", 2.0)
	_shake = 0.35
	await _wait(1.6)
	await _fade_to(1.0, 0.7)


func _shot_gallery() -> void:
	AudioManager.play_ambience("amb_lab")
	AudioManager.play_music("bgm_biome4_lab", 0.85)
	var strip := Node2D.new()
	stage.add_child(strip)
	_pic("gallery", Vector2.ZERO, 1, strip)
	_glow(Vector2(1150.0, 70.0), Color(1.0, 0.16, 0.10, 0.5), true, strip)
	var cam := _pic("camera", Vector2(1108.0, 30.0), 3, strip)
	var hero := _spr(HERO_BIG, Vector2(210.0, 312.0 - HERO_FEET.y), 14)
	_animate(hero, 0, 8, 0.10)
	_cone(PackedVector2Array([Vector2(68.0, 46.0), Vector2(400.0, -30.0), Vector2(400.0, 100.0)]), Color(0.95, 0.92, 0.76, 0.34), hero)
	_tw().tween_property(strip, "position:x", -640.0, 6.4)
	_say("lab_gallery")
	await _fade_to(0.0, 0.6)
	for i in 7:
		_sfx("step_city", -8.0 if i < 4 else -5.0, 0.06)
		await _wait(0.8)
	_still(hero, 8)
	await _wait(0.5)
	# The lens finds him.
	for f: int in [1, 0]:
		cam.frame = f
		_sfx("ui_click", -6.0)
		await _wait(0.35)
	await _wait(0.9)
	await _fade_to(1.0, 0.5)


func _shot_gate() -> void:
	_pic("gate")
	_text("BIO-04", Rect2(250.0, 32.0, 140.0, 20.0), 12, Color(0.55, 0.95, 0.72))
	var inside := _glow(Vector2(328.0, 180.0), Color(0.85, 1.0, 0.96, 0.0), false)
	_glow(Vector2(130.0, 60.0), Color(1.0, 0.14, 0.08, 0.6))
	_glow(Vector2(512.0, 60.0), Color(1.0, 0.14, 0.08, 0.6))
	var sparks := _fx(Vector2(428.0, 122.0), 14, 0.7, Vector2(-0.4, 1.0), 110.0, 2.0, Color(1.0, 0.80, 0.42, 1.0), Vector2(2.0, 2.0))
	sparks.gravity = Vector2(0.0, 260.0)
	sparks.explosiveness = 0.7
	_fx(Vector2(328.0, 200.0), 18, 4.0, Vector2(0.2, -1.0), 26.0, 14.0, Color(0.16, 0.18, 0.20, 0.45), Vector2(40.0, 40.0))
	var hero := _spr(HERO_BACK, Vector2(278.0, 236.0), 5)
	_animate(hero, 0, 4, 0.17)
	_tw().tween_property(hero, "position:y", 206.0, 1.9)
	_say("lab_gate")
	_sfx("boss2_overheat", -13.0)
	await _fade_to(0.0, 0.6)
	await _wait(1.4)
	_still(hero, 4)
	await _wait(1.1)
	# Somebody turns the light on, from the inside.
	for a: float in [0.5, 0.0, 0.8, 0.1, 0.9]:
		inside.self_modulate.a = a
		_sfx("ui_click", -10.0, 0.15)
		await _wait(0.09)
	_sfx("lever_clunk", 0.0)
	await _wait(1.5)
	await _fade_to(1.0, 0.5)


func _shot_screens() -> void:
	AudioManager.stop_music(1.0)
	_pic("monitors")
	var lit: Array[Sprite2D] = []
	for x: float in [200.0, 440.0]:
		lit.append(_glow(Vector2(x, 130.0), Color(0.22, 0.85, 0.62, 0.0)))
	var cells: Array[Sprite2D] = []
	for i in 8:
		var cell := _pic("feed", Vector2(59.0 + (i % 4) * 138.0, 27.0 + float(i >> 2) * 112.0), 5)
		cell.frame = i % 4
		cell.visible = false
		cells.append(cell)
	var chair := _pic("seat", Vector2(230.0, 146.0), 2)
	_say("lab_screens")
	await _fade_to(0.0, 0.6)
	await _wait(0.5)
	for i: int in [5, 0, 3, 6, 1, 4, 7, 2]:
		cells[i].visible = true
		for g in lit:
			g.self_modulate.a += 0.05
		_sfx("code_ok", -14.0, 0.2)
		await _wait(0.2)
	await _wait(0.6)
	# Every camera shows the same man.
	for cell in cells:
		cell.frame = 0
		var him := _spr(HERO_TEX, Vector2(18.0, 48.0), 6, cell)
		him.self_modulate = Color(0.62, 1.0, 0.80)
		_animate(him, 1, 2, 0.14)
		_move(him, Vector2(11.0, 0.0))
	_sfx("lab_warn", -8.0)
	await _wait(1.8)
	chair.frame = 1
	_sfx("lever_clunk", -4.0)
	await _wait(1.3)
	for cell in cells:
		cell.visible = false
	for g in lit:
		g.visible = false
	_sfx("slowmo_exit", -6.0)
	await _wait(0.7)
	fade.color.a = 1.0


func _shot_maze() -> void:
	# Sector 31 asks for the same track, so it runs on without a restart.
	AudioManager.play_music("bgm_biome4_lab")
	_pic("maze")
	var dark: Array[Sprite2D] = []
	for i in 6:
		var d := _pic("dark_%d" % i)
		d.visible = false
		dark.append(d)
	var hero := _spr(HERO_BACK, Vector2(272.0, 214.0), 5)
	_animate(hero, 0, 4, 0.17)
	_tw().tween_property(hero, "position:y", 176.0, 2.2)
	stage.move_child(dark[5], -1)
	_say("lab_maze")
	await _fade_to(0.0, 0.7)
	await _wait(1.6)
	_still(hero, 4)
	await _wait(0.5)
	_sfx("gate_open", 0.0)
	_shake = 0.3
	await _wait(0.8)
	# The lamps die from the far end towards him.
	for i in 5:
		dark[i].visible = true
		_sfx("lever_clunk", -9.0 + 2.0 * i, 0.03)
		await _wait(0.42)
	await _wait(0.3)
	dark[5].visible = true
	_say("")
	_sfx("cargo_drop", 0.0)
	await _wait(0.6)
	var gaze := _spr(EYES_TEX, Vector2(240.0, 196.0), 3)
	_animate(gaze, 0, 3, 0.6)
	await _title_card("lab_title", "lab_title_sub")


func _leave() -> void:
	GameState.lab_comic_seen = true
	GameState.save_progress()
	GameState.go_to_level.call_deferred(31)

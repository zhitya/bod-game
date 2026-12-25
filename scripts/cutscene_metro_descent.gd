extends CutsceneStage

## City-to-metro cutscene after Sector 20, played once before Sector 21. Eight animated shots:
## the burning APC, the metro entrance, the poster, the horde, the visor, the blast on the stairs,
## the escalator and the station where the lamps wake up one by one.
## The seen flag is saved on every exit path.

const DIR: String = "res://assets/sprites/metro/cs21/"
const CITY: String = "res://assets/sprites/zones/bg_front_%s.png"
const STATION: String = "res://assets/sprites/metro/bg_metro_station_%s.png"
const FOE: String = "res://assets/sprites/foes/%s_%d.png"
const HERO_TEX: Texture2D = preload("res://assets/sprites/player.png")
const SPIDER_TEX: Texture2D = preload("res://assets/sprites/metro/enemy_metro_spider.png")
const MATRIARCH_TEX: Texture2D = preload("res://assets/sprites/metro/boss_broodmother.png")
const GROUND_Y: float = 308.0
const HERO_FEET := Vector2(44.0, 101.0)
## Both the art and the travel direction of the escalator use this slope.
const STAIR_DIR := Vector2(2.0, 1.0)

## Silhouettes of Biome 1-2 enemies at their native size.
func _horde(host: Node, y: float, from_x: float, step: float, count: int, speed: float, tint: Color) -> void:
	var kinds: Array[String] = ["infected_man1", "wulf_infected", "infected_man2", "infected_man3", "proto_rat"]
	for i in count:
		var tex := load(FOE % [kinds[i % kinds.size()], i % 3]) as Texture2D
		var s := _spr(tex, Vector2(from_x + step * i + (i * 7) % 11, y - tex.get_height() + (i * 5) % 9), 18, host)
		s.self_modulate = tint
		_animate(s, 0, 6, 0.09 + 0.01 * (i % 4))
		_move(s, Vector2(speed * (0.8 + 0.1 * (i % 5)), 0.0))


# --- Shots --------------------------------------------------------------------

func _ready() -> void:
	AudioManager.play_ambience("amb_city")
	AudioManager.play_music("bgm_biome2_city", 0.72)
	super._ready()


func _art_dir() -> String:
	return DIR


func _shots() -> Array[Callable]:
	return [_shot_wreck, _shot_entrance, _shot_poster, _shot_howl, _shot_visor, _shot_blast, _shot_escalator, _shot_station]


func _shot_wreck() -> void:
	_layer(CITY % "sky", 0.0, 2.0)
	_layer(CITY % "far", -180.0, 7.0)
	_layer(CITY % "mid", -194.0, 18.0)
	var road := _pic("street", Vector2(0.0, 288.0))
	_move(road, Vector2(-34.0, 0.0))
	var truck := Node2D.new()
	truck.position = Vector2(300.0, 168.0)
	stage.add_child(truck)
	_move(truck, Vector2(-34.0, 0.0))
	_fx(Vector2(170.0, 20.0), 34, 3.4, Vector2(0.35, -1.0), 62.0, 15.0, Color(0.10, 0.07, 0.08, 0.62), Vector2(34.0, 6.0), truck)
	_pic("flame", Vector2(150.0, -34.0), 4, truck).self_modulate = Color(0.86, 0.72, 0.72)
	_pic("wreck", Vector2.ZERO, 1, truck)
	for at: Vector2 in [Vector2(138.0, 8.0), Vector2(62.0, -22.0), Vector2(236.0, 36.0)]:
		_pic("flame", at, 4, truck)
	var k: int = 0
	for c in truck.get_children():
		if c is Sprite2D and (c as Sprite2D).hframes == 4:
			_animate(c as Sprite2D, 0, 4, 0.085 + 0.011 * k)
			k += 1
	_glow(Vector2(176.0, 92.0), Color(1.0, 0.8, 0.7, 0.55), true, truck)
	var hero := _pic("hero", Vector2(-40.0, GROUND_Y - HERO_FEET.y + 10.0), 14)
	_animate(hero, 0, 8, 0.095)
	_move(hero, Vector2(46.0, 0.0))
	_fx(Vector2(320.0, 330.0), 40, 5.0, Vector2(0.3, -1.0), 70.0, 1.6, Color(1.0, 0.56, 0.20, 0.95), Vector2(340.0, 30.0))
	for i in 3:
		# Rubble right in front of the lens gives the pan its depth.
		var stone := _pic("slab", Vector2(120.0 + 330.0 * i, 268.0), 3)
		stone.frame = i
		stone.modulate = Color(0.07, 0.05, 0.06, 1.0)
		_move(stone, Vector2(-104.0, 0.0))
	_say("cs21_wreck")
	_sfx("boss2_overheat", -8.0)
	await _fade_to(0.0, 0.9)
	for i in 6:
		_sfx("step_city", -8.0, 0.08)
		await _wait(0.76)
	_sfx("xmas_rpg_boom", -16.0)
	await _wait(0.6)
	await _fade_to(1.0, 0.5)


func _street_set() -> Dictionary:
	_layer(CITY % "sky", 0.0, 1.5)
	_layer(CITY % "far", -180.0, 0.0)
	_layer(CITY % "mid", -194.0, 0.0)
	_fx(Vector2(60.0, 250.0), 26, 5.0, Vector2(1.0, -0.5), 26.0, 22.0, Color(0.13, 0.08, 0.09, 0.5), Vector2(110.0, 40.0))
	_pic("street", Vector2(-120.0, 288.0))
	_pic("entrance", Vector2(312.0, 96.0))
	_rect(Rect2(460.0, 88.0, 4.0, 34.0), Color(0.12, 0.14, 0.17))
	var sign_m := _pic("m_sign", Vector2(440.0, 48.0), 2)
	var red := _glow(Vector2(462.0, 74.0), Color(1.0, 0.36, 0.30, 0.42))
	red.visible = false
	_glow(Vector2(577.0, 200.0), Color(1.0, 0.86, 0.62, 0.34), false)
	_glow(Vector2(0.0, 300.0), Color(1.0, 0.62, 0.42, 0.5))
	return {"sign": sign_m, "red": red}


func _shot_entrance() -> void:
	var set_: Dictionary = _street_set()
	var sign_m: Sprite2D = set_["sign"]
	var hero := _pic("hero", Vector2(-80.0, GROUND_Y - HERO_FEET.y), 14)
	_animate(hero, 0, 8, 0.095)
	_move(hero, Vector2(98.0, 0.0))
	_fx(Vector2(320.0, 330.0), 22, 5.0, Vector2(0.6, -1.0), 50.0, 1.6, Color(1.0, 0.56, 0.20, 0.8), Vector2(340.0, 30.0))
	_say("cs21_door")
	await _fade_to(0.0, 0.5)
	await _wait(1.4)
	# The dead sign sputters and catches, as if somebody below saw the visitor.
	for i in 5:
		sign_m.frame = 1 - i % 2
		(set_["red"] as Sprite2D).visible = i % 2 == 0
		_sfx("ui_click", -14.0, 0.2)
		await _wait([0.07, 0.16, 0.06, 0.24, 0.8][i])
	_move(hero, Vector2.ZERO)
	_still(hero, 8)
	await _wait(1.3)
	await _fade_to(1.0, 0.35)


func _shot_poster() -> void:
	_pic("poster")
	var title := Label.new()
	title.position = Vector2(204.0, 42.0)
	title.size = Vector2(236.0, 36.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.70))
	title.text = Loc.t("cs21_poster_title")
	stage.add_child(title)
	var warn := Label.new()
	warn.position = Vector2(214.0, 100.0)
	warn.size = Vector2(176.0, 40.0)
	warn.rotation = -0.05
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.add_theme_font_size_override("font_size", 19)
	warn.add_theme_color_override("font_color", Color(0.52, 0.07, 0.06))
	warn.text = Loc.t("cs21_poster_warn")
	stage.add_child(warn)
	var aim: Callable = _lamp(Vector2(90.0, 250.0))
	var beam := _tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	beam.tween_method(aim, Vector2(90.0, 250.0), Vector2(320.0, 66.0), 1.1)
	beam.tween_interval(0.9)
	beam.tween_method(aim, Vector2(320.0, 66.0), Vector2(302.0, 122.0), 0.6)
	beam.tween_interval(0.8)
	beam.tween_method(aim, Vector2(302.0, 122.0), Vector2(238.0, 220.0), 0.7)
	beam.tween_interval(0.5)
	beam.tween_method(aim, Vector2(238.0, 220.0), Vector2(330.0, 268.0), 0.8)
	_say("cs21_poster")
	_sfx("weapon_switch", -8.0)
	await _fade_to(0.0, 0.25)
	await _wait(6.6)
	# The howl cuts the reading short: the beam jerks aside.
	_sfx("wulf_growl", 1.0)
	_tw().tween_method(aim, Vector2(330.0, 268.0), Vector2(-60.0, 150.0), 0.16)
	_shake = 0.18
	await _wait(0.5)


func _shot_howl() -> void:
	var set_: Dictionary = _street_set()
	(set_["sign"] as Sprite2D).frame = 1
	(set_["red"] as Sprite2D).visible = true
	var pack := Node2D.new()
	stage.add_child(pack)
	# Three rows: the farther, the more they melt into the smoke.
	_horde(pack, 291.0, -210.0, 23.0, 16, 26.0, Color(0.24, 0.13, 0.13))
	for i in 3:
		var e := _pic("eyes", Vector2(-40.0 + 62.0 * i, 236.0 - 5.0 * i), 3, pack)
		e.modulate.a = 0.0
		_animate(e, 0, 3, 0.5 + 0.2 * i)
		_tw().tween_property(e, "modulate:a", 1.0, 0.7).set_delay(0.4 * i)
		_move(e, Vector2(16.0 + 5.0 * i, 0.0))
	_fx(Vector2(20.0, 262.0), 20, 3.0, Vector2(1.0, -0.3), 34.0, 20.0, Color(0.20, 0.10, 0.09, 0.42), Vector2(110.0, 16.0))
	_horde(pack, 301.0, -260.0, 33.0, 13, 40.0, Color(0.42, 0.25, 0.22))
	_horde(pack, 316.0, -330.0, 47.0, 11, 54.0, Color(0.70, 0.48, 0.42))
	var hero := _pic("hero", Vector2(330.0, GROUND_Y - HERO_FEET.y), 14)
	_still(hero, 9)
	_say("cs21_howl")
	fade.color.a = 0.0
	_sfx("wulf_growl", -2.0, 0.1)
	await _wait(1.0)
	_sfx("boss1_roar", -9.0)
	_shake = 0.35
	await _wait(1.9)
	_animate(hero, 0, 8, 0.07)
	_move(hero, Vector2(120.0, 0.0))
	await _wait(0.75)
	await _fade_to(1.0, 0.2)


func _shot_visor() -> void:
	_pic("visor")
	_glow(Vector2(560.0, 330.0), Color(1.0, 0.7, 0.5, 0.6))
	_glow(Vector2(410.0, 210.0), Color(1.0, 0.7, 0.45, 0.35))
	for i in 4:
		var e := _pic("eyes", Vector2(196.0 + 34.0 * i, 188.0 - 10.0 * (i % 2)), 3)
		e.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_animate(e, 0, 3, 0.4 + 0.13 * i)
		_tw().tween_property(e, "modulate:a", 1.0, 0.3).set_delay(0.35 * i)
		_move(e, Vector2(4.0, 3.0))
	var fist := _pic("fist", Vector2(396.0, 370.0), 2)
	_say("cs21_decide")
	fade.color.a = 0.0
	await _wait(1.4)
	_tw().tween_property(fist, "position:y", 172.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sfx("minigun_reload_start", -7.0)
	await _wait(1.3)
	fist.frame = 1
	_sfx("lever_clunk", 0.0)
	_shake = 0.08
	await _wait(0.9)
	_tw().tween_property(fist, "position", Vector2(560.0, 400.0), 0.18)
	_sfx("boss2_grenade_launch", -3.0)
	await _wait(0.3)


func _shot_blast() -> void:
	_pic("stairwell")
	var pack := Node2D.new()
	stage.add_child(pack)
	_horde(pack, 152.0, 226.0, 21.0, 7, 0.0, Color(0.10, 0.05, 0.06))
	for i in 2:
		_pic("eyes", Vector2(232.0 + 20.0 * i, 98.0 + 8.0 * i), 3)
	var hero := _pic("hero_run", Vector2.ZERO, 6)
	fade.color.a = 0.0
	_say("")
	for f in 6:
		hero.frame = f
		var feet_y: float = [170.0, 194.0, 226.0, 272.0, 340.0, 440.0][f]
		hero.position = Vector2(235.0 + [0.0, 5.0, -5.0, 7.0, -8.0, 0.0][f], feet_y - 214.0)
		_sfx("step_city", -5.0 + f, 0.1)
		await _wait(0.17)
		if f == 3:
			_burst()
	hero.visible = false
	await _wait(2.3)
	await _fade_to(1.0, 0.3)
	AudioManager.play_ambience("amb_metro")
	AudioManager.stop_music(1.2)
	_say("cs21_sealed")
	_sfx("drip_plop", -4.0)
	await _wait(1.3)
	_sfx("drip_plop", -9.0, 0.15)
	await _wait(1.2)


## The grenade closes the entrance: flash, then slabs fall and shut out the last light.
func _burst() -> void:
	var b := _pic("boom", Vector2(190.0, -6.0), 5)
	var flash := _rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(1.0, 0.86, 0.60, 0.9))
	_tw().tween_property(flash, "color:a", 0.0, 0.4)
	_sfx("boss2_grenade_boom", 2.0)
	_shake = 1.5
	var tw := _tw()
	for i in range(1, 5):
		tw.tween_interval(0.10)
		tw.tween_callback(func() -> void: b.frame = i)
	tw.tween_interval(0.16)
	tw.tween_callback(b.hide)
	var spots: Array[Vector2] = [Vector2(206.0, 26.0), Vector2(254.0, 10.0), Vector2(150.0, 14.0), Vector2(300.0, 34.0), Vector2(218.0, 62.0), Vector2(96.0, 70.0), Vector2(330.0, 80.0), Vector2(220.0, 110.0)]
	for i in spots.size():
		var s := _pic("slab", Vector2(spots[i].x, -170.0), 3)
		s.frame = i % 3
		s.modulate = Color(1.0, 1.0, 1.0).darkened(0.09 * i)
		var fall := _tw()
		fall.tween_interval(0.10 + 0.11 * i)
		fall.tween_property(s, "position:y", spots[i].y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(func() -> void: _sfx("cargo_drop", -3.0, 0.2))
	_fx(Vector2(320.0, 130.0), 90, 1.7, Vector2(0.0, 1.0), 120.0, 6.0, Color(0.52, 0.41, 0.36, 0.55), Vector2(110.0, 20.0)).preprocess = 0.0
	var night := _rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.02, 0.02, 0.03, 0.0))
	_tw().tween_property(night, "color:a", 0.86, 0.9).set_delay(0.35)


func _shot_escalator() -> void:
	var shaft := _pic("escalator")
	shaft.modulate = Color(0.60, 0.66, 0.74)
	_move(shaft, -STAIR_DIR * 38.0, Vector2(192.0, 96.0))
	# The hero stays on the same line of the picture while the stairs pass under his boots.
	var feet := Vector2(262.0, 262.0 * 0.5 + 84.0)
	var cone := Polygon2D.new()
	cone.polygon = PackedVector2Array([feet + Vector2(32.0, -56.0), feet + Vector2(330.0, 0.0), feet + Vector2(300.0, 170.0)])
	cone.vertex_colors = PackedColorArray([Color(0.95, 0.92, 0.74, 0.40), Color(0.95, 0.92, 0.74, 0.0), Color(0.95, 0.92, 0.74, 0.0)])
	cone.material = _additive
	stage.add_child(cone)
	var hero := _pic("hero", feet - HERO_FEET, 14)
	_animate(hero, 0, 8, 0.11)
	_say("cs21_down")
	await _fade_to(0.0, 0.8)
	for i in 3:
		_sfx("step_city", -9.0, 0.1)
		await _wait(0.8)
	# They crawl along the vault above him; he hears only his own steps.
	for i in 4:
		var s := Sprite2D.new()
		s.texture = SPIDER_TEX
		s.hframes = 18
		s.flip_v = true
		s.rotation = STAIR_DIR.angle()
		s.self_modulate = Color(0.72, 0.68, 0.80)
		var x: float = -40.0 - 62.0 * i
		s.position = Vector2(x, x * 0.5 - 134.0) + Vector2(150.0, 75.0)
		stage.add_child(s)
		_animate(s, 0, 8, 0.06)
		_move(s, STAIR_DIR * (62.0 + 6.0 * (i % 2)))
	_sfx("rat_charge", -13.0, 0.1)
	await _wait(1.5)
	_say("cs21_steps")
	_sfx("drip_plop", -7.0)
	await _wait(1.3)
	_still(hero, 9)
	_move(shaft, Vector2.ZERO)
	_sfx("metro_hole_rumble", -8.0)
	await _wait(1.0)
	_animate(hero, 0, 8, 0.10)
	_move(shaft, -STAIR_DIR * 42.0, Vector2(192.0, 96.0))
	await _wait(0.9)
	await _fade_to(1.0, 0.6)


func _shot_station() -> void:
	AudioManager.play_music("bgm_biome3_metro", 0.85)
	for l: String in ["sky", "far", "mid"]:
		_spr(load(STATION % l) as Texture2D, Vector2(0.0, 0.0 if l == "sky" else -180.0))
	_pic("platform", Vector2(0.0, 300.0))
	var queen := Sprite2D.new()
	queen.texture = MATRIARCH_TEX
	queen.hframes = 18
	queen.flip_v = true
	queen.flip_h = true
	queen.position = Vector2(566.0, 176.0)
	stage.add_child(queen)
	_animate(queen, 0, 8, 0.16)
	# Each arch has its own darkness, cut on the pillars of the station.
	var edges: Array[float] = [0.0, 200.0, 360.0, 520.0, 640.0]
	var night: Array[ColorRect] = []
	for i in 4:
		night.append(_rect(Rect2(edges[i], 0.0, edges[i + 1] - edges[i], 360.0), Color(0.01, 0.012, 0.02, 0.93)))
	# The hero is at gameplay scale here: the next thing on screen is Sector 21 itself.
	var hero := _spr(HERO_TEX, Vector2(-20.0, 284.0), 6)
	_animate(hero, 1, 2, 0.13)
	_move(hero, Vector2(44.0, 0.0))
	var lamp := Polygon2D.new()
	lamp.polygon = PackedVector2Array([Vector2(12.0, 7.0), Vector2(86.0, -10.0), Vector2(86.0, 16.0)])
	lamp.vertex_colors = PackedColorArray([Color(0.9, 0.95, 0.8, 0.5), Color(0.9, 0.95, 0.8, 0.0), Color(0.9, 0.95, 0.8, 0.0)])
	lamp.material = _additive
	hero.add_child(lamp)
	var gaze := _pic("eyes", Vector2(500.0, 150.0), 3)
	_animate(gaze, 0, 3, 0.7)
	_say("cs21_lamps")
	await _fade_to(0.0, 0.7)
	await _wait(1.0)
	for i in 3:
		await _strike(night[i])
		await _wait(0.75)
	_move(hero, Vector2.ZERO)
	_still(hero, 0)
	await _wait(0.4)
	gaze.visible = false
	await _strike(night[3])
	_say("")
	_sfx("boss1_roar", 0.0)
	_shake = 0.7
	await _wait(1.1)
	# Her lamp dies, and when it burns again the arch is empty.
	night[3].color.a = 0.96
	_sfx("web_cut", -2.0)
	await _wait(0.7)
	queen.visible = false
	await _strike(night[3])
	var strip := _rect(Rect2(0.0, 118.0, 640.0, 76.0), Color(0.02, 0.02, 0.03, 0.0))
	_tw().tween_property(strip, "color:a", 0.82, 0.4)
	for row: Array in [["cs21_title", 30, 120.0, Color(1.0, 0.78, 0.32)], ["cs21_title_sub", 13, 164.0, Color(0.86, 0.92, 0.94)]]:
		var l := Label.new()
		l.position = Vector2(0.0, row[2])
		l.size = Vector2(640.0, 40.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", row[1])
		l.add_theme_color_override("font_color", row[3])
		l.text = Loc.t(row[0])
		l.modulate.a = 0.0
		stage.add_child(l)
		_tw().tween_property(l, "modulate:a", 1.0, 0.5).set_delay(0.2)
	_sfx("gate_open", -5.0)
	await _wait(2.8)
	await _fade_to(1.0, 0.7)


## An old lamp catches on the third try.
func _strike(cover: ColorRect) -> void:
	for a: float in [0.25, 0.9, 0.35, 0.9, 0.0]:
		cover.color.a = a
		_sfx("lever_clunk" if a == 0.0 else "ui_click", -5.0 if a == 0.0 else -16.0, 0.08)
		await _wait(0.06)


func _leave() -> void:
	GameState.metro_comic_seen = true
	GameState.save_progress()
	GameState.go_to_level.call_deferred(21)

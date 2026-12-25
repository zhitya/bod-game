extends CutsceneStage

## Cutscene between Biome 1 and Biome 2, played once before Sector 11. Six animated shots:
## the hive heart stops, the ampoule, the silent forest, the broken overpass,
## the armed barricade and the first street.

const DIR: String = "res://assets/sprites/city_road/"
const ZONE: String = "res://assets/sprites/zones/bg_%s_%s.png"
const HERO_BIG: Texture2D = preload("res://assets/sprites/metro/cs21/hero.png")
const HERO_TEX: Texture2D = preload("res://assets/sprites/player.png")
const STREET_TEX: Texture2D = preload("res://assets/sprites/metro/cs21/street.png")
const GROUND_Y: float = 308.0
const HERO_FEET := Vector2(44.0, 101.0)


func _ready() -> void:
	AudioManager.play_ambience("amb_nature")
	AudioManager.play_music("bgm_safehouse", 0.94)
	super._ready()


func _art_dir() -> String:
	return DIR


func _glow_tex() -> Texture2D:
	return load("res://assets/sprites/intro/glow.png") as Texture2D


func _shots() -> Array[Callable]:
	return [_shot_heart, _shot_ampoule, _shot_forest, _shot_overpass, _shot_barricade, _shot_street]


func _zone(zone: String, speeds: Vector3 = Vector3.ZERO) -> Array[Node2D]:
	var out: Array[Node2D] = []
	out.append(_layer(ZONE % [zone, "sky"], 0.0, speeds.x))
	out.append(_layer(ZONE % [zone, "far"], -190.0, speeds.y))
	out.append(_layer(ZONE % [zone, "mid"], -194.0, speeds.z))
	# The layers end above the bottom of the frame.
	_rect(Rect2(-10.0, 338.0, 660.0, 40.0), Color(0.03, 0.03, 0.04))
	return out


func _shot_heart() -> void:
	_zone("canyon")
	_rect(Rect2(-10.0, 304.0, 660.0, 70.0), Color(0.06, 0.03, 0.05))
	var glow := _glow(Vector2(255.0, 242.0), Color(0.75, 0.35, 1.0, 0.7), false)
	var husk := _pic("husk", Vector2(90.0, 122.0), 3)
	var ash := _pic("husk", Vector2(90.0, 122.0), 3)
	ash.frame = 2
	ash.modulate.a = 0.0
	var hero := _spr(HERO_BIG, Vector2(640.0, GROUND_Y - HERO_FEET.y), 14)
	hero.flip_h = true
	_animate(hero, 0, 8, 0.10)
	_move(hero, Vector2(-78.0, 0.0))
	_say("road_heart")
	await _fade_to(0.0, 0.8)
	# Each beat comes later than the one before; the fourth never does.
	for gap: float in [0.55, 0.85, 1.3]:
		glow.self_modulate.a = 1.0
		_tw().tween_property(glow, "self_modulate:a", 0.25, 0.4)
		husk.position.y = 120.0
		_tw().tween_property(husk, "position:y", 122.0, 0.2)
		_sfx("metro_hole_rumble", -5.0, 0.02)
		await _wait(gap)
		if gap > 0.6:
			_move(hero, Vector2.ZERO)
			_still(hero, 8)
	husk.frame = 1
	glow.visible = false
	_shake = 0.3
	_sfx("virus1_die", -1.0)
	var spores := _fx(Vector2(255.0, 230.0), 90, 3.4, Vector2(0.2, -1.0), 90.0, 3.4, Color(0.72, 0.38, 0.95, 0.8), Vector2(80.0, 40.0))
	spores.preprocess = 0.0
	spores.spread = 60.0
	_tw().tween_property(ash, "modulate:a", 1.0, 2.0).set_delay(0.6)
	await _wait(3.0)
	await _fade_to(1.0, 0.6)


func _shot_ampoule() -> void:
	_pic("blur")
	_fx(Vector2(320.0, 380.0), 30, 6.0, Vector2(0.2, -1.0), 50.0, 3.0, Color(0.55, 0.42, 0.62, 0.6), Vector2(330.0, 10.0))
	var teal := _glow(Vector2(320.0, 170.0), Color(0.16, 0.85, 0.80, 0.0))
	var hand := _pic("vial", Vector2(206.0, 370.0))
	_tw().tween_property(hand, "position:y", 76.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw().tween_property(teal, "self_modulate:a", 0.75, 0.9).set_delay(0.7)
	_say("road_ampoule")
	await _fade_to(0.0, 0.4)
	await _wait(0.8)
	_text("BIO-04", Rect2(96.0, 99.0, 37.0, 10.0), 7, Color(0.30, 0.10, 0.09), hand)
	_sfx("cargo_pickup", -5.0)
	await _wait(2.0)
	_say("road_cure")
	await _wait(2.4)
	await _fade_to(1.0, 0.5)


func _shot_forest() -> void:
	var speed: float = 78.0
	var layers: Array[Node2D] = _zone("forest", Vector3(2.0, 14.0, speed))
	for x: float in [400.0, 540.0]:
		_glow(Vector2(x, 90.0), Color(0.70, 0.62, 0.42, 0.34), false)
	var fox := _pic("fox", Vector2(590.0, GROUND_Y - 68.0), 3)
	_animate(fox, 0, 2, 0.45)
	_move(fox, Vector2(-speed, 0.0))
	var hero := _spr(HERO_BIG, Vector2(270.0, GROUND_Y - HERO_FEET.y + 6.0), 14)
	_animate(hero, 0, 8, 0.10)
	_fx(Vector2(660.0, 160.0), 20, 8.0, Vector2(-1.0, 0.15), 80.0, 2.0, Color(0.86, 0.82, 0.60, 0.7), Vector2(10.0, 130.0))
	_say("road_forest")
	await _fade_to(0.0, 0.7)
	for i in 6:
		_sfx("step_nature", -8.0, 0.08)
		await _wait(0.78)
	# Something alive that does not attack: he stops for it.
	for l in layers:
		_move(l, Vector2.ZERO)
	_move(fox, Vector2.ZERO)
	_still(hero, 9)
	_say("road_fox")
	await _wait(2.2)
	_still(fox, 2)
	await _wait(0.9)
	await _fade_to(1.0, 0.6)


func _shot_overpass() -> void:
	AudioManager.play_ambience("amb_city")
	AudioManager.play_music("bgm_biome2_city", 0.72)
	_pic("city_sky")
	var beams: Array[Polygon2D] = []
	for i in 3:
		var beam := _cone(PackedVector2Array([Vector2.ZERO, Vector2(-34.0, -330.0), Vector2(34.0, -330.0)]), Color(0.95, 0.86, 0.66, 0.46))
		beam.position = Vector2([120.0, 372.0, 560.0][i], 300.0)
		beam.rotation = [-0.5, 0.35, -0.2][i]
		beams.append(beam)
		var sweep := _tw().set_loops().set_trans(Tween.TRANS_SINE)
		sweep.tween_property(beam, "rotation", -beam.rotation, 2.6 + 0.5 * i)
		sweep.tween_property(beam, "rotation", beam.rotation, 2.6 + 0.5 * i)
	var town := _pic("city", Vector2(0.0, 46.0))
	_fx(Vector2(420.0, 320.0), 22, 7.0, Vector2(0.3, -1.0), 46.0, 20.0, Color(0.10, 0.05, 0.07, 0.5), Vector2(240.0, 10.0))
	var road := Node2D.new()
	road.position = Vector2(0.0, 232.0)
	stage.add_child(road)
	var plate := _pic("sign", Vector2(40.0, -34.0), 1, road)
	var town_name := _text(Loc.t("road_town"), Rect2(4.0, 8.0, 192.0, 44.0), 20, Color(0.90, 0.93, 0.95), plate)
	town_name.rotation = 0.02
	_pic("bridge", Vector2(-20.0, 0.0), 1, road)
	var hero := _pic("hero_back", Vector2(272.0, -26.0), 5, road)
	_animate(hero, 0, 4, 0.16)
	_tw().tween_property(hero, "position:y", -40.0, 1.8)
	# The camera climbs over the edge and lets the whole city in.
	_tw().tween_property(town, "position:y", 0.0, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw().tween_property(road, "position:y", 196.0, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_say("road_city")
	await _fade_to(0.0, 0.8)
	await _wait(1.2)
	_still(hero, 4)
	_sfx("xmas_rpg_boom", -15.0)
	await _wait(1.6)
	_sfx("minigun_player_shot", -19.0)
	await _wait(2.4)
	await _fade_to(1.0, 0.6)


func _shot_barricade() -> void:
	_zone("avenue")
	_rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.01, 0.02, 0.05, 0.55))
	var back: Array[Sprite2D] = []
	for x: float in [110.0, 320.0, 530.0]:
		back.append(_glow(Vector2(x, 120.0), Color(0.85, 0.82, 0.70, 0.0), false))
	var squad: Array[Sprite2D] = []
	var spots: Array[int] = [18, 502, 132, 388, 260]
	for i in 5:
		var man := _pic("trooper", Vector2(spots[i] - 18.0, 64.0 if i < 4 else 50.0), 4)
		man.frame = 2 if i % 2 == 0 else 0
		man.self_modulate = Color(0.45, 0.48, 0.58)
		squad.append(man)
	_pic("barricade", Vector2(0.0, 214.0))
	_say("road_armed")
	await _fade_to(0.0, 0.5)
	await _wait(0.8)
	for b in back:
		_tw().tween_property(b, "self_modulate:a", 0.5, 0.12)
	_sfx("lever_clunk", 0.0)
	await _wait(0.7)
	for man in squad:
		man.frame += 1
		man.self_modulate = Color(0.78, 0.80, 0.88)
		_sfx("minigun_reload_done", -7.0, 0.12)
		await _wait(0.34)
	await _wait(0.7)
	for i in 6:
		var at: Vector2 = squad[4 - i % 5].position + Vector2(160.0, 118.0)
		var flash := _glow(at, Color(1.0, 0.72, 0.36, 1.0), false)
		_tw().tween_property(flash, "self_modulate:a", 0.0, 0.1)
		_sfx("soldier_ak_shot", -4.0, 0.08)
		_shake = 0.07
		await _wait(0.09)
	fade.color.a = 1.0
	await _wait(0.35)


func _shot_street() -> void:
	_layer(ZONE % ["blocks", "sky"], 0.0, 0.0)
	_layer(ZONE % ["blocks", "far"], -190.0, 0.0)
	_layer(ZONE % ["blocks", "mid"], -210.0, 0.0)
	_spr(STREET_TEX, Vector2(-60.0, 284.0))
	_rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.01, 0.01, 0.04, 0.42))
	# Gameplay scale again: the next thing on screen is Sector 11 itself.
	var hero := _spr(HERO_TEX, Vector2(-20.0, 270.0), 6)
	_animate(hero, 1, 2, 0.13)
	_move(hero, Vector2(58.0, 0.0))
	var beam := _cone(PackedVector2Array([Vector2.ZERO, Vector2(-430.0, -34.0), Vector2(-430.0, 34.0)]), Color(1.0, 0.95, 0.78, 0.85))
	beam.position = Vector2(620.0, 60.0)
	beam.rotation = 0.30
	var hunt := _tw().set_trans(Tween.TRANS_SINE)
	hunt.tween_property(beam, "rotation", -0.05, 1.5)
	hunt.tween_property(beam, "rotation", -0.72, 1.7)
	_say("road_street")
	await _fade_to(0.0, 0.7)
	for i in 5:
		_sfx("step_city", -10.0, 0.1)
		await _wait(0.5)
	_tw().tween_property(beam, "rotation", -0.475, 0.35)
	await _wait(0.35)
	_move(hero, Vector2.ZERO)
	_still(hero, 0)
	_glow(hero.position + Vector2(8.0, 8.0), Color(1.0, 0.95, 0.78, 0.45), false)
	_say("")
	_sfx("code_bad", 0.0)
	await _title_card("road_title", "road_title_sub")


func _leave() -> void:
	GameState.biome2_comic_seen = true
	GameState.save_progress()
	GameState.go_to_level.call_deferred(11)

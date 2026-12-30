extends CutsceneStage

## Opening cutscene before Sector 1, also replayed from the main menu. Eight animated shots:
## the outbreak, half a century at the vault door, the descent, the needle, the empty hall,
## Patient Zero, the cities going dark and the hero above the valley.

const DIR: String = "res://assets/sprites/intro/"
const HERO_TEX: Texture2D = preload("res://assets/sprites/metro/cs21/hero.png")
const EYES_TEX: Texture2D = preload("res://assets/sprites/metro/cs21/eyes.png")
const VIOLET := Color(0.78, 0.40, 1.0)
const YEARS_SEALED: int = 50


func _ready() -> void:
	AudioManager.play_ambience("")
	AudioManager.play_music("bgm_safehouse", 0.88)
	super._ready()


func _art_dir() -> String:
	return DIR


func _glow_tex() -> Texture2D:
	return load(DIR + "glow.png") as Texture2D


func _shots() -> Array[Callable]:
	return [_shot_outbreak, _shot_vault, _shot_shaft, _shot_needle, _shot_empty, _shot_patient, _shot_fall, _shot_hero]


func _shot_outbreak() -> void:
	_pic("lab")
	var virus := _pic("virus", Vector2(260.0, 92.0), 4)
	_animate(virus, 0, 4, 0.22)
	var tube := _pic("capsule", Vector2(245.0, 34.0), 3)
	# The glass is drawn over the specimen, so the liquid tints it.
	tube.modulate.a = 0.72
	var halo := _glow(Vector2(320.0, 152.0), Color(0.5, 0.2, 0.8, 0.35))
	var left := _pic("scientist", Vector2(166.0, 199.0), 7)
	var right := _pic("scientist", Vector2(394.0, 203.0), 7)
	right.flip_h = true
	_animate(left, 0, 2, 0.7)
	_animate(right, 0, 2, 0.53)
	_say("intro_outbreak")
	_sfx("boss2_minigun_spinup", -18.0)
	await _fade_to(0.0, 1.0)
	await _wait(2.7)
	# The specimen wakes up before the alarm does.
	_animate(virus, 0, 4, 0.06)
	_sfx("metro_hole_rumble", -6.0)
	_shake = 0.25
	await _wait(0.8)
	tube.frame = 1
	_sfx("glass_break", -4.0)
	_still(left, 2)
	_still(right, 2)
	AudioManager.stop_music(0.6)
	var alarm := _rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.9, 0.05, 0.04, 0.0))
	var pulse := _tw().set_loops()
	pulse.tween_property(alarm, "color:a", 0.34, 0.28)
	pulse.tween_property(alarm, "color:a", 0.06, 0.28)
	_say("intro_sealed")
	for i in 2:
		_sfx("code_bad", -3.0)
		await _wait(0.55)
	tube.frame = 2
	tube.modulate.a = 1.0
	_sfx("boss1_spit", 1.0)
	_sfx("coin_pickup", -10.0, 0.2)
	_shake = 0.5
	halo.self_modulate = Color(0.60, 0.22, 0.85, 0.6)
	var flash := _rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.93, 0.80, 1.0, 0.85))
	_tw().tween_property(flash, "color:a", 0.0, 0.3)
	for i in 16:
		var bit := _pic("shard", Vector2(308.0, 90.0 + 9.0 * i), 4)
		bit.frame = i % 4
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_tw().tween_property(bit, "position:x", 308.0 + side * (60.0 + (i * 37) % 170), 0.75)
		_tw().tween_property(bit, "position:y", 296.0 + (i * 13) % 44, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	var cloud := _fx(Vector2(320.0, 170.0), 110, 2.4, Vector2(0.0, -0.3), 150.0, 7.0, Color(0.64, 0.28, 0.9, 0.55), Vector2(40.0, 70.0))
	cloud.preprocess = 0.0
	cloud.spread = 180.0
	_tw().tween_property(virus, "position", Vector2(260.0, 60.0), 1.6).set_trans(Tween.TRANS_SINE)
	_animate(left, 3, 4, 0.08)
	left.flip_h = true
	_move(left, Vector2(-190.0, 0.0))
	_animate(right, 3, 4, 0.08)
	right.flip_h = false
	_move(right, Vector2(190.0, 0.0))
	await _wait(0.75)
	var plate := _pic("shutter", Vector2(0.0, -360.0))
	var fall := _tw()
	fall.tween_property(plate, "position:y", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.38)
	_sfx("cargo_drop", 3.0)
	_sfx("gate_open", -4.0)
	_shake = 0.45
	await _wait(0.7)
	# Fists on the other side: three blows, then nothing.
	for db: float in [-3.0, -7.0, -13.0]:
		_sfx("hit_armor_ricochet", db, 0.1)
		_shake = 0.07
		await _wait(0.42)
	await _wait(0.9)
	await _fade_to(1.0, 0.6)


func _shot_vault() -> void:
	AudioManager.play_ambience("amb_nature")
	_pic("vault")
	var red: Array[Sprite2D] = []
	for x: float in [166.0, 474.0]:
		red.append(_glow(Vector2(x, 49.0), Color(1.0, 0.12, 0.08, 0.5)))
	var stages: Array[Sprite2D] = []
	for i in 4:
		var g := _pic("growth_%d" % i)
		g.modulate.a = 0.0
		stages.append(g)
	_rect(Rect2(260.0, 68.0, 120.0, 16.0), Color(0.05, 0.08, 0.07))
	var years := _text("", Rect2(258.0, 66.0, 124.0, 20.0), 11, Color(0.55, 0.95, 0.72))
	var show_year := func(v: float) -> void: years.text = Loc.tf("intro_years", [int(v)])
	show_year.call(0.0)
	var dusk := _rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.02, 0.03, 0.12, 0.0))
	_say("intro_vault")
	await _fade_to(0.0, 0.6)
	await _wait(0.9)
	# Days race past faster and faster while the forest takes the door back.
	var count := _tw()
	count.tween_method(show_year, 0.0, float(YEARS_SEALED), 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var days := _tw()
	for i in 14:
		var half: float = [0.34, 0.28, 0.22, 0.17, 0.14, 0.12, 0.11, 0.11, 0.12, 0.14, 0.17, 0.22, 0.28, 0.34][i]
		days.tween_property(dusk, "color:a", 0.72, half)
		days.tween_property(dusk, "color:a", 0.0, half)
	for i in 4:
		var grow := _tw()
		grow.tween_property(stages[i], "modulate:a", 1.0, 0.7).set_delay(1.1 * i + 0.3)
		if i > 0:
			grow.tween_property(stages[i - 1], "modulate:a", 0.0, 0.2)
	for r in red:
		_tw().tween_property(r, "self_modulate:a", 0.0, 0.3).set_delay(1.4)
	_fx(Vector2(320.0, -10.0), 30, 5.0, Vector2(0.4, 1.0), 90.0, 2.0, Color(0.72, 0.78, 0.40, 0.8), Vector2(360.0, 10.0))
	await _wait(5.5)
	_say("intro_need")
	await _wait(1.0)
	# A torch cuts the seam from the outside.
	var spark := _glow(Vector2(320.0, 110.0), Color(1.0, 0.55, 0.20, 0.8))
	var seam := _rect(Rect2(319.0, 98.0, 3.0, 1.0), Color(1.0, 0.86, 0.52))
	var jet := _fx(Vector2(320.0, 100.0), 46, 0.5, Vector2(0.0, 1.0), 150.0, 2.0, Color(1.0, 0.76, 0.34, 1.0), Vector2(2.0, 2.0))
	jet.spread = 70.0
	jet.gravity = Vector2(0.0, 260.0)
	_tw().tween_property(seam, "size:y", 212.0, 1.7)
	_tw().tween_property(jet, "position:y", 308.0, 1.7)
	_tw().tween_property(spark, "position:y", 208.0, 1.7)
	_sfx("boss2_overheat", -4.0)
	await _wait(1.8)
	_sfx("gate_open", 0.0)
	_shake = 0.3
	var light := _rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(1.0, 0.94, 0.80, 0.0))
	_tw().tween_property(light, "color:a", 1.0, 0.35)
	await _wait(0.4)
	await _fade_to(1.0, 0.3)


func _shot_shaft() -> void:
	AudioManager.play_ambience("amb_metro")
	var walls := Node2D.new()
	stage.add_child(walls)
	for i in 3:
		_pic("shaft", Vector2(0.0, 360.0 * i), 1, walls)
	_move(walls, Vector2(0.0, -96.0), Vector2(0.0, 360.0))
	_glow(Vector2(320.0, -6.0), Color(0.45, 0.65, 0.8, 0.7), false)
	var team: Array[Vector2] = [Vector2(376.0, 26.0), Vector2(206.0, 66.0), Vector2(430.0, 122.0), Vector2(284.0, 158.0)]
	for i in team.size():
		var x: float = team[i].x
		_rect(Rect2(x + 50.0, -10.0, 2.0, 380.0), Color(0.36, 0.33, 0.25))
		var man := _pic("soldier", team[i], 9)
		# The two in the back are farther from the lens.
		man.self_modulate = Color(0.62, 0.70, 0.78) if i < 2 else Color.WHITE
		_animate(man, 0, 4, 0.13 + 0.02 * i)
		_cone(PackedVector2Array([Vector2(54.0, 30.0), Vector2(200.0, 190.0), Vector2(70.0, 260.0)]), Color(0.80, 0.94, 0.92, 0.42 if i > 1 else 0.24), man)
		var bob := _tw().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(man, "position:y", team[i].y + 9.0, 0.62 + 0.09 * i)
		bob.tween_property(man, "position:y", team[i].y, 0.55 + 0.07 * i)
	_fx(Vector2(320.0, 380.0), 50, 3.4, Vector2(0.0, -1.0), 130.0, 1.6, Color(0.62, 0.74, 0.78, 0.6), Vector2(240.0, 10.0))
	# Beams of the shaft flash by right in front of the lens.
	for i in 2:
		var beam := _rect(Rect2(-20.0, 420.0 + 520.0 * i, 700.0, 26.0), Color(0.015, 0.02, 0.03))
		_tw().tween_property(beam, "position:y", -80.0, 1.0 + 1.0 * i).set_delay(1.6 + 1.7 * i)
	_say("intro_squad")
	await _fade_to(0.0, 0.7)
	for i in 5:
		_sfx("weapon_switch" if i % 2 == 0 else "drip_plop", -12.0, 0.2)
		await _wait(0.95)
	await _fade_to(1.0, 0.5)


func _shot_needle() -> void:
	_pic("shelf")
	_pic("needle", Vector2(318.0, 212.0))
	var glint := _glow(Vector2(329.0, 228.0), Color(0.8, 0.6, 1.0, 0.0), false)
	var hand := _pic("glove", Vector2(-330.0, 128.0))
	_say("intro_needle")
	await _fade_to(0.0, 0.5)
	_tw().tween_property(hand, "position", Vector2(-90.0, 60.0), 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait(1.3)
	_tw().tween_property(glint, "self_modulate:a", 0.32, 0.5)
	await _wait(0.9)
	_tw().tween_property(hand, "position", Vector2(-33.0, 74.0), 0.35).set_trans(Tween.TRANS_SINE)
	await _wait(0.35)
	_sfx("hit_flesh", -10.0)
	_tw().tween_property(hand, "position", Vector2(-44.0, 69.0), 0.08)
	await _wait(0.16)
	if _next:
		return
	# Macro: the pinhole is smaller than a stitch, and something is already moving in it.
	_clear()
	_pic("prick")
	var thread := _pic("vein", Vector2.ZERO, 5)
	thread.modulate.a = 0.0
	_glow(Vector2(326.0, 149.0), Color(0.55, 0.2, 0.8, 0.4))
	_shake = 0.12
	_say("")
	_sfx("web_cut", -6.0)
	await _wait(0.6)
	_tw().tween_property(thread, "modulate:a", 1.0, 0.3)
	_sfx("spider_web", -8.0)
	for i in 5:
		thread.frame = i
		await _wait(0.34)
	_say("intro_unnoticed")
	await _wait(2.0)
	await _fade_to(1.0, 0.5)


func _shot_empty() -> void:
	_pic("hall")
	var watchers := _spr(EYES_TEX, Vector2(306.0, 12.0), 3)
	watchers.region_enabled = true
	watchers.hframes = 1
	watchers.region_rect = Rect2(88.0, 30.0, 70.0, 22.0)
	watchers.modulate.a = 0.0
	var aim: Callable = _lamp(Vector2(-60.0, 240.0), 84.0, 0.90)
	var beam := _tw().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var path: Array[Vector2] = [Vector2(-60.0, 240.0), Vector2(84.0, 262.0), Vector2(168.0, 316.0), Vector2(404.0, 122.0), Vector2(548.0, 276.0)]
	for i in range(1, path.size()):
		beam.tween_method(aim, path[i - 1], path[i], 0.75)
		beam.tween_interval(0.55)
	_say("intro_empty")
	await _fade_to(0.0, 0.3)
	for i in 5:
		_sfx("step_city", -11.0, 0.1)
		await _wait(0.98)
	var tool_ := _pic("scanner", Vector2(330.0, 370.0))
	_text(Loc.t("intro_scan"), Rect2(31.0, 44.0, 116.0, 56.0), 12, Color(0.42, 1.0, 0.66), tool_)
	_tw().tween_property(tool_, "position:y", 176.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sfx("code_bad", -7.0)
	await _wait(2.2)
	_tw().tween_property(tool_, "position:y", 380.0, 0.3)
	_say("")
	# Only now the lamp goes up: the vent was torn open from the inside.
	_tw().tween_method(aim, path[4], Vector2(340.0, 34.0), 0.7).set_trans(Tween.TRANS_SINE)
	_sfx("cargo_hit", -9.0)
	await _wait(1.3)
	_tw().tween_method(aim, Vector2(340.0, 34.0), Vector2(-120.0, 200.0), 0.5)
	await _wait(0.45)
	stage.move_child(watchers, -1)
	_tw().tween_property(watchers, "modulate:a", 1.0, 0.25)
	_sfx("rat_charge", -12.0)
	await _wait(1.1)
	await _fade_to(1.0, 0.2)


func _shot_patient() -> void:
	_pic("cabin")
	var her := Node2D.new()
	her.position = Vector2(236.0, 30.0)
	stage.add_child(her)
	var face := _pic("helmet", Vector2.ZERO, 4, her)
	var veins := _pic("spread", Vector2.ZERO, 4, her)
	veins.modulate.a = 0.0
	var breath := _tw().set_loops().set_trans(Tween.TRANS_SINE)
	breath.tween_property(her, "position:y", 34.0, 1.3)
	breath.tween_property(her, "position:y", 30.0, 1.3)
	_say("intro_flight")
	_sfx("jetpack_loop", -16.0)
	await _fade_to(0.0, 0.8)
	await _wait(2.6)
	_say("intro_woke")
	face.frame = 1
	await _wait(0.16)
	face.frame = 2
	await _wait(1.0)
	_tw().tween_property(veins, "modulate:a", 0.95, 0.3)
	_sfx("spider_web", -5.0)
	for i in 4:
		veins.frame = i
		await _wait(0.3)
	for f: int in [1, 0]:
		face.frame = f
		await _wait(0.09)
	await _wait(0.35)
	face.frame = 3
	_sfx("boss1_roar", -3.0)
	_shake = 0.3
	for x: float in [135.0, 237.0]:
		_glow(Vector2(x, 157.0), Color(VIOLET, 0.42), true, her)
	await _wait(1.7)
	fade.color.a = 1.0
	await _wait(0.5)


func _shot_fall() -> void:
	AudioManager.play_ambience("amb_city")
	AudioManager.play_music("bgm_biome2_city", 0.72)
	_pic("night")
	var blocks: Array[Sprite2D] = []
	for i in 4:
		blocks.append(_pic("win_%d" % i))
	var sick := _pic("win_v")
	sick.modulate.a = 0.0
	_fx(Vector2(320.0, 330.0), 26, 6.0, Vector2(0.4, -1.0), 40.0, 22.0, Color(0.10, 0.05, 0.13, 0.5), Vector2(330.0, 20.0))
	_glow(Vector2(560.0, 330.0), Color(1.0, 0.28, 0.10, 0.45))
	_glow(Vector2(250.0, 262.0), Color(1.0, 0.46, 0.18, 0.55))
	_pic("roof", Vector2(0.0, 214.0))
	_say("intro_fall")
	await _fade_to(0.0, 0.7)
	await _wait(1.0)
	# District after district loses power; what lights up instead is not electricity.
	for i in 4:
		for a: float in [0.2, 0.9, 0.0]:
			blocks[3 - i].modulate.a = a
			await _wait(0.07)
		_sfx("lever_clunk", -5.0 - i, 0.08)
		_shake = 0.06
		await _wait(0.5)
	_tw().tween_property(sick, "modulate:a", 1.0, 1.2)
	_flickers.append(sick)
	_sfx("wulf_growl", -7.0)
	_say("intro_immune")
	await _wait(3.2)
	_flickers.erase(sick)
	await _fade_to(1.0, 0.7)


func _shot_hero() -> void:
	AudioManager.play_ambience("amb_nature")
	AudioManager.play_music("bgm_biome1_nature", 0.95)
	_pic("dawn")
	_pic("far")
	var pines := _pic("pines", Vector2(-6.0, 232.0))
	_glow(Vector2(524.0, 232.0), Color(VIOLET, 0.55))
	var cliff := Node2D.new()
	stage.add_child(cliff)
	_pic("cliff", Vector2(-40.0, 238.0), 1, cliff)
	var hero := _spr(HERO_TEX, Vector2(-70.0, 178.0), 14, cliff)
	_animate(hero, 0, 8, 0.10)
	_move(hero, Vector2(74.0, 0.0))
	# The forest slides against the still skyline: the camera drifts right.
	_tw().tween_property(pines, "position:x", -30.0, 9.0)
	_fx(Vector2(-10.0, 200.0), 26, 7.0, Vector2(1.0, 0.1), 120.0, 1.8, Color(1.0, 0.86, 0.58, 0.8), Vector2(10.0, 130.0))
	_say("intro_mission")
	await _fade_to(0.0, 0.9)
	for i in 3:
		_sfx("step_nature", -7.0, 0.08)
		await _wait(0.72)
	_move(hero, Vector2.ZERO)
	_still(hero, 8)
	await _wait(2.2)
	# The mission line leaves first: one text at a time.
	_say("")
	var shade := _rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.04, 0.02, 0.07, 0.0))
	_tw().tween_property(shade, "color:a", 0.45, 0.5)
	await _wait(0.4)
	var title := _text("B.O.D.", Rect2(0.0, 48.0, 640.0, 60.0), 46, Color(1.0, 0.86, 0.52))
	var sub := _text("BADS OWN DIMENSION", Rect2(0.0, 102.0, 640.0, 20.0), 13, Color(0.93, 0.92, 0.96))
	for l: Label in [title, sub]:
		l.add_theme_color_override("font_outline_color", Color(0.10, 0.08, 0.18))
		l.add_theme_constant_override("outline_size", 6)
		l.modulate.a = 0.0
		_tw().tween_property(l, "modulate:a", 1.0, 0.7)
	_sfx("checkpoint_chime", -4.0)
	await _wait(3.2)
	await _fade_to(1.0, 0.9)


## Fresh campaigns have no save yet; the flag is still written, so the scene does not replay.
func _leave() -> void:
	GameState.intro_seen = true
	GameState.save_progress()
	if GameState.intro_return_to_menu:
		GameState.intro_return_to_menu = false
		GameState.go_to_main_menu.call_deferred()
	else:
		GameState.go_to_level.call_deferred(1)

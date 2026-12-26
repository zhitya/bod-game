extends Node2D

## Sector 27 cutscene in five illustrated shots: the face in the dark, the cocoon, the sting,
## the rescue seen through burning silk, and the rail trolley ride to the settlement.
## Crash-safe: the story stage is saved before play and resumes here until the settlement starts.

const DIR: String = "res://assets/sprites/metro/cs27/"
const SPIDER_TEX: Texture2D = preload("res://assets/sprites/metro/boss_broodmother.png")

@onready var stage: Node2D = $Stage
@onready var fade: ColorRect = $UI/Fade
@onready var caption: Label = $UI/CaptionBox/Caption
@onready var skip_label: Label = $UI/Skip

var _caption_key: String = ""
var _finished: bool = false
var _anims: Array[Dictionary] = []
var _movers: Array[Dictionary] = []
var _shake: float = 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.play_music("bgm_biome3_metro", 0.72)
	AudioManager.play_ambience("amb_metro")
	GameState.mark_metro_story_stage(GameState.METRO_STORY_COCOON)
	Loc.language_changed.connect(_on_language_changed)
	fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_on_language_changed("")
	_run()


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	skip_label.text = Loc.t("cs27_skip")
	_say(_caption_key)


func _say(key: String) -> void:
	_caption_key = key
	caption.text = "" if key.is_empty() else Loc.t(key)
	$UI/CaptionBox.visible = not key.is_empty()


func _process(delta: float) -> void:
	for a in _anims:
		var sp: Sprite2D = a["node"]
		if is_instance_valid(sp):
			a["t"] += delta
			sp.frame = a["from"] + int(a["t"] / a["step"]) % int(a["count"])
	for m in _movers:
		var n: Node2D = m["node"]
		if is_instance_valid(n):
			m["pos"] += m["vel"] * delta
			n.position = (m["pos"] as Vector2).round()
	_shake = maxf(0.0, _shake - delta)
	stage.position = Vector2(randi_range(-4, 4), randi_range(-3, 3)) if _shake > 0.0 else Vector2.ZERO


func touch_context() -> int:
	return TouchControls.Context.CUTSCENE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_finish_to_settlement()


# --- Stage helpers ------------------------------------------------------------

func _clear() -> void:
	_anims.clear()
	_movers.clear()
	for c in stage.get_children():
		stage.remove_child(c)
		c.queue_free()


func _pic(file: String, pos: Vector2 = Vector2.ZERO, frames: int = 1) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(DIR + file + ".png") as Texture2D
	sp.hframes = frames
	sp.centered = false
	sp.position = pos
	stage.add_child(sp)
	return sp


func _animate(sp: Sprite2D, from: int, count: int, step: float) -> void:
	_anims.append({"node": sp, "from": from, "count": count, "step": step, "t": 0.0})


func _move(n: Node2D, vel: Vector2) -> void:
	_movers.append({"node": n, "pos": n.position, "vel": vel})


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _fade_to(alpha: float, sec: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, sec)
	await tw.finished


func _spider(pos: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = SPIDER_TEX
	sp.hframes = 18
	sp.flip_h = true
	sp.position = pos
	stage.add_child(sp)
	return sp


# --- Shots --------------------------------------------------------------------

func _run() -> void:
	for shot in [_shot_face, _shot_cocoon, _shot_sting, _shot_rescue, _shot_ride]:
		_clear()
		await shot.call()
		if _finished:
			return
	_finish_to_settlement()


func _shot_face() -> void:
	# Eyes light up first, then the whole head comes out of the dark.
	var head: Sprite2D = _pic("face_closed")
	head.modulate = Color(0.0, 0.0, 0.0, 1.0)
	var eyes: Sprite2D = _pic("face_eyes")
	eyes.modulate.a = 0.0
	fade.color.a = 0.0
	_say("cs27_cocoon")
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(eyes, "modulate:a", 1.0, 0.7)
	tw.tween_interval(0.5)
	tw.tween_property(head, "modulate", Color(0.86, 0.80, 0.84, 1.0), 1.4)
	await _wait(3.2)
	if _finished:
		return
	AudioManager.play_sfx("boss1_roar", 0.0, 0.02)
	head.texture = load(DIR + "face_open.png") as Texture2D
	_shake = 0.6
	await _wait(1.1)
	await _fade_to(1.0, 0.25)


func _shot_cocoon() -> void:
	_pic("bg_nest")
	var spider: Sprite2D = _spider(Vector2(470.0, 246.0))
	_animate(spider, 0, 8, 0.10)
	var hero: Sprite2D = _pic("cocoon", Vector2(236.0, 92.0), 5)
	var line := Line2D.new()
	line.width = 2.0
	line.default_color = Color(0.92, 0.88, 0.80, 0.9)
	stage.add_child(line)
	_say("cs27_approach")
	_fade_to(0.0, 0.4)
	for i in range(5):
		hero.frame = i
		AudioManager.play_sfx("spider_web", -2.0, 0.12, 40)
		for k in range(8):
			if _finished:
				return
			# The spider circles her catch while the thread stays taut.
			var t: float = (float(i) * 8.0 + float(k)) / 40.0
			spider.position = Vector2(470.0 - 60.0 * sin(t * PI), 246.0 + 6.0 * sin(t * TAU * 2.0)).round()
			line.points = PackedVector2Array([spider.position + Vector2(-74.0, 24.0), hero.position + Vector2(66.0, 126.0 - 84.0 * t)])
			hero.position.x = 236.0 + float(k % 2)
			await _wait(0.085)
	line.visible = false
	await _wait(0.6)
	await _fade_to(1.0, 0.3)


func _shot_sting() -> void:
	var visor: Sprite2D = _pic("visor_0")
	_say("cs27_sting")
	await _fade_to(0.0, 0.35)
	await _wait(1.1)
	if _finished:
		return
	visor.texture = load(DIR + "visor_1.png") as Texture2D
	AudioManager.play_sfx("hit_crit", 2.0, 0.02)
	AudioManager.play_sfx("web_cut", 0.0, 0.02)
	_shake = 0.55
	var flash := ColorRect.new()
	flash.size = Vector2(660.0, 380.0)
	flash.position = Vector2(-10.0, -10.0)
	flash.color = Color(0.85, 0.45, 1.0, 0.75)
	stage.add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.35)
	await _wait(1.3)
	if _finished:
		return
	visor.texture = load(DIR + "visor_2.png") as Texture2D
	_say("cs27_blackout")
	# Eyelids close twice, slower each time.
	var lids: Array[ColorRect] = []
	for i in range(2):
		var lid := ColorRect.new()
		lid.color = Color(0.02, 0.01, 0.03, 1.0)
		lid.size = Vector2(660.0, 200.0)
		lid.position = Vector2(-10.0, -200.0 if i == 0 else 360.0)
		stage.add_child(lid)
		lids.append(lid)
	for gap in [70.0, 0.0]:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(lids[0], "position:y", -20.0 - gap, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(lids[1], "position:y", 180.0 + gap, 0.7).set_trans(Tween.TRANS_SINE)
		await tw.finished
		if gap > 0.0:
			var back := create_tween().set_parallel(true)
			back.tween_property(lids[0], "position:y", -150.0, 0.45)
			back.tween_property(lids[1], "position:y", 310.0, 0.45)
			await back.finished
	fade.color.a = 1.0
	await _wait(0.9)


func _shot_rescue() -> void:
	_pic("bg_nest")
	var spider: Sprite2D = _spider(Vector2(486.0, 246.0))
	spider.frame = 14
	_move(spider, Vector2(26.0, 0.0))
	for i in range(2):
		var man: Sprite2D = _pic("rescuer", Vector2(110.0 + 62.0 * float(i), 112.0 - 6.0 * float(i)), 2)
		man.modulate = Color(1.0, 1.0, 1.0, 1.0) if i == 1 else Color(0.62, 0.55, 0.60, 1.0)
		_animate(man, 0, 2, 0.32)
	var fire: Sprite2D = _pic("flame", Vector2(284.0, 150.0), 4)
	_animate(fire, 0, 4, 0.07)
	var veil: Sprite2D = _pic("veil")
	veil.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_say("cs27_rescue")
	AudioManager.play_sfx("hell_lava_geyser", -1.0, 0.03)
	await _fade_to(0.0, 0.6)
	await _wait(1.2)
	if _finished:
		return
	AudioManager.play_sfx("boss1_roar", -5.0, 0.02)
	AudioManager.play_sfx("hell_lava_geyser", -2.0, 0.05)
	_shake = 0.3
	await _wait(1.9)
	await _fade_to(1.0, 0.5)


func _shot_ride() -> void:
	AudioManager.play_music("bgm_safehouse", 1.0)
	var bg: Sprite2D = _pic("bg_ride")
	var cart: Sprite2D = _pic("cart", Vector2(150.0, 190.0), 4)
	_animate(cart, 0, 4, 0.11)
	_say("cs27_ride")
	_move(bg, Vector2(-118.0, 0.0))
	_fade_to(0.0, 0.6)
	await _wait(5.0)
	if _finished:
		return
	# The trolley rolls the last metres into the lit gateway.
	_movers.clear()
	_move(cart, Vector2(70.0, 0.0))
	await _wait(1.5)
	await _fade_to(1.0, 0.8)


func _finish_to_settlement() -> void:
	if _finished:
		return
	_finished = true
	GameState.go_to_metro_settlement()

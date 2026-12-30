extends CutsceneStage

## Finale after the Head Caretaker (Sector 40). Two common shots lead to a choice the player has to make himself:
## destroy the formula or carry it up. Each answer has its own three shots, its own title and the credits.
## [Esc] skips to the choice first and only then to the end, so nobody decides by accident.

const DIR: String = "res://assets/sprites/finale/"
const HERO_BIG: Texture2D = preload("res://assets/sprites/metro/cs21/hero.png")
const HERO_BACK: Texture2D = preload("res://assets/sprites/city_road/hero_back.png")
const FLAME_TEX: Texture2D = preload("res://assets/sprites/metro/cs21/flame.png")
const DAWN_TEX: Texture2D = preload("res://assets/sprites/intro/dawn.png")
const HERO_FEET_Y: float = 101.0
const DESTROYED: String = "destroyed"
const OFFERED: String = "offered"
## Input is ignored for a moment, so a click that skipped the last shot does not choose.
const GUARD_SEC: float = 0.6

var _choosing: bool = false
var _to_choice: bool = false
var _ending: String = ""
var _picked: int = -1
var _tapped: int = -1
var _guard: float = 0.0
var _cards: Array[Panel] = []


func _ready() -> void:
	AudioManager.play_ambience("amb_lab")
	AudioManager.stop_music(1.5)
	super._ready()


func _art_dir() -> String:
	return DIR


func _glow_tex() -> Texture2D:
	return load("res://assets/sprites/intro/glow.png") as Texture2D


func _run() -> void:
	for shot: Callable in [_shot_core, _shot_table]:
		if not _to_choice:
			await _play(shot)
		if _stopped():
			return
	await _play(_shot_choice)
	if _stopped():
		return
	var rest: Array = [_shot_smash, _shot_farewell, _shot_dawn] if _ending == DESTROYED else [_shot_case, _shot_clinic, _shot_roof]
	for shot: Callable in rest + [_shot_credits]:
		await _play(shot)
		if _stopped():
			return
	_finish()


func _stopped() -> bool:
	return _finished or not is_inside_tree()


func _play(shot: Callable) -> void:
	_clear()
	_next = false
	_say("")
	fade.color.a = 1.0
	await shot.call()


func _process(delta: float) -> void:
	super._process(delta)
	_guard = maxf(0.0, _guard - delta)


func can_skip() -> bool:
	return super.can_skip() and not _choosing


func _unhandled_input(event: InputEvent) -> void:
	if _choosing:
		_choice_input(event)
		return
	if _ending.is_empty() and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_to_choice = true
		_next = true
		return
	super._unhandled_input(event)


#region common
func _shot_core() -> void:
	_pic("core")
	_glow(Vector2(296.0, 120.0), Color(0.55, 0.20, 0.80, 0.35))
	var keeper := _pic("keeper", Vector2(330.0, 176.0), 3)
	keeper.frame = 0
	_pic("vial", Vector2(546.0, 181.0))
	_glow(Vector2(556.0, 198.0), Color(0.78, 0.35, 1.0, 0.55))
	_fx(Vector2(320.0, 40.0), 26, 6.0, Vector2(0.1, 1.0), 34.0, 1.8, Color(0.72, 0.74, 0.84, 0.5), Vector2(300.0, 20.0))
	var hero := _spr(HERO_BIG, Vector2(-70.0, 312.0 - HERO_FEET_Y), 14)
	_animate(hero, 0, 8, 0.11)
	_move(hero, Vector2(64.0, 0.0))
	_say("fin_core")
	await _fade_to(0.0, 1.0)
	for i in 5:
		_sfx("step_city", -9.0, 0.06)
		await _wait(0.72)
	_move(hero, Vector2.ZERO)
	_still(hero, 8)
	await _wait(0.5)
	# The gun goes down before a word is said.
	hero.frame = 10
	await _wait(1.0)
	keeper.frame = 1
	_say("fin_keeper")
	_sfx("dialog_blip_ally", -5.0)
	await _wait(4.2)
	keeper.frame = 2
	await _wait(1.6)
	await _fade_to(1.0, 0.7)


func _table() -> Sprite2D:
	_pic("table")
	_glow(Vector2(485.0, 190.0), Color(0.70, 0.30, 1.0, 0.65))
	var vial := _pic("ampoule", Vector2(450.0, 100.0), 3)
	_animate(vial, 0, 3, 0.45)
	_fx(Vector2(485.0, 210.0), 12, 3.4, Vector2(0.0, -1.0), 20.0, 2.0, Color(0.84, 0.55, 1.0, 0.6), Vector2(24.0, 40.0))
	return vial


func _shot_table() -> void:
	AudioManager.play_music("bgm_finale_dark")
	_table()
	_say("fin_table")
	await _fade_to(0.0, 0.8)
	await _wait(4.6)
	_say("fin_price")
	await _wait(4.0)


func _shot_choice() -> void:
	AudioManager.play_music("bgm_finale_dark")
	_table()
	_rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.02, 0.01, 0.04, 0.42))
	_cards = [_card(0, "fin_destroy", "fin_destroy_line", Color(1.0, 0.62, 0.36)), _card(1, "fin_offer", "fin_offer_line", Color(0.84, 0.56, 1.0))]
	var head := _text(Loc.t("fin_question"), Rect2(0.0, 34.0, 640.0, 30.0), 18, Color(1.0, 0.95, 0.86))
	head.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	head.add_theme_constant_override("outline_size", 5)
	skip_label.text = Loc.t("fin_keys")
	_say("")
	_highlight(-1)
	_choosing = true
	_guard = GUARD_SEC
	fade.color.a = 0.0
	while _choosing and not _stopped():
		await get_tree().process_frame
	if _stopped():
		return
	skip_label.text = Loc.t("cutscene_skip")
	_sfx("lever_clunk", -2.0)
	await _wait(0.5)
	await _fade_to(1.0, 0.7)


func _card(i: int, title: String, line: String, tint: Color) -> Panel:
	var p := Panel.new()
	p.position = Vector2(40.0 + 290.0 * i, 98.0)
	p.size = Vector2(270.0, 128.0)
	p.set_meta("tint", tint)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.add_child(p)
	_text(Loc.t(title), Rect2(10.0, 12.0, 250.0, 30.0), 17, tint, p)
	var l := _text(Loc.t(line), Rect2(16.0, 46.0, 238.0, 70.0), 11, Color(0.92, 0.92, 0.95), p)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for c in p.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.mouse_entered.connect(func() -> void: _highlight(i))
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			# A leftover "next" tap must not count as the first look at a card.
			if _guard > 0.0:
				return
			# A finger has no hover: the first tap shows the choice, the second one makes it.
			if (TouchControls.is_enabled() or e.device == InputEvent.DEVICE_ID_EMULATION) and _tapped != i:
				_tapped = i
				_highlight(i)
				return
			_confirm(i))
	return p


func _highlight(i: int) -> void:
	if i != _picked and i >= 0:
		AudioManager.play_sfx("ui_click", -8.0, 0.03)
	_picked = i
	for k in _cards.size():
		var tint: Color = _cards[k].get_meta("tint")
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.04, 0.10, 0.94) if k == i else Color(0.04, 0.03, 0.07, 0.80)
		sb.border_color = tint if k == i else Color(tint.r, tint.g, tint.b, 0.30)
		sb.set_border_width_all(2)
		_cards[k].add_theme_stylebox_override("panel", sb)


## Nothing is preselected: Enter works only after the player has moved to one of the cards.
func _choice_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	match event.physical_keycode:
		KEY_LEFT, KEY_A:
			_highlight(0)
		KEY_RIGHT, KEY_D:
			_highlight(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			if _picked >= 0:
				_confirm(_picked)


func _confirm(i: int) -> void:
	if not _choosing or _guard > 0.0:
		return
	_highlight(i)
	_ending = DESTROYED if i == 0 else OFFERED
	_choosing = false
	# Saved at once: closing the game during the epilogue must not lose the decision.
	GameState.lab_ending = _ending
	GameState.save_progress()
#endregion


#region destroyed
func _shot_smash() -> void:
	AudioManager.stop_music(0.6)
	var floor_pic := _pic("spill_0")
	floor_pic.visible = false
	var plain := _pic("table")
	var vial := _pic("ampoule", Vector2(450.0, 100.0), 3)
	var hand := _pic("hand", Vector2(-560.0, 20.0))
	_say("fin_smash")
	await _fade_to(0.0, 0.5)
	_tw().tween_property(hand, "position", Vector2(-32.0, 24.0), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait(1.4)
	for n: Node2D in [hand, vial]:
		_tw().tween_property(n, "position:y", n.position.y - 46.0, 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(1.5)
	_tw().tween_property(vial, "position:y", 420.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.4)
	for n: Node2D in [plain, vial, hand]:
		n.visible = false
	floor_pic.visible = true
	_sfx("glass_break", -2.0)
	_shake = 0.25
	var glass := _fx(Vector2(230.0, 170.0), 34, 0.8, Vector2(0.0, -1.0), 190.0, 2.6, Color(0.86, 0.72, 1.0, 1.0), Vector2(20.0, 8.0))
	glass.gravity = Vector2(0.0, 420.0)
	glass.spread = 80.0
	glass.one_shot = true
	glass.preprocess = 0.0
	for i in [1, 2, 3]:
		await _wait(0.6)
		_pic("spill_%d" % i)
		_sfx("slime_step", -8.0, 0.1)
	await _wait(0.8)
	# The sheet with the formula burns longer than he expected.
	_say("fin_burn")
	var sheet := Polygon2D.new()
	sheet.polygon = PackedVector2Array([Vector2(396.0, 150.0), Vector2(470.0, 142.0), Vector2(484.0, 164.0), Vector2(408.0, 174.0)])
	sheet.color = Color(0.82, 0.76, 0.60)
	stage.add_child(sheet)
	_tw().tween_property(sheet, "color", Color(0.10, 0.08, 0.08), 3.4)
	var fire := _spr(FLAME_TEX, Vector2(402.0, 68.0), FLAME_TEX.get_width() / 72)
	_animate(fire, 0, fire.hframes, 0.09)
	_glow(Vector2(436.0, 120.0), Color(1.0, 0.60, 0.22, 0.75))
	_fx(Vector2(436.0, 90.0), 16, 2.2, Vector2(0.1, -1.0), 60.0, 2.0, Color(1.0, 0.72, 0.36, 0.9), Vector2(16.0, 6.0))
	_sfx("boss2_overheat", -12.0)
	await _wait(3.6)
	await _fade_to(1.0, 0.7)


func _shot_farewell() -> void:
	AudioManager.play_music("bgm_finale_light")
	_pic("exit")
	_glow(Vector2(320.0, 200.0), Color(1.0, 0.72, 0.40, 0.45), false)
	# They stand along the walls. Nobody blocks the way.
	var spots: Array = [[0, Vector2(96.0, 214.0)], [1, Vector2(34.0, 236.0)], [2, Vector2(470.0, 212.0)], [4, Vector2(556.0, 238.0)]]
	for s: Array in spots:
		_pic("residents", s[1], 5).frame = s[0]
	var kid := _pic("child", Vector2(424.0, 216.0), 2)
	var hero := _spr(HERO_BACK, Vector2(272.0, 236.0), 5)
	_animate(hero, 0, 4, 0.19)
	_tw().tween_property(hero, "position:y", 184.0, 4.4)
	_say("fin_farewell")
	await _fade_to(0.0, 0.8)
	for i in 4:
		_sfx("step_city", -8.0, 0.05)
		await _wait(0.85)
	kid.frame = 1
	await _wait(0.6)
	_still(hero, 4)
	await _wait(1.0)
	_say("fin_door")
	await _wait(3.4)
	await _fade_to(1.0, 0.8)


func _shot_dawn() -> void:
	AudioManager.play_ambience("amb_nature")
	_sky()
	_pic("hill", Vector2(0.0, 224.0))
	var kid := _pic("child", Vector2(500.0, 176.0), 2)
	kid.visible = false
	var hero := _spr(HERO_BACK, Vector2(330.0, 200.0), 5)
	_animate(hero, 0, 4, 0.19)
	_tw().tween_property(hero, "position", Vector2(214.0, 160.0), 4.2)
	_say("fin_radio")
	await _fade_to(0.0, 1.0)
	await _wait(3.4)
	_still(hero, 4)
	_say("fin_dawn")
	await _wait(4.2)
	# The first child of the laboratory to see the real sun.
	kid.visible = true
	kid.modulate.a = 0.0
	_tw().tween_property(kid, "modulate:a", 1.0, 0.8)
	_say("fin_sky")
	await _wait(1.6)
	kid.frame = 1
	await _wait(2.8)
	_say("")
	await _title_card("fin_title_a", "fin_title_a_sub")
#endregion


#region offered
func _shot_case() -> void:
	_pic("table")
	_glow(Vector2(485.0, 190.0), Color(0.70, 0.30, 1.0, 0.55))
	var vial := _pic("ampoule", Vector2(450.0, 100.0), 3)
	_animate(vial, 0, 3, 0.45)
	var hand := _pic("hand", Vector2(-560.0, 20.0))
	_say("fin_case")
	await _fade_to(0.0, 0.6)
	_tw().tween_property(hand, "position", Vector2(-32.0, 24.0), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait(1.9)
	_sfx("shield_ready", -6.0)
	for n: Node2D in [hand, vial]:
		_tw().tween_property(n, "position", n.position + Vector2(-470.0, -30.0), 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _wait(3.4)
	await _fade_to(1.0, 0.6)


func _shot_clinic() -> void:
	AudioManager.play_ambience("amb_metro")
	_pic("clinic")
	for x: float in [130.0, 320.0, 510.0]:
		_glow(Vector2(x, 120.0), Color(1.0, 0.78, 0.42, 0.28))
	var people: Array[Sprite2D] = []
	for i in 5:
		var s := _pic("settlers", Vector2(262.0 + 68.0 * i, 210.0 + 9.0 * (i % 2)), 10)
		s.frame = i * 2
		people.append(s)
	var box := _pic("case", Vector2(150.0, 246.0), 2)
	var hero := _spr(HERO_BIG, Vector2(60.0, 316.0 - HERO_FEET_Y), 14)
	hero.frame = 10
	_say("fin_ask")
	await _fade_to(0.0, 0.8)
	await _wait(3.0)
	# Three hands go up, one after another. The child has no vote.
	for i: int in [1, 4, 0]:
		people[i].frame = i * 2 + 1
		_sfx("ui_click", -10.0, 0.1)
		await _wait(0.7)
	_say("fin_answer")
	await _wait(1.6)
	box.frame = 1
	# The teacher said no. She takes the child by the hand and goes home.
	for i: int in [2, 3]:
		_tw().tween_property(people[i], "position:x", people[i].position.x + 330.0, 4.0)
	await _wait(3.6)
	await _fade_to(1.0, 0.7)


func _shot_roof() -> void:
	AudioManager.play_ambience("amb_city")
	_sky()
	_pic("ledge", Vector2(0.0, 224.0))
	var pack := Node2D.new()
	stage.add_child(pack)
	for i in 3:
		var w := _pic("wolf", Vector2(452.0 + 44.0 * i, 252.0 + 2.0 * (i % 2)), 4, pack)
		w.scale = Vector2(0.75, 0.75)
		_animate(w, 0, 4, 0.13)
	# Behind the parapet, in front of the city.
	stage.move_child(pack, 4)
	_move(pack, Vector2(12.0, 0.0))
	var pair := _pic("pair", Vector2(230.0, 181.0), 2)
	_say("fin_roof")
	await _fade_to(0.0, 1.0)
	await _wait(4.2)
	pair.frame = 1
	_say("fin_same")
	await _wait(4.0)
	_say("")
	await _title_card("fin_title_b", "fin_title_b_sub")
#endregion


func _sky() -> void:
	_spr(DAWN_TEX, Vector2.ZERO)
	_glow(Vector2(446.0, 226.0), Color(1.0, 0.72, 0.34, 0.5), false)
	_pic("city", Vector2(0.0, 142.0))
	_fx(Vector2(320.0, 230.0), 20, 6.0, Vector2(1.0, -0.2), 18.0, 1.8, Color(1.0, 0.86, 0.56, 0.7), Vector2(320.0, 60.0))


func _shot_credits() -> void:
	AudioManager.play_ambience("")
	_rect(Rect2(-10.0, -10.0, 660.0, 380.0), Color(0.02, 0.015, 0.03))
	_text("B.O.D.", Rect2(0.0, 60.0, 640.0, 40.0), 30, Color(1.0, 0.78, 0.32))
	for i in 2:
		_text(Loc.t("credits_role%d" % (i + 1)), Rect2(0.0, 128.0 + 60.0 * i, 640.0, 16.0), 9, Color(0.5, 0.9, 0.95))
		_text(Loc.t("credits_name%d" % (i + 1)), Rect2(0.0, 144.0 + 60.0 * i, 640.0, 24.0), 15, Color(1.0, 0.96, 0.86))
	_text(Loc.t("fin_thanks"), Rect2(0.0, 262.0, 640.0, 22.0), 12, Color(0.84, 0.80, 0.92))
	await _fade_to(0.0, 0.8)
	await _wait(6.0)
	await _fade_to(1.0, 0.8)


func _leave() -> void:
	GameState.go_to_shop.call_deferred()

class_name StoryBeat
extends Node2D

## A short story moment inside a level: the fight freezes, the camera leaves the hero, text is read, play goes on.
## It pauses the tree like the pause menu does, so no enemy, bullet or cooldown needs to know about it.
## The caller awaits the steps and then close(). After a skip every step returns at once,
## so the code behind the beat always runs. [Space], [E] or a click: next line. [Esc]: the whole beat.

const GUARD_SEC: float = 0.25
const RELEASE_SEC: float = 0.4
const GRACE_SEC: float = 0.6
## A beat that moves on by itself never holds the game longer than this.
const LIMIT_SEC: float = 45.0
const BAR := Color(0.02, 0.015, 0.03, 0.94)
const NEXT_KEYS: Array[Key] = [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]

## The running beat. TouchControls shows the skip button while it is set.
static var current: StoryBeat = null
## Test scripts and bots switch beats and titles off here.
static var muted: bool = false
## Shown in this session. A retry never shows a beat again.
static var _seen: Dictionary = {}

var skipped: bool = false
var _level: Node2D = null
var _hero: CharacterBody2D = null
var _hud: CanvasLayer = null
var _hud_shown: bool = true
var _alive: Dictionary = {}
var _cam: Camera2D = null
var _ui: CanvasLayer = null
var _cover: ColorRect = null
var _box: PanelContainer = null
var _who: Label = null
var _line: Label = null
var _next: bool = false
var _closed: bool = false
var _reading: bool = false
var _any_key: bool = false
var _age: float = 0.0
var _shake: float = 0.0
var _home: Vector2 = Vector2.ZERO


## True once per session, and never in a sector that is already completed.
static func first_time(id: String, level_index: int) -> bool:
	if muted or _seen.has(id) or GameState.is_level_completed(level_index):
		return false
	_seen[id] = true
	return true


## A new campaign tells its story again.
static func forget() -> void:
	_seen.clear()


## How long a line stays on screen.
static func read_seconds(text: String) -> float:
	return clampf(1.4 + 0.065 * text.length(), 2.6, 9.0)


## host: the level. opts: alive = nodes that keep moving, black = start from black,
## any_key = every key ends the whole beat, clear_shots = remove bullets in flight. Returns null when a beat may not start now.
static func open(host: Node2D, opts: Dictionary = {}) -> StoryBeat:
	if muted or current != null or host == null or not host.is_inside_tree() or host.get_tree().paused:
		return null
	var hero := host.get("player") as CharacterBody2D
	if hero == null or bool(hero.get("is_dead")) or bool(host.get("level_finished")):
		return null
	var beat := StoryBeat.new()
	beat.name = "StoryBeat"
	beat.process_mode = Node.PROCESS_MODE_ALWAYS
	beat._level = host
	beat._hero = hero
	beat._hud = host.get("hud") as CanvasLayer
	current = beat
	# The last child of the level gets key presses before the HUD does.
	host.add_child(beat)
	beat._begin(opts)
	return beat


func _begin(opts: Dictionary) -> void:
	_any_key = opts.get("any_key", false)
	for n: Node in opts.get("alive", []):
		_alive[n] = n.process_mode
		n.process_mode = Node.PROCESS_MODE_ALWAYS
	if opts.get("clear_shots", false):
		for p in _level.get_node("Projectiles").get_children():
			p.queue_free()
	if _hud != null:
		_hud_shown = _hud.visible
		_hud.visible = false
	AudioManager.set_jetpack_active(false)
	_build_ui(opts.get("black", false))
	var from := _hero.get("camera") as Camera2D
	# In _ready the hero's camera has not moved to him yet, so the place is worked out here.
	_home = _fit(_hero.global_position + from.position) if opts.get("black", false) else from.get_screen_center_position()
	_cam = Camera2D.new()
	_cam.limit_left = from.limit_left
	_cam.limit_right = from.limit_right
	_cam.limit_top = from.limit_top
	_cam.limit_bottom = from.limit_bottom
	add_child(_cam)
	_cam.global_position = _home
	_cam.make_current()
	get_tree().paused = true


func _fit(center: Vector2) -> Vector2:
	var b: Rect2 = _hero.get("level_bounds")
	return Vector2(clampf(center.x, b.position.x + 320.0, b.end.x - 320.0), clampf(center.y, b.position.y + 180.0, b.end.y - 180.0))


func _exit_tree() -> void:
	if current != self:
		return
	current = null
	if not _closed:
		get_tree().paused = false


func _build_ui(black: bool) -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 30
	add_child(_ui)
	_rect(Rect2(0.0, 0.0, 640.0, 24.0), BAR)
	_rect(Rect2(0.0, 322.0, 640.0, 38.0), BAR)
	_cover = _rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(0.0, 0.0, 0.0, 1.0 if black else 0.0))
	var hint := _label(_ui, 8, Color(0.86, 0.84, 0.80, 0.85))
	hint.position = Vector2(8.0, 6.0)
	hint.text = Loc.t("cutscene_skip")
	_box = LabIntercom.make_strip()
	_ui.add_child(_box)
	_box.position.x = 6.0
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -3)
	_box.add_child(rows)
	_who = _label(rows, 7, Color(0.80, 0.52, 1.0))
	_line = _label(rows, 9, Color(0.95, 0.94, 0.97))
	_line.custom_minimum_size.x = 612.0
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.visible = false


func _rect(r: Rect2, c: Color, host: Node = null) -> ColorRect:
	var q := ColorRect.new()
	q.position = r.position
	q.size = r.size
	q.color = c
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_ui if host == null else host).add_child(q)
	return q


func _label(host: Node, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 3)
	host.add_child(l)
	return l


func _process(delta: float) -> void:
	_age += delta
	if _age > LIMIT_SEC and not _reading:
		skipped = true
	if _box.visible:
		# A wrapped label knows its height only a frame after its text is set.
		_box.reset_size()
		_box.position.y = LabIntercom.FLOOR_EDGE - _box.size.y
	_shake = maxf(0.0, _shake - delta)
	_cam.offset = Vector2(randi_range(-3, 3), randi_range(-3, 3)) if _shake > 0.0 else Vector2.ZERO


## The mouse is read here and not in _input: a tap on the touch skip button must not count as "next" too.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo or _age < GUARD_SEC:
			return
		if _any_key or event.physical_keycode == KEY_ESCAPE:
			skipped = true
		elif event.physical_keycode in NEXT_KEYS:
			_next = true
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _age >= GUARD_SEC:
			_next = true
			skipped = skipped or _any_key


#region steps
func shake(sec: float) -> void:
	_shake = sec


func wait(sec: float) -> void:
	_next = false
	var t: float = 0.0
	while is_inside_tree() and t < sec and not _next and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


## Runs `step` with 0..1 over the time. The last call is always 1, also after a skip.
func glide(sec: float, step: Callable) -> void:
	var t: float = 0.0
	while is_inside_tree() and t < sec and not skipped:
		step.call(t / sec)
		await get_tree().process_frame
		t += get_process_delta_time()
	step.call(1.0)


func look(center: Vector2, sec: float = 0.7) -> void:
	var from: Vector2 = _cam.global_position
	var to: Vector2 = _fit(center)
	await glide(sec, func(k: float) -> void: _cam.global_position = from.lerp(to, smoothstep(0.0, 1.0, k)).round())


func uncover(sec: float = 0.3) -> void:
	await glide(sec, func(k: float) -> void: _cover.color.a = 1.0 - k)


func say(who_key: String, line_key: String) -> void:
	if skipped or not is_inside_tree():
		return
	_who.text = Loc.t(who_key)
	_line.text = Loc.t(line_key)
	_box.visible = true
	AudioManager.play_sfx("dialog_blip_ally", -5.0, 0.10, 30)
	await wait(read_seconds(_line.text))
	_box.visible = false


## A page the player opened himself. It stays until he closes it.
func read(text: String, picture: Texture2D = null) -> void:
	_reading = true
	var shade := _rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(0.02, 0.02, 0.04, 0.55))
	var center := CenterContainer.new()
	center.size = Vector2(640.0, 360.0)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(center)
	var page := PanelContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.09, 0.97)
	sb.border_color = Color(0.46, 0.80, 0.86)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(14)
	page.add_theme_stylebox_override("panel", sb)
	center.add_child(page)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	page.add_child(rows)
	if picture != null:
		var pic := TextureRect.new()
		pic.texture = picture
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rows.add_child(pic)
	var words := _label(rows, 11, Color(0.92, 0.97, 0.98))
	words.custom_minimum_size.x = 390.0
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.text = text
	_next = false
	while is_inside_tree() and not _next and not skipped:
		await get_tree().process_frame
	shade.queue_free()
	center.queue_free()
	_reading = false


## Big name with a small line above it, on a dark band. Any key ends it.
func card(small: String, big: String, sec: float) -> void:
	if skipped or not is_inside_tree():
		return
	var band := name_band(small, big, 92.0)
	_ui.add_child(band)
	await wait(sec)
	band.queue_free()


## Also used by the sector title, so both speak the same visual language.
static func name_band(small: String, big: String, y: float) -> Control:
	var band := ColorRect.new()
	band.position = Vector2(0.0, y)
	band.size = Vector2(640.0, 54.0)
	band.color = Color(0.02, 0.02, 0.03, 0.74)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for row: Array in [[small, 5.0, 14.0, 10, Color(0.86, 0.92, 0.94)], [big, 19.0, 30.0, 20, Color(1.0, 0.78, 0.32)]]:
		var l := Label.new()
		l.position = Vector2(10.0, row[1])
		l.size = Vector2(620.0, row[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", row[3])
		l.add_theme_color_override("font_color", row[4])
		l.text = row[0]
		band.add_child(l)
	return band
#endregion


## Gives everything back. Call it once, as the last step.
func close() -> void:
	_box.visible = false
	_cover.color.a = 0.0
	if _cam.global_position.distance_to(_home) > 1.0:
		await look(_home, 0.35)
	# The key or click that ended the beat must not jump or shoot.
	var t: float = 0.0
	while is_inside_tree() and t < RELEASE_SEC and (t == 0.0 or Input.is_action_pressed("shoot") or Input.is_action_pressed("jump")):
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	if not is_inside_tree():
		return
	for n: Variant in _alive:
		if is_instance_valid(n):
			(n as Node).process_mode = _alive[n]
	if _hud != null:
		_hud.visible = _hud_shown
	(_hero.get("camera") as Camera2D).make_current()
	_hero.set("invuln_timer", maxf(float(_hero.get("invuln_timer")), GRACE_SEC))
	_closed = true
	get_tree().paused = false
	current = null
	queue_free()

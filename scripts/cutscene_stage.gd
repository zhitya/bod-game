class_name CutsceneStage
extends Node2D

## Base of the animated story cutscenes: a list of shots drawn on [member stage], captions, fades,
## sprite animation, movers, light and particles. A scene overrides _art_dir(), _shots() and _leave().
## [Space] or a click skips one shot, [Esc] skips the scene.

const GLOW_TEX: Texture2D = preload("res://assets/sprites/metro/cs21/glow.png")
const LAMP_SHADER: String = """
shader_type canvas_item;
uniform vec2 spot = vec2(320.0, 180.0);
uniform float radius = 90.0;
uniform float dark = 0.93;
float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[y * 4 + x]) / 16.0;
}
void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	float d = distance(p, spot) / radius;
	float k = clamp((d - 0.72) / 0.5, 0.0, 1.0);
	k = floor(k * 5.0 + bayer(p)) / 5.0;
	COLOR = vec4(0.01, 0.015, 0.025, clamp(k, 0.0, 1.0) * dark);
}
"""

@onready var stage: Node2D = $Stage
@onready var fade: ColorRect = $UI/Fade
@onready var caption: Label = $UI/CaptionBox/Caption
@onready var skip_label: Label = $UI/Skip

var _caption_key: String = ""
var _finished: bool = false
var _next: bool = false
var _anims: Array[Dictionary] = []
var _movers: Array[Dictionary] = []
var _flickers: Array[CanvasItem] = []
var _tweens: Array[Tween] = []
var _shake: float = 0.0
var _clock: float = 0.0
var _additive := CanvasItemMaterial.new()


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	Loc.language_changed.connect(_on_language_changed)
	fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_on_language_changed("")
	_run()


func _exit_tree() -> void:
	# Stops the running shot if something else replaces the scene.
	_finished = true
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	skip_label.text = Loc.t("cutscene_skip")
	_say(_caption_key)


func _say(key: String) -> void:
	key = GameState.story_key(key)
	_caption_key = key
	caption.text = "" if key.is_empty() else Loc.t(key)
	$UI/CaptionBox.visible = not key.is_empty()


func _process(delta: float) -> void:
	_clock += delta
	for a in _anims:
		if is_instance_valid(a["node"]):
			a["t"] += delta
			(a["node"] as Sprite2D).frame = a["from"] + int(a["t"] / a["step"]) % int(a["count"])
	for m in _movers:
		if is_instance_valid(m["node"]):
			m["pos"] += m["vel"] * delta
			var p: Vector2 = m["pos"]
			var wrap: Vector2 = m["wrap"]
			var past_end: bool = p.x <= -wrap.x if wrap.x > 0.0 else p.y <= -wrap.y
			if wrap != Vector2.ZERO and past_end:
				p += wrap
				m["pos"] = p
			(m["node"] as Node2D).position = p.round()
	for i in _flickers.size():
		if is_instance_valid(_flickers[i]):
			_flickers[i].modulate.a = 0.78 + 0.22 * sin(_clock * 13.0 + i * 2.0) * sin(_clock * 7.3 + i)
	_shake = maxf(0.0, _shake - delta)
	stage.position = Vector2(randi_range(-4, 4), randi_range(-3, 3)) if _shake > 0.0 else Vector2.ZERO


## Shows the touch skip button. The finale hides it while the player decides.
func can_skip() -> bool:
	return not _finished


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_finish()
		elif event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT, KEY_D]:
			get_viewport().set_input_as_handled()
			_next = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_next = true


# --- Stage helpers ------------------------------------------------------------

func _clear() -> void:
	for tw in _tweens:
		tw.kill()
	_tweens.clear()
	_anims.clear()
	_movers.clear()
	_flickers.clear()
	_shake = 0.0
	for c in stage.get_children():
		stage.remove_child(c)
		c.queue_free()


func _spr(tex: Texture2D, pos: Vector2, frames: int = 1, host: Node = null) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.hframes = frames
	sp.centered = false
	sp.position = pos
	(stage if host == null else host).add_child(sp)
	return sp


func _pic(file: String, pos: Vector2 = Vector2.ZERO, frames: int = 1, host: Node = null) -> Sprite2D:
	return _spr(load(_art_dir() + file + ".png") as Texture2D, pos, frames, host)


func _animate(sp: Sprite2D, from: int, count: int, step: float) -> void:
	for a in _anims.duplicate():
		if a["node"] == sp:
			_anims.erase(a)
	_anims.append({"node": sp, "from": from, "count": count, "step": step, "t": 0.0})


func _still(sp: Sprite2D, frame: int) -> void:
	for a in _anims.duplicate():
		if a["node"] == sp:
			_anims.erase(a)
	sp.frame = frame


func _move(n: Node2D, vel: Vector2, wrap: Vector2 = Vector2.ZERO) -> void:
	for m in _movers.duplicate():
		if m["node"] == n:
			_movers.erase(m)
	if vel != Vector2.ZERO:
		_movers.append({"node": n, "pos": n.position, "vel": vel, "wrap": wrap})


## Two copies side by side, so the layer can scroll without a gap.
func _layer(path: String, y: float, speed: float) -> Node2D:
	var holder := Node2D.new()
	stage.add_child(holder)
	for i in 2:
		_spr(load(path) as Texture2D, Vector2(640.0 * i, y), 1, holder)
	if speed != 0.0:
		_move(holder, Vector2(-speed, 0.0), Vector2(640.0, 0.0))
	return holder


func _rect(r: Rect2, c: Color, host: Node = null) -> ColorRect:
	var q := ColorRect.new()
	q.position = r.position
	q.size = r.size
	q.color = c
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(stage if host == null else host).add_child(q)
	return q


func _glow(center: Vector2, tint: Color, flicker: bool = true, host: Node = null) -> Sprite2D:
	var g := _spr(_glow_tex(), center - Vector2(160.0, 100.0), 1, host)
	g.material = _additive
	g.self_modulate = tint
	if flicker:
		_flickers.append(g)
	return g


func _fx(at: Vector2, amount: int, life: float, dir: Vector2, speed: float, size_px: float, color: Color, half: Vector2, host: Node = null) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.direction = dir
	p.spread = 24.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.scale_amount_min = size_px * 0.6
	p.scale_amount_max = size_px
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = half
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	(stage if host == null else host).add_child(p)
	return p


func _tw() -> Tween:
	var tw := create_tween()
	_tweens.append(tw)
	return tw


func _sfx(id: String, db: float = 0.0, vary: float = 0.03) -> void:
	if not _next and not _finished:
		AudioManager.play_sfx(id, db, vary)


## Ends early when the player skips the shot.
func _wait(sec: float) -> void:
	var t: float = 0.0
	while t < sec and not _next and not _finished:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()


func _fade_to(alpha: float, sec: float) -> void:
	var from: float = fade.color.a
	var t: float = 0.0
	while t < sec and not _next and not _finished:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		fade.color.a = lerpf(from, alpha, minf(1.0, t / sec))
	fade.color.a = alpha


## Full-screen darkness with one round spot of light; returns a callable that aims it.
func _lamp(from: Vector2, radius: float = 90.0, dark: float = 0.93) -> Callable:
	var cover := _rect(Rect2(0.0, 0.0, 640.0, 360.0), Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = LAMP_SHADER
	cover.material = mat
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("dark", dark)
	mat.set_shader_parameter("spot", from)
	return func(p: Vector2) -> void: mat.set_shader_parameter("spot", p + Vector2(sin(_clock * 5.0), cos(_clock * 4.0)) * 1.5)


## Flashlight cone in local coordinates: brightest at the first point.
func _cone(points: PackedVector2Array, tint: Color, host: Node = null) -> Polygon2D:
	var cone := Polygon2D.new()
	cone.polygon = points
	var clear := Color(tint.r, tint.g, tint.b, 0.0)
	cone.vertex_colors = PackedColorArray([tint, clear, clear])
	cone.material = _additive
	(stage if host == null else host).add_child(cone)
	return cone


func _text(value: String, area: Rect2, font_size: int, color: Color, host: Node = null) -> Label:
	var l := Label.new()
	l.position = area.position
	l.size = area.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.text = value
	(stage if host == null else host).add_child(l)
	return l


## Last beat of a scene: a dark band with the name of the place, then black.
func _title_card(key: String, sub_key: String) -> void:
	var strip := _rect(Rect2(0.0, 118.0, 640.0, 76.0), Color(0.02, 0.02, 0.03, 0.0))
	_tw().tween_property(strip, "color:a", 0.82, 0.4)
	var name_label := _text(Loc.t(key), Rect2(0.0, 120.0, 640.0, 40.0), 30, Color(1.0, 0.78, 0.32))
	var sub_label := _text(Loc.t(sub_key), Rect2(0.0, 162.0, 640.0, 22.0), 13, Color(0.86, 0.92, 0.94))
	for l: Label in [name_label, sub_label]:
		l.modulate.a = 0.0
		_tw().tween_property(l, "modulate:a", 1.0, 0.5).set_delay(0.2)
	_sfx("gate_open", -5.0)
	await _wait(2.8)
	await _fade_to(1.0, 0.7)


# --- Scene specific -----------------------------------------------------------

func _art_dir() -> String:
	return ""


## Warm by default; a scene with coloured light returns a white one.
func _glow_tex() -> Texture2D:
	return GLOW_TEX


func _shots() -> Array[Callable]:
	return []


## Saves the seen flag and leaves. Called exactly once.
func _leave() -> void:
	pass


func _run() -> void:
	for shot: Callable in _shots():
		_clear()
		_next = false
		_say("")
		fade.color.a = 1.0
		await shot.call()
		if _finished or not is_inside_tree():
			return
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_leave()

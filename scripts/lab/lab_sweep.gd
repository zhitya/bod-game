class_name LabSweep
extends Node2D

## A sheet of ultraviolet light travels through the hall from left to right. The yellow niches are the only shade.

const SPEED: float = 250.0
const HALF_WIDTH: float = 9.0
const NICHE_HALF: float = 21.0
const WARN_SEC: float = 0.9

var rect: Rect2 = Rect2()
var niches: Array = []
var pause_sec: float = 2.6
var _x: float = 0.0
var _wait: float = 1.0
var _sheet: ColorRect = null
var _glow: ColorRect = null


func setup(p_rect: Rect2, p_niches: Array, p_pause: float) -> void:
	rect = p_rect
	niches = p_niches
	pause_sec = p_pause
	for x: float in niches:
		LabKit.strip(self, "prop_niche", 1, 0, Vector2(x, rect.end.y - 38.0)).z_index = -2
	_glow = _bar(46.0, Color(0.55, 0.40, 1.0, 0.22))
	_sheet = _bar(HALF_WIDTH * 2.0, Color(0.80, 0.72, 1.0, 0.85))
	_x = rect.position.x


func _bar(width: float, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.size = Vector2(width, rect.size.y)
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.z_index = 5
	add_child(c)
	return c


func in_shade(x: float) -> bool:
	return niches.any(func(n: float) -> bool: return absf(x - n) < NICHE_HALF)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	var here: bool = p.global_position.x > rect.position.x - 160.0 and p.global_position.x < rect.end.x + 40.0
	if _wait > 0.0:
		if here or _wait > WARN_SEC:
			var before: float = _wait
			_wait -= dt
			if before > WARN_SEC and _wait <= WARN_SEC and here:
				AudioManager.play_sfx("boss2_warn", -9.0, 0.02)
		# The sheet flickers at the start line before it moves.
		var warn: bool = _wait <= WARN_SEC and here
		_x = rect.position.x
		_sheet.visible = warn and int(_wait * 18.0) % 2 == 0
		_glow.visible = warn
	else:
		_x += SPEED * dt
		_sheet.visible = true
		_glow.visible = true
		if _x > rect.end.x:
			_wait = pause_sec
	_sheet.position = Vector2(_x - HALF_WIDTH, rect.position.y)
	_glow.position = Vector2(_x - 23.0, rect.position.y)
	if _wait <= 0.0 and absf(p.global_position.x - _x) < HALF_WIDTH + 3.0 and not in_shade(p.global_position.x) and not bool(p.get("is_dead")):
		p.call("take_damage", 1.0, Vector2(_x, p.global_position.y), false)

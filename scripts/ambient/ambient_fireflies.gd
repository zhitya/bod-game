extends Node2D

## Gentle drifting golden-green Fireflies for shaded nature thickets and night sectors.

@export var area_size: Vector2 = Vector2(96.0, 48.0)
@export var count: int = 8
@export var glow_color: Color = Color(0.84, 0.98, 0.42, 0.90)

var _flies: Array[Dictionary] = []
var _t: float = 0.0


func _ready() -> void:
	z_index = 2
	for i in range(count):
		_flies.append({
			"base": Vector2(randf_range(-area_size.x * 0.5, area_size.x * 0.5), randf_range(-area_size.y * 0.5, area_size.y * 0.5)),
			"amp": Vector2(randf_range(6.0, 16.0), randf_range(4.0, 10.0)),
			"spd": randf_range(0.9, 1.9),
			"ph": randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_t += delta * GameState.enemy_time_scale
	queue_redraw()


func _draw() -> void:
	for f in _flies:
		var ph: float = float(f["ph"])
		var spd: float = float(f["spd"])
		var base: Vector2 = f["base"]
		var amp: Vector2 = f["amp"]
		var pos: Vector2 = base + Vector2(sin(_t * spd + ph) * amp.x, cos(_t * spd * 1.3 + ph) * amp.y)
		var alpha: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 3.5 + ph * 2.0))
		var col := Color(glow_color.r, glow_color.g, glow_color.b, alpha)
		draw_rect(Rect2(pos - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), col)
		draw_circle(pos, 3.0, Color(glow_color.r, glow_color.g, glow_color.b, alpha * 0.25))

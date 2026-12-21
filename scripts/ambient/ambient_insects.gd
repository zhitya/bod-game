extends Node2D

## Swarming insects (flies / moths / gnats) orbiting remains, lamps, and wildflowers.

@export var swarm_radius: float = 18.0
@export var count: int = 6
@export var bug_color: Color = Color(0.18, 0.16, 0.14, 0.90)

var _bugs: Array[Dictionary] = []
var _t: float = 0.0


func _ready() -> void:
	z_index = 2
	for i in range(count):
		_bugs.append({
			"r": randf_range(4.0, swarm_radius),
			"spd": randf_range(2.6, 5.2) * (1.0 if i % 2 == 0 else -1.0),
			"ph": randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_t += delta * GameState.enemy_time_scale
	queue_redraw()


func _draw() -> void:
	for b in _bugs:
		var ang: float = _t * float(b["spd"]) + float(b["ph"])
		var r: float = float(b["r"])
		var pos := Vector2(cos(ang) * r, sin(ang * 1.7) * (r * 0.55))
		draw_rect(Rect2(pos, Vector2(2.0, 1.0)), bug_color)

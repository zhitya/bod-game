extends Node2D

## Dark alcove / tree hollow watcher: displays a subtle shadowy silhouette with blinking
## red or yellow glowing eyes that dart away into the darkness when the Hero approaches.

@export var eye_color: Color = Color(0.95, 0.26, 0.24, 1.0)
@export var flee_distance: float = 68.0
@export var alcove_size: Vector2 = Vector2(22.0, 22.0)

var _hidden: bool = false
var _blink_t: float = 1.6
var _blink_closed: bool = false
var _shift_x: float = 0.0


func _ready() -> void:
	z_index = -1
	_blink_t = randf_range(1.2, 3.4)


func _process(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Node2D
		var d: float = p.global_position.distance_to(global_position)
		if d < flee_distance:
			if not _hidden:
				_hidden = true
				queue_redraw()
			return
		elif _hidden and d > flee_distance * 1.8:
			_hidden = false
			queue_redraw()

	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink_closed = not _blink_closed
		_blink_t = 0.14 if _blink_closed else randf_range(1.8, 3.8)
		if not _blink_closed:
			_shift_x = randf_range(-2.0, 2.0)
		queue_redraw()


func _draw() -> void:
	# Dark shadow hollow backing
	draw_rect(Rect2(-alcove_size * 0.5, alcove_size), Color(0.03, 0.04, 0.06, 0.85))
	if _hidden or _blink_closed:
		return
	# Subtle shadow creature hunch
	draw_circle(Vector2(_shift_x, 2.0), 5.0, Color(0.06, 0.07, 0.10, 0.92))
	# Pair of glowing 2x2 eyes
	draw_rect(Rect2(_shift_x - 3.0, -1.0, 2.0, 2.0), eye_color)
	draw_rect(Rect2(_shift_x + 2.0, -1.0, 2.0, 2.0), eye_color)

extends Node2D

## Ambient hanging spider that bobs vertically along a procedural silk thread line.
@export var drop_distance: float = 34.0
@export var cycle_speed: float = 1.4

@onready var spider: Sprite2D = $Spider

var _time: float = 0.0
var _anim_timer: float = 0.0


func _ready() -> void:
	_time = randf() * TAU


func _process(delta: float) -> void:
	_time += delta * cycle_speed
	var depth: float = (sin(_time) * 0.5 + 0.5) * drop_distance + 8.0
	spider.position.y = depth
	_anim_timer += delta
	if _anim_timer >= 0.22:
		_anim_timer = 0.0
		spider.frame = 1 if spider.frame == 0 else 0
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0.0, spider.position.y), Color(0.75, 0.78, 0.75, 0.35), 1.0)

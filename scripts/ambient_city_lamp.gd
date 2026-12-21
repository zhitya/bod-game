extends Node2D

## Flickering city street lamp prop (visual ambient only, zero collision).
@onready var sprite: Sprite2D = $Sprite2D

var _timer: float = 0.0
var _is_off: bool = false


func _ready() -> void:
	_timer = randf_range(0.8, 3.2)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_is_off = not _is_off
		sprite.frame = 1 if _is_off else 0
		_timer = randf_range(0.06, 0.22) if _is_off else randf_range(1.4, 4.2)

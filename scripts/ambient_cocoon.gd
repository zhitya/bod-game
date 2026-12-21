extends Sprite2D

## Ambient infected cocoon prop that alternates between two pulsing bio-frames.
@export var pulse_period: float = 0.75
var _timer: float = 0.0


func _ready() -> void:
	_timer = randf() * pulse_period


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= pulse_period:
		_timer = 0.0
		frame = 1 if frame == 0 else 0

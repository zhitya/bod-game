extends Sprite2D

## Ambient background bird sprite that glides horizontally with sinusoidal bobbing and screen wrap.
@export var fly_speed: float = 26.0
@export var bob_amplitude: float = 5.0
@export var wrap_width: float = 1700.0

var _time: float = 0.0
var _base_y: float = 0.0
var _anim_timer: float = 0.0


func _ready() -> void:
	_base_y = position.y
	_time = randf() * TAU
	flip_h = fly_speed < 0.0


func _process(delta: float) -> void:
	_time += delta * 2.2
	position.x += fly_speed * delta
	position.y = _base_y + sin(_time) * bob_amplitude
	if fly_speed > 0.0 and position.x > wrap_width + 32.0:
		position.x = -32.0
	elif fly_speed < 0.0 and position.x < -32.0:
		position.x = wrap_width + 32.0

	_anim_timer += delta
	if _anim_timer >= 0.24:
		_anim_timer = 0.0
		frame = 1 if frame == 0 else 0

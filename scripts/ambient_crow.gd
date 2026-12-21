extends Node2D

## Non-combat gliding urban crow (visual ambient only).
@export var speed: float = 34.0
@export var fly_dir: float = 1.0
@export var min_x: float = -40.0
@export var max_x: float = 2000.0
@export var bob_amp: float = 5.0

@onready var sprite: Sprite2D = $Sprite2D

var _base_y: float = 0.0
var _t: float = 0.0
var _anim: float = 0.0


func _ready() -> void:
	_base_y = position.y
	_t = randf() * TAU
	sprite.flip_h = fly_dir < 0.0


func _process(delta: float) -> void:
	_t += delta * 2.4
	position.x += fly_dir * speed * delta
	position.y = _base_y + sin(_t) * bob_amp
	if fly_dir > 0.0 and position.x > max_x:
		position.x = min_x
	elif fly_dir < 0.0 and position.x < min_x:
		position.x = max_x
	_anim += delta
	if _anim >= 0.22:
		_anim = 0.0
		sprite.frame = 1 if sprite.frame == 0 else 0

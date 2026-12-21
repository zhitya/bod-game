extends Node2D

## Tiny 8px neutral grey non-combat street rat scurrying along pavement (zero collision).
@export var patrol_span: float = 72.0
@export var speed: float = 28.0

@onready var sprite: Sprite2D = $Sprite2D

var _origin_x: float = 0.0
var _dir: float = 1.0
var _anim: float = 0.0


func _ready() -> void:
	_origin_x = position.x
	_dir = 1.0 if randf() < 0.5 else -1.0
	sprite.flip_h = _dir < 0.0


func _process(delta: float) -> void:
	position.x += _dir * speed * delta
	if position.x >= _origin_x + patrol_span:
		_dir = -1.0
		sprite.flip_h = true
	elif position.x <= _origin_x - patrol_span:
		_dir = 1.0
		sprite.flip_h = false
	_anim += delta
	if _anim >= 0.14:
		_anim = 0.0
		sprite.frame = 1 if sprite.frame == 0 else 0

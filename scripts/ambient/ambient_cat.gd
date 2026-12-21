extends Node2D

## Immune stray cat wildlife actor (Biomes 1 & 2). Sits, blinks, swishes its tail on ledges/cars,
## and playfully leaps away out of sight if the player runs too close. Zero collision/damage.

const CAT_TEX: Texture2D = preload("res://assets/sprites/ambient/ambient_cat.png")

@export var fur_tint: Color = Color.WHITE
@export var flee_distance: float = 54.0

var _sprite: Sprite2D = null
var _anim_t: float = 0.0
var _fleeing: bool = false
var _flee_dir: float = 1.0
var _flee_vel: Vector2 = Vector2.ZERO
var _flee_life: float = 0.0


func _ready() -> void:
	z_index = -1
	_sprite = Sprite2D.new()
	_sprite.texture = CAT_TEX
	_sprite.hframes = 4
	_sprite.frame = 0
	_sprite.modulate = fur_tint
	_sprite.position = Vector2(0.0, -6.0)
	_sprite.flip_h = randf() < 0.5
	add_child(_sprite)


func _process(delta: float) -> void:
	if _fleeing:
		_flee_life += delta
		position += _flee_vel * delta
		_flee_vel.y += 280.0 * delta
		_sprite.modulate.a = clampf(1.0 - (_flee_life / 0.85), 0.0, 1.0)
		if _flee_life >= 0.85:
			queue_free()
		return

	_anim_t += delta
	var cycle: float = fmod(_anim_t, 3.2)
	if cycle < 2.2:
		_sprite.frame = 0
	elif cycle < 2.45:
		_sprite.frame = 1
	else:
		_sprite.frame = 2

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Node2D
		var dx: float = global_position.x - p.global_position.x
		if global_position.distance_to(p.global_position) < flee_distance:
			_fleeing = true
			_flee_dir = 1.0 if dx >= 0.0 else -1.0
			_sprite.flip_h = _flee_dir < 0.0
			_sprite.frame = 3
			_flee_vel = Vector2(_flee_dir * 86.0, -95.0)

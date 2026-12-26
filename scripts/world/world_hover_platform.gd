extends AnimatableBody2D

## Biome 2 flying scaffold board over a rebar pit. It glides between its start and start + travel.
## The board is not a safe spot: a fall returns the hero to the edge of the pit, not into the air above it.

@export var travel: Vector2 = Vector2(80.0, 0.0)
@export var period: float = 4.4
@export var phase: float = 0.0

const TEX: Texture2D = preload("res://assets/sprites/hazards/world_hover_platform.png")
const SIZE := Vector2(64.0, 9.0)

var _t: float = 0.0
var _origin: Vector2 = Vector2.ZERO
var _sprite: Sprite2D = null


func _ready() -> void:
	_origin = position
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 2
	_sprite.position.y = 1.0
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = SIZE
	cs.shape = r
	cs.one_way_collision = true
	add_child(cs)
	var unsafe := Area2D.new()
	unsafe.collision_layer = 0
	unsafe.collision_mask = 2
	var ucs := CollisionShape2D.new()
	var ur := RectangleShape2D.new()
	ur.size = Vector2(SIZE.x + 12.0, 26.0)
	ucs.shape = ur
	ucs.position.y = -14.0
	unsafe.add_child(ucs)
	add_child(unsafe)
	unsafe.body_entered.connect(func(b: Node2D) -> void:
		if b.has_method("enter_unsafe_ground"):
			b.enter_unsafe_ground())
	unsafe.body_exited.connect(func(b: Node2D) -> void:
		if b.has_method("exit_unsafe_ground"):
			b.exit_unsafe_ground())


func _physics_process(delta: float) -> void:
	_t += delta * GameState.enemy_time_scale
	position = _origin + travel * (0.5 - 0.5 * cos(TAU * (_t / period + phase)))
	_sprite.frame = int(_t * 14.0) % 2

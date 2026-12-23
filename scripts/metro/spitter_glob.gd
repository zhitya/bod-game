extends Area2D

## Wet glob from a wall spitter. Damages the hero and does not leave a web sheet.
@export var speed: float = 130.0
@export var damage: float = 1.0
@export var lifetime: float = 2.2

var direction: Vector2 = Vector2.LEFT
var _has_hit: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func setup(p_direction: Vector2, p_speed: float = 130.0, p_damage: float = 1.0) -> void:
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.LEFT
	speed = p_speed
	damage = p_damage


func _ready() -> void:
	collision_layer = 16
	collision_mask = 3
	set_meta("contact_damage", damage)
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	position += direction * speed * dt
	lifetime -= dt
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, global_position)
	_has_hit = true
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	var parent_node := area.get_parent()
	if parent_node != null and parent_node.is_in_group("player") and parent_node.has_method("take_damage"):
		parent_node.take_damage(damage, global_position)
		_has_hit = true
		queue_free()

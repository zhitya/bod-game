extends Area2D

## Generic linear enemy projectile (acid spores, pistol/rifle rounds, minigun tracers).
## Respects GameState.enemy_time_scale and spawns an impact splash burst on contact.
@export var speed: float = 165.0
@export var damage: float = 1.0
@export var lifetime: float = 2.6

var direction: Vector2 = Vector2.RIGHT
var _has_hit: bool = false
var _anim_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(p_direction: Vector2, p_speed: float = 165.0, p_damage: float = 1.0) -> void:
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.RIGHT
	speed = p_speed
	damage = p_damage


func _ready() -> void:
	set_meta("contact_damage", damage)
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	position += direction * speed * dt
	_anim_timer += dt
	if _anim_timer >= 0.09:
		_anim_timer = 0.0
		sprite.frame = 1 if sprite.frame == 0 else 0


func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, global_position)
	_hit_and_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	var parent_node := area.get_parent()
	if parent_node != null and parent_node.is_in_group("player") and parent_node.has_method("take_damage"):
		parent_node.take_damage(damage, global_position)
		_hit_and_free()


func _hit_and_free() -> void:
	_has_hit = true
	var parent_node := get_parent()
	if parent_node != null:
		var splash := CPUParticles2D.new()
		splash.global_position = global_position
		splash.one_shot = true
		splash.emitting = true
		splash.amount = 6
		splash.lifetime = 0.18
		splash.explosiveness = 0.95
		splash.spread = 180.0
		splash.initial_velocity_min = 20.0
		splash.initial_velocity_max = 55.0
		splash.gravity = Vector2(0.0, 40.0)
		splash.color = Color(0.76, 1.0, 0.16, 1.0)
		parent_node.add_child(splash)
		get_tree().create_timer(0.25).timeout.connect(splash.queue_free)
	queue_free()

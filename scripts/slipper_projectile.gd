extends Area2D

## Ultra-powerful spinning Slipper thrown by Mama companion every 10 seconds.
## Passes through terrain (mask = 4 Enemies ONLY) and curves slightly toward its target.
@export var speed: float = 285.0
@export var damage: int = 25
@export var lifetime: float = 3.2
@export var turn_rate: float = 7.0

var direction: Vector2 = Vector2.RIGHT
var target_enemy: Node2D = null
var _has_hit: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func setup(p_direction: Vector2, p_target: Node2D = null, p_damage: int = 25) -> void:
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.RIGHT
	target_enemy = p_target
	damage = p_damage


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	if GameState.time_stop_active:
		return
	if target_enemy != null and is_instance_valid(target_enemy):
		var desired: Vector2 = (target_enemy.global_position - global_position).normalized()
		if desired.length_squared() > 0.01:
			var angle_diff: float = direction.angle_to(desired)
			direction = direction.rotated(clampf(angle_diff, -turn_rate * delta, turn_rate * delta)).normalized()
	position += direction * speed * delta
	sprite.rotation += 22.0 * delta


func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	if body != null and body.has_method("take_damage"):
		body.take_damage(damage, global_position)
		_impact_and_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	var p := area.get_parent()
	if p != null and p.has_method("take_zone_damage"):
		# Mom's slipper ignores boss armor — FULL 100% power!
		p.take_zone_damage(damage, global_position, 1.0, false)
		_impact_and_free()
	elif p != null and p.has_method("take_damage"):
		p.take_damage(damage, global_position)
		_impact_and_free()


func _impact_and_free() -> void:
	_has_hit = true
	AudioManager.play_sfx("slipper_slap", -1.5, 0.06)
	var parent_node := get_parent()
	if parent_node != null:
		for col in [Color(1.0, 0.34, 0.22, 1.0), Color(1.0, 0.88, 0.35, 1.0)]:
			var burst := CPUParticles2D.new()
			burst.global_position = global_position
			burst.one_shot = true
			burst.emitting = true
			burst.amount = 14
			burst.lifetime = 0.35
			burst.explosiveness = 0.95
			burst.spread = 180.0
			burst.initial_velocity_min = 40.0
			burst.initial_velocity_max = 125.0
			burst.gravity = Vector2(0.0, 80.0)
			burst.color = col
			burst.scale_amount_min = 2.0
			burst.scale_amount_max = 3.5
			parent_node.add_child(burst)
			get_tree().create_timer(0.45).timeout.connect(burst.queue_free)
	queue_free()

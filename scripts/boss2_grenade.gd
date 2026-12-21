extends Area2D

## Parabolic lobbed grenade fired by Boss 2 (Armored APC) to flush the player out of cover.
## Follows a ballistic arc that clears 32 px barriers, leaves a light smoke trail,
## detonates immediately on direct player impact, or sticks for a 0.30 s flashing fuse
## on world impact before dealing 2 base AoE damage within a 34 px blast radius.

@export var arc_gravity: float = 560.0
@export var damage: int = 2
@export var blast_radius: float = 34.0
@export var ground_fuse_time: float = 0.30
@export var max_lifetime: float = 4.0

@onready var sprite: Sprite2D = $Sprite2D

var velocity: Vector2 = Vector2.ZERO
var stuck: bool = false
var fuse_timer: float = 0.0
var life_timer: float = 0.0
var anim_timer: float = 0.0
var smoke_timer: float = 0.0
var _detonated: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Configure a ballistic velocity vector that lands on target_pos in flight_time seconds.
func setup_parabolic(target_pos: Vector2, flight_time: float = 1.0, p_damage: int = 2) -> void:
	damage = p_damage
	var t: float = clampf(flight_time, 0.70, 1.30)
	var delta_pos: Vector2 = target_pos - global_position
	var vx: float = delta_pos.x / t
	var vy: float = (delta_pos.y - 0.5 * arc_gravity * t * t) / t
	velocity = Vector2(vx, vy)


func _physics_process(delta: float) -> void:
	if _detonated:
		return
	var dt: float = delta * GameState.enemy_time_scale
	life_timer += dt
	if life_timer >= max_lifetime:
		_detonate()
		return

	if not stuck:
		velocity.y += arc_gravity * dt
		global_position += velocity * dt
		sprite.rotation += (7.5 if velocity.x >= 0.0 else -7.5) * dt

		# Blink LED while airborne
		anim_timer += dt
		if anim_timer >= 0.14:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0

		# Light pixel smoke trail so the ballistic arc is clearly readable
		smoke_timer += dt
		if smoke_timer >= 0.055:
			smoke_timer = 0.0
			_spawn_smoke_puff()
	else:
		# Ground/cover telegraph: rapid red-yellow blink before AoE blast
		fuse_timer -= dt
		anim_timer += dt
		if anim_timer >= 0.055:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
			sprite.modulate = Color(2.4, 0.55, 0.45, 1.0) if sprite.frame == 0 else Color(2.2, 1.9, 0.65, 1.0)
		if fuse_timer <= 0.0:
			_detonate()


func _on_body_entered(body: Node2D) -> void:
	if _detonated or body == null:
		return
	if body.is_in_group("player"):
		# Direct hit triggers immediate AoE blast
		_detonate()
	elif not stuck:
		# Stick to floor or concrete barrier and start the short telegraph fuse
		stuck = true
		velocity = Vector2.ZERO
		fuse_timer = ground_fuse_time
		anim_timer = 0.0
		sprite.rotation = 0.0
		sprite.modulate = Color(2.4, 0.55, 0.45, 1.0)


func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	AudioManager.play_sfx("boss2_grenade_boom", -1.5, 0.06, 60, true)

	# Deal AoE damage to the player if within blast_radius
	var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player_node != null and is_instance_valid(player_node) and not player_node.get("is_dead"):
		var player_center: Vector2 = player_node.global_position + Vector2(0.0, -8.0)
		if global_position.distance_to(player_center) <= blast_radius:
			var push_x: float = sign(player_center.x - global_position.x)
			if push_x == 0.0:
				push_x = 1.0
			if player_node.has_method("take_damage"):
				player_node.take_damage(damage, Vector2(push_x * 165.0, -140.0), true)

	_spawn_explosion_fx()
	queue_free()


func _spawn_smoke_puff() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var puff := ColorRect.new()
	puff.size = Vector2(3.0, 3.0)
	puff.position = global_position - Vector2(1.5, 1.5)
	puff.color = Color(0.82, 0.80, 0.76, 0.62)
	parent_node.add_child(puff)
	var tw: Tween = puff.create_tween()
	tw.tween_property(puff, "modulate:a", 0.0, 0.24)
	tw.tween_callback(puff.queue_free)


func _spawn_explosion_fx() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	for col in [Color(1.0, 0.46, 0.16, 1.0), Color(1.0, 0.90, 0.35, 1.0)]:
		var burst := CPUParticles2D.new()
		burst.global_position = global_position
		burst.one_shot = true
		burst.emitting = true
		burst.amount = 18
		burst.lifetime = 0.38
		burst.explosiveness = 0.92
		burst.spread = 180.0
		burst.initial_velocity_min = 36.0
		burst.initial_velocity_max = 120.0
		burst.gravity = Vector2(0.0, 140.0)
		burst.color = col
		burst.scale_amount_min = 1.5
		burst.scale_amount_max = 3.2
		parent_node.add_child(burst)
		get_tree().create_timer(0.45).timeout.connect(burst.queue_free)

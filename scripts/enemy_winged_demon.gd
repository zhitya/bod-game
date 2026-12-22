extends CharacterBody2D

## Hell Demon 2 — Winged Fiend: strong horned demon that stalks on the ground and performs
## short limited hover bursts (1.65 s, ~56 px altitude, 3.5 s cooldown) to fire a 2-orb sulfur spread.
## Uses flat tuned HP (42 HP) and respects GameState.enemy_time_scale.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { PATROL, CHASE, HOVER_BURST, LANDING, DEAD }

@export var max_hp: int = 42
@export var contact_damage: int = 1
@export var swoop_damage: int = 2
@export var coin_reward: int = 120
@export var gravity: float = 640.0
@export var patrol_speed: float = 42.0
@export var chase_speed: float = 74.0
@export var detect_radius: float = 280.0
@export var hover_duration: float = 1.65
@export var hover_height: float = 58.0
@export var hover_cooldown: float = 3.5
@export var festive_hat_offset: Vector2 = Vector2(0.0, -28.0)
@export var festive_hat_scale: Vector2 = Vector2(1.15, 1.15)

const FIRE_ORB_SCENE: PackedScene = preload("res://scenes/hell_fire_orb.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 42.0
var state: State = State.PATROL
var facing: float = -1.0
var hover_timer: float = 0.0
var hover_cd_timer: float = 1.6
var hover_target_y: float = 250.0
var fired_during_hover: bool = false
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var knockback_x: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	hp = float(max_hp)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	GameState.apply_sguvno_if_active(sprite, Vector2(1.1, 1.1))


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp = max(0.0, hp - eff)
	hit_flash_timer = 0.08
	sprite.modulate = Color(2.3, 2.3, 2.3, 1.0)
	if source_position != Vector2.ZERO and amount < 999:
		var push: float = sign(global_position.x - source_position.x)
		if push == 0.0:
			push = -facing
		knockback_x = push * 45.0
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale

	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var player_alive: bool = _player != null and not _player.get("is_dead")
	var dist: float = global_position.distance_to(_player.global_position) if player_alive else 9999.0

	if state != State.HOVER_BURST:
		hover_cd_timer = max(0.0, hover_cd_timer - dt)

	match state:
		State.PATROL:
			if not is_on_floor():
				velocity.y += gravity * dt
			var edge_ray: RayCast2D = floor_left if facing < 0.0 else floor_right
			if is_on_floor() and (is_on_wall() or not edge_ray.is_colliding()):
				facing = -facing
			velocity.x = (facing * patrol_speed + knockback_x) * GameState.enemy_time_scale
			if player_alive and dist <= detect_radius:
				state = State.CHASE
		State.CHASE:
			if not is_on_floor():
				velocity.y += gravity * dt
			if not player_alive or dist > detect_radius * 1.4:
				state = State.PATROL
			else:
				var dx: float = _player.global_position.x - global_position.x
				if abs(dx) > 10.0:
					facing = sign(dx)
				var edge_ray: RayCast2D = floor_left if facing < 0.0 else floor_right
				if is_on_floor() and not edge_ray.is_colliding():
					velocity.x = knockback_x * GameState.enemy_time_scale
				else:
					velocity.x = (facing * chase_speed + knockback_x) * GameState.enemy_time_scale
				# Trigger a short, limited hover burst when ready and within mid-range
				if is_on_floor() and hover_cd_timer <= 0.0 and dist <= 230.0:
					state = State.HOVER_BURST
					hover_timer = hover_duration
					hover_target_y = max(96.0, global_position.y - hover_height)
					fired_during_hover = false
					contact_hitbox.set_meta("contact_damage", swoop_damage)
					AudioManager.play_sfx("demon_wing", -2.5, 0.08, 120, true)
		State.HOVER_BURST:
			hover_timer -= dt
			var dy_hover: float = hover_target_y - global_position.y
			velocity.y = clampf(dy_hover * 3.8, -110.0, 90.0) * GameState.enemy_time_scale
			if player_alive:
				var dx: float = _player.global_position.x - global_position.x
				if abs(dx) > 10.0:
					facing = sign(dx)
				velocity.x = facing * 48.0 * GameState.enemy_time_scale
			# Fire a 2-orb sulfur spread halfway through the short flight
			if not fired_during_hover and hover_timer <= hover_duration * 0.45 and player_alive:
				fired_during_hover = true
				_fire_sulfur_spread(_player.global_position + Vector2(0.0, -8.0))
			if hover_timer <= 0.0:
				state = State.LANDING
				hover_cd_timer = hover_cooldown
				contact_hitbox.set_meta("contact_damage", contact_damage)
		State.LANDING:
			velocity.y += gravity * dt
			velocity.x = move_toward(velocity.x, 0.0, 140.0 * dt)
			if is_on_floor():
				state = State.CHASE

	knockback_x = move_toward(knockback_x, 0.0, 220.0 * dt)
	# Hover can pass up through a one-way roof; release downward so the demon is not stuck on top.
	FlyerOneWay.sync(self, state == State.HOVER_BURST and velocity.y > 8.0)
	move_and_slide()
	_update_anim(dt)


func _fire_sulfur_spread(target_pos: Vector2) -> void:
	AudioManager.play_sfx("demon_fireball", -2.5, 0.08, 70, true)
	var origin: Vector2 = global_position + Vector2(10.0 * facing, -16.0)
	var base_dir: Vector2 = (target_pos - origin).normalized()
	for angle_deg in [-8.0, 8.0]:
		var orb: Area2D = FIRE_ORB_SCENE.instantiate() as Area2D
		orb.global_position = origin
		orb.setup(base_dir.rotated(deg_to_rad(angle_deg)), 230.0, 1)
		projectile_fired.emit(orb)


func _update_anim(dt: float) -> void:
	sprite.flip_h = facing < 0.0
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.22:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	match state:
		State.HOVER_BURST, State.LANDING:
			anim_timer += dt
			if anim_timer >= 0.14:
				anim_timer = 0.0
				sprite.frame = 4 if sprite.frame == 3 else 3
		_:
			if abs(velocity.x) > 8.0:
				anim_timer += dt
				if anim_timer >= 0.16:
					anim_timer = 0.0
					sprite.frame = 2 if sprite.frame == 1 else 1
			else:
				sprite.frame = 0


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	AudioManager.play_sfx("demon_die", -2.0, 0.08, 60, true)
	died.emit(self)
	if not GameState.sguvno_mode:
		sprite.frame = 5
	await get_tree().create_timer(0.28).timeout
	if is_instance_valid(self):
		queue_free()

extends CharacterBody2D

## Hell Demon 1 — Small Knife Imp: fast agile melee attacker with a short dagger lunge.
## Uses flat tuned HP (not double-inflated by Veteran) and respects GameState.enemy_time_scale.
signal died(enemy: Node2D)

enum State { PATROL, CHASE, TELEGRAPH, LUNGE, RECOVER, DEAD }

@export var max_hp: int = 18
@export var minion_hp: int = 12
@export var is_boss_minion: bool = false
@export var contact_damage: int = 1
@export var knife_damage: int = 1
@export var coin_reward: int = 22
@export var gravity: float = 680.0
@export var patrol_speed: float = 52.0
@export var chase_speed: float = 114.0
@export var lunge_speed: float = 185.0
@export var detect_radius: float = 250.0
@export var attack_range: float = 42.0
@export var festive_hat_offset: Vector2 = Vector2(0.0, -18.0)
@export var festive_hat_scale: Vector2 = Vector2(0.85, 0.85)

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var knife_hitbox: Area2D = $KnifeHitbox
@onready var knife_shape: CollisionShape2D = $KnifeHitbox/CollisionShape2D
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 18.0
var state: State = State.PATROL
var facing: float = -1.0
var state_timer: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var knockback_x: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	hp = float(minion_hp if is_boss_minion else max_hp)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	knife_hitbox.set_meta("contact_damage", knife_damage)
	knife_shape.disabled = true
	knife_hitbox.monitoring = false
	knife_hitbox.monitorable = false
	GameState.apply_sguvno_if_active(sprite, Vector2(0.85, 0.85))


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
		knockback_x = push * 70.0
	if hp <= 0.0:
		_die()


func _has_wall_ahead(dir: float, margin: float = 10.0) -> bool:
	return test_move(global_transform, Vector2(dir * margin, 0.0))


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale

	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE

	if not is_on_floor():
		velocity.y += gravity * dt
	else:
		velocity.y = 0.0

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var player_alive: bool = _player != null and not _player.get("is_dead")
	var dist: float = global_position.distance_to(_player.global_position) if player_alive else 9999.0

	match state:
		State.PATROL:
			var edge_ray: RayCast2D = floor_left if facing < 0.0 else floor_right
			if is_on_floor() and (is_on_wall() or not edge_ray.is_colliding() or _has_wall_ahead(facing, 10.0)):
				facing = -facing
			var move_x: float = 0.0 if _has_wall_ahead(facing, 10.0) else facing * patrol_speed
			velocity.x = (move_x + knockback_x) * GameState.enemy_time_scale
			if player_alive and dist <= detect_radius:
				state = State.CHASE
		State.CHASE:
			if not player_alive or dist > detect_radius * 1.45:
				state = State.PATROL
			else:
				var dx: float = _player.global_position.x - global_position.x
				if abs(dx) > 6.0:
					facing = sign(dx)
				var edge_ray: RayCast2D = floor_left if facing < 0.0 else floor_right
				if (is_on_floor() and not edge_ray.is_colliding() and not is_boss_minion) or _has_wall_ahead(facing, 10.0):
					velocity.x = knockback_x * GameState.enemy_time_scale
				else:
					velocity.x = (facing * chase_speed + knockback_x) * GameState.enemy_time_scale
				if dist <= attack_range and abs(_player.global_position.y - global_position.y) < 34.0:
					state = State.TELEGRAPH
					state_timer = 0.24
					velocity.x = 0.0
		State.TELEGRAPH:
			velocity.x = 0.0
			sprite.modulate = Color(1.7, 1.2, 0.7, 1.0)
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				state = State.LUNGE
				state_timer = 0.22
				_set_knife_active(true)
				AudioManager.play_sfx("imp_slash", -3.0, 0.10, 60, true)
				if is_on_floor():
					velocity.y = -110.0
		State.LUNGE:
			velocity.x = facing * lunge_speed * GameState.enemy_time_scale
			state_timer -= dt
			if state_timer <= 0.0:
				_set_knife_active(false)
				state = State.RECOVER
				state_timer = 0.38
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 320.0 * dt)
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.CHASE

	knockback_x = move_toward(knockback_x, 0.0, 260.0 * dt)
	EnemyStandoff.hold_before_world(self)
	move_and_slide()
	_sync_facing_and_anim(dt)


func _set_knife_active(active: bool) -> void:
	knife_shape.set_deferred("disabled", not active)
	knife_hitbox.set_deferred("monitoring", active)
	knife_hitbox.set_deferred("monitorable", active)


func _sync_facing_and_anim(dt: float) -> void:
	sprite.flip_h = facing < 0.0
	knife_hitbox.position = Vector2(13.0 * facing, -9.0)
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.22:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	match state:
		State.TELEGRAPH:
			sprite.frame = 3
		State.LUNGE:
			sprite.frame = 4
		_:
			if abs(velocity.x) > 8.0:
				anim_timer += dt
				if anim_timer >= 0.12:
					anim_timer = 0.0
					sprite.frame = 2 if sprite.frame == 1 else 1
			else:
				sprite.frame = 0


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	_set_knife_active(false)
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	AudioManager.play_sfx("imp_die", -3.0, 0.10, 50, true)
	died.emit(self)
	if not GameState.sguvno_mode:
		sprite.frame = 5
	await get_tree().create_timer(0.22).timeout
	if is_instance_valid(self):
		queue_free()

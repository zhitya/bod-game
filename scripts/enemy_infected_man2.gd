extends CharacterBody2D

## Infected Man 2 — Heavy baseball-bat bruiser (16 HP, 1 contact / 2 extended bat swing, 32 coins).
## From mid range he jumps and slams the ground; only a hero standing on the same floor is hurt.
signal died(enemy: Node2D)

enum State { PATROL, CHASE, WINDUP, SWING, RECOVER, DEAD }

@export var max_hp: int = 16
@export var contact_damage: int = 1
@export var bat_damage: int = 2
@export var coin_reward: int = 32
@export var gravity: float = 680.0
@export var patrol_speed: float = 34.0
@export var chase_speed: float = 64.0
@export var detect_radius: float = 230.0
@export var swing_trigger_range: float = 42.0
@export var windup_duration: float = 0.38
@export var swing_duration: float = 0.18
@export var recover_duration: float = 0.40
@export var swing_cooldown: float = 1.25
@export var slam_radius: float = 30.0
@export var knockback_strength: float = 42.0
@export var festive_hat_offset: Vector2 = Vector2(-2.0, -25.0)
@export var festive_hat_scale: Vector2 = Vector2(1.05, 1.05)

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var bat_hitbox: Area2D = $BatHitbox
@onready var bat_shape: CollisionShape2D = $BatHitbox/CollisionShape2D
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 16.0
var state: State = State.PATROL
var facing: float = -1.0
var state_timer: float = 0.0
var swing_cd_timer: float = 0.35
var slam_cd_timer: float = 1.4
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hurt_frame_timer: float = 0.0
var knockback_x: float = 0.0
var _bat_hit_applied: bool = false
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	bat_hitbox.set_meta("contact_damage", bat_damage)
	_set_bat_active(false)
	brain = FoeBrain.new(self, sprite, "infected_man2")
	GameState.apply_sguvno_if_active(sprite, Vector2(1.05, 1.05))


func _set_bat_active(active: bool) -> void:
	bat_hitbox.monitoring = active
	bat_hitbox.monitorable = active
	bat_shape.disabled = not active


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	brain.on_hit()
	hit_flash_timer = 0.08
	hurt_frame_timer = 0.11
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if source_position != Vector2.ZERO and state != State.SWING:
		var push_dir: float = sign(global_position.x - source_position.x)
		if push_dir == 0.0:
			push_dir = -facing
		knockback_x = push_dir * knockback_strength
	if hp <= 0.0:
		_die()


func _has_floor_ahead(dir: float) -> bool:
	if not is_on_floor():
		return true
	return floor_left.is_colliding() if dir < 0.0 else floor_right.is_colliding()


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
	if hurt_frame_timer > 0.0:
		hurt_frame_timer -= dt
	swing_cd_timer = max(0.0, swing_cd_timer - dt)
	slam_cd_timer = max(0.0, slam_cd_timer - dt)

	if not is_on_floor():
		velocity.y += gravity * dt

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D

	var player_alive: bool = _player != null and not _player.get("is_dead")
	var to_player: Vector2 = (_player.global_position - global_position) if player_alive else Vector2(INF, INF)
	var dist: float = to_player.length() if player_alive else INF

	if brain.drive(dt, _player if player_alive else null, state == State.CHASE, chase_speed):
		facing = brain.facing
		return

	match state:
		State.PATROL:
			_set_bat_active(false)
			if player_alive and dist <= detect_radius * brain.sight() and (abs(to_player.y) < 76.0 or brain.alerted()):
				state = State.CHASE
			else:
				if is_on_floor() and (not _has_floor_ahead(facing) or _has_wall_ahead(facing, 10.0)):
					facing = -facing
				var move_x: float = 0.0 if _has_wall_ahead(facing, 10.0) else facing * patrol_speed
				velocity.x = (move_x + knockback_x) * GameState.enemy_time_scale
		State.CHASE:
			_set_bat_active(false)
			if not player_alive or dist > detect_radius * 1.45 * brain.sight():
				state = State.PATROL
			else:
				if abs(to_player.x) > 4.0:
					facing = sign(to_player.x)
				if abs(to_player.x) <= swing_trigger_range and abs(to_player.y) < 34.0 and swing_cd_timer <= 0.0 and is_on_floor():
					state = State.WINDUP
					state_timer = windup_duration
					velocity.x = 0.0
					brain.tell()
				elif slam_cd_timer <= 0.0 and is_on_floor() and abs(to_player.x) > 56.0 and abs(to_player.x) < 112.0 and abs(to_player.y) < 30.0:
					slam_cd_timer = randf_range(3.6, 5.4)
					brain.tell()
					brain.on_land = _slam
					brain.leap_at(_player.global_position - Vector2(12.0 * facing, 0.0), 0.46, 235.0)
				elif (is_on_floor() and not _has_floor_ahead(facing)) or _has_wall_ahead(facing, 10.0):
					velocity.x = knockback_x * GameState.enemy_time_scale
				else:
					velocity.x = (facing * chase_speed + knockback_x) * GameState.enemy_time_scale
		State.WINDUP:
			_set_bat_active(false)
			velocity.x = move_toward(velocity.x, 0.0, 340.0 * dt)
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.SWING
				state_timer = swing_duration
				swing_cd_timer = swing_cooldown
				_bat_hit_applied = false
				bat_hitbox.position.x = 20.0 * facing
				_set_bat_active(true)
				AudioManager.play_sfx("man2_bat_swing", -2.5, 0.07, 100, true)
		State.SWING:
			# Small forward step into the heavy swing, stopping safely at cliffs and walls
			var step_v: float = facing * 48.0 if (_has_floor_ahead(facing) and not _has_wall_ahead(facing, 10.0)) else 0.0
			velocity.x = step_v * GameState.enemy_time_scale
			bat_hitbox.position.x = 20.0 * facing
			if not _bat_hit_applied and player_alive:
				# Direct reach check (~36px forward arc) in case player was already standing inside hitbox when it enabled
				var rel_x: float = (_player.global_position.x - global_position.x) * facing
				var rel_y: float = abs(_player.global_position.y - global_position.y)
				if rel_x >= 4.0 and rel_x <= 38.0 and rel_y <= 26.0:
					_bat_hit_applied = true
					_player.take_damage(bat_damage, global_position, true)
			state_timer -= dt
			if state_timer <= 0.0:
				_set_bat_active(false)
				state = State.RECOVER
				state_timer = recover_duration
		State.RECOVER:
			_set_bat_active(false)
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * dt)
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.CHASE

	knockback_x = move_toward(knockback_x, 0.0, 240.0 * dt)
	EnemyStandoff.hold_before_world(self)
	move_and_slide()

	if global_position.y > 410.0:
		take_damage(9999)
		return

	if is_on_wall() and state == State.PATROL:
		facing = -facing

	brain.face(facing)
	bat_hitbox.position.x = 20.0 * facing
	_update_anim(dt)


func _slam() -> void:
	brain.fx("shock", global_position + Vector2(10.0 * facing, -11.0))
	AudioManager.play_sfx("man2_bat_swing", -1.5, 0.05, 80, true)
	state = State.RECOVER
	state_timer = recover_duration * 1.5
	if _player == null or not is_instance_valid(_player) or _player.get("is_dead") or not _player.is_on_floor():
		return
	var d: Vector2 = _player.global_position - (global_position + Vector2(10.0 * facing, 0.0))
	if abs(d.x) <= slam_radius and abs(d.y) <= 12.0:
		_player.take_damage(bat_damage, global_position, true)


func _update_anim(dt: float) -> void:
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.2:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	if hurt_frame_timer > 0.0 and state != State.SWING:
		brain.pose_hurt()
		return
	match state:
		State.WINDUP:
			brain.pose_windup(1.0 - state_timer / windup_duration)
		State.SWING:
			brain.pose_attack(1.0 - state_timer / swing_duration)
		State.RECOVER:
			brain.pose_recover()
		State.PATROL, State.CHASE:
			if abs(velocity.x) > 4.0:
				brain.pose_move(dt, 0.09 if state == State.CHASE else 0.14)


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	bat_hitbox.set_deferred("monitoring", false)
	bat_hitbox.set_deferred("monitorable", false)
	bat_shape.set_deferred("disabled", true)
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "man1_die", -4.0, 0.08, 50, true)

	_spawn_death_particles()
	brain.play_death(0.35)
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_death_particles() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position + Vector2(0.0, -12.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 20
	burst.lifetime = 0.40
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 98.0
	burst.gravity = Vector2(0.0, 110.0)
	burst.color = Color(0.84, 0.42, 1.0, 1.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 2.5
	parent_node.add_child(burst)
	get_tree().create_timer(0.50).timeout.connect(burst.queue_free)

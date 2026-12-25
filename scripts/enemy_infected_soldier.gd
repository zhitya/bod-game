extends CharacterBody2D

## Infected Soldier with AK-47 (20 HP, 3-shot burst, 55 coins; or 9 HP Boss 2 paratrooper minion).
## Lobs a grenade when the hero hides behind cover or camps on one spot.
## STRICT Biome 2 Rule: Completely stops walking (velocity.x = 0) whenever aiming/shooting.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { PATROL, POSITION, AIM_STAND, FIRE_BURST, RECOVER, DEAD }

@export var max_hp: int = 20
@export var contact_damage: int = 1
@export var projectile_damage: int = 1
@export var projectile_speed: float = 215.0
@export var coin_reward: int = 55
@export var is_boss_minion: bool = false
@export var gravity: float = 680.0
@export var patrol_speed: float = 38.0
@export var position_speed: float = 56.0
@export var detect_radius: float = 275.0
@export var shoot_range: float = 250.0
@export var min_stand_dist: float = 84.0
@export var aim_duration: float = 0.52
@export var burst_shots: int = 3
@export var burst_interval: float = 0.14
@export var spread_deg: float = 4.0
@export var recover_duration: float = 0.34
@export var shoot_cooldown: float = 2.45
@export var knockback_strength: float = 34.0
@export var festive_hat_offset: Vector2 = Vector2(-1.0, -25.0)
@export var festive_hat_scale: Vector2 = Vector2(1.0, 1.0)

const GRENADE_SCENE: PackedScene = preload("res://scenes/boss2_grenade.tscn")
const AK_BULLET_SCENE: PackedScene = preload("res://scenes/enemy_ak_bullet.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var muzzle: Marker2D = $Muzzle
@onready var sight_ray: RayCast2D = $SightRay
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 30.0
var state: State = State.PATROL
var facing: float = -1.0
var state_timer: float = 0.0
var shoot_cd_timer: float = 0.55
var grenade_cd_timer: float = 3.0
var _throwing: bool = false
var shots_left_in_burst: int = 0
var flash_frame_timer: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hurt_frame_timer: float = 0.0
var knockback_x: float = 0.0
var _aim_dir: Vector2 = Vector2.LEFT
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	if is_boss_minion:
		max_hp = 9
		burst_shots = 2
		shoot_cooldown = 2.15
		detect_radius = 480.0
		shoot_range = 340.0
		coin_reward = 7
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	brain = FoeBrain.new(self, sprite, "infected_soldier")
	GameState.apply_sguvno_if_active(sprite, Vector2(1.0, 1.0))


func is_shooting_stance() -> bool:
	return state == State.AIM_STAND or state == State.FIRE_BURST or state == State.RECOVER


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	brain.on_hit()
	hit_flash_timer = 0.08
	hurt_frame_timer = 0.11
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if source_position != Vector2.ZERO and not is_shooting_stance():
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


func _has_line_of_sight(target_global: Vector2) -> bool:
	sight_ray.target_position = sight_ray.to_local(target_global)
	sight_ray.force_raycast_update()
	return not sight_ray.is_colliding()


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
	if flash_frame_timer > 0.0:
		flash_frame_timer -= dt
	shoot_cd_timer = max(0.0, shoot_cd_timer - dt)
	grenade_cd_timer = max(0.0, grenade_cd_timer - dt)

	if not is_on_floor():
		velocity.y += gravity * dt

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D

	var player_alive: bool = _player != null and not _player.get("is_dead")
	var target_pos: Vector2 = (_player.global_position + Vector2(0.0, -7.0)) if player_alive else Vector2.ZERO
	var to_player: Vector2 = (target_pos - muzzle.global_position) if player_alive else Vector2(INF, INF)
	var dist: float = to_player.length() if player_alive else INF

	var blocked: bool = player_alive and (dist > shoot_range - 26.0 or not _has_line_of_sight(target_pos))
	if brain.drive(dt, _player if player_alive else null, state == State.POSITION and (blocked or shoot_cd_timer > 0.3), position_speed):
		facing = brain.facing
		return

	match state:
		State.PATROL:
			if player_alive and dist <= detect_radius * brain.sight():
				state = State.POSITION
			else:
				if is_on_floor() and (not _has_floor_ahead(facing) or _has_wall_ahead(facing, 10.0)):
					facing = -facing
				var move_x: float = 0.0 if _has_wall_ahead(facing, 10.0) else facing * patrol_speed
				velocity.x = (move_x + knockback_x) * GameState.enemy_time_scale
		State.POSITION:
			if not player_alive or dist > detect_radius * 1.45 * brain.sight():
				state = State.PATROL
			else:
				if abs(to_player.x) > 4.0:
					facing = sign(to_player.x)
				var clear_los: bool = _has_line_of_sight(target_pos)
				var camping: bool = abs(_player.velocity.x) < 12.0 and abs(to_player.y) < 60.0
				if not is_boss_minion and grenade_cd_timer <= 0.0 and is_on_floor() and dist > 80.0 and dist < 230.0 and (not clear_los or camping):
					grenade_cd_timer = randf_range(6.5, 9.0)
					_throwing = true
					velocity.x = 0.0
					brain.tell()
					state = State.AIM_STAND
					state_timer = aim_duration
				elif dist <= shoot_range and shoot_cd_timer <= 0.0 and clear_los and is_on_floor():
					velocity.x = 0.0
					knockback_x = 0.0
					_aim_dir = to_player.normalized()
					brain.tell()
					state = State.AIM_STAND
					state_timer = aim_duration
				else:
					var move_dir: float = 0.0
					if dist > shoot_range - 26.0 or not clear_los:
						move_dir = sign(to_player.x)
					elif dist < min_stand_dist and abs(to_player.y) < 42.0:
						move_dir = -sign(to_player.x)
					if move_dir != 0.0 and _has_floor_ahead(move_dir) and not _has_wall_ahead(move_dir, 10.0):
						velocity.x = (move_dir * position_speed + knockback_x) * GameState.enemy_time_scale
					else:
						velocity.x = knockback_x * GameState.enemy_time_scale
		State.AIM_STAND:
			velocity.x = 0.0
			knockback_x = 0.0
			if player_alive:
				if abs(to_player.x) > 4.0:
					facing = sign(to_player.x)
				_aim_dir = brain.lead(muzzle.global_position, target_pos, _player, projectile_speed)
			state_timer -= dt
			if state_timer <= 0.0 and _throwing:
				_throwing = false
				_throw_grenade()
				shoot_cd_timer = shoot_cooldown * 0.6
				state = State.RECOVER
				state_timer = recover_duration
			elif state_timer <= 0.0:
				state = State.FIRE_BURST
				shots_left_in_burst = max(1, burst_shots)
				state_timer = 0.0
		State.FIRE_BURST:
			velocity.x = 0.0
			knockback_x = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				if player_alive:
					if abs(to_player.x) > 4.0:
						facing = sign(to_player.x)
					_aim_dir = brain.lead(muzzle.global_position, target_pos, _player, projectile_speed)
				_fire_ak_round()
				flash_frame_timer = 0.09
				shots_left_in_burst -= 1
				if shots_left_in_burst <= 0:
					shoot_cd_timer = shoot_cooldown
					state = State.RECOVER
					state_timer = recover_duration
				else:
					state_timer = burst_interval
		State.RECOVER:
			velocity.x = 0.0
			knockback_x = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.POSITION

	knockback_x = move_toward(knockback_x, 0.0, 240.0 * dt)
	EnemyStandoff.hold_before_world(self)
	move_and_slide()

	if global_position.y > 410.0:
		take_damage(9999)
		return

	if is_on_wall() and state == State.PATROL:
		facing = -facing

	brain.face(facing)
	muzzle.position.x = 14.0 * facing
	_update_anim(dt)


func _throw_grenade() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var g := GRENADE_SCENE.instantiate()
	g.global_position = global_position + Vector2(6.0 * facing, -20.0)
	g.setup_parabolic(_player.global_position + Vector2(0.0, -4.0), 1.0, 1)
	projectile_fired.emit(g)
	AudioManager.play_sfx("man2_bat_swing", -7.0, 0.1, 60, true)


func _fire_ak_round() -> void:
	var spread_rad: float = deg_to_rad(spread_deg)
	var dir: Vector2 = _aim_dir.rotated(randf_range(-spread_rad, spread_rad))
	var bullet := AK_BULLET_SCENE.instantiate()
	bullet.global_position = muzzle.global_position
	bullet.setup(dir, projectile_speed, projectile_damage)
	projectile_fired.emit(bullet)
	AudioManager.play_sfx("soldier_ak_shot", -4.5, 0.09, 55, true)


func _update_anim(dt: float) -> void:
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.2:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	if hurt_frame_timer > 0.0 and not is_shooting_stance():
		brain.pose_hurt()
		return
	match state:
		State.AIM_STAND:
			if _throwing:
				brain.pose_air()
				return
			brain.pose_windup(1.0 - state_timer / aim_duration)
		State.FIRE_BURST:
			brain.pose_attack(0.0 if flash_frame_timer > 0.05 else (0.4 if flash_frame_timer > 0.0 else 0.8))
		State.RECOVER:
			brain.pose_recover()
		State.PATROL, State.POSITION:
			if abs(velocity.x) > 4.0:
				brain.pose_move(dt, 0.105)
			else:
				brain.pose_windup(0.0)


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "man1_die", -4.0, 0.09, 50, true)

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
	burst.initial_velocity_max = 100.0
	burst.gravity = Vector2(0.0, 110.0)
	burst.color = Color(0.84, 0.44, 1.0, 1.0)
	burst.scale_amount_min = 1.4
	burst.scale_amount_max = 2.4
	parent_node.add_child(burst)
	get_tree().create_timer(0.48).timeout.connect(burst.queue_free)

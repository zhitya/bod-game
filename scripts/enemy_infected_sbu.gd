extends CharacterBody2D

## Turns with a delay (turn_delay): jump or dash over him and shoot the open back. Bashes with the shield up close.
## Infected SBU Special Forces (24 HP, Front Ballistic Shield 0.50x vs Flank/Top 1.0x, 1.3 bullet dmg, 67 coins).
## STRICT Biome 2 Rule: Completely stops walking (velocity.x = 0) whenever aiming/shooting.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { PATROL, POSITION, AIM_STAND, FIRE_BURST, RECOVER, BASH_TELL, BASH, DEAD }

@export var max_hp: int = 24
@export var contact_damage: int = 1
@export var projectile_damage: float = 1.3
@export var projectile_speed: float = 235.0
@export var coin_reward: int = 67
@export var gravity: float = 680.0
@export var patrol_speed: float = 34.0
@export var position_speed: float = 50.0
@export var detect_radius: float = 285.0
@export var shoot_range: float = 260.0
@export var min_stand_dist: float = 78.0
@export var aim_duration: float = 0.52
@export var burst_shots: int = 3
@export var burst_interval: float = 0.17
@export var spread_deg: float = 1.5
@export var recover_duration: float = 0.34
@export var shoot_cooldown: float = 2.40
@export var turn_delay: float = 0.55
@export var bash_range: float = 58.0
@export var bash_speed: float = 190.0
@export var bash_damage: int = 2
@export var knockback_strength: float = 22.0
@export var festive_hat_offset: Vector2 = Vector2(-2.0, -25.0)
@export var festive_hat_scale: Vector2 = Vector2(1.0, 1.0)

const SBU_BULLET_SCENE: PackedScene = preload("res://scenes/enemy_sbu_bullet.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var shield_hurtbox: Area2D = $FrontShieldHurtbox
@onready var body_hurtbox: Area2D = $BodyWeakHurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var muzzle: Marker2D = $Muzzle
@onready var sight_ray: RayCast2D = $SightRay
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 36.0
var state: State = State.PATROL
var facing: float = -1.0
var state_timer: float = 0.0
var shoot_cd_timer: float = 0.55
var shots_left_in_burst: int = 0
var bash_cd_timer: float = 1.0
var _turn_timer: float = 0.0
var flash_frame_timer: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hurt_frame_timer: float = 0.0
var knockback_x: float = 0.0
var _aim_dir: Vector2 = Vector2.LEFT
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	# Front ballistic shield takes 50% dmg + armor sparks; rear/top body takes 100% dmg
	shield_hurtbox.set_meta("damage_multiplier", 0.50)
	shield_hurtbox.set_meta("is_armor", true)
	body_hurtbox.set_meta("damage_multiplier", 1.0)
	body_hurtbox.set_meta("is_armor", false)
	_sync_directional_boxes()
	brain = FoeBrain.new(self, sprite, "infected_sbu")
	GameState.apply_sguvno_if_active(sprite, Vector2(1.05, 1.05))


func is_shooting_stance() -> bool:
	return state == State.AIM_STAND or state == State.FIRE_BURST or state == State.RECOVER


func take_zone_damage(amount: int, source_position: Vector2, mult: float, is_armor: bool) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) * mult * GameState.get_player_shot_damage_mult()
	hp -= eff
	brain.on_hit()
	hit_flash_timer = 0.08
	if is_armor:
		sprite.modulate = Color(1.35, 1.45, 1.6, 1.0)
	else:
		hurt_frame_timer = 0.11
		sprite.modulate = Color(2.3, 2.3, 2.3, 1.0)
		if source_position != Vector2.ZERO and not is_shooting_stance():
			var push_dir: float = sign(global_position.x - source_position.x)
			if push_dir == 0.0:
				push_dir = -facing
			knockback_x = push_dir * knockback_strength
	if hp <= 0.0:
		_die()


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	if amount >= 999:
		hp = 0.0
		_die()
		return
	# Direct AoE/Slipper/fallback hit respects frontal shield if hit strictly from front
	var from_front: bool = false
	if source_position != Vector2.ZERO:
		var dx: float = source_position.x - global_position.x
		var dy: float = source_position.y - (global_position.y - 14.0)
		if sign(dx) == facing and abs(dx) > 6.0 and dy > -10.0:
			from_front = true
	take_zone_damage(amount, source_position, 0.50 if from_front else 1.0, from_front)


func _sync_directional_boxes() -> void:
	shield_hurtbox.position.x = 9.0 * facing
	body_hurtbox.position.x = -3.0 * facing
	muzzle.position.x = 15.0 * facing


## The heavy shield cannot follow a hero who crosses over: facing changes only after turn_delay.
func _turn_toward(want: float, dt: float) -> void:
	if want == 0.0 or want == facing:
		_turn_timer = 0.0
		return
	_turn_timer += dt
	if _turn_timer >= turn_delay:
		_turn_timer = 0.0
		facing = want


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
	bash_cd_timer = max(0.0, bash_cd_timer - dt)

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
					_turn_toward(sign(to_player.x), dt)
				var clear_los: bool = _has_line_of_sight(target_pos)
				var in_front: bool = sign(to_player.x) == facing
				if bash_cd_timer <= 0.0 and in_front and is_on_floor() and abs(to_player.x) < bash_range and abs(to_player.y) < 26.0:
					bash_cd_timer = 3.0
					velocity.x = 0.0
					brain.tell()
					state = State.BASH_TELL
					state_timer = 0.40
				elif dist <= shoot_range and shoot_cd_timer <= 0.0 and clear_los and in_front and is_on_floor():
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
		State.BASH_TELL:
			velocity.x = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.BASH
				state_timer = 0.28
				contact_hitbox.set_meta("contact_damage", bash_damage)
				AudioManager.play_sfx("man2_bat_swing", -2.0, 0.05, 80, true)
		State.BASH:
			state_timer -= dt
			velocity.x = facing * bash_speed * GameState.enemy_time_scale
			if state_timer <= 0.0 or not _has_floor_ahead(facing) or _has_wall_ahead(facing, 8.0):
				velocity.x = 0.0
				contact_hitbox.set_meta("contact_damage", contact_damage)
				state = State.RECOVER
				state_timer = 0.55
		State.AIM_STAND:
			velocity.x = 0.0
			knockback_x = 0.0
			if player_alive:
				if abs(to_player.x) > 4.0:
					_turn_toward(sign(to_player.x), dt)
				_aim_dir = brain.lead(muzzle.global_position, target_pos, _player, projectile_speed)
			state_timer -= dt
			if state_timer <= 0.0:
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
						_turn_toward(sign(to_player.x), dt)
					_aim_dir = brain.lead(muzzle.global_position, target_pos, _player, projectile_speed)
				_fire_sbu_round()
				flash_frame_timer = 0.10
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

	# The body has no bullet layer (the shield must catch front shots), so pit basins do not see it.
	if global_position.y > 410.0 or (global_position.y > FoeBrain.PIT_Y and is_on_floor()):
		take_damage(9999)
		return

	if is_on_wall() and state == State.PATROL:
		facing = -facing

	brain.face(facing)
	_sync_directional_boxes()
	_update_anim(dt)


func _fire_sbu_round() -> void:
	var spread_rad: float = deg_to_rad(spread_deg)
	var dir: Vector2 = _aim_dir.rotated(randf_range(-spread_rad, spread_rad))
	var bullet := SBU_BULLET_SCENE.instantiate()
	bullet.global_position = muzzle.global_position
	bullet.setup(dir, projectile_speed, projectile_damage)
	projectile_fired.emit(bullet)
	AudioManager.play_sfx("sbu_rifle_shot", -4.0, 0.07, 55, true)


func _update_anim(dt: float) -> void:
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.2:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	if hurt_frame_timer > 0.0 and state != State.BASH and not is_shooting_stance():
		brain.pose_hurt()
		return
	match state:
		State.BASH_TELL:
			brain.pose_crouch()
		State.BASH:
			brain.pose_air()
		State.AIM_STAND:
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
	shield_hurtbox.set_deferred("monitoring", false)
	shield_hurtbox.set_deferred("monitorable", false)
	body_hurtbox.set_deferred("monitoring", false)
	body_hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "man1_die", -3.5, 0.08, 50, true)

	_spawn_death_particles()
	brain.play_death(0.36)
	await get_tree().create_timer(0.36).timeout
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
	burst.amount = 22
	burst.lifetime = 0.42
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 42.0
	burst.initial_velocity_max = 105.0
	burst.gravity = Vector2(0.0, 110.0)
	burst.color = Color(0.74, 0.42, 1.0, 1.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 2.5
	parent_node.add_child(burst)
	get_tree().create_timer(0.50).timeout.connect(burst.queue_free)

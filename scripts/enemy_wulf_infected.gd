extends CharacterBody2D

## Fast infected predator (Wulf Infected, Biomes 1 & 2): patrols ledges, chases, crouches, and leaps toward the player.
## Howls once on contact to wake the pack, jumps a whole storey and hops back when the hero stands too close.
## Respects GameState.enemy_time_scale and difficulty HP/damage multipliers.
signal died(enemy: Node2D)

enum State { PATROL, HOWL, CHASE, CROUCH, LEAP, DEAD }

@export var max_hp: int = 12
@export var contact_damage: int = 1
@export var coin_reward: int = 25
@export var gravity: float = 680.0
@export var patrol_speed: float = 48.0
@export var chase_speed: float = 84.0
@export var leap_speed_x: float = 155.0
@export var leap_velocity_y: float = -265.0
@export var detect_radius: float = 240.0
@export var crouch_duration: float = 0.28
@export var leap_cooldown: float = 1.55
@export var knockback_strength: float = 55.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 12.0
var state: State = State.PATROL
var facing: float = -1.0
var crouch_timer: float = 0.0
var _howled: bool = false
var leap_cd_timer: float = 0.4
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hurt_frame_timer: float = 0.0
var knockback_x: float = 0.0
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	brain = FoeBrain.new(self, sprite, "wulf_infected")
	GameState.apply_sguvno_if_active(sprite, Vector2(1.15, 1.15))


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	brain.on_hit()
	hit_flash_timer = 0.08
	hurt_frame_timer = 0.10
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if source_position != Vector2.ZERO:
		var push_dir: float = sign(global_position.x - source_position.x)
		if push_dir == 0.0:
			push_dir = -facing
		knockback_x = push_dir * knockback_strength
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
	if hurt_frame_timer > 0.0:
		hurt_frame_timer -= dt
	leap_cd_timer = max(0.0, leap_cd_timer - dt)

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
			if player_alive and dist <= detect_radius * brain.sight() and (abs(to_player.y) <= 78.0 or brain.alerted()):
				state = State.CHASE if _howled else State.HOWL
				crouch_timer = 0.45
				velocity.x = 0.0
				if not _howled:
					_howled = true
					brain.tell()
					brain.call_pack(260.0)
					AudioManager.play_sfx("wulf_growl", -1.0, 0.05, 140, true)
			else:
				if is_on_floor():
					if (facing < 0.0 and not floor_left.is_colliding()) or (facing > 0.0 and not floor_right.is_colliding()) or _has_wall_ahead(facing, 10.0):
						facing = -facing
				var move_x: float = 0.0 if _has_wall_ahead(facing, 10.0) else facing * patrol_speed
				velocity.x = (move_x + knockback_x) * GameState.enemy_time_scale
		State.HOWL:
			if player_alive and abs(to_player.x) > 4.0:
				facing = sign(to_player.x)
			crouch_timer -= dt
			if crouch_timer <= 0.0:
				state = State.CHASE
		State.CHASE:
			if not player_alive or dist > detect_radius * 1.45 * brain.sight() or abs(to_player.y) > 210.0:
				state = State.PATROL
			else:
				if abs(to_player.x) > 4.0:
					facing = sign(to_player.x)
				var gap_ahead: bool = is_on_floor() and ((facing < 0.0 and not floor_left.is_colliding()) or (facing > 0.0 and not floor_right.is_colliding()))
				var player_above: bool = to_player.y < -22.0 and abs(to_player.x) < 150.0
				var in_pounce_range: bool = abs(to_player.x) >= 48.0 and abs(to_player.x) <= 155.0
				if is_on_floor() and leap_cd_timer > 0.25 and leap_cd_timer < leap_cooldown - 0.5 and abs(to_player.x) < 26.0 and abs(to_player.y) < 24.0:
					# Never stand toe to toe: spring back, then leap again.
					leap_cd_timer = 0.2
					brain.leap_at(global_position - Vector2(64.0 * facing, 0.0), 0.0, 150.0)
				elif is_on_floor() and leap_cd_timer <= 0.0 and (gap_ahead or player_above or in_pounce_range):
					state = State.CROUCH
					crouch_timer = crouch_duration
					velocity.x = 0.0
					brain.tell()
					AudioManager.play_sfx("wulf_growl", -4.0, 0.08, 140, true)
				elif _has_wall_ahead(facing, 10.0):
					velocity.x = knockback_x * GameState.enemy_time_scale
				else:
					velocity.x = (facing * chase_speed + knockback_x) * GameState.enemy_time_scale
		State.CROUCH:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * dt)
			crouch_timer -= dt
			if crouch_timer <= 0.0:
				state = State.LEAP
				leap_cd_timer = leap_cooldown
				var boost_y: float = leap_velocity_y
				if player_alive and to_player.y < -48.0:
					boost_y = leap_velocity_y * 1.15
				velocity.x = facing * leap_speed_x
				velocity.y = boost_y
				AudioManager.play_sfx("wulf_leap", -4.5, 0.08, 100, true)
		State.LEAP:
			if is_on_floor() and velocity.y >= 0.0:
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
	_update_anim(dt)


func _update_anim(dt: float) -> void:
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.2:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	if hurt_frame_timer > 0.0:
		brain.pose_hurt()
		return
	match state:
		State.HOWL:
			if crouch_timer < 0.32:
				brain.pose_air()
			else:
				brain.pose_crouch()
		State.CROUCH:
			brain.pose_windup(1.0 - crouch_timer / crouch_duration)
		State.LEAP:
			brain.pose_attack(0.0 if velocity.y < -60.0 else (0.5 if velocity.y < 90.0 else 0.9))
		State.PATROL, State.CHASE:
			if abs(velocity.x) > 4.0:
				brain.pose_move(dt, 0.06 if state == State.CHASE else 0.10)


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
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "wulf_die", -3.5, 0.08, 60, true)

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
	burst.global_position = global_position + Vector2(0.0, -8.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 20
	burst.lifetime = 0.42
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 100.0
	burst.gravity = Vector2(0.0, 110.0)
	burst.color = Color(0.86, 0.43, 1.0, 1.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 2.5
	parent_node.add_child(burst)
	get_tree().create_timer(0.52).timeout.connect(burst.queue_free)

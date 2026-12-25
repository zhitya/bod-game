extends CharacterBody2D

## Infected Man 1 — Bare-hands melee city brawler (9 HP, 1 dmg, 15 coins).
## Rakes with a mutated arm up close and pounces in an arc from mid range.
signal died(enemy: Node2D)

enum State { PATROL, CHASE, WINDUP, LUNGE, RECOVER, DEAD }

@export var max_hp: int = 9
@export var contact_damage: int = 1
@export var coin_reward: int = 15
@export var gravity: float = 680.0
@export var patrol_speed: float = 42.0
@export var chase_speed: float = 82.0
@export var lunge_speed: float = 165.0
@export var detect_radius: float = 210.0
@export var lunge_trigger_range: float = 48.0
@export var windup_duration: float = 0.24
@export var lunge_duration: float = 0.20
@export var recover_duration: float = 0.28
@export var lunge_cooldown: float = 1.05
@export var knockback_strength: float = 68.0
@export var festive_hat_offset: Vector2 = Vector2(0.0, -23.0)
@export var festive_hat_scale: Vector2 = Vector2(0.95, 0.95)

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 9.0
var state: State = State.PATROL
var facing: float = -1.0
var state_timer: float = 0.0
var lunge_cd_timer: float = 0.3
var pounce_cd_timer: float = 1.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hurt_frame_timer: float = 0.0
var knockback_x: float = 0.0
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	brain = FoeBrain.new(self, sprite, "infected_man1")
	GameState.apply_sguvno_if_active(sprite, Vector2(0.85, 0.85))


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	brain.on_hit()
	hit_flash_timer = 0.08
	hurt_frame_timer = 0.11
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if source_position != Vector2.ZERO:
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
	lunge_cd_timer = max(0.0, lunge_cd_timer - dt)
	pounce_cd_timer = max(0.0, pounce_cd_timer - dt)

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
			if player_alive and dist <= detect_radius * brain.sight() and (abs(to_player.y) < 72.0 or brain.alerted()):
				state = State.CHASE
			else:
				if is_on_floor() and (not _has_floor_ahead(facing) or _has_wall_ahead(facing, 10.0)):
					facing = -facing
				var move_x: float = 0.0 if _has_wall_ahead(facing, 10.0) else facing * patrol_speed
				velocity.x = (move_x + knockback_x) * GameState.enemy_time_scale
		State.CHASE:
			if not player_alive or dist > detect_radius * 1.45 * brain.sight():
				state = State.PATROL
			else:
				if abs(to_player.x) > 4.0:
					facing = sign(to_player.x)
				if abs(to_player.x) <= lunge_trigger_range and abs(to_player.y) < 30.0 and lunge_cd_timer <= 0.0 and is_on_floor():
					state = State.WINDUP
					state_timer = windup_duration
					velocity.x = 0.0
					brain.tell()
				elif pounce_cd_timer <= 0.0 and is_on_floor() and abs(to_player.x) > 58.0 and abs(to_player.x) < 118.0 and abs(to_player.y) < 30.0:
					# The pounce aims at where the hero stands now, so a dash or a short stop beats it.
					pounce_cd_timer = randf_range(2.6, 4.2)
					brain.tell()
					brain.leap_at(_player.global_position, 0.34, 215.0)
				elif (is_on_floor() and not _has_floor_ahead(facing)) or _has_wall_ahead(facing, 10.0):
					velocity.x = knockback_x * GameState.enemy_time_scale
				else:
					velocity.x = (facing * chase_speed + knockback_x) * GameState.enemy_time_scale
		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 320.0 * dt)
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.LUNGE
				state_timer = lunge_duration
				lunge_cd_timer = lunge_cooldown
				brain.fx("claw", global_position + Vector2(13.0 * facing, -13.0), facing)
				AudioManager.play_sfx("man1_lunge", -4.5, 0.10, 100, true)
		State.LUNGE:
			if (is_on_floor() and not _has_floor_ahead(facing)) or _has_wall_ahead(facing, 10.0):
				velocity.x = 0.0
				state = State.RECOVER
				state_timer = recover_duration
			else:
				velocity.x = (facing * lunge_speed + knockback_x * 0.4) * GameState.enemy_time_scale
				state_timer -= dt
				if state_timer <= 0.0:
					state = State.RECOVER
					state_timer = recover_duration
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 320.0 * dt)
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.CHASE

	knockback_x = move_toward(knockback_x, 0.0, 250.0 * dt)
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
		State.WINDUP:
			brain.pose_windup(1.0 - state_timer / windup_duration)
		State.LUNGE:
			brain.pose_attack(1.0 - state_timer / lunge_duration)
		State.RECOVER:
			brain.pose_recover()
		State.PATROL, State.CHASE:
			if abs(velocity.x) > 4.0:
				brain.pose_move(dt, 0.075 if state == State.CHASE else 0.12)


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
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "man1_die", -4.5, 0.10, 50, true)

	_spawn_death_particles()
	brain.play_death(0.32)
	await get_tree().create_timer(0.32).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_death_particles() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position + Vector2(0.0, -10.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 16
	burst.lifetime = 0.36
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 35.0
	burst.initial_velocity_max = 88.0
	burst.gravity = Vector2(0.0, 110.0)
	burst.color = Color(0.76, 0.36, 0.96, 1.0)
	burst.scale_amount_min = 1.2
	burst.scale_amount_max = 2.2
	parent_node.add_child(burst)
	get_tree().create_timer(0.45).timeout.connect(burst.queue_free)

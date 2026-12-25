extends CharacterBody2D

## Biome 1 heavy ground bruiser (Proto Rat): patrols ledges with floor raycasts, telegraphs, and charges for 2 dmg.
## Dies cleanly if pushed or lured into a pit KillZone; respects GameState.enemy_time_scale.
signal died(enemy: Node2D)

enum State { PATROL, TELEGRAPH, CHARGE, RECOVER, DEAD }

@export var max_hp: int = 14
@export var contact_damage: int = 1
@export var charge_damage: int = 2
@export var coin_reward: int = 22
@export var gravity: float = 680.0
@export var patrol_speed: float = 36.0
@export var charge_speed: float = 155.0
@export var detect_radius: float = 210.0
@export var telegraph_duration: float = 0.45
@export var charge_duration: float = 0.55
@export var recover_duration: float = 0.75
@export var knockback_strength: float = 42.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 14.0
var state: State = State.PATROL
var facing: float = -1.0
var state_timer: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hurt_frame_timer: float = 0.0
var knockback_x: float = 0.0
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	brain = FoeBrain.new(self, sprite, "proto_rat")
	GameState.apply_sguvno_if_active(sprite, Vector2(1.05, 1.05))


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

	if not is_on_floor():
		velocity.y += gravity * dt

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D

	var player_alive: bool = _player != null and not _player.get("is_dead")
	var to_player: Vector2 = (_player.global_position - global_position) if player_alive else Vector2(INF, INF)

	var desired_vx: float = 0.0

	if brain.drive(dt, _player if player_alive else null, false, charge_speed):
		facing = brain.facing
		return

	match state:
		State.PATROL:
			contact_hitbox.set_meta("contact_damage", contact_damage)
			if is_on_floor():
				if (facing < 0.0 and not floor_left.is_colliding()) or (facing > 0.0 and not floor_right.is_colliding()) or _has_wall_ahead(facing, 10.0):
					facing = -facing
			desired_vx = 0.0 if _has_wall_ahead(facing, 10.0) else facing * patrol_speed
			if player_alive and abs(to_player.x) <= detect_radius * brain.sight() and abs(to_player.y) <= 44.0:
				facing = sign(to_player.x) if abs(to_player.x) > 1.0 else facing
				brain.tell()
				state = State.TELEGRAPH
				state_timer = telegraph_duration
		State.TELEGRAPH:
			desired_vx = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.CHARGE
				state_timer = charge_duration
				contact_hitbox.set_meta("contact_damage", charge_damage)
				AudioManager.play_sfx("rat_charge", -4.5, 0.08, 120, true)
		State.CHARGE:
			desired_vx = facing * charge_speed
			state_timer -= dt
			var ledge_ahead: bool = is_on_floor() and ((facing < 0.0 and not floor_left.is_colliding()) or (facing > 0.0 and not floor_right.is_colliding()))
			var wall_ahead: bool = _has_wall_ahead(facing, 10.0)
			# Finishes the run with a jump at the hero, and jumps pits it can clear.
			if player_alive and is_on_floor() and abs(to_player.x) < 62.0 and abs(to_player.x) > 26.0 and sign(to_player.x) == facing and abs(to_player.y) < 40.0:
				brain.leap_at(_player.global_position, 0.10, 170.0)
				state = State.RECOVER
				state_timer = recover_duration
			elif (ledge_ahead or wall_ahead) and brain.try_hop(facing):
				state_timer = max(state_timer, 0.4)
			elif state_timer <= 0.0 or is_on_wall() or ledge_ahead or wall_ahead:
				if ledge_ahead or wall_ahead:
					desired_vx = 0.0
					velocity.x = 0.0
				state = State.RECOVER
				state_timer = recover_duration
				contact_hitbox.set_meta("contact_damage", contact_damage)
		State.RECOVER:
			desired_vx = move_toward(velocity.x, 0.0, 240.0 * dt)
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.PATROL

	knockback_x = move_toward(knockback_x, 0.0, 220.0 * dt)
	velocity.x = (desired_vx + knockback_x) * GameState.enemy_time_scale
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
		State.TELEGRAPH:
			brain.pose_windup(1.0 - state_timer / telegraph_duration)
		State.CHARGE:
			brain.pose_move(dt, 0.045)
		State.RECOVER:
			brain.pose_recover()
		State.PATROL:
			brain.pose_move(dt, 0.11)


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
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "rat_die", -4.0, 0.08, 60, true)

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
	burst.amount = 18
	burst.lifetime = 0.4
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 35.0
	burst.initial_velocity_max = 90.0
	burst.gravity = Vector2(0.0, 120.0)
	burst.color = Color(0.87, 0.45, 1.0, 1.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 2.5
	parent_node.add_child(burst)
	get_tree().create_timer(0.5).timeout.connect(burst.queue_free)

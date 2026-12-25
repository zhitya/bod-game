extends CharacterBody2D

## Biome 1 flying melee pathogen (Virus 1): patrols with vertical bobbing, weaves toward the player and dives along a locked line.
## Respects GameState.enemy_time_scale and difficulty HP/damage multipliers.
signal died(enemy: Node2D)

enum State { PATROL, CHASE, WINDUP, DIVE, DEAD }

@export var max_hp: int = 3
@export var contact_damage: int = 1
@export var coin_reward: int = 10
@export var patrol_speed: float = 34.0
@export var patrol_distance: float = 56.0
@export var bob_amplitude: float = 10.0
@export var bob_frequency: float = 2.5
@export var detect_radius: float = 190.0
@export var chase_speed: float = 58.0
@export var dive_range: float = 104.0
@export var dive_speed: float = 190.0
@export var dive_cooldown: float = 2.1
@export var knockback_strength: float = 65.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox

var hp: float = 3.0
var state: State = State.PATROL
var spawn_pos: Vector2 = Vector2.ZERO
var patrol_dir: float = 1.0
var bob_time: float = 0.0
var anim_timer: float = 0.0
var anim_frame: int = 0
var hit_flash_timer: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var state_timer: float = 0.0
var dive_cd_timer: float = 0.8
var _dive_dir: Vector2 = Vector2.LEFT
var _stuck_time: float = 0.0
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	spawn_pos = global_position
	bob_time = randf() * TAU
	contact_hitbox.set_meta("contact_damage", contact_damage)
	brain = FoeBrain.new(self, sprite, "virus")
	GameState.apply_sguvno_if_active(sprite, Vector2(0.85, 0.85))


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	brain.on_hit()
	hit_flash_timer = 0.08
	sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)

	if source_position != Vector2.ZERO:
		var away: Vector2 = (global_position - source_position).normalized()
		knockback_vel = away * knockback_strength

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

	var desired_vel: Vector2 = Vector2.ZERO
	var player_alive: bool = _player != null and not _player.get("is_dead")
	var dist_to_player: float = INF
	if player_alive:
		dist_to_player = global_position.distance_to(_player.global_position + Vector2(0.0, -7.0))

	if state == State.PATROL and dist_to_player <= detect_radius * brain.sight():
		state = State.CHASE
	elif state == State.CHASE and (not player_alive or dist_to_player > detect_radius * 1.45 * brain.sight()):
		state = State.PATROL

	bob_time += dt * bob_frequency
	brain.tick(dt)
	dive_cd_timer = max(0.0, dive_cd_timer - dt)

	match state:
		State.PATROL:
			if global_position.x >= spawn_pos.x + patrol_distance:
				patrol_dir = -1.0
			elif global_position.x <= spawn_pos.x - patrol_distance:
				patrol_dir = 1.0
			var target_y: float = spawn_pos.y + sin(bob_time) * bob_amplitude
			desired_vel = Vector2(patrol_dir * patrol_speed, (target_y - global_position.y) * 4.0)
		State.CHASE:
			var target_pos: Vector2 = _player.global_position + Vector2(0.0, -8.0)
			var to_player: Vector2 = (target_pos - global_position).normalized()
			# Weave across the line of fire and keep apart from the rest of the swarm.
			desired_vel = to_player * chase_speed + to_player.orthogonal() * sin(bob_time * 1.9) * 40.0 + brain.spread() * 60.0
			# Blocked by a wall or trunk: slide along it until the way is clear.
			_stuck_time = _stuck_time + dt if is_on_wall() else max(0.0, _stuck_time - dt)
			if _stuck_time > 0.15:
				desired_vel.y = -chase_speed if int(_stuck_time / 1.6) % 2 == 0 else chase_speed
			if dist_to_player <= dive_range and dive_cd_timer <= 0.0:
				_dive_dir = to_player
				state = State.WINDUP
				state_timer = 0.36
				brain.tell()
		State.WINDUP:
			desired_vel = -_dive_dir * 26.0
			state_timer -= dt
			if state_timer <= 0.0:
				state = State.DIVE
				state_timer = 0.46
				AudioManager.play_sfx("virus2_spit", -9.0, 0.15, 60, true)
		State.DIVE:
			desired_vel = _dive_dir * dive_speed
			state_timer -= dt
			if state_timer <= 0.0 or is_on_wall():
				state = State.CHASE
				dive_cd_timer = dive_cooldown * randf_range(0.85, 1.35)

	knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 260.0 * dt)
	velocity = (desired_vel + knockback_vel) * GameState.enemy_time_scale
	FlyerOneWay.sync(self, velocity.y > 8.0)
	move_and_slide()

	if is_on_wall() and state == State.PATROL:
		patrol_dir = -patrol_dir

	if state == State.WINDUP:
		brain.face(-1.0 if _dive_dir.x < 0.0 else 1.0)
	elif abs(desired_vel.x) > 1.0:
		brain.face(-1.0 if desired_vel.x < 0.0 else 1.0)

	if not GameState.sguvno_mode:
		match state:
			State.WINDUP:
				brain.pose_windup(1.0 - state_timer / 0.36)
			State.DIVE:
				brain.pose_attack(1.0 - state_timer / 0.46)
			_:
				if hit_flash_timer > 0.0:
					brain.pose_hurt()
				else:
					brain.pose_move(dt, 0.09 if state == State.CHASE else 0.13)
		return
	var frame_time: float = 0.08 if state == State.CHASE else 0.13
	anim_timer += dt
	if anim_timer >= frame_time:
		anim_timer = 0.0
		anim_frame = (anim_frame + 1) % 2
		sprite.frame = anim_frame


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
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "virus1_die", -5.0, 0.12, 45, true)

	_spawn_death_particles()
	brain.play_death(0.24)
	await get_tree().create_timer(0.24).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_death_particles() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 14
	burst.lifetime = 0.35
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 25.0
	burst.initial_velocity_max = 75.0
	burst.gravity = Vector2(0.0, 90.0)
	burst.color = Color(0.77, 0.39, 0.95, 1.0)
	burst.scale_amount_min = 1.0
	burst.scale_amount_max = 2.0
	parent_node.add_child(burst)
	get_tree().create_timer(0.45).timeout.connect(burst.queue_free)

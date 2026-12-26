extends CharacterBody2D

## Biome 1 ranged pathogen (Virus 2): keeps its distance, changes position after every shot and leads the hero.
## Every third shot is a three-spore fan with a longer windup.
## Respects GameState.enemy_time_scale and difficulty HP/damage multipliers.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { PATROL, ENGAGE, TELEGRAPH, DEAD }

@export var max_hp: int = 6
@export var contact_damage: int = 1
@export var projectile_damage: int = 1
@export var projectile_speed: float = 165.0
@export var coin_reward: int = 25
@export var patrol_speed: float = 34.0
@export var patrol_distance: float = 56.0
@export var bob_amplitude: float = 10.0
@export var bob_frequency: float = 2.6
@export var detect_radius: float = 250.0
@export var preferred_distance: float = 145.0
@export var move_speed: float = 60.0
@export var shoot_cooldown: float = 1.85
@export var telegraph_duration: float = 0.38
@export var knockback_strength: float = 55.0

const ENEMY_BULLET_SCENE: PackedScene = preload("res://scenes/enemy_bullet.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var muzzle: Marker2D = $Muzzle

var hp: float = 6.0
var state: State = State.PATROL
var spawn_pos: Vector2 = Vector2.ZERO
var patrol_dir: float = 1.0
var facing: float = 1.0
var bob_time: float = 0.0
var anim_timer: float = 0.0
var anim_frame: int = 0
var shoot_timer: float = 0.8
var telegraph_timer: float = 0.0
var hit_flash_timer: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var _aim_dir: Vector2 = Vector2.LEFT
var _shots: int = 0
var _tell_time: float = 0.38
var _strafe: float = 1.0
var _stuck_time: float = 0.0
var _spit_frames: float = 0.0
var _player: Node2D = null
var brain: FoeBrain = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	spawn_pos = global_position
	bob_time = randf() * TAU
	contact_hitbox.set_meta("contact_damage", contact_damage)
	brain = FoeBrain.new(self, sprite, "virus2")
	GameState.apply_sguvno_if_active(sprite, Vector2(0.95, 0.95))


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	brain.on_hit()
	hit_flash_timer = 0.08
	sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)
	if source_position != Vector2.ZERO:
		knockback_vel = (global_position - source_position).normalized() * knockback_strength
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
	var target_pos: Vector2 = _player.global_position + Vector2(0.0, -7.0) if player_alive else Vector2.ZERO
	var dist: float = global_position.distance_to(target_pos) if player_alive else INF

	bob_time += dt * bob_frequency
	shoot_timer = max(0.0, shoot_timer - dt)
	brain.tick(dt)

	var desired_vel: Vector2 = Vector2.ZERO

	match state:
		State.PATROL:
			if player_alive and dist <= detect_radius * brain.sight():
				state = State.ENGAGE
			else:
				if global_position.x >= spawn_pos.x + patrol_distance:
					patrol_dir = -1.0
				elif global_position.x <= spawn_pos.x - patrol_distance:
					patrol_dir = 1.0
				var target_y: float = spawn_pos.y + sin(bob_time) * bob_amplitude
				desired_vel = Vector2(patrol_dir * patrol_speed, (target_y - global_position.y) * 4.0)
				facing = patrol_dir
		State.ENGAGE:
			if not player_alive or dist > detect_radius * 1.4 * brain.sight():
				state = State.PATROL
			else:
				var to_player: Vector2 = target_pos - global_position
				if abs(to_player.x) > 2.0:
					facing = sign(to_player.x)
				var move_x: float = 0.0
				if dist > preferred_distance + 28.0:
					move_x = sign(to_player.x) * move_speed
				elif dist < preferred_distance - 36.0:
					move_x = -sign(to_player.x) * (move_speed * 0.75)
				else:
					move_x = _strafe * move_speed * 0.55
				var desired_y: float = target_pos.y - 34.0 + sin(bob_time * 1.3) * bob_amplitude
				desired_vel = Vector2(move_x, clamp((desired_y - global_position.y) * 2.5, -55.0, 55.0)) + brain.spread(34.0) * 60.0
				_stuck_time = _stuck_time + dt if is_on_wall() else max(0.0, _stuck_time - dt)
				if _stuck_time > 0.15:
					_strafe = -_strafe if _stuck_time > 1.2 else _strafe
					desired_vel.y = -move_speed
				if shoot_timer <= 0.0 and dist <= detect_radius:
					_aim_dir = to_player.normalized()
					_tell_time = telegraph_duration * (1.6 if _shots % 3 == 2 else 1.0)
					telegraph_timer = _tell_time
					brain.tell()
					state = State.TELEGRAPH
		State.TELEGRAPH:
			desired_vel = Vector2(0.0, sin(bob_time * 3.0) * 10.0)
			telegraph_timer -= dt
			brain.pose_windup(1.0 - telegraph_timer / _tell_time)
			if telegraph_timer <= 0.0:
				if player_alive:
					_aim_dir = brain.lead(muzzle.global_position, target_pos, _player, projectile_speed)
				_fire_acid_orb()
				_spit_frames = 0.18
				_strafe = 1.0 if randf() < 0.5 else -1.0
				shoot_timer = shoot_cooldown
				state = State.ENGAGE

	knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 240.0 * dt)
	velocity = (desired_vel + knockback_vel) * GameState.enemy_time_scale
	FlyerOneWay.sync(self, velocity.y > 8.0)
	move_and_slide()

	if is_on_wall() and state == State.PATROL:
		patrol_dir = -patrol_dir

	brain.face(facing)
	muzzle.position.x = 11.0 * facing

	if state != State.TELEGRAPH or GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.11:
			anim_timer = 0.0
			anim_frame = (anim_frame + 1) % 2
			if GameState.sguvno_mode:
				sprite.frame = anim_frame
		_spit_frames = max(0.0, _spit_frames - dt)
		if not GameState.sguvno_mode:
			if _spit_frames > 0.0:
				brain.pose_attack(1.0 - _spit_frames / 0.18)
			elif hit_flash_timer > 0.0:
				brain.pose_hurt()
			else:
				brain.pose_move(dt, 0.10)


func _fire_acid_orb() -> void:
	_shots += 1
	for a: float in ([-0.26, 0.0, 0.26] if _shots % 3 == 0 else [0.0]):
		var bullet := ENEMY_BULLET_SCENE.instantiate()
		bullet.global_position = muzzle.global_position
		bullet.setup(_aim_dir.rotated(a), projectile_speed, projectile_damage)
		projectile_fired.emit(bullet)
	AudioManager.play_sfx("man3_pistol" if has_meta("skin") else "virus2_spit", -5.0, 0.10, 60, true)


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
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "virus1_die", -4.0, 0.10, 45, true)

	_spawn_death_particles()
	brain.play_death(0.18)
	await get_tree().create_timer(0.18).timeout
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
	burst.amount = 16
	burst.lifetime = 0.35
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 30.0
	burst.initial_velocity_max = 80.0
	burst.gravity = Vector2(0.0, 95.0)
	burst.color = Color(0.76, 1.0, 0.16, 1.0)
	burst.scale_amount_min = 1.0
	burst.scale_amount_max = 2.0
	parent_node.add_child(burst)
	get_tree().create_timer(0.45).timeout.connect(burst.queue_free)

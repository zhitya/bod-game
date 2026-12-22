extends CharacterBody2D

## Biome 1 flying melee pathogen (Virus 1): patrols with vertical bobbing and chases the player on sight.
## Respects GameState.enemy_time_scale and difficulty HP/damage multipliers.
signal died(enemy: Node2D)

enum State { PATROL, CHASE, DEAD }

@export var max_hp: int = 3
@export var contact_damage: int = 1
@export var coin_reward: int = 5
@export var patrol_speed: float = 34.0
@export var patrol_distance: float = 56.0
@export var bob_amplitude: float = 10.0
@export var bob_frequency: float = 2.5
@export var detect_radius: float = 190.0
@export var chase_speed: float = 58.0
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
var _player: Node2D = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	spawn_pos = global_position
	bob_time = randf() * TAU
	contact_hitbox.set_meta("contact_damage", contact_damage)
	GameState.apply_sguvno_if_active(sprite, Vector2(0.85, 0.85))


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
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

	if state == State.PATROL and dist_to_player <= detect_radius:
		state = State.CHASE
	elif state == State.CHASE and (not player_alive or dist_to_player > detect_radius * 1.45):
		state = State.PATROL

	bob_time += dt * bob_frequency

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
			desired_vel = to_player * chase_speed + Vector2(0.0, sin(bob_time * 1.5) * 14.0)

	knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 260.0 * dt)
	velocity = (desired_vel + knockback_vel) * GameState.enemy_time_scale
	# Allow flying bacteria to descend back through thin one-way platforms instead of getting trapped on top.
	if GameState.enemy_time_scale > 0.0 and is_on_floor() and desired_vel.y > 2.0:
		if not test_move(global_transform.translated(Vector2(0.0, 12.0)), Vector2(0.0, 2.0)):
			global_position.y += 3.0
	move_and_slide()

	if is_on_wall() and state == State.PATROL:
		patrol_dir = -patrol_dir

	if abs(desired_vel.x) > 1.0:
		sprite.flip_h = desired_vel.x < 0.0

	var frame_time: float = 0.08 if state == State.CHASE else 0.13
	anim_timer += dt
	if anim_timer >= frame_time:
		anim_timer = 0.0
		if GameState.sguvno_mode:
			anim_frame = (anim_frame + 1) % 2
		else:
			anim_frame = (anim_frame + 1) % 4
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
	if not GameState.sguvno_mode:
		sprite.frame = 4
	await get_tree().create_timer(0.10).timeout
	if is_instance_valid(self) and not GameState.sguvno_mode:
		sprite.frame = 5
	await get_tree().create_timer(0.12).timeout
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

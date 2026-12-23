extends CharacterBody2D

## Shared metro flying insect (fly / wasp / moth). Bobs on patrol and chases in air.
## Spiders never use this script — only winged dump insects fly.
signal died(enemy: Node2D)

enum Kind { FLY, WASP, MOTH }
enum State { PATROL, CHASE, DEAD }

@export var kind: Kind = Kind.FLY
@export var max_hp: int = 4
@export var contact_damage: int = 1
@export var coin_reward: int = 10
@export var patrol_speed: float = 36.0
@export var chase_speed: float = 62.0
@export var detect_radius: float = 190.0
@export var bob_amplitude: float = 10.0
@export var knockback_strength: float = 58.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var contact_hitbox: Area2D = $ContactHitbox

var hp: float = 4.0
var state: State = State.PATROL
var spawn_pos: Vector2 = Vector2.ZERO
var patrol_dir: float = 1.0
var bob_time: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	if kind == Kind.WASP:
		max_hp = 7
		coin_reward = 14
		chase_speed = 74.0
		detect_radius = 210.0
	elif kind == Kind.MOTH:
		max_hp = 6
		coin_reward = 12
		patrol_speed = 28.0
		chase_speed = 50.0
		bob_amplitude = 16.0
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
	sprite.modulate = Color(2.3, 2.3, 2.3, 1.0)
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
	var player_alive: bool = _player != null and not bool(_player.get("is_dead"))
	bob_time += dt * 2.6
	var desired := Vector2.ZERO
	if player_alive and global_position.distance_to(_player.global_position) <= detect_radius:
		state = State.CHASE
		var target: Vector2 = _player.global_position + Vector2(0.0, -8.0)
		desired = (target - global_position).normalized() * chase_speed
		desired.y += sin(bob_time * 1.4) * 12.0
	else:
		state = State.PATROL
		if global_position.x >= spawn_pos.x + 56.0:
			patrol_dir = -1.0
		elif global_position.x <= spawn_pos.x - 56.0:
			patrol_dir = 1.0
		var target_y: float = spawn_pos.y + sin(bob_time) * bob_amplitude
		desired = Vector2(patrol_dir * patrol_speed, (target_y - global_position.y) * 4.0)
	knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 240.0 * dt)
	velocity = (desired + knockback_vel) * GameState.enemy_time_scale
	FlyerOneWay.sync(self, velocity.y > 8.0)
	move_and_slide()
	if abs(desired.x) > 1.0:
		sprite.flip_h = desired.x < 0.0
	anim_timer += dt
	if anim_timer >= 0.08:
		anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % (2 if GameState.sguvno_mode else 6)


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "insect_die", -5.0, 0.12, 45, true)
	queue_free()

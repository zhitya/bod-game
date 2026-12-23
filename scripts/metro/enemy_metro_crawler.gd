extends CharacterBody2D

## Shared metro ground insect (roach / beetle). Patrols ledges, chases on sight,
## and dies in pits. Kind is selected by export so one script covers both crawlers.
signal died(enemy: Node2D)

enum Kind { ROACH, BEETLE }
enum State { PATROL, CHASE, DEAD }

@export var kind: Kind = Kind.ROACH
@export var max_hp: int = 5
@export var contact_damage: int = 1
@export var coin_reward: int = 8
@export var gravity: float = 680.0
@export var patrol_speed: float = 42.0
@export var chase_speed: float = 78.0
@export var detect_radius: float = 170.0
@export var knockback_strength: float = 48.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 5.0
var state: State = State.PATROL
var facing: float = -1.0
var knockback_x: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	if kind == Kind.BEETLE:
		max_hp = 11
		coin_reward = 16
		patrol_speed = 28.0
		chase_speed = 52.0
		detect_radius = 190.0
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	GameState.apply_sguvno_if_active(sprite, Vector2(0.9, 0.9))


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	hit_flash_timer = 0.08
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if source_position != Vector2.ZERO:
		var push_dir: float = sign(global_position.x - source_position.x)
		knockback_x = (push_dir if push_dir != 0.0 else -facing) * knockback_strength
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
	if not is_on_floor():
		velocity.y += gravity * dt
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var player_alive: bool = _player != null and not bool(_player.get("is_dead"))
	var desired_vx: float = 0.0
	if player_alive and global_position.distance_to(_player.global_position) <= detect_radius:
		state = State.CHASE
		facing = sign(_player.global_position.x - global_position.x)
		if facing == 0.0:
			facing = 1.0
		desired_vx = facing * chase_speed
	else:
		state = State.PATROL
		if is_on_floor() and ((facing < 0.0 and not floor_left.is_colliding()) or (facing > 0.0 and not floor_right.is_colliding()) or test_move(global_transform, Vector2(facing * 10.0, 0.0))):
			facing = -facing
		desired_vx = facing * patrol_speed
	knockback_x = move_toward(knockback_x, 0.0, 220.0 * dt)
	velocity.x = (desired_vx + knockback_x) * GameState.enemy_time_scale
	EnemyStandoff.hold_before_world(self)
	move_and_slide()
	sprite.flip_h = facing < 0.0
	anim_timer += dt
	if anim_timer >= 0.10:
		anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % (2 if GameState.sguvno_mode else 6)
	if global_position.y > 380.0:
		take_damage(9999)


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "insect_die", -5.0, 0.12, 45, true)
	queue_free()

extends CharacterBody2D

## Metro combat spider: walks and ceiling-drops, never flies.
## Shoots silk globs that slow the hero and can stick as temporary web sheets.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { PATROL, CHASE, TELEGRAPH, DROP, DEAD }

@export var max_hp: int = 16
@export var contact_damage: int = 1
@export var coin_reward: int = 28
@export var gravity: float = 680.0
@export var patrol_speed: float = 34.0
@export var chase_speed: float = 58.0
@export var detect_radius: float = 220.0
@export var shoot_cooldown: float = 2.15
@export var telegraph_duration: float = 0.38
@export var drop_from_ceiling: bool = false

const WEB_SCENE: PackedScene = preload("res://scenes/metro/spider_web_shot.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var floor_left: RayCast2D = $FloorCheckLeft
@onready var floor_right: RayCast2D = $FloorCheckRight

var hp: float = 16.0
var state: State = State.PATROL
var facing: float = -1.0
var shoot_timer: float = 1.1
var telegraph_timer: float = 0.0
var knockback_x: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null
var _aim_dir: Vector2 = Vector2.LEFT


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	GameState.apply_sguvno_if_active(sprite, Vector2(1.05, 1.05))
	if drop_from_ceiling:
		state = State.DROP


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	hit_flash_timer = 0.08
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if source_position != Vector2.ZERO:
		knockback_x = sign(global_position.x - source_position.x) * 46.0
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
	shoot_timer = max(0.0, shoot_timer - dt)
	var desired_vx: float = 0.0

	if state == State.DROP:
		velocity.y += gravity * dt
		velocity.x = 0.0
		move_and_slide()
		if is_on_floor():
			state = State.PATROL
		return

	if not is_on_floor():
		velocity.y += gravity * dt

	match state:
		State.PATROL:
			if player_alive and global_position.distance_to(_player.global_position) <= detect_radius:
				state = State.CHASE
			else:
				if is_on_floor() and ((facing < 0.0 and not floor_left.is_colliding()) or (facing > 0.0 and not floor_right.is_colliding())):
					facing = -facing
				desired_vx = facing * patrol_speed
		State.CHASE:
			if not player_alive or global_position.distance_to(_player.global_position) > detect_radius * 1.35:
				state = State.PATROL
			else:
				facing = sign(_player.global_position.x - global_position.x)
				if facing == 0.0:
					facing = 1.0
				desired_vx = facing * chase_speed
				if shoot_timer <= 0.0:
					_aim_dir = (_player.global_position + Vector2(0.0, -7.0) - global_position).normalized()
					telegraph_timer = telegraph_duration
					state = State.TELEGRAPH
		State.TELEGRAPH:
			desired_vx = 0.0
			telegraph_timer -= dt
			if telegraph_timer <= 0.0:
				_fire_web()
				shoot_timer = shoot_cooldown
				state = State.CHASE

	knockback_x = move_toward(knockback_x, 0.0, 220.0 * dt)
	velocity.x = (desired_vx + knockback_x) * GameState.enemy_time_scale
	EnemyStandoff.hold_before_world(self)
	move_and_slide()
	sprite.flip_h = facing < 0.0
	anim_timer += dt
	if anim_timer >= 0.11:
		anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % (2 if GameState.sguvno_mode else 6)
	if global_position.y > 380.0:
		take_damage(9999)


func _fire_web() -> void:
	var shot := WEB_SCENE.instantiate()
	shot.global_position = global_position + Vector2(10.0 * facing, -8.0)
	if shot.has_method("setup"):
		shot.setup(_aim_dir, 150.0, 1.0)
	projectile_fired.emit(shot)
	AudioManager.play_sfx("spider_web", -4.0, 0.08, 90, true)


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "insect_die", -4.5, 0.1, 40, true)
	queue_free()

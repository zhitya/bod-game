extends StaticBody2D

## Wall-mounted tunnel spitter. Stays on masonry and lobs wet globs at the hero.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

@export var max_hp: int = 12
@export var coin_reward: int = 20
@export var detect_radius: float = 240.0
@export var shoot_cooldown: float = 1.85
@export var facing: float = -1.0

const GLOB_SCENE: PackedScene = preload("res://scenes/metro/spitter_glob.tscn")

@onready var sprite: Sprite2D = $Sprite2D

var hp: float = 12.0
var dead: bool = false
var shoot_timer: float = 0.8
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	collision_layer = 4
	collision_mask = 0
	sprite.flip_h = facing < 0.0
	GameState.apply_sguvno_if_active(sprite, Vector2(1.0, 1.0))


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if dead or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	hit_flash_timer = 0.08
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt: float = delta * GameState.enemy_time_scale
	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	shoot_timer = max(0.0, shoot_timer - dt)
	anim_timer += dt
	if anim_timer >= 0.14:
		anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % (2 if GameState.sguvno_mode else 6)
	var player_alive: bool = _player != null and not bool(_player.get("is_dead"))
	if player_alive and shoot_timer <= 0.0 and global_position.distance_to(_player.global_position) <= detect_radius:
		_fire()
		shoot_timer = shoot_cooldown


func _fire() -> void:
	var shot := GLOB_SCENE.instantiate()
	var aim: Vector2 = (_player.global_position + Vector2(0.0, -7.0) - global_position).normalized()
	shot.global_position = global_position + Vector2(10.0 * facing, -4.0)
	if shot.has_method("setup"):
		shot.setup(aim, 130.0, 1.0)
	projectile_fired.emit(shot)
	AudioManager.play_sfx("spider_web", -6.0, 0.1, 80, true)


func _die() -> void:
	dead = true
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "insect_die", -4.5, 0.1, 40, true)
	queue_free()

extends CharacterBody2D

## Endless Laboratory Enemy: Hovering Security Drone that strafes mid-air and fires twin cyan bolts.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

@export var max_hp: float = 5.0
@export var hover_speed: float = 72.0
@export var fire_interval: float = 2.1
@export var contact_damage: int = 1
@export var coin_reward: int = 20

const TEX: Texture2D = preload("res://assets/sprites/endless/enemy_lab_drone.png")
const BULLET_SCENE: PackedScene = preload("res://scenes/enemy_bullet.tscn")

var hp: float = 5.0
var is_dead: bool = false
var facing: float = -1.0
var _fire_cd: float = 1.4
var _bob_t: float = 0.0
var _anim_t: float = 0.0
var _flash_t: float = 0.0
var _sprite: Sprite2D = null
var _player: Node2D = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	hp = max_hp * GameState.get_enemy_hp_mult()
	_bob_t = randf_range(0.0, TAU)

	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 4
	add_child(_sprite)
	GameState.apply_sguvno_if_active(_sprite, Vector2(0.8, 0.8))

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18.0, 16.0)
	cs.shape = rect
	add_child(cs)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var dt: float = delta * GameState.enemy_time_scale
	_bob_t += dt * 3.0
	if _flash_t > 0.0:
		_flash_t -= delta
		_sprite.modulate = Color(2.0, 2.2, 2.5, 1.0) if _flash_t > 0.0 else Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player != null:
		var target_pos: Vector2 = _player.global_position + Vector2(0.0, -56.0)
		var to_t: Vector2 = target_pos - global_position
		facing = sign(to_t.x) if abs(to_t.x) > 4.0 else facing
		var dir: Vector2 = to_t.normalized() if to_t.length() > 75.0 else Vector2(-sign(to_t.x) * 0.3, sin(_bob_t) * 0.5)
		velocity = dir * hover_speed * GameState.enemy_time_scale
		_fire_cd -= dt
		if _fire_cd <= 0.0 and global_position.distance_to(_player.global_position) < 290.0:
			_fire_cd = fire_interval
			_shoot_bolt()
	FlyerOneWay.sync(self, velocity.y > 8.0)
	move_and_slide()
	_sprite.flip_h = facing < 0.0
	_anim_t += dt
	if _anim_t >= 0.14:
		_anim_t = 0.0
		_sprite.frame = (_sprite.frame + 1) % 4


func _shoot_bolt() -> void:
	if _player == null:
		return
	var aim: Vector2 = ((_player.global_position + Vector2(0.0, -8.0)) - global_position).normalized()
	var b := BULLET_SCENE.instantiate()
	b.global_position = global_position + aim * 10.0
	if b.has_method("setup"):
		b.setup(aim, 195.0, 1)
	b.modulate = Color(0.45, 0.96, 1.0, 1.0)
	projectile_fired.emit(b)
	AudioManager.play_sfx("enemy_spit", -6.0, 0.12, 80)


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead or amount <= 0.0:
		return
	hp -= amount * GameState.get_player_shot_damage_mult()
	_flash_t = 0.10
	if hp <= 0.0:
		is_dead = true
		AudioManager.play_sfx("enemy_die", -4.0, 0.10, 60)
		died.emit(self)
		queue_free()

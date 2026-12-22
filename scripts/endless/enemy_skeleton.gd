extends CharacterBody2D

## Endless Dungeon Enemy: Crypt Skeleton Warrior — marches toward the Hero and hurls bone shards.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

@export var max_hp: float = 6.0
@export var move_speed: float = 68.0
@export var gravity: float = 680.0
@export var contact_damage: int = 1
@export var coin_reward: int = 9

const TEX: Texture2D = preload("res://assets/sprites/endless/enemy_skeleton.png")
const BULLET_SCENE: PackedScene = preload("res://scenes/enemy_bullet.tscn")

var hp: float = 6.0
var is_dead: bool = false
var facing: float = -1.0
var _throw_cd: float = 2.4
var _anim_t: float = 0.0
var _flash_t: float = 0.0
var _sprite: Sprite2D = null
var _player: Node2D = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	hp = max_hp * GameState.get_enemy_hp_mult()

	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 4
	_sprite.position = Vector2(0.0, -12.0)
	add_child(_sprite)
	GameState.apply_sguvno_if_active(_sprite, Vector2(0.85, 0.85))

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, 22.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -11.0)
	add_child(cs)

	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 2
	hb.set_meta("contact_damage", contact_damage)
	var hcs := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(18.0, 22.0)
	hcs.shape = hrect
	hcs.position = Vector2(0.0, -11.0)
	hb.add_child(hcs)
	hb.body_entered.connect(func(b: Node2D) -> void:
		if not is_dead and b != null and b.is_in_group("player") and b.has_method("take_damage"):
			b.take_damage(contact_damage, global_position, true)
	)
	add_child(hb)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var dt: float = delta * GameState.enemy_time_scale
	if _flash_t > 0.0:
		_flash_t -= delta
		_sprite.modulate = Color(2.0, 2.0, 2.0, 1.0) if _flash_t > 0.0 else Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player != null:
		var dx: float = _player.global_position.x - global_position.x
		if abs(dx) > 6.0:
			facing = sign(dx)
		var wall_ahead: bool = test_move(global_transform, Vector2(facing * 10.0, 0.0))
		velocity.x = 0.0 if wall_ahead else facing * move_speed * GameState.enemy_time_scale
		_throw_cd -= dt
		if _throw_cd <= 0.0 and abs(dx) < 250.0 and abs(_player.global_position.y - global_position.y) < 90.0:
			_throw_cd = 2.6
			_throw_bone()
	if not is_on_floor():
		velocity.y += gravity * dt
	EnemyStandoff.hold_before_world(self)
	move_and_slide()
	_sprite.flip_h = facing < 0.0
	_anim_t += dt
	if _anim_t >= 0.16:
		_anim_t = 0.0
		_sprite.frame = (_sprite.frame + 1) % 4


func _throw_bone() -> void:
	if _player == null:
		return
	var aim: Vector2 = ((_player.global_position + Vector2(0.0, -8.0)) - (global_position + Vector2(0.0, -14.0))).normalized()
	var b := BULLET_SCENE.instantiate()
	b.global_position = global_position + Vector2(facing * 8.0, -14.0)
	if b.has_method("setup"):
		b.setup(aim, 175.0, 1)
	b.modulate = Color(0.95, 0.92, 0.82, 1.0)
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

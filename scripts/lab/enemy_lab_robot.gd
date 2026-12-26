class_name EnemyLabRobot
extends CharacterBody2D

## Guard robot of Sector 35. Its front plate shrugs off bullets. After every burst the plate drops and the vents open:
## that is the moment to shoot. From behind it is always soft.

signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { MOVE, AIM, FIRE, VENT, DEAD }

const BULLET: PackedScene = preload("res://scenes/enemy_bullet.tscn")
const PLATE_LEAK: float = 0.2
const FRAMES: int = 11

var max_hp: int = 26
var coin_reward: int = 40
var speed: float = 44.0
var detect_radius: float = 270.0
var festive_hat_offset: Vector2 = Vector2(2.0, -41.0)
var hp: float = 26.0
var state: State = State.MOVE
var facing: float = -1.0
var _t: float = 0.6
var _anim: float = 0.0
var _flash: float = 0.0
var _shots: int = 0
var _home_x: float = 0.0
var _sprite: Sprite2D = null
var _aim: Line2D = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	_home_x = global_position.x
	collision_layer = 4
	collision_mask = 1
	_sprite = LabKit.strip(self, "foe_robot", FRAMES, 0, Vector2(0.0, -23.0))
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22.0, 36.0)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position.y = -18.0
	add_child(cs)
	var touch := Area2D.new()
	touch.collision_layer = 4
	touch.collision_mask = 2
	touch.set_meta("contact_damage", 1)
	var tcs := CollisionShape2D.new()
	tcs.shape = shape
	tcs.position.y = -18.0
	touch.add_child(tcs)
	add_child(touch)
	_aim = Line2D.new()
	_aim.width = 1.0
	_aim.default_color = Color(1.0, 0.3, 0.25, 0.75)
	_aim.visible = false
	add_child(_aim)


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	var front: bool = source_position != Vector2.ZERO and signf(source_position.x - global_position.x) == facing
	if front and state != State.VENT and amount < 999:
		eff *= PLATE_LEAK
		AudioManager.play_sfx("hit_armor_ricochet", -7.0, 0.1, 60)
	else:
		_flash = 0.08
		_sprite.modulate = Color(2.2, 2.2, 2.2)
	hp -= eff
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale
	_t -= dt
	_anim += dt
	_flash -= dt
	if _flash <= 0.0:
		_sprite.modulate = Color.WHITE
	velocity.y += 680.0 * dt
	velocity.x = 0.0
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var alive: bool = p != null and not bool(p.get("is_dead"))
	var d: Vector2 = p.global_position + Vector2(0.0, -7.0) - (global_position + Vector2(0.0, -20.0)) if alive else Vector2(INF, INF)
	var sees: bool = alive and absf(d.x) < detect_radius and absf(d.y) < 90.0
	match state:
		State.MOVE:
			_sprite.frame = int(_anim * 7.0) % 4
			if sees:
				facing = 1.0 if d.x >= 0.0 else -1.0
				if absf(d.x) > 130.0:
					velocity.x = facing * speed
				if _t <= 0.0:
					_enter(State.AIM, 0.7)
			else:
				if absf(global_position.x - _home_x) > 60.0:
					facing = signf(_home_x - global_position.x)
				velocity.x = facing * speed * 0.5
			if test_move(global_transform, Vector2(facing * 6.0, 0.0)):
				velocity.x = 0.0
				if not sees:
					facing = -facing
		State.AIM:
			_sprite.frame = 4
			_aim.visible = int(_t * 16.0) % 2 == 0
			if alive:
				_aim.points = PackedVector2Array([_muzzle(), _muzzle() + (d - _muzzle() + Vector2(0.0, -20.0)).normalized() * 260.0])
			if _t <= 0.0:
				_aim.visible = false
				_shots = 3
				_enter(State.FIRE, 0.0)
		State.FIRE:
			_sprite.frame = 5 if _t > 0.07 else 6
			if _t <= 0.0:
				if _shots == 0:
					_enter(State.VENT, 1.5)
					AudioManager.play_sfx("boss2_overheat", -10.0, 0.05, 120, true)
				else:
					_shots -= 1
					_t = 0.15
					if alive:
						_shoot((p.global_position + Vector2(0.0, -7.0) - to_global(_muzzle())).normalized())
		State.VENT:
			_sprite.frame = 7
			if _t <= 0.0:
				_enter(State.MOVE, 1.1)
	velocity.x *= GameState.enemy_time_scale
	EnemyStandoff.hold_before_world(self)
	move_and_slide()
	_sprite.flip_h = facing < 0.0
	_sprite.offset.x = 4.0 * facing


func _muzzle() -> Vector2:
	return Vector2(24.0 * facing, -19.0)


func _enter(s: State, time: float) -> void:
	state = s
	_t = time


func _shoot(dir: Vector2) -> void:
	# He may have slipped behind the plate during the burst: the gun does not turn around.
	if dir.x * facing <= 0.1:
		return
	var b := BULLET.instantiate()
	b.global_position = to_global(_muzzle())
	b.setup(dir, 200.0, 1.0)
	projectile_fired.emit(b)
	AudioManager.play_sfx("sbu_rifle_shot", -7.0, 0.06, 60, true)


func _die() -> void:
	state = State.DEAD
	_aim.visible = false
	velocity = Vector2.ZERO
	set_deferred("collision_layer", 0)
	for c in get_children():
		if c is Area2D:
			c.set_deferred("monitorable", false)
	_sprite.modulate = Color.WHITE
	_sprite.frame = 9
	died.emit(self)
	AudioManager.play_sfx("cargo_destroyed", -5.0, 0.08, 60, true)
	PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -20.0), Color(1.0, 0.7, 0.3), 24)
	var tw := create_tween()
	tw.tween_interval(0.2)
	tw.tween_callback(func() -> void: _sprite.frame = 10)
	tw.tween_interval(0.6)
	tw.tween_callback(queue_free)

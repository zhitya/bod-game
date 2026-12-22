extends CharacterBody2D

## Endless Laboratory Wave-20 Boss: PATIENT ZERO (mutated hazmat bio-titan from the Intro Comic!).
## Attacks: (1) Bio-Slam Leap sending twin toxic ground waves, (2) 3-orb radial viral acid volley,
## (3) Furious Tendril Charge -> exhausted core-exposed stagger window!
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal boss_warning(text: String)

enum State { STALK, LEAP_SLAM, ACID_VOLLEY, CHARGE, STAGGER, DEAD }

@export var boss_name: String = "PATIENT ZERO"
@export var fixed_max_hp: int = 410
@export var contact_damage: int = 2
@export var coin_reward: int = 250
@export var gravity: float = 720.0
@export var arena_left_x: float = 76.0
@export var arena_right_x: float = 724.0

const TEX: Texture2D = preload("res://assets/sprites/endless/boss_lab_mutant.png")
const ORB_SCENE: PackedScene = preload("res://scenes/enemy_bullet.tscn")
const WAVE_SCENE: PackedScene = preload("res://scenes/horseman_hoof_wave.tscn")

var scaled_max_hp: float = 340.0
var hp: float = 340.0
var is_dead: bool = false
var state: State = State.STALK
var facing: float = -1.0
var _timer: float = 1.4
var _pattern: int = 0
var _flash_t: float = 0.0
var _sprite: Sprite2D = null
var _player: Node2D = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	scaled_max_hp = float(fixed_max_hp)
	hp = scaled_max_hp
	boss_name = Loc.t("boss_lab_name")

	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 4
	_sprite.position = Vector2(0.0, -42.0)
	add_child(_sprite)
	GameState.apply_sguvno_if_active(_sprite, Vector2(2.2, 2.2))

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(52.0, 74.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -37.0)
	add_child(cs)

	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 2
	hb.set_meta("contact_damage", contact_damage)
	var hcs := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(58.0, 74.0)
	hcs.shape = hrect
	hcs.position = Vector2(0.0, -37.0)
	hb.add_child(hcs)
	hb.body_entered.connect(func(b: Node2D) -> void:
		if not is_dead and b != null and b.is_in_group("player") and b.has_method("take_damage"):
			b.take_damage(contact_damage, global_position, true)
	)
	add_child(hb)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var dt: float = delta * GameState.enemy_time_scale
	if _flash_t > 0.0:
		_flash_t -= delta
		_sprite.modulate = Color(2.2, 1.4, 2.2, 1.0) if _flash_t > 0.0 else Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player != null and state != State.CHARGE:
		var dx: float = _player.global_position.x - global_position.x
		if abs(dx) > 8.0:
			facing = sign(dx)

	_timer -= dt
	match state:
		State.STALK:
			_sprite.frame = 0 if int(_timer * 5.0) % 2 == 0 else 1
			velocity.x = facing * 66.0 * GameState.enemy_time_scale
			if _timer <= 0.0:
				_pattern = (_pattern + 1) % 3
				if _pattern == 0:
					state = State.LEAP_SLAM
					_timer = 1.6
					velocity.y = -320.0
					velocity.x = facing * 170.0
					AudioManager.play_sfx("boss1_roar", -2.5, 0.06)
				elif _pattern == 1:
					state = State.ACID_VOLLEY
					_timer = 0.85
					velocity.x = 0.0
					_fire_acid_fan()
				else:
					state = State.CHARGE
					_timer = 0.95
					velocity.x = facing * 245.0 * GameState.enemy_time_scale
		State.LEAP_SLAM:
			_sprite.frame = 2
			if is_on_floor() and _timer < 1.35:
				_spawn_slam_waves()
				state = State.STALK
				_timer = 1.15
		State.ACID_VOLLEY:
			_sprite.frame = 2
			velocity.x = 0.0
			if _timer <= 0.0:
				state = State.STALK
				_timer = 1.05
		State.CHARGE:
			_sprite.frame = 2
			velocity.x = facing * 245.0 * GameState.enemy_time_scale
			if _timer <= 0.0 or global_position.x <= arena_left_x or global_position.x >= arena_right_x:
				velocity.x = 0.0
				state = State.STAGGER
				_timer = 1.55
		State.STAGGER:
			_sprite.frame = 3
			velocity.x = 0.0
			if _timer <= 0.0:
				state = State.STALK
				_timer = 1.1

	if not is_on_floor():
		velocity.y += gravity * dt
	move_and_slide()
	global_position.x = clamp(global_position.x, arena_left_x, arena_right_x)
	_sprite.flip_h = facing < 0.0


func _fire_acid_fan() -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -42.0)
	var base_aim: Vector2 = (BossAim.lead_point(origin, _player, 195.0) - origin).normalized() if _player != null else Vector2(facing, 0.0)
	for ang in [-0.28, 0.0, 0.28]:
		var b := ORB_SCENE.instantiate()
		b.global_position = global_position + Vector2(facing * 20.0, -42.0)
		if b.has_method("setup"):
			b.setup(base_aim.rotated(ang), 195.0, 1)
		b.modulate = Color(0.86, 0.36, 1.0, 1.0)
		projectile_fired.emit(b)
	AudioManager.play_sfx("boss1_spit", -3.0, 0.06)


func _spawn_slam_waves() -> void:
	for dir_x in [-1.0, 1.0]:
		var w := WAVE_SCENE.instantiate()
		w.global_position = global_position + Vector2(dir_x * 20.0, -6.0)
		if w.has_method("setup"):
			w.setup(dir_x, 200.0, 1)
		w.modulate = Color(0.82, 0.34, 1.0, 1.0)
		projectile_fired.emit(w)
	AudioManager.play_sfx("boss2_grenade_boom", -3.0, 0.05)


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead or amount <= 0.0:
		return
	var mult: float = 1.25 if state == State.STAGGER else 1.0
	hp = max(0.0, hp - amount * mult)
	_flash_t = 0.09
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		is_dead = true
		AudioManager.play_sfx("boss1_death", -1.5, 0.04)
		died.emit(self)
		queue_free()

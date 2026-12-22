extends CharacterBody2D

## Endless Dungeon Wave-20 Boss: BONE WARDEN (cursed crypt knight overlord).
## Attacks: (1) Spectral Axe Cleave Wave, (2) Heavy Leap Shield-Slam, (3) Triple Cursed Skull Barrage
## followed by an armor-open stagger recovery window!
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal boss_warning(text: String)

enum State { MARCH, AXE_WAVE, LEAP_SLAM, SKULL_VOLLEY, STAGGER, DEAD }

@export var boss_name: String = "BONE WARDEN"
@export var fixed_max_hp: int = 430
@export var contact_damage: int = 2
@export var coin_reward: int = 250
@export var gravity: float = 720.0
@export var arena_left_x: float = 76.0
@export var arena_right_x: float = 724.0

const TEX: Texture2D = preload("res://assets/sprites/endless/boss_bone_warden.png")
const ORB_SCENE: PackedScene = preload("res://scenes/enemy_bullet.tscn")
const CLEAVE_SCENE: PackedScene = preload("res://scenes/hell_sword_wave.tscn")
const SHOCK_SCENE: PackedScene = preload("res://scenes/horseman_hoof_wave.tscn")

var scaled_max_hp: float = 360.0
var hp: float = 360.0
var is_dead: bool = false
var state: State = State.MARCH
var facing: float = -1.0
var _timer: float = 1.3
var _pattern: int = 0
var _flash_t: float = 0.0
var _sprite: Sprite2D = null
var _player: Node2D = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	scaled_max_hp = float(fixed_max_hp)
	hp = scaled_max_hp
	boss_name = Loc.t("boss_dungeon_name")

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
		_sprite.modulate = Color(2.0, 2.2, 1.6, 1.0) if _flash_t > 0.0 else Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player != null:
		var dx: float = _player.global_position.x - global_position.x
		if abs(dx) > 8.0:
			facing = sign(dx)

	_timer -= dt
	match state:
		State.MARCH:
			_sprite.frame = 0 if int(_timer * 4.5) % 2 == 0 else 1
			velocity.x = facing * 62.0 * GameState.enemy_time_scale
			if _timer <= 0.0:
				_pattern = (_pattern + 1) % 3
				if _pattern == 0:
					state = State.AXE_WAVE
					_timer = 0.75
					velocity.x = 0.0
					_fire_axe_cleave()
				elif _pattern == 1:
					state = State.LEAP_SLAM
					_timer = 1.6
					velocity.y = -310.0
					velocity.x = facing * 165.0
				else:
					state = State.SKULL_VOLLEY
					_timer = 0.85
					velocity.x = 0.0
					_fire_skulls()
		State.AXE_WAVE:
			_sprite.frame = 2
			velocity.x = 0.0
			if _timer <= 0.0:
				state = State.MARCH
				_timer = 1.15
		State.LEAP_SLAM:
			_sprite.frame = 2
			if is_on_floor() and _timer < 1.35:
				for dir_x in [-1.0, 1.0]:
					var w := SHOCK_SCENE.instantiate()
					w.global_position = global_position + Vector2(dir_x * 20.0, -6.0)
					if w.has_method("setup"):
						w.setup(dir_x, 210.0, 1)
					w.modulate = Color(0.38, 0.96, 0.56, 1.0)
					projectile_fired.emit(w)
				AudioManager.play_sfx("boss2_grenade_boom", -3.0, 0.05)
				state = State.STAGGER
				_timer = 1.55
		State.SKULL_VOLLEY:
			_sprite.frame = 2
			velocity.x = 0.0
			if _timer <= 0.0:
				state = State.MARCH
				_timer = 1.1
		State.STAGGER:
			_sprite.frame = 3
			velocity.x = 0.0
			if _timer <= 0.0:
				state = State.MARCH
				_timer = 1.0

	if not is_on_floor():
		velocity.y += gravity * dt
	move_and_slide()
	global_position.x = clamp(global_position.x, arena_left_x, arena_right_x)
	_sprite.flip_h = facing < 0.0


func _fire_axe_cleave() -> void:
	var w := CLEAVE_SCENE.instantiate()
	w.global_position = global_position + Vector2(facing * 26.0, -24.0)
	if w.has_method("setup"):
		w.setup(Vector2(facing, 0.0), 235.0, 1)
	w.modulate = Color(0.42, 1.0, 0.62, 1.0)
	projectile_fired.emit(w)
	AudioManager.play_sfx("boss1_slash", -2.5, 0.06)


func _fire_skulls() -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -40.0)
	var aim: Vector2 = (BossAim.lead_point(origin, _player, 185.0) - origin).normalized() if _player != null else Vector2(facing, 0.0)
	for ang in [-0.32, 0.0, 0.32]:
		var b := ORB_SCENE.instantiate()
		b.global_position = global_position + Vector2(facing * 18.0, -40.0)
		if b.has_method("setup"):
			b.setup(aim.rotated(ang), 185.0, 1)
		b.modulate = Color(0.48, 1.0, 0.64, 1.0)
		projectile_fired.emit(b)
	AudioManager.play_sfx("boss1_spit", -3.0, 0.06)


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead or amount <= 0.0:
		return
	var mult: float = 1.3 if state == State.STAGGER else 1.0
	hp = max(0.0, hp - amount * mult)
	_flash_t = 0.09
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		is_dead = true
		AudioManager.play_sfx("boss1_death", -1.5, 0.04)
		died.emit(self)
		queue_free()

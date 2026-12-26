class_name EnemyLabArchivist
extends EnemyLabFoe

## Keeper of the library. He raises his hands, the lamps go out and he steps out of the dark behind the hero.
## His violet eyes stay visible. Between the tricks he throws books.

signal hushed

enum State { WALK, HUSH, AIM, THROW, REST }

const BLINK_DIST: float = 105.0

var state: State = State.WALK
var left_x: float = -INF
var right_x: float = INF
var _t: float = 1.2
var _anim: float = 0.0
var _turn: int = 0
var _shots: int = 0
var _eyes: PointLight2D = null


func _ready() -> void:
	max_hp = 34
	coin_reward = 70
	build("foe_archivist", 11, Vector2(16.0, 42.0), -26.0)
	_eyes = LabKit.light(self, Vector2(4.0, -38.0), Color(0.86, 0.45, 1.0), 1.1, 0.42)


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt: float = begin(delta)
	_t -= dt
	_anim += dt
	velocity.x = 0.0
	if hero_alive() and absf(player.global_position.x - global_position.x) < 300.0:
		_act()
	else:
		sprite.frame = int(_anim * 4.0) % 4
	walk(dt)
	_eyes.position.x = 5.0 * facing


func _act() -> void:
	var d: Vector2 = player.global_position - global_position
	match state:
		State.WALK:
			facing = 1.0 if d.x >= 0.0 else -1.0
			sprite.frame = int(_anim * 6.0) % 4
			if absf(d.x) > 130.0:
				velocity.x = facing * 40.0
			elif absf(d.x) < 60.0:
				velocity.x = -facing * 46.0
			if _t <= 0.0:
				_turn += 1
				if _turn % 3 == 1:
					_enter(State.HUSH, 0.8)
					AudioManager.play_sfx("boss2_warn", -8.0, 0.02)
				else:
					_enter(State.AIM, 0.5)
		State.HUSH:
			sprite.frame = 4 if _t > 0.35 else 5
			if _t <= 0.0:
				hushed.emit()
				_blink()
				_enter(State.REST, 0.9)
		State.AIM:
			sprite.frame = 6
			if _t <= 0.0:
				_shots = 3
				_enter(State.THROW, 0.0)
		State.THROW:
			sprite.frame = 7 if _t > 0.08 else 6
			if _t <= 0.0:
				if _shots == 0:
					_enter(State.REST, 0.7)
				else:
					_shots -= 1
					_t = 0.24
					var b := LabMissile.new()
					var from: Vector2 = global_position + Vector2(12.0 * facing, -32.0)
					b.launch("prop_book", 2, from, (player.global_position + Vector2(0.0, -7.0) - from).normalized() * 172.0, 5.0)
					projectile_fired.emit(b)
					AudioManager.play_sfx("man2_bat_swing", -8.0, 0.1, 60, true)
		State.REST:
			sprite.frame = 0
			if _t <= 0.0:
				_enter(State.WALK, 1.0)


func _enter(s: State, time: float) -> void:
	state = s
	_t = time


func _blink() -> void:
	PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -24.0), Color(0.35, 0.22, 0.5), 22)
	var side: float = -signf(float(player.get("facing")))
	for dir: float in [side, -side]:
		var x: float = player.global_position.x + dir * BLINK_DIST
		if x > left_x and x < right_x:
			global_position.x = x
			break
	facing = 1.0 if player.global_position.x >= global_position.x else -1.0
	PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -24.0), Color(0.6, 0.35, 0.85), 22)


func on_death() -> void:
	AudioManager.play_sfx("enemy_die", -3.0, 0.06, 40, true)
	_eyes.queue_free()
	sprite.frame = 9
	var tw := create_tween()
	tw.tween_interval(0.2)
	tw.tween_callback(func() -> void: sprite.frame = 10)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)

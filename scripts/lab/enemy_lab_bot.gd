class_name EnemyLabBot
extends EnemyLabFoe

## A cleaning robot that no longer cleans. Red lamp, half a second of beeping, then a ram; after it he lies dazed.

enum State { ROLL, ALERT, DASH, STUN }

var state: State = State.ROLL
var _t: float = 0.5
var _anim: float = 0.0


func _ready() -> void:
	max_hp = 10
	coin_reward = 18
	build("foe_bot", 7, Vector2(20.0, 13.0), -10.0)


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt: float = begin(delta)
	_t -= dt
	_anim += dt
	velocity.x = 0.0
	if hero_alive():
		var d: Vector2 = player.global_position - global_position
		match state:
			State.ROLL:
				sprite.frame = int(_anim * 8.0) % 4
				if absf(d.x) < 320.0:
					facing = 1.0 if d.x >= 0.0 else -1.0
					velocity.x = facing * 56.0
					if _t <= 0.0 and absf(d.x) < 120.0 and absf(d.y) < 40.0:
						_enter(State.ALERT, 0.55)
						AudioManager.play_sfx("code_bad", -9.0, 0.05, 80, true)
			State.ALERT:
				sprite.frame = 4 if int(_t * 14.0) % 2 == 0 else 0
				if _t <= 0.0:
					_enter(State.DASH, 0.62)
			State.DASH:
				sprite.frame = 5
				velocity.x = facing * 215.0
				if _t <= 0.0 or is_on_wall():
					_enter(State.STUN, 1.1)
			State.STUN:
				sprite.frame = 6
				if _t <= 0.0:
					_enter(State.ROLL, 0.4)
	walk(dt)


func _enter(s: State, time: float) -> void:
	state = s
	_t = time


func on_death() -> void:
	AudioManager.play_sfx("cargo_destroyed", -9.0, 0.12, 40, true)
	PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -8.0), Color(1.0, 0.7, 0.3), 14)
	queue_free()

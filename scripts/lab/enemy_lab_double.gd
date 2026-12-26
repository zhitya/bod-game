class_name EnemyLabDouble
extends EnemyLabFoe

## The hero's own reflection. It mirrors his steps and jumps around a violet axis and answers his shots:
## shoot, then leave the line of fire.

const REPLY_SEC: float = 0.42
const GAP_SEC: float = 0.75
const IDLE_SHOT_SEC: float = 2.6
const BULLET: PackedScene = preload("res://scenes/enemy_bullet.tscn")

var axis_x: float = 0.0
var left_x: float = -INF
var right_x: float = INF
var _reply: float = -1.0
var _gap: float = 0.0
var _idle: float = IDLE_SHOT_SEC
var _source: Sprite2D = null


func _ready() -> void:
	max_hp = 40
	coin_reward = 90
	build("prop_book", 2, Vector2(12.0, 16.0), -8.0, false)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func _physics_process(delta: float) -> void:
	if dead:
		return
	var dt: float = begin(delta)
	if not hero_alive():
		return
	if _source == null:
		_source = player.get_node("Sprite2D")
		player.connect("shot_fired", _on_hero_shot)
	sprite.texture = _source.texture
	sprite.hframes = _source.hframes
	sprite.vframes = _source.vframes
	sprite.frame = _source.frame
	sprite.position = _source.position
	sprite.flip_h = not _source.flip_h
	var inside: bool = player.global_position.x > left_x and player.global_position.x < right_x
	visible = inside
	if not inside:
		return
	# Both sides of the mirror are symmetric, so the reflection never needs its own path.
	global_position = Vector2(2.0 * axis_x - player.global_position.x, player.global_position.y)
	facing = 1.0 if player.global_position.x > global_position.x else -1.0
	_gap -= dt
	_idle -= dt
	if _idle <= 0.0 and _reply < 0.0:
		_on_hero_shot(null)
	if _reply >= 0.0:
		_reply -= dt
		sprite.self_modulate = Color(1.9, 0.9, 2.2) if int(_reply * 20.0) % 2 == 0 else Color(0.8, 0.5, 1.0)
		if _reply < 0.0:
			_shoot()
	else:
		sprite.self_modulate = Color(0.72, 0.62, 1.0, 0.9)


func _on_hero_shot(_b: Variant = null) -> void:
	if dead or not visible or _reply >= 0.0 or _gap > 0.0:
		return
	_reply = REPLY_SEC


## The line is fixed at the moment of the shot and always horizontal: a jump or a step on a ledge is enough.
func _shoot() -> void:
	_gap = GAP_SEC
	_idle = IDLE_SHOT_SEC
	var b := BULLET.instantiate()
	b.global_position = global_position + Vector2(12.0 * facing, -8.0)
	b.setup(Vector2(facing, 0.0), 215.0, 1.0)
	projectile_fired.emit(b)
	AudioManager.play_sfx("sbu_rifle_shot", -7.0, 0.1, 60, true)


func on_death() -> void:
	AudioManager.play_sfx("web_cut", 0.0, 0.03)
	PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -8.0), Color(0.8, 0.7, 1.0), 34)
	queue_free()

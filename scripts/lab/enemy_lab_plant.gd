class_name EnemyLabPlant
extends StaticBody2D

## Rooted plants of Sector 34. A snapper opens its maw before it bites; a mortar swells before it lobs three seeds.

signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { IDLE, OPEN, SNAP, REST, DEAD }

const REACH: float = 44.0
const FRAMES: int = 11

var mortar: bool = false
var max_hp: int = 16
var coin_reward: int = 26
var detect_radius: float = 230.0
var festive_hat_offset: Vector2 = Vector2(4.0, -42.0)
var hp: float = 16.0
var state: State = State.IDLE
var facing: float = -1.0
var _t: float = 0.0
var _anim: float = 0.0
var _flash: float = 0.0
var _bitten: bool = false
var _sprite: Sprite2D = null


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	collision_layer = 4
	collision_mask = 0
	var tall: float = 52.0 if mortar else 56.0
	_sprite = LabKit.strip(self, "foe_mortar" if mortar else "foe_snapper", FRAMES, 0, Vector2(0.0, -tall * 0.5 + 4.0))
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26.0, 38.0) if mortar else Vector2(24.0, 40.0)
	cs.shape = r
	cs.position.y = -r.size.y * 0.5
	add_child(cs)


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	hp -= float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	_flash = 0.08
	_sprite.modulate = Color(2.2, 2.2, 2.2)
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale
	_flash -= dt
	if _flash <= 0.0:
		_sprite.modulate = Color.WHITE
	_t -= dt
	_anim += dt
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var alive: bool = p != null and not bool(p.get("is_dead"))
	var d: Vector2 = p.global_position - global_position if alive else Vector2(INF, INF)
	match state:
		State.IDLE:
			_sprite.frame = int(_anim * 5.0) % 4
			if not alive:
				return
			facing = 1.0 if d.x >= 0.0 else -1.0
			_sprite.flip_h = facing < 0.0
			var near: bool = d.length() < detect_radius if mortar else absf(d.x) < REACH and d.y > -52.0 and d.y < 12.0
			if near and _t <= 0.0:
				_enter(State.OPEN, 0.62 if mortar else 0.46)
		State.OPEN:
			_sprite.frame = 4 if _t > 0.24 else 5
			if _t <= 0.0:
				_enter(State.SNAP, 0.26)
				_bitten = false
				if mortar and alive:
					_lob(p.global_position)
				else:
					AudioManager.play_sfx("man1_lunge", -5.0, 0.1, 80, true)
		State.SNAP:
			_sprite.frame = 6 if _t > 0.13 else 7
			if not mortar and not _bitten and alive and d.x * facing > -8.0 and d.x * facing < REACH and d.y > -40.0 and d.y < 12.0:
				_bitten = true
				p.call("take_damage", 1.0, global_position, false)
			if _t <= 0.0:
				_enter(State.REST, 1.7 if mortar else 0.9)
		State.REST:
			_sprite.frame = int(_anim * 5.0) % 4
			if _t <= 0.0:
				_enter(State.IDLE, 0.0)


func _enter(s: State, time: float) -> void:
	state = s
	_t = time


## The first seed lands where the hero stands, the other two bracket him.
func _lob(target: Vector2) -> void:
	for off: float in [0.0, -46.0, 46.0]:
		var seed_shot := LabSeed.new()
		var from: Vector2 = global_position + Vector2(5.0 * facing, -42.0)
		seed_shot.launch(from, target + Vector2(off, 0.0), 0.95)
		projectile_fired.emit(seed_shot)
	AudioManager.play_sfx("boss1_spit", -9.0, 0.1, 80, true)


func _die() -> void:
	state = State.DEAD
	set_deferred("collision_layer", 0)
	_sprite.modulate = Color.WHITE
	_sprite.frame = 9
	died.emit(self)
	AudioManager.play_sfx("insect_die", -4.0, 0.1, 40, true)
	PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -20.0), Color(0.45, 0.8, 0.35), 20)
	var tw := create_tween()
	tw.tween_interval(0.16)
	tw.tween_callback(func() -> void: _sprite.frame = 10)
	tw.tween_interval(0.4)
	tw.tween_callback(queue_free)

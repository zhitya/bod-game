extends Node2D

## Biome 1 late hazard: a rooted bush that whips two thorny branches along the ground.
## Rhythm: calm, branches pulled up, whip, long rest. Only the whip hurts, so the way past is during the calm and the rest.
## Position marks the root on the floor. A shot into the bulb makes it curl up and start the calm again.

@export var calm_sec: float = 1.5
@export var rest_sec: float = 1.3
@export var phase_offset: float = 0.0

const TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_thorn_lasher.png")
const WIND_SEC: float = 0.7
const LASH_SEC: float = 0.45
const REACH: float = 70.0
const HEIGHT: float = 44.0

enum State { CALM, WIND, LASH, REST }

var state: State = State.CALM
var _t: float = 0.0
var _anim: float = 0.0
var _sprite: Sprite2D = null


func _ready() -> void:
	_t = calm_sec + phase_offset
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 8
	_sprite.position.y = -37.0
	add_child(_sprite)
	var bulb := ShootNode.new()
	bulb.collision_layer = 4
	bulb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 10.0
	cs.shape = c
	cs.position.y = -15.0
	bulb.add_child(cs)
	add_child(bulb)
	bulb.shot.connect(_on_shot)


func _on_shot(_n: ShootNode, _from: Vector2) -> void:
	if state == State.WIND:
		_enter(State.REST, rest_sec)
		PuzzlePiece.burst(self, global_position + Vector2(0.0, -18.0), Color(0.6, 0.85, 0.4), 10)
		AudioManager.play_sfx("vine_cut", -7.0, 0.1)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_t -= dt
	_anim += dt
	match state:
		State.CALM:
			_sprite.frame = int(_anim * 4.0) % 3
			if _t <= 0.0:
				_enter(State.WIND, WIND_SEC)
				if _near(260.0):
					AudioManager.play_sfx("vine_cut", -11.0, 0.05)
		State.WIND:
			_sprite.frame = 3 if _t > WIND_SEC * 0.5 else 4
			_sprite.position.x = sin(_t * 50.0)
			if _t <= 0.0:
				_sprite.position.x = 0.0
				_enter(State.LASH, LASH_SEC)
				if _near(260.0):
					AudioManager.play_sfx("boss1_slash", -7.0, 0.08)
		State.LASH:
			_sprite.frame = 5 if _t > LASH_SEC - 0.1 else 6
			_whip()
			if _t <= 0.0:
				_enter(State.REST, rest_sec)
		State.REST:
			_sprite.frame = 7
			if _t <= 0.0:
				_enter(State.CALM, calm_sec)


func _enter(s: State, time: float) -> void:
	state = s
	_t = time


func _near(dist: float) -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p != null and p.global_position.distance_to(global_position) < dist


func _whip() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null or bool(p.get("is_dead")):
		return
	var d: Vector2 = p.global_position - global_position
	if absf(d.x) < REACH and d.y > -HEIGHT and d.y < 10.0:
		p.call("take_damage", 1.0, global_position, true)

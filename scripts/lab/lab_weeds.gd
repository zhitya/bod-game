class_name LabWeeds
extends Node2D

## Tumbleweeds roll through the dry house. Jump over them or shoot them apart.

const SPEED: float = 118.0

var from_x: float = 0.0
var to_x: float = 0.0
var every: float = 2.8
var _t: float = 0.8
var _live: Array[ShootNode] = []


func setup(p_from: float, p_to: float, p_every: float) -> void:
	from_x = p_from
	to_x = p_to
	every = p_every


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	var dt: float = delta * GameState.enemy_time_scale
	if p.global_position.x > to_x and p.global_position.x < from_x - 60.0:
		_t -= dt
		if _t <= 0.0:
			_t = every
			_spawn()
	for w: ShootNode in _live.duplicate():
		var age: float = float(w.get_meta("age")) + dt
		w.set_meta("age", age)
		w.position.x -= SPEED * dt
		w.position.y = -10.0 - absf(sin(age * 4.2)) * 15.0
		w.strip.frame = int(age * 12.0) % 4
		if absf(p.global_position.x - w.global_position.x) < 11.0 and absf(p.global_position.y - 7.0 - w.global_position.y) < 14.0 and not bool(p.get("is_dead")):
			p.call("take_damage", 1.0, w.global_position, false)
			_pop(w)
		elif w.position.x < to_x:
			_pop(w)


func _spawn() -> void:
	var w := ShootNode.new()
	w.collision_layer = 4
	w.collision_mask = 0
	w.strip = LabKit.strip(w, "prop_weed", 4, 0, Vector2.ZERO)
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 10.0
	cs.shape = c
	w.add_child(cs)
	w.set_meta("age", 0.0)
	w.position = Vector2(from_x, -10.0)
	w.shot.connect(func(n: ShootNode, _from: Vector2) -> void: _pop.call_deferred(n))
	add_child(w)
	_live.append(w)


func _pop(w: ShootNode) -> void:
	if not w in _live:
		return
	_live.erase(w)
	PuzzlePiece.burst(self, w.global_position, Color(0.82, 0.64, 0.38), 12)
	AudioManager.play_sfx("web_cut", -10.0, 0.1)
	w.queue_free()

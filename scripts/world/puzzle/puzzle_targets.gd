class_name PuzzleTargets
extends PuzzlePiece

## Optional moving-target gallery. [E] at the bell starts a round; it never blocks the way.
## Rounds can be repeated until the reward is won.

const SPECS: Dictionary = {
	"queen": {"prop": "target_queen", "frames": 4, "hit": Vector2(26, 20), "time": 15.0, "edge": 5, "core": 12, "core_r": 5.0},
	"drone": {"prop": "target_drone", "frames": 4, "hit": Vector2(34, 16), "time": 16.0, "edge": 8, "core": 15, "core_r": 5.5},
	"cart": {"prop": "target_cart", "frames": 2, "hit": Vector2(52, 28), "time": 14.0, "edge": 10, "core": 25, "core_r": 6.0},
	"disc": {"prop": "target_disc", "frames": 2, "hit": Vector2(26, 26), "time": 16.0, "edge": 10, "core": 25, "core_r": 5.0},
}
const CIVIL_PENALTY: int = 5

var kind: String = "queen"
var need: int = 50
var score: int = 0
var _spec: Dictionary = {}
var _center: Vector2 = Vector2.ZERO
var _span: float = 120.0
var _left: float = 0.0
var _t: float = 0.0
var _lock: float = 0.0
var _targets: Array[ShootNode] = []
var _bell: PuzzleSwitch = null
var _label: Label = null


func setup(def: Dictionary) -> void:
	kind = def["kind"]
	need = int(def["need"])
	_center = def["center"]
	_span = float(def.get("span", 120.0))
	_spec = SPECS[kind]
	_bell = PuzzleSwitch.new()
	_bell.prompt_key = "pz_start_round"
	add_child(_bell)
	_bell.global_position = def["bell"]
	add_strip(_bell, "hook", 2, 0, Vector2(0.0, -20.0))
	var post := Polygon2D.new()
	post.polygon = PackedVector2Array([Vector2(-1, -14), Vector2(1, -14), Vector2(1, 0), Vector2(-1, 0)])
	post.color = Color(0.20, 0.24, 0.28)
	_bell.add_child(post)
	_bell.used.connect(func(_i: int) -> void: _start())
	_label = make_label(self, Vector2.ZERO, 160.0, Color(1.0, 0.9, 0.5))
	_label.visible = false


func _start() -> void:
	score = 0
	_t = 0.0
	_left = float(_spec["time"])
	_bell.live = false
	_label.visible = true
	AudioManager.play_sfx("lever_clunk", -3.0, 0.03)
	for i in (2 if kind == "disc" else 1):
		var n := ShootNode.make(self, _spec["prop"], _spec["frames"], i if kind == "disc" else 0, _center, _spec["hit"])
		n.z_index = 1 - i
		n.shot.connect(_on_shot)
		_targets.append(n)


func _physics_process(delta: float) -> void:
	if _targets.is_empty():
		return
	_t += delta
	_lock = maxf(0.0, _lock - delta)
	_left -= delta
	for i in _targets.size():
		var n := _targets[i]
		n.global_position = _center + _path(i)
		if kind != "disc":
			n.strip.frame = int(_t * 10.0) % int(_spec["frames"])
		n.modulate = Color(1.8, 1.8, 1.6) if _lock > 0.0 else Color.WHITE
	_label.global_position = _targets[0].global_position + Vector2(-80.0, -34.0)
	_label.text = "%d / %d   %d" % [score, need, ceili(_left)]
	if score >= need:
		_close()
		finish()
	elif _left <= 0.0:
		_close()
		_bell.live = true
		failed.emit()


func _path(i: int) -> Vector2:
	match kind:
		"queen":
			return Vector2(sin(_t * 1.25) * _span, sin(_t * 3.1) * 26.0)
		"drone":
			return Vector2(sin(_t * 1.1) * _span, sin(_t * 2.2) * 12.0)
		"cart":
			# Two passes per round, there and back.
			return Vector2(lerpf(-_span, _span, pingpong(_t / 7.0, 1.0)), 0.0)
		_:
			var a: float = sin(_t * (1.5 if i == 0 else 2.1) + i) * 0.95
			return Vector2(sin(a), cos(a)) * _span - Vector2(0.0, _span)


func _on_shot(n: ShootNode, from: Vector2) -> void:
	if _lock > 0.0 or _targets.is_empty():
		return
	# One score per 0.12 s, so shotguns and miniguns do not finish the round in one burst.
	_lock = 0.12
	var d: Vector2 = from - n.global_position
	var gain: int = int(_spec["edge"])
	if kind == "cart":
		if d.y < -8.0 and absf(d.x) < 9.0:
			gain = int(_spec["core"])
	elif absf(d.y) <= float(_spec["core_r"]):
		gain = int(_spec["core"])
	if kind == "drone" and d.x > 9.0 and d.y > -4.0 and d.y < 3.0:
		gain = -CIVIL_PENALTY
	score = maxi(0, score + gain)
	AudioManager.play_sfx("hit_crit" if gain > int(_spec["edge"]) else "enemy_hit", -6.0, 0.05)
	burst(self, from, Color(1.0, 0.85, 0.4) if gain > 0 else Color(1.0, 0.3, 0.3), 6)


func _close() -> void:
	for n in _targets:
		n.queue_free()
	_targets.clear()
	_label.visible = false

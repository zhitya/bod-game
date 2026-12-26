class_name LabBooks
extends Node2D

## Loose shelf. It rattles when the hero walks under it, then drops three books.

const WARN_SEC: float = 0.6
const FALL: float = 460.0

var height: float = 0.0
var _t: float = 0.0
var _armed: bool = false
var _books: Array[Dictionary] = []
var _row: Array[Sprite2D] = []


func setup(p_height: float) -> void:
	height = p_height
	for i in 3:
		_row.append(LabKit.strip(self, "prop_book", 2, 1, Vector2(-16.0 + 16.0 * i, -height)))


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	var dt: float = delta * GameState.enemy_time_scale
	var d: Vector2 = p.global_position - global_position
	_t -= dt
	for i in 3:
		_row[i].visible = _armed or _t <= 0.0
		_row[i].position.x = -16.0 + 16.0 * i + (sin(_t * 70.0 + i) * 1.6 if _armed else 0.0)
	if not _armed and _t <= 0.0 and absf(d.x) < 34.0 and d.y > -height + 20.0:
		_armed = true
		_t = WARN_SEC
		AudioManager.play_sfx("lever_clunk", -9.0, 0.1)
	elif _armed and _t <= 0.0:
		_armed = false
		_t = 3.2
		for i in 3:
			var s := LabKit.strip(self, "prop_book", 2, 0, _row[i].position)
			_books.append({"s": s, "v": -20.0 * i})
	for b in _books.duplicate():
		var s: Sprite2D = b["s"]
		b["v"] += FALL * dt
		s.position.y += b["v"] * dt
		s.frame = int(s.position.y / 12.0) & 1
		var hit: Vector2 = p.global_position + Vector2(0.0, -7.0) - s.global_position
		if absf(hit.x) < 11.0 and absf(hit.y) < 11.0:
			p.call("take_damage", 1.0, s.global_position, false)
			_drop(b)
		elif s.position.y > -4.0:
			_drop(b)


func _drop(b: Dictionary) -> void:
	_books.erase(b)
	var s: Sprite2D = b["s"]
	PuzzlePiece.burst(self, s.global_position, Color(0.9, 0.84, 0.7), 7)
	AudioManager.play_sfx("cargo_drop", -14.0, 0.15, 60)
	s.queue_free()

class_name PuzzleOrbs
extends PuzzlePiece

## Light riddle: shoot every glowing capsule, lamp or beacon.
## mode "any": any order. "timed": all within `time` seconds of the first. "echo": repeat the order they flash in.

const ASLEEP: int = 0
const LIT: int = 1
const DONE: int = 2

var mode: String = "any"
var time_limit: float = 4.0
var orbs: Array[ShootNode] = []
var order: Array[int] = []
var _hit: Array[int] = []
var _clock: float = 0.0
var _show_t: float = 0.0


func setup(def: Dictionary) -> void:
	mode = str(def.get("mode", "any"))
	time_limit = float(def.get("time", 4.0))
	for at: Vector2 in def["pts"]:
		var o := ShootNode.make(self, "orb", 9, style * 3 + LIT, at, Vector2(15.0, 16.0))
		o.shot.connect(_on_shot)
		order.append(orbs.size())
		orbs.append(o)
	if mode == "echo":
		order.shuffle()


func _process(delta: float) -> void:
	if done:
		return
	if mode == "timed" and not _hit.is_empty():
		_clock -= delta
		if _clock <= 0.0:
			_reset()
			AudioManager.play_sfx("cargo_drop", -8.0, 0.05)
	_show_t += delta
	for i in orbs.size():
		var o := orbs[i]
		if i in _hit:
			o.strip.frame = style * 3 + DONE
			continue
		if mode == "echo" and _hit.is_empty():
			# Flash one capsule after another, then pause before the pattern repeats.
			var step: int = int(_show_t / 0.55) % (orbs.size() + 2)
			o.strip.frame = style * 3 + (LIT if step < orbs.size() and order[step] == i else ASLEEP)
		else:
			o.strip.frame = style * 3 + LIT
			o.strip.modulate = Color.WHITE * (1.0 + 0.18 * sin(_show_t * 5.0 + i))


func _on_shot(o: ShootNode, _from: Vector2) -> void:
	var i: int = orbs.find(o)
	if done or i in _hit:
		return
	if mode == "echo" and order[_hit.size()] != i:
		_reset()
		burst(self, o.global_position, Color(1.0, 0.4, 0.3), 8)
		AudioManager.play_sfx("cargo_drop", -4.0, 0.05)
		failed.emit()
		return
	if _hit.is_empty():
		_clock = time_limit
	_hit.append(i)
	burst(self, o.global_position, Color(0.6, 1.0, 0.6), 8)
	AudioManager.play_sfx("lever_clunk", -5.0, 0.05)
	if _hit.size() == orbs.size():
		for q in orbs:
			q.strip.frame = style * 3 + DONE
			q.strip.modulate = Color.WHITE
			q.mute()
		finish()


func _reset() -> void:
	_hit.clear()
	_show_t = 0.0

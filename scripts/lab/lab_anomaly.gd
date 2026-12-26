class_name LabAnomaly
extends PuzzlePiece

## Living room that changes behind the hero's back. One of its things turns wrong once he has seen it and looked away.
## Touching the wrong one gives a digit; touching an honest one only wastes time.

const SEEN_DIST: float = 150.0
const BACK_DIST: float = 34.0

var digit: int = 0
var _things: Array[PuzzleSwitch] = []
var _odd: int = 0
var _state: int = 0
var _label: Label = null


func setup(def: Dictionary) -> void:
	digit = randi_range(1, 9)
	var items: Array = def["items"]
	_odd = randi() % items.size()
	for i in items.size():
		var s := PuzzleSwitch.new()
		s.index = i
		s.prompt_key = "lab_touch"
		s.prompt_offset = Vector2(0.0, -58.0)
		add_child(s)
		s.position = Vector2(items[i][1], def["floor"])
		s.strip = LabKit.strip(s, "prop_home", 12, int(items[i][0]) * 2, Vector2(0.0, -58.0))
		s.strip.z_index = -1
		s.set_meta("base", int(items[i][0]) * 2)
		s.used.connect(_on_used)
		_things.append(s)
	_label = make_label(self, Vector2.ZERO, 120.0, Color(0.86, 0.62, 1.0))
	_label.add_theme_font_size_override("font_size", 14)
	_label.visible = false


func _physics_process(_delta: float) -> void:
	if done or _state == 2:
		return
	var p := hero()
	if p == null:
		return
	var d: float = _things[_odd].global_position.x - p.global_position.x
	var looking: bool = signf(d) == signf(float(p.get("facing")))
	if _state == 0 and looking and absf(d) < SEEN_DIST:
		_state = 1
	elif _state == 1 and not looking and absf(d) > BACK_DIST:
		_state = 2
		_things[_odd].strip.frame = int(_things[_odd].get_meta("base")) + 1
		AudioManager.play_sfx("dialog_blip_ally", -8.0, 0.02)


func _on_used(i: int) -> void:
	if done:
		return
	if i != _odd or _state != 2:
		AudioManager.play_sfx("cargo_drop", -6.0, 0.05)
		failed.emit()
		return
	for s in _things:
		s.live = false
	_label.text = str(digit)
	_label.visible = true
	_label.position = _things[i].position + Vector2(-60.0, -96.0)
	burst(self, _things[i].global_position + Vector2(0.0, -58.0), Color(0.8, 0.5, 1.0), 18)
	AudioManager.play_sfx("code_ok", -2.0, 0.03)
	finish()

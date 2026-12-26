class_name LabValves
extends PuzzlePiece

## Pressure riddle: the dials show low, middle and high pressure. Close the valves from the highest to the lowest.
## A wrong valve blows steam into the hero's face and opens the others again.

signal blown(at: Vector2)

var _valves: Array[PuzzleSwitch] = []
var _level: Array[int] = []
var _next: int = 2


func setup(def: Dictionary) -> void:
	var pts: Array = def["pts"]
	_level.assign(range(pts.size()))
	_level.shuffle()
	# An already sorted row would solve itself by walking along it.
	while _level[0] == pts.size() - 1:
		_level.shuffle()
	_next = pts.size() - 1
	for i in pts.size():
		var v := PuzzleSwitch.new()
		v.index = i
		v.prompt_key = "lab_close_valve"
		v.prompt_offset = Vector2(0.0, -60.0)
		add_child(v)
		v.position = pts[i]
		v.strip = LabKit.strip(v, "prop_gauge", 4, _level[i], Vector2(0.0, -23.0))
		v.used.connect(_on_used)
		_valves.append(v)


func _on_used(i: int) -> void:
	if done:
		return
	var v := _valves[i]
	if _level[i] == _next:
		v.live = false
		v.strip.frame = 3
		AudioManager.play_sfx("lever_clunk", -1.0, 0.03)
		_next -= 1
		if _next < 0:
			finish()
		return
	_next = _valves.size() - 1
	for j in _valves.size():
		_valves[j].live = true
		_valves[j].strip.frame = _level[j]
	AudioManager.play_sfx("jetpack_empty", 0.0, 0.04)
	burst(self, v.global_position + Vector2(0.0, -26.0), Color(0.92, 0.95, 0.96), 34)
	hero().call("take_damage", 1.0, v.global_position, false)
	blown.emit(v.global_position)
	failed.emit()

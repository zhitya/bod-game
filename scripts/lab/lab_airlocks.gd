class_name LabAirlocks
extends PuzzlePiece

## Chain of airlocks. Each console opens its own door and seals the one behind the hero.

const COOLDOWN: float = 0.6

var doors: Array[LabDoor] = []
var _busy: float = 0.0


func setup(def: Dictionary) -> void:
	doors.assign(def["doors"])
	var consoles: Array = def["consoles"]
	for i in consoles.size():
		var s := PuzzleSwitch.new()
		s.index = i
		s.prompt_key = "lab_airlock"
		add_child(s)
		s.position = consoles[i]
		s.strip = add_strip(s, "console", 3, 0, Vector2(0.0, -17.0))
		s.used.connect(_on_used)


func _process(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)


## A console always leads forward: pressing it again changes nothing, so nobody can lock himself in.
func _on_used(i: int) -> void:
	if _busy > 0.0:
		return
	_busy = COOLDOWN
	AudioManager.play_sfx("code_ok", -5.0, 0.03)
	for k in doors.size():
		doors[k].set_open(k == i)
	if i == doors.size() - 1:
		finish()

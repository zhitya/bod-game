class_name LabKeypad
extends PuzzlePiece

## Three answer consoles. They wake up when all digits are found; the right code keeps the order of the rooms.

var _switches: Array[PuzzleSwitch] = []
var _code: String = ""


func setup(def: Dictionary) -> void:
	for at: Vector2 in def["pts"]:
		var s := PuzzleSwitch.new()
		s.live = false
		s.prompt_offset = Vector2(0.0, -56.0)
		add_child(s)
		s.position = at
		s.strip = add_strip(s, "console", 3, 0, Vector2(0.0, -17.0))
		var l := make_label(s, Vector2(0.0, -47.0), 60.0, Color(1.0, 0.86, 0.4))
		l.text = "***"
		l.add_theme_font_size_override("font_size", 10)
		s.set_meta("label", l)
		s.used.connect(_on_used)
		_switches.append(s)


## The false codes swap two digits, so a hero who remembers only the digits still has to remember the rooms.
func wake(digits: Array[int]) -> void:
	_code = "%d%d%d" % digits
	var options: Array[String] = [_code]
	for order: Array in [[1, 0, 2], [0, 2, 1], [2, 1, 0], [1, 2, 0]]:
		var c: String = "%d%d%d" % [digits[order[0]], digits[order[1]], digits[order[2]]]
		if options.size() < 3 and not c in options:
			options.append(c)
	while options.size() < 3:
		options.append(str(int(_code) % 889 + 111 * options.size() % 100))
	options.shuffle()
	for i in 3:
		_switches[i].index = int(options[i])
		_switches[i].live = true
		_switches[i].strip.frame = 2
		(_switches[i].get_meta("label") as Label).text = options[i]
	AudioManager.play_sfx("code_ok", -3.0, 0.03)


func _on_used(value: int) -> void:
	if done:
		return
	if value == int(_code):
		for s in _switches:
			s.live = false
			s.strip.frame = 1
		finish()
	else:
		AudioManager.play_sfx("code_bad", -3.0, 0.03)
		failed.emit()

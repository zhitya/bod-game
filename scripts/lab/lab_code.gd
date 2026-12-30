class_name LabCode
extends PuzzlePiece

## Code riddle: two terminals tell how many people there were and how many survived.
## The answer button is the difference; the buttons sleep until both terminals are read.

## Canon, so these are not random: 43 on shift (log31_a), 18 survived, 18 + 100 children = 118 (log34_c, log36_c).
const WAS: int = 43
const ALIVE: int = 18

var _read: Dictionary = {}
var _buttons: Array[PuzzleSwitch] = []
var _answer: int = 0


func setup(def: Dictionary) -> void:
	_answer = WAS - ALIVE
	var facts: Array = [["lab_code_was", WAS], ["lab_code_alive", ALIVE]]
	for i in 2:
		var t := PuzzleSwitch.new()
		t.prompt_key = "lab_read"
		add_child(t)
		t.position = (def["terminals"] as Array)[i]
		t.strip = add_strip(t, "console", 3, 0, Vector2(0.0, -17.0))
		var note := make_label(t, Vector2(0.0, -52.0), 150.0, Color(0.6, 1.0, 0.9))
		t.used.connect(func(_i: int) -> void:
			t.strip.frame = 1
			t.live = false
			note.text = Loc.tf(facts[i][0], [facts[i][1]])
			_read[i] = true
			AudioManager.play_sfx("lever_clunk", -5.0, 0.05))
	# Wrong answers are the sum and a slip in tens, not random noise.
	var options: Array[int] = [_answer, WAS + ALIVE, _answer + (10 if randf() < 0.5 else -10)]
	options.shuffle()
	for i in 3:
		var b := PuzzleSwitch.new()
		b.index = options[i]
		b.prompt_offset = Vector2(0.0, -56.0)
		add_child(b)
		b.position = (def["buttons"] as Array)[i]
		b.strip = add_strip(b, "console", 3, 2, Vector2(0.0, -17.0))
		var l := make_label(b, Vector2(0.0, -47.0), 60.0, Color(1.0, 0.86, 0.4))
		l.text = str(options[i])
		l.add_theme_font_size_override("font_size", 10)
		b.used.connect(_on_button)
		_buttons.append(b)


func _on_button(value: int) -> void:
	if done:
		return
	if _read.size() == 2 and value == _answer:
		for b in _buttons:
			b.live = false
			b.strip.frame = 1
		AudioManager.play_sfx("lever_clunk", -1.0, 0.03)
		finish()
	else:
		AudioManager.play_sfx("cargo_drop", -2.0, 0.05)
		failed.emit()

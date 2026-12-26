class_name LabRecords
extends PuzzlePiece

## Three registers on the top shelves. The door opens when all of them have been taken.

var _left: int = 0


func setup(def: Dictionary) -> void:
	var pts: Array = def["pts"]
	_left = pts.size()
	for at: Vector2 in pts:
		var s := PuzzleSwitch.new()
		s.prompt_key = "lab_take_book"
		add_child(s)
		s.position = at
		s.strip = LabKit.strip(s, "prop_book", 2, 1, Vector2(0.0, -8.0))
		var glow := LabKit.light(s, Vector2(0.0, -8.0), Color(1.0, 0.8, 0.45), 0.8, 0.5)
		s.used.connect(func(_i: int) -> void:
			s.live = false
			s.strip.visible = false
			glow.queue_free()
			_left -= 1
			burst(self, s.global_position + Vector2(0.0, -8.0), Color(1.0, 0.85, 0.5), 12)
			AudioManager.play_sfx("code_ok", -4.0, 0.03)
			if _left == 0:
				finish())

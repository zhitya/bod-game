class_name LabFormula
extends PuzzlePiece

## Timed energy riddle: the board shows a formula, water needs the blue block and rust the red one.
## Lifting a block starts the countdown; a wrong block or an empty clock resets both.

const LIMIT: float = 14.0

var _want_blue: bool = true
var _blocks: Array[HeavyCargo] = []
var _plate_at: Vector2 = Vector2.ZERO
var _plate: Sprite2D = null
var _board: Label = null
var _left: float = 0.0


func setup(def: Dictionary) -> void:
	_plate_at = def["plate"]
	_plate = add_strip(self, "plate", 8, 6, Vector2.ZERO)
	_plate.position = _plate_at + Vector2(0.0, -5.0)
	var back := Polygon2D.new()
	var b: Vector2 = def["board"]
	back.polygon = PackedVector2Array([b + Vector2(-46, -14), b + Vector2(46, -14), b + Vector2(46, 14), b + Vector2(-46, 14)])
	back.color = Color(0.03, 0.10, 0.12)
	add_child(back)
	_board = make_label(self, b + Vector2(0.0, -9.0), 92.0, Color(0.5, 1.0, 0.9))
	_board.add_theme_font_size_override("font_size", 11)
	for i in 2:
		var c := HeavyCargo.make(self, HeavyCargo.Kind.ENERGY_RED + i, (def["blocks"] as Array)[i])
		c.lifted.connect(func() -> void:
			if _left <= 0.0:
				_left = LIMIT)
		_blocks.append(c)
	_roll()


func _roll() -> void:
	_want_blue = randi() % 2 == 0
	_left = 0.0


func _physics_process(delta: float) -> void:
	if done:
		return
	_board.text = "%s  %s" % ["H2O" if _want_blue else "Fe2O3", str(ceili(_left)) if _left > 0.0 else ""]
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_reset()
			return
	for i in 2:
		var d: Vector2 = _blocks[i].global_position - _plate_at
		if _blocks[i].resting() and absf(d.x) <= 17.0 and absf(d.y) <= 6.0:
			if (i == 1) == _want_blue:
				_blocks[i].locked = true
				_plate.frame = 7
				_board.text = "OK"
				finish()
			else:
				_reset()
			return


func _reset() -> void:
	for c in _blocks:
		c.drop_to_ground(true)
		c.go_home()
	_roll()
	AudioManager.play_sfx("cargo_drop", -2.0, 0.05)
	failed.emit()

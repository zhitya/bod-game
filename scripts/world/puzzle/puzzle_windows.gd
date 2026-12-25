class_name PuzzleWindows
extends PuzzlePiece

## Cover riddle: glass, boards and concrete. Only the glass pane lets a shot through; shoot the relay behind it.

var _glass: int = 0
var _open: bool = false
var _panes: Array[ShootNode] = []


func setup(def: Dictionary) -> void:
	var looks: Array[int] = [0, 1, 2]
	looks.shuffle()
	var pts: Array = def["pts"]
	for i in 3:
		var w := ShootNode.make(self, "window", 5, looks[i], pts[i], Vector2(18.0, 28.0))
		w.shot.connect(_on_shot)
		_panes.append(w)
		if looks[i] == 0:
			_glass = i


func _on_shot(w: ShootNode, from: Vector2) -> void:
	if done:
		return
	if _panes.find(w) != _glass:
		burst(self, from, Color(0.8, 0.7, 0.5), 4)
		AudioManager.play_sfx("enemy_hit", -8.0, 0.1, 60)
		return
	if not _open:
		_open = true
		w.strip.frame = 3
		burst(self, w.global_position, Color(0.7, 0.95, 1.0), 16)
		AudioManager.play_sfx("shield_block", -5.0, 0.1)
		return
	w.strip.frame = 4
	w.mute()
	AudioManager.play_sfx("lever_clunk", -2.0, 0.04)
	finish()

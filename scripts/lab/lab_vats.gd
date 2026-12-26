class_name LabVats
extends PuzzlePiece

## Clone vats. Each one fills up and releases a clone until its switch is thrown.

signal clone_ready(at: Vector2)

const FILL_SEC: float = 9.0
const PER_VAT: int = 3

## Asked before every birth, so the hall never floods.
var may_spawn: Callable = func() -> bool: return true
var awake: bool = false
var _vats: Array[Dictionary] = []


func setup(def: Dictionary) -> void:
	var pts: Array = def["pts"]
	for i in pts.size():
		var strip := LabKit.strip(self, "prop_vat", 3, 0, (pts[i] as Vector2) + Vector2(0.0, -52.0))
		strip.z_index = -1
		var bar := ColorRect.new()
		bar.position = (pts[i] as Vector2) + Vector2(-18.0, -110.0)
		bar.size = Vector2(0.0, 3.0)
		bar.color = Color(0.82, 0.50, 1.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		var s := PuzzleSwitch.new()
		s.index = i
		s.prompt_key = "lab_cut_power"
		add_child(s)
		s.position = (def["switches"] as Array)[i]
		s.strip = add_strip(s, "breaker", 6, 2, Vector2(0.0, -15.0))
		s.used.connect(_stop)
		_vats.append({"at": pts[i], "strip": strip, "bar": bar, "switch": s, "fill": FILL_SEC * 0.3 * i, "born": 0, "on": true})


func _physics_process(delta: float) -> void:
	if done or not awake:
		return
	for v in _vats:
		if not v["on"] or v["born"] >= PER_VAT:
			continue
		v["fill"] = minf(FILL_SEC, v["fill"] + delta * GameState.enemy_time_scale)
		(v["bar"] as ColorRect).size.x = roundf(36.0 * v["fill"] / FILL_SEC)
		if v["fill"] >= FILL_SEC and may_spawn.call():
			v["fill"] = 0.0
			v["born"] += 1
			AudioManager.play_sfx("gate_open", -8.0, 0.06)
			var strip: Sprite2D = v["strip"]
			strip.frame = 2
			get_tree().create_timer(1.1).timeout.connect(func() -> void:
				if v["on"]:
					strip.frame = 0)
			clone_ready.emit(v["at"])


func _stop(i: int) -> void:
	var v: Dictionary = _vats[i]
	if not v["on"]:
		return
	v["on"] = false
	(v["strip"] as Sprite2D).frame = 1
	(v["bar"] as ColorRect).size.x = 0.0
	(v["switch"] as PuzzleSwitch).live = false
	(v["switch"] as PuzzleSwitch).strip.frame = 3
	AudioManager.play_sfx("lever_clunk", -1.0, 0.03)
	if _vats.all(func(q: Dictionary) -> bool: return not q["on"]):
		finish()

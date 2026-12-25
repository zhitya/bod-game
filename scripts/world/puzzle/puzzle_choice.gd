class_name PuzzleChoice
extends PuzzlePiece

## Choice riddles with one right answer.
## "cipher": the lamp shows three signs; only the true one burns long, the false ones flicker. Press the switch with that sign.
## "hatch": the quiet hatch holds the way out, the noisy one (many sparks, trembling) hides an ambush.

const LONG_SHOW: float = 1.15
const SHORT_SHOW: float = 0.28

var cipher: bool = true
var truth: int = 0
var switches: Array[PuzzleSwitch] = []
var _lamp: Sprite2D = null
var _t: float = 0.0


func setup(def: Dictionary) -> void:
	cipher = def["t"] == "cipher"
	var pts: Array = def["pts"]
	truth = randi() % pts.size()
	if cipher:
		_lamp = add_strip(self, "cipher_lamp", 4, 3, Vector2.ZERO)
		_lamp.global_position = (def["lamp"] as Vector2) + Vector2(0.0, -17.0)
	for i in pts.size():
		var s := PuzzleSwitch.new()
		s.index = i
		s.prompt_key = "prompt_use"
		s.prompt_offset = Vector2(0.0, -40.0)
		add_child(s)
		s.global_position = pts[i]
		if cipher:
			s.strip = add_strip(s, "cipher_switch", 9, i * 3, Vector2(0.0, -13.0))
		else:
			s.strip = add_strip(s, "hatch", 6, mini(style, 1) * 3, Vector2(0.0, -13.0))
			_add_sparks(s, i != truth)
		s.used.connect(_on_used)
		switches.append(s)


func _add_sparks(s: Node2D, noisy: bool) -> void:
	var p := CPUParticles2D.new()
	p.name = "Sparks"
	p.amount = 16 if noisy else 3
	p.lifetime = 1.1
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 9.0
	p.gravity = Vector2(0.0, -22.0)
	p.initial_velocity_max = 14.0
	p.color = Color(1.0, 0.86, 0.45, 0.9)
	p.position.y = -14.0
	s.add_child(p)


func _process(delta: float) -> void:
	if done:
		return
	_t += delta
	if cipher:
		var cycle: float = LONG_SHOW + SHORT_SHOW * 2.0 + 0.45
		var t: float = fmod(_t, cycle)
		for i in 3:
			var span: float = LONG_SHOW if i == truth else SHORT_SHOW
			if t < span:
				_lamp.frame = i if t < span - 0.09 else 3
				return
			t -= span
		_lamp.frame = 3
	else:
		for s in switches:
			if s.live and s.index != truth:
				s.strip.position.x = roundf(sin(_t * 31.0) * 0.9)


func _on_used(i: int) -> void:
	if done:
		return
	var s := switches[i]
	if i == truth:
		for q in switches:
			q.live = false
			if q.has_node("Sparks"):
				(q.get_node("Sparks") as CPUParticles2D).emitting = false
		s.strip.frame += 1
		if _lamp != null:
			_lamp.frame = truth
		AudioManager.play_sfx("lever_clunk", -2.0, 0.04)
		finish()
		return
	AudioManager.play_sfx("cargo_drop", -1.0, 0.05)
	burst(self, s.global_position + Vector2(0.0, -14.0), Color(1.0, 0.35, 0.25))
	s.strip.frame = s.strip.frame - s.strip.frame % 3 + 2
	s.live = false
	failed.emit()
	if cipher:
		# A wrong press scrambles the code; the switch works again shortly.
		var tw := create_tween()
		tw.tween_interval(1.6)
		tw.tween_callback(func() -> void:
			s.strip.frame = i * 3
			s.live = true
			truth = (truth + 1 + randi() % 2) % 3
			_t = 0.0)

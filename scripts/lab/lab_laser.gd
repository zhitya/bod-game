class_name LabLaser
extends Node2D

## Vertical security beam. Timed beams blink before they light up; a sensor beam stays on until its cabinet covers it.

signal tripped

const HALF_WIDTH: float = 5.0
const WARN_SEC: float = 0.45

var top: float = 0.0
var on_sec: float = 0.0
var off_sec: float = 0.0
var phase: float = 0.0
var live: bool = true
var _beam: Line2D = null
var _emitter: Sprite2D = null
var _t: float = 0.0


## off = 0 keeps the beam on all the time.
func setup(p_top: float, p_on: float = 0.0, p_off: float = 0.0, p_phase: float = 0.0) -> void:
	top = p_top - position.y
	on_sec = p_on
	off_sec = p_off
	phase = p_phase
	_emitter = LabKit.strip(self, "prop_emitter", 2, 1, Vector2(0.0, top + 6.0))
	_beam = Line2D.new()
	_beam.width = 2.0
	_beam.points = PackedVector2Array([Vector2(0.0, top + 11.0), Vector2.ZERO])
	_beam.z_index = 3
	add_child(_beam)


func beam_on() -> bool:
	return live and (off_sec <= 0.0 or fmod(_t + phase, on_sec + off_sec) < on_sec)


func shut_down() -> void:
	live = false
	_beam.visible = false
	_emitter.frame = 0


func _physics_process(delta: float) -> void:
	if not live:
		return
	_t += delta * GameState.enemy_time_scale
	var burning: bool = beam_on()
	var k: float = fmod(_t + phase, on_sec + off_sec) if off_sec > 0.0 else 0.0
	var warn: bool = not burning and k > on_sec + off_sec - WARN_SEC
	_beam.visible = burning or (warn and int(_t * 20.0) % 2 == 0)
	_beam.default_color = Color(1.0, 0.25, 0.3, 0.9) if burning else Color(1.0, 0.5, 0.5, 0.25)
	_emitter.frame = 1 if burning or warn else 0
	if not burning:
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null or bool(p.get("is_dead")):
		return
	var d: Vector2 = p.global_position - global_position
	if absf(d.x) < HALF_WIDTH and d.y > top and d.y < 8.0 and float(p.get("invuln_timer")) <= 0.0:
		p.call("take_damage", 1.0, global_position, false)
		AudioManager.play_sfx("code_bad", -4.0, 0.03)
		tripped.emit()

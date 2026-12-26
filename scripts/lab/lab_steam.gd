class_name LabSteam
extends Node2D

## Steam jet on a schedule. A thin hiss warns first, then the full jet scalds. up = -1 blows up, 1 blows down.

const WARN_SEC: float = 0.55
const HALF_WIDTH: float = 11.0

var reach: float = 90.0
var up: float = -1.0
var on_sec: float = 1.1
var off_sec: float = 1.7
var phase: float = 0.0
var live: bool = true
var _puff: CPUParticles2D = null
var _nozzle: Sprite2D = null
var _t: float = 0.0
var _was: bool = false


## off = 0 keeps the jet open until something closes it.
func setup(p_reach: float, p_up: float, p_on: float, p_off: float, p_phase: float) -> void:
	reach = p_reach
	up = p_up
	on_sec = p_on
	off_sec = p_off
	phase = p_phase
	_nozzle = LabKit.strip(self, "prop_nozzle", 2, 0, Vector2(0.0, 6.0 * up))
	_nozzle.flip_v = up > 0.0
	_puff = CPUParticles2D.new()
	_puff.amount = clampi(int(reach * 0.5), 24, 130)
	_puff.lifetime = 0.42
	_puff.direction = Vector2(0.0, up)
	_puff.gravity = Vector2.ZERO
	_puff.scale_amount_max = 6.0
	_puff.position.y = 10.0 * up
	_puff.z_index = 4
	_puff.emitting = false
	add_child(_puff)


func shut_down() -> void:
	live = false
	_puff.emitting = false
	_nozzle.frame = 0


func jet_on() -> bool:
	return live and (off_sec <= 0.0 or fmod(_t + phase, on_sec + off_sec) < on_sec)


func _physics_process(delta: float) -> void:
	if not live:
		return
	_t += delta * GameState.enemy_time_scale
	var full: bool = jet_on()
	var warn: bool = not full and fmod(_t + phase, on_sec + off_sec) > on_sec + off_sec - WARN_SEC
	_puff.emitting = full or warn
	_nozzle.frame = 1 if full or warn else 0
	var speed: float = reach / _puff.lifetime * (1.0 if full else 0.3)
	_puff.initial_velocity_min = speed * 0.7
	_puff.initial_velocity_max = speed
	_puff.spread = 6.0 if full else 3.0
	_puff.scale_amount_min = 3.0 if full else 1.0
	_puff.color = Color(0.90, 0.93, 0.95, 0.55 if full else 0.35)
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	var d: Vector2 = p.global_position - global_position
	if full and not _was and absf(d.x) < 320.0:
		AudioManager.play_sfx("jetpack_empty", -14.0, 0.08, 120)
	_was = full
	var along: float = d.y * up
	if full and absf(d.x) < HALF_WIDTH and along > -6.0 and along < reach and not bool(p.get("is_dead")):
		p.call("take_damage", 1.0, global_position, false)

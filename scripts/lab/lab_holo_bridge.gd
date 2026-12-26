class_name LabHoloBridge
extends StaticBody2D

## Platform made of light. It blinks before it goes out; a pale outline always marks the place.

const SIZE := Vector2(70.0, 9.0)
const WARN_SEC: float = 0.7

var on_sec: float = 2.6
var off_sec: float = 1.5
var phase: float = 0.0
var _t: float = 0.0
var _strip: Sprite2D = null
var _shape: CollisionShape2D = null


func setup(p_on: float, p_off: float, p_phase: float) -> void:
	on_sec = p_on
	off_sec = p_off
	phase = p_phase
	collision_layer = 1
	collision_mask = 0
	_strip = LabKit.strip(self, "prop_holobridge", 2, 0, Vector2(0.0, 1.5))
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = SIZE
	_shape.shape = r
	_shape.one_way_collision = true
	add_child(_shape)


func is_solid() -> bool:
	return fmod(_t + phase, on_sec + off_sec) < on_sec


func _physics_process(delta: float) -> void:
	_t += delta * GameState.enemy_time_scale
	var k: float = fmod(_t + phase, on_sec + off_sec)
	var solid: bool = k < on_sec
	var warn: bool = solid and k > on_sec - WARN_SEC
	_strip.frame = 0 if solid and not (warn and int(k * 14.0) % 2 == 0) else 1
	if _shape.disabled == solid:
		_shape.disabled = not solid

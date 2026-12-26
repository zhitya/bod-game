class_name LabClaw
extends Node2D

## Manipulator that carries a crate along the ceiling rail. The crate is a moving platform.

const CRATE := Vector2(60.0, 18.0)

var from_x: float = 0.0
var to_x: float = 0.0
var period: float = 5.0
var phase: float = 0.0
var _crate: AnimatableBody2D = null
var _cable: Line2D = null
var _claw: Sprite2D = null
var _rail_y: float = 0.0
var _t: float = 0.0


func setup(p_from: float, p_to: float, crate_y: float, rail_y: float, p_period: float, p_phase: float) -> void:
	from_x = p_from
	to_x = p_to
	period = p_period
	phase = p_phase
	_rail_y = rail_y
	_cable = Line2D.new()
	_cable.width = 3.0
	_cable.default_color = Color(0.20, 0.24, 0.28)
	_cable.z_index = -1
	add_child(_cable)
	_crate = AnimatableBody2D.new()
	_crate.collision_layer = 1
	_crate.collision_mask = 0
	_crate.sync_to_physics = false
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = CRATE
	cs.shape = r
	cs.one_way_collision = true
	_crate.add_child(cs)
	_crate.position = Vector2(from_x, crate_y)
	add_child(_crate)
	LabKit.strip(_crate, "prop_crate", 1, 0, Vector2.ZERO)
	_claw = LabKit.strip(_crate, "prop_claw", 2, 1, Vector2(0.0, -22.0))
	_claw.z_index = -1


func _physics_process(delta: float) -> void:
	_t += delta * GameState.enemy_time_scale
	var k: float = 0.5 - 0.5 * cos(TAU * (_t / period + phase))
	_crate.position.x = lerpf(from_x, to_x, k)
	_cable.points = PackedVector2Array([Vector2(_crate.position.x, _rail_y), _crate.position + Vector2(0.0, -40.0)])

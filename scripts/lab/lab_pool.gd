class_name LabPool
extends Area2D

## Solvent on the floor. It burns once and returns the hero to the last dry spot.

var level: Node = null
var _width: float = 0.0
var _surface: Line2D = null
var _t: float = 0.0
var _dry: Vector2 = Vector2.ZERO


func setup(p_level: Node, width: float) -> void:
	level = p_level
	_width = width
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width - 8.0, 8.0)
	cs.shape = r
	cs.position.y = -4.0
	add_child(cs)
	var body := ColorRect.new()
	body.position = Vector2(-width * 0.5, -9.0)
	body.size = Vector2(width, 24.0)
	body.color = Color(0.36, 0.86, 0.42, 0.72)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.z_index = 2
	add_child(body)
	_surface = Line2D.new()
	_surface.width = 2.0
	_surface.default_color = Color(0.82, 1.0, 0.72)
	_surface.z_index = 3
	add_child(_surface)
	var bubbles := CPUParticles2D.new()
	bubbles.amount = int(width / 14.0)
	bubbles.lifetime = 1.2
	bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bubbles.emission_rect_extents = Vector2(width * 0.5 - 6.0, 2.0)
	bubbles.gravity = Vector2(0.0, -30.0)
	bubbles.scale_amount_max = 3.0
	bubbles.color = Color(0.72, 1.0, 0.66, 0.7)
	bubbles.position.y = -8.0
	add_child(bubbles)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	var pts := PackedVector2Array()
	for i in int(_width / 16.0) + 1:
		pts.append(Vector2(-_width * 0.5 + 16.0 * i, -9.0 + roundf(sin(_t * 2.4 + i * 0.9) * 1.2)))
	_surface.points = pts


## The player's own safe spot may be a moving crate or the pool floor, so the pool remembers the last dry bank itself.
func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if p != null and p.is_on_floor() and absf(p.global_position.x - global_position.x) > _width * 0.5 + 14.0:
		_dry = p.global_position


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and _dry != Vector2.ZERO:
		body.set("last_safe_position", _dry)
	level.call_deferred("trigger_pit_fall", body, true)

class_name LabPool
extends Node2D

## Solvent or coolant on the floor. Every touch costs a lot of HP and throws the hero back to the last dry bank,
## so nobody can run across: no dash, invulnerability frame or landing trick lets him through.

const DAMAGE: float = 2.0
const DEPTH: float = 7.0

var _width: float = 0.0
var _surface: Line2D = null
var _t: float = 0.0
var _dry: Vector2 = Vector2.ZERO


## p_dry is the bank used before the hero has touched any floor in this level.
func setup(width: float, p_dry: Vector2, color: Color = Color(0.36, 0.86, 0.42, 0.72)) -> void:
	_width = width
	_dry = p_dry
	var body := ColorRect.new()
	body.position = Vector2(-width * 0.5, -9.0)
	body.size = Vector2(width, 24.0)
	body.color = color
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.z_index = 2
	add_child(body)
	_surface = Line2D.new()
	_surface.width = 2.0
	_surface.default_color = color.lightened(0.6)
	_surface.z_index = 3
	add_child(_surface)
	var bubbles := CPUParticles2D.new()
	bubbles.amount = int(width / 14.0)
	bubbles.lifetime = 1.2
	bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bubbles.emission_rect_extents = Vector2(width * 0.5 - 6.0, 2.0)
	bubbles.gravity = Vector2(0.0, -30.0)
	bubbles.scale_amount_max = 3.0
	bubbles.color = color.lightened(0.4)
	bubbles.position.y = -8.0
	add_child(bubbles)


func _process(delta: float) -> void:
	_t += delta
	var pts := PackedVector2Array()
	for i in int(_width / 16.0) + 1:
		pts.append(Vector2(-_width * 0.5 + 16.0 * i, -9.0 + roundf(sin(_t * 2.4 + i * 0.9) * 1.2)))
	_surface.points = pts


## The player's own safe spot may be a moving crate or the pool floor, so the pool remembers the last dry bank itself.
func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if p == null or bool(p.get("is_dead")):
		return
	var d: Vector2 = p.global_position - global_position
	if p.is_on_floor() and absf(d.x) > _width * 0.5 + 14.0:
		_dry = p.global_position
	elif absf(d.x) < _width * 0.5 - 3.0 and d.y > -DEPTH:
		_burn(p)


func _burn(p: CharacterBody2D) -> void:
	PuzzlePiece.burst(get_parent(), p.global_position + Vector2(0.0, -6.0), Color(0.72, 1.0, 0.66), 18)
	AudioManager.play_sfx("slime_step", -1.0, 0.08)
	p.set("invuln_timer", 0.0)
	p.call("take_damage", DAMAGE, Vector2.ZERO, false)
	if not bool(p.get("is_dead")):
		p.call("respawn_at", _dry)

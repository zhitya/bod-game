class_name LabDoor
extends StaticBody2D

## Sliding laboratory door. required = number of register_unlock() calls that open it.

var required: int = 1
var is_open: bool = false
var _strip: Sprite2D = null
var _shape: CollisionShape2D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_strip = PuzzlePiece.add_strip(self, "lab_gate", 2, 0, Vector2(0.0, -48.0))
	_strip.z_index = 1
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16.0, 96.0)
	_shape.shape = r
	_shape.position.y = -48.0
	add_child(_shape)


func register_unlock() -> void:
	required -= 1
	if required <= 0:
		set_open(true)


func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_shape.set_deferred("disabled", open)
	_strip.frame = 1 if open else 0
	AudioManager.play_sfx("gate_open", -4.0, 0.03)
	create_tween().tween_property(_strip, "position:y", -128.0 if open else -48.0, 0.3)

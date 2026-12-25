extends StaticBody2D

## Sliding pressure door. activate() toggles it: an open door drops shut, a shut one lifts.
## Position marks the BOTTOM-CENTER of the doorway.

@export var height_tiles: int = 7
@export var starts_open: bool = false

const TEX: Texture2D = preload("res://assets/sprites/world/world_gate_b2.png")

var is_open: bool = false
var _visual: Node2D = null
var _shape: CollisionShape2D = null


func _ready() -> void:
	collision_mask = 0
	is_open = starts_open
	_visual = Node2D.new()
	add_child(_visual)
	for i in range(height_tiles):
		var sp := Sprite2D.new()
		sp.texture = TEX
		sp.position = Vector2(0.0, -8.0 - float(i) * 16.0)
		_visual.add_child(sp)
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, float(height_tiles) * 16.0)
	_shape.shape = rect
	_shape.position = Vector2(0.0, -rect.size.y * 0.5)
	add_child(_shape)
	collision_layer = 0 if is_open else 1
	_visual.modulate.a = 0.0 if is_open else 1.0


func activate() -> void:
	is_open = not is_open
	collision_layer = 0 if is_open else 1
	AudioManager.play_sfx("gate_open", -2.0, 0.05)
	var tw := create_tween()
	tw.tween_property(_visual, "modulate:a", 0.0 if is_open else 1.0, 0.35)

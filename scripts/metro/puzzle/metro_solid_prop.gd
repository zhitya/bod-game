extends StaticBody2D

## Solid scenery block with one tiled texture: rubble plugs and hanging ceiling columns.
## Position marks the TOP-LEFT corner. end_texture caps the bottom edge (broken column end).

@export var texture: Texture2D
@export var end_texture: Texture2D
@export var size_px: Vector2 = Vector2(28.0, 96.0)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var sp := Sprite2D.new()
	sp.texture = texture
	sp.centered = false
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sp.region_enabled = true
	sp.region_rect = Rect2(Vector2.ZERO, size_px)
	add_child(sp)
	if end_texture != null:
		var cap := Sprite2D.new()
		cap.texture = end_texture
		cap.centered = false
		cap.position = Vector2(0.0, size_px.y)
		add_child(cap)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size_px + (Vector2(0.0, 8.0) if end_texture != null else Vector2.ZERO)
	cs.shape = rect
	cs.position = rect.size * 0.5
	add_child(cs)

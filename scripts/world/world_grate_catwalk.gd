extends StaticBody2D

## Steel grate walkway. Only the hero stands on it: bullets of both sides fly through the mesh,
## so it opens a real upper route for shooting down. One-way: jump up through, S + Space to drop.
## Position marks the TOP-LEFT walking edge.

@export var width_px: int = 256

const TEX: Texture2D = preload("res://assets/sprites/world/world_grate.png")


func _ready() -> void:
	collision_layer = 64  # Layer 7 "Grates": scanned by the hero body only.
	collision_mask = 0
	z_index = -1
	var sp := Sprite2D.new()
	sp.texture = TEX
	sp.centered = false
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sp.region_enabled = true
	sp.region_rect = Rect2(0.0, 0.0, float(width_px), 16.0)
	add_child(sp)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(float(width_px), 6.0)
	cs.shape = rect
	cs.position = Vector2(float(width_px) * 0.5, 3.0)
	cs.one_way_collision = true
	add_child(cs)

extends StaticBody2D

## Waist-high armor plate bolted to a catwalk. Solid cover for both sides; hop over it.
## Position marks the BOTTOM-CENTER.

const TEX: Texture2D = preload("res://assets/sprites/world/world_steel_shield.png")


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var sp := Sprite2D.new()
	sp.texture = TEX
	sp.position = Vector2(0.0, -12.0)
	add_child(sp)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10.0, 24.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -12.0)
	add_child(cs)

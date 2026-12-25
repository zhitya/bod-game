extends Area2D

## Modular climbable Ladder supporting 4 biome-themed visual styles:
## 0 = Wood (B1), 1 = Braided Vine (B1), 2 = Rusted Steel Fire-Escape (B2), 3 = Industrial Caged (B2).
## Position marks the BOTTOM-CENTER of the ladder on the lower floor; height grows upward!

@export var height_tiles: int = 5
@export var style_id: int = 0

const TEX_WOOD: Texture2D = preload("res://assets/sprites/world/world_ladder_wood.png")
const TEX_VINE: Texture2D = preload("res://assets/sprites/world/world_ladder_vine.png")
const TEX_STEEL: Texture2D = preload("res://assets/sprites/world/world_ladder_steel.png")
const TEX_CAGE: Texture2D = preload("res://assets/sprites/world/world_ladder_cage.png")


func _ready() -> void:
	add_to_group("ladders")
	collision_layer = 0
	collision_mask = 2  # Detect Player body
	z_index = -1

	var tex: Texture2D = TEX_WOOD
	match style_id:
		1: tex = TEX_VINE
		2: tex = TEX_STEEL
		3: tex = TEX_CAGE

	var tiles: int = max(2, height_tiles)
	var h_px: float = float(tiles) * 16.0
	for i in range(tiles):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.position = Vector2(0.0, -8.0 - float(i) * 16.0)
		add_child(sp)

	# Climbable Area2D extending 8px above the top rung so players can climb down from the upper floor!
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, h_px + 10.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -h_px * 0.5 - 3.0)
	add_child(cs)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player") and body.has_method("register_ladder"):
		body.register_ladder(self)


func _on_body_exited(body: Node2D) -> void:
	if body != null and body.is_in_group("player") and body.has_method("unregister_ladder"):
		body.unregister_ladder(self)

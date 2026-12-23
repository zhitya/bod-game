extends Area2D

## Flooded tunnel stretch. Slows the hero in water. Separate from slime blockage.
@export var width_px: float = 280.0
@export var height_px: float = 28.0

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_metro_flood.png")


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	var tiles: int = max(1, int(ceil(width_px / 64.0)))
	for i in range(tiles):
		var sp := Sprite2D.new()
		sp.texture = TEX
		sp.centered = false
		sp.position = Vector2(-width_px * 0.5 + float(i) * 64.0, -height_px)
		add_child(sp)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width_px, height_px)
	cs.shape = rect
	cs.position = Vector2(0.0, -height_px * 0.5)
	add_child(cs)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("enter_water"):
		body.enter_water()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("exit_water"):
		body.exit_water()

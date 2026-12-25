extends Node2D

## Intact metro wagon used as dressing and walkable cover.
## Roof is one-way so the hero can stand on top or shelter in the cabin.

const CAR_TEX: Texture2D = preload("res://assets/sprites/metro/world_metro_car.png")


func _ready() -> void:
	z_index = -1
	var sp := Sprite2D.new()
	sp.texture = CAR_TEX
	sp.position = Vector2(0.0, -24.0)
	add_child(sp)

	var roof := StaticBody2D.new()
	roof.collision_layer = 1
	roof.add_to_group("crawl_roof")
	roof.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(120.0, 5.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -42.0)
	cs.one_way_collision = true
	roof.add_child(cs)
	add_child(roof)

	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.add_to_group("crawl_ignore")
	floor_body.collision_mask = 0
	var fcs := CollisionShape2D.new()
	var frect := RectangleShape2D.new()
	frect.size = Vector2(112.0, 4.0)
	fcs.shape = frect
	fcs.position = Vector2(0.0, -6.0)
	floor_body.add_child(fcs)
	add_child(floor_body)

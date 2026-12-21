extends Node2D

## Creative Extra #1: Rusted Zaporizhzhia Tatra T3 Tram Wreck.
## Features a hollow walkable cabin (blocking overhead city drips via a solid ceiling/roof platform)
## AND a jumpable one-way roof platform for high-ground flanking against SBU/Soldiers.

const TRAM_TEX: Texture2D = preload("res://assets/sprites/world/world_city_tram.png")


func _ready() -> void:
	z_index = -1
	var sp := Sprite2D.new()
	sp.texture = TRAM_TEX
	sp.position = Vector2(0.0, -22.0)
	add_child(sp)

	# One-way roof collision (Layer 1 World) so player can walk inside cabin OR jump onto the tram roof
	# and overhead city drips splash safely onto the roof instead of hitting the hero inside!
	var roof := StaticBody2D.new()
	roof.collision_layer = 1
	roof.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(88.0, 5.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -31.0)
	cs.one_way_collision = true
	roof.add_child(cs)
	add_child(roof)

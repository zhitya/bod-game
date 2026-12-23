extends Area2D

## Floor hole that releases dump fauna when the hero walks over it.
@export var spawn_kind: String = "roach"

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_metro_ambush_hole.png")
const ROACH_SCENE: PackedScene = preload("res://scenes/metro/enemy_metro_roach.tscn")
const BEETLE_SCENE: PackedScene = preload("res://scenes/metro/enemy_metro_beetle.tscn")

var _sprung: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var sp := Sprite2D.new()
	sp.texture = TEX
	sp.position = Vector2(0.0, -6.0)
	add_child(sp)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28.0, 12.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -6.0)
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _sprung or not body.is_in_group("player"):
		return
	_sprung = true
	var scene: PackedScene = BEETLE_SCENE if spawn_kind == "beetle" else ROACH_SCENE
	var foe := scene.instantiate()
	foe.global_position = global_position + Vector2(0.0, -4.0)
	var lvl := _level_root()
	if lvl != null and lvl.has_method("register_spawned_enemy"):
		lvl.register_spawned_enemy(foe)
	elif lvl != null:
		var holder: Node = lvl.get_node_or_null("Entities/Enemies")
		if holder != null:
			holder.add_child(foe)


func _level_root() -> Node:
	var node: Node = self
	while node != null:
		if node.has_method("register_spawned_enemy"):
			return node
		node = node.get_parent()
	return get_tree().current_scene
	AudioManager.play_sfx("insect_die", -8.0, 0.12, 70, true)

extends Area2D

## Floor hole that releases dump fauna when the hero walks over it.
## Rattles and kicks up dust for telegraph_sec first, so the ambush can be read.
@export var spawn_kind: String = "roach"
@export var telegraph_sec: float = 0.45

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_metro_ambush_hole.png")
const ROACH_SCENE: PackedScene = preload("res://scenes/metro/enemy_metro_roach.tscn")
const BEETLE_SCENE: PackedScene = preload("res://scenes/metro/enemy_metro_beetle.tscn")

var _sprung: bool = false
var _telegraph_left: float = 0.0
var _sprite: Sprite2D = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var sp := Sprite2D.new()
	sp.texture = TEX
	sp.position = Vector2(0.0, -6.0)
	add_child(sp)
	_sprite = sp
	set_process(false)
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
	_telegraph_left = telegraph_sec
	AudioManager.play_sfx("metro_hole_rumble", -4.0, 0.08, 70, true)
	_spawn_dust()
	set_process(true)


func _process(delta: float) -> void:
	_telegraph_left -= delta * GameState.enemy_time_scale
	_sprite.position.x = 1.0 if int(_telegraph_left * 30.0) % 2 == 0 else -1.0
	if _telegraph_left <= 0.0:
		_sprite.position.x = 0.0
		set_process(false)
		_release_foe()


func _spawn_dust() -> void:
	var dust := CPUParticles2D.new()
	dust.position = Vector2(0.0, -8.0)
	dust.one_shot = true
	dust.amount = 14
	dust.lifetime = 0.5
	dust.explosiveness = 0.35
	dust.direction = Vector2(0.0, -1.0)
	dust.spread = 38.0
	dust.gravity = Vector2(0.0, 150.0)
	dust.initial_velocity_min = 30.0
	dust.initial_velocity_max = 68.0
	dust.color = Color(0.56, 0.50, 0.42, 0.85)
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.emitting = true


func _release_foe() -> void:
	var lvl := _level_root()
	if lvl != null and bool(lvl.get("level_finished")):
		return
	var scene: PackedScene = BEETLE_SCENE if spawn_kind == "beetle" else ROACH_SCENE
	var foe := scene.instantiate()
	foe.global_position = global_position + Vector2(0.0, -4.0)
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

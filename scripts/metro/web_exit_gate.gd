extends Node2D

## Exit seal: a silk curtain pulled to several anchors.
## The curtain stays solid until every anchor is gone and every released spiderling is dead.

signal gate_opened

@export var curtain_height_px: float = 192.0

## Half of the curtain (8) + half of a knot (7) + a visible gap.
const ANCHOR_CLEARANCE_PX: float = 24.0
const CURTAIN_TEX: Texture2D = preload("res://assets/sprites/metro/prop_web_curtain.png")
const SPIDERLING_SCENE: PackedScene = preload("res://scenes/metro/enemy_metro_spiderling.tscn")

var is_open: bool = false
var remaining_anchors: int = 0
var living_spiderlings: int = 0
var spawned_counts: Array[int] = []
var _curtain: StaticBody2D = null
var _curtain_shape: CollisionShape2D = null
var _exit_zone: Area2D = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	add_to_group("web_exit_gates")
	_build_curtain()
	var lvl := _level_root()
	if lvl != null:
		_exit_zone = lvl.get_node_or_null("World/ExitZone") as Area2D
	if _exit_zone != null:
		_exit_zone.monitoring = false
	call_deferred("_bind_anchors")


func _level_root() -> Node:
	var node: Node = self
	while node != null:
		if node.has_method("register_spawned_enemy"):
			return node
		node = node.get_parent()
	return get_tree().current_scene


func _build_curtain() -> void:
	_curtain = StaticBody2D.new()
	_curtain.collision_layer = 1
	_curtain.collision_mask = 0
	_curtain.name = "WebCurtain"
	add_child(_curtain)
	var tiles: int = max(2, int(ceil(curtain_height_px / 96.0)))
	for i in range(tiles):
		var sp := Sprite2D.new()
		sp.texture = CURTAIN_TEX
		sp.position = Vector2(0.0, -48.0 - float(i) * 96.0)
		_curtain.add_child(sp)
	_curtain_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16.0, curtain_height_px)
	_curtain_shape.shape = rect
	_curtain_shape.position = Vector2(0.0, -curtain_height_px * 0.5)
	_curtain.add_child(_curtain_shape)


func _bind_anchors() -> void:
	remaining_anchors = 0
	for node in get_tree().get_nodes_in_group("web_anchors"):
		if node is Node2D and node.has_signal("destroyed"):
			remaining_anchors += 1
			# The curtain is solid for bullets: a knot inside or behind it could never be broken.
			var reach_x: float = global_position.x - ANCHOR_CLEARANCE_PX
			if node.global_position.x > reach_x:
				push_warning("Web anchor %s overlaps the curtain, moved to x = %d" % [node.name, int(reach_x)])
				node.global_position.x = reach_x
			if not node.destroyed.is_connected(_on_anchor_destroyed):
				node.destroyed.connect(_on_anchor_destroyed)
	_refresh_seal()


func _on_anchor_destroyed(anchor: Node2D) -> void:
	remaining_anchors = max(0, remaining_anchors - 1)
	var count: int = _rng.randi_range(1, 3)
	spawned_counts.append(count)
	# Counted now, created after the physics step: the bullet is still inside its own collision callback.
	living_spiderlings += count
	_spawn_spiderlings.call_deferred(anchor.global_position if is_instance_valid(anchor) else global_position, count)
	_refresh_seal()
	var lvl := _level_root()
	if lvl != null and lvl.get_node_or_null("HUD") != null:
		lvl.get_node("HUD").call("show_toast", Loc.t("toast_web_anchor_broken"), Color(0.92, 0.86, 0.62, 1.0), 1.6)


func _spawn_spiderlings(origin: Vector2, count: int) -> void:
	var lvl := _level_root()
	for i in range(count):
		var spider := SPIDERLING_SCENE.instantiate()
		var offset := Vector2(-18.0 - float(i) * 14.0, -8.0)
		spider.global_position = Vector2(origin.x + offset.x, 318.0)
		if spider.has_signal("died"):
			spider.died.connect(_on_spiderling_died)
		if lvl != null and lvl.has_method("register_spawned_enemy"):
			lvl.register_spawned_enemy(spider)
		elif lvl != null:
			var holder: Node = lvl.get_node_or_null("Entities/Enemies")
			if holder != null:
				holder.add_child(spider)
			else:
				lvl.add_child(spider)


func _on_spiderling_died(_enemy: Node2D) -> void:
	living_spiderlings = max(0, living_spiderlings - 1)
	_refresh_seal()


func _refresh_seal() -> void:
	if is_open:
		return
	if remaining_anchors <= 0 and living_spiderlings <= 0:
		_open_gate()


func _open_gate() -> void:
	if is_open:
		return
	is_open = true
	if _curtain_shape != null:
		_curtain_shape.set_deferred("disabled", true)
	if _curtain != null:
		var tw := create_tween()
		tw.tween_property(_curtain, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func() -> void: _curtain.visible = false)
	if _exit_zone != null:
		_exit_zone.monitoring = true
	AudioManager.play_sfx("gate_open", -2.5, 0.04)
	var lvl := _level_root()
	if lvl != null and lvl.get_node_or_null("HUD") != null:
		lvl.get_node("HUD").call("show_toast", Loc.t("toast_web_gate_opened"), Color(0.45, 0.96, 0.65, 1.0), 1.8)
	gate_opened.emit()

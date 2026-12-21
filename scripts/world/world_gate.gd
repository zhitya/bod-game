extends StaticBody2D

## Solid locked Gate / Blast Shutter (Layer 1 World) blocking progression until opened
## by linked Levers or Destructible Lock Nodes. Supports multi-lock counters and smooth slide-open!

signal gate_opened

@export var gate_id: String = "gate_1"
@export var height_tiles: int = 4
@export var biome_style: int = 1  # 1 = Root/Stone Sluice, 2 = Steel Quarantine Shutter
@export var required_unlocks: int = 1

const TEX_B1: Texture2D = preload("res://assets/sprites/world/world_gate_b1.png")
const TEX_B2: Texture2D = preload("res://assets/sprites/world/world_gate_b2.png")

var is_open: bool = false
var _unlocks_done: int = 0
var _visual_root: Node2D = null
var _col_shape: CollisionShape2D = null


func _ready() -> void:
	add_to_group("world_gates")
	collision_layer = 1  # Layer 1 (World): blocks player, enemies, bullets, and SightRay
	collision_mask = 0
	var tiles: int = max(2, height_tiles)
	var h_px: float = float(tiles) * 16.0

	_visual_root = Node2D.new()
	add_child(_visual_root)
	var tex: Texture2D = TEX_B2 if biome_style >= 2 else TEX_B1
	for i in range(tiles):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.position = Vector2(0.0, -8.0 - float(i) * 16.0)
		_visual_root.add_child(sp)

	_col_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, h_px)
	_col_shape.shape = rect
	_col_shape.position = Vector2(0.0, -h_px * 0.5)
	add_child(_col_shape)


## Register one unlock signal (from a Lever or broken Lock Node); opens when required_unlocks are met.
func register_unlock() -> void:
	if is_open:
		return
	_unlocks_done += 1
	if _unlocks_done >= max(1, required_unlocks):
		open_gate()


func open_gate() -> void:
	if is_open:
		return
	is_open = true
	if _col_shape != null:
		_col_shape.set_deferred("disabled", true)
	AudioManager.play_sfx("gate_open", -2.5, 0.04)
	var slide_dist: float = float(max(2, height_tiles)) * 16.0
	var tw := create_tween()
	tw.tween_property(_visual_root, "position:y", -slide_dist, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_visual_root, "modulate:a", 0.0, 0.42)
	tw.tween_callback(func() -> void: _visual_root.visible = false)

	var lvl := get_tree().current_scene
	if lvl != null and lvl.get_node_or_null("HUD") != null:
		lvl.get_node("HUD").call("show_toast", Loc.t("toast_gate_opened"), Color(0.45, 0.96, 0.65, 1.0), 1.8)
	gate_opened.emit()

class_name MetroInteractable
extends Node2D

## Shared base for [E] puzzle props: joins the "interactable" group and shows a prompt nearby.
## Children implement _on_use() and may veto with _usable(). fire_targets() powers linked nodes.

@export var prompt_key: String = "prompt_use"
@export var target_paths: Array[NodePath] = []

const NEAR_PX: float = 28.0

var _prompt: Label = null
var prompt_offset: Vector2 = Vector2(0.0, -44.0)


func _ready() -> void:
	add_to_group("interactable")
	_prompt = Label.new()
	_prompt.size = Vector2(120.0, 12.0)
	_prompt.position = prompt_offset - Vector2(60.0, 0.0)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(0.98, 0.92, 0.42, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 1.0))
	_prompt.add_theme_constant_override("outline_size", 3)
	_prompt.z_index = 10
	_prompt.visible = false
	add_child(_prompt)
	_build()


func _build() -> void:
	pass


func _usable() -> bool:
	return true


func _on_use(_player: Node) -> void:
	pass


func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var near: bool = p != null and _usable() and p.global_position.distance_to(global_position) <= NEAR_PX
	_prompt.visible = near
	if near:
		_prompt.text = Loc.t(prompt_key)


func can_interact(_player: Node) -> bool:
	return _usable()


func interact(player: Node) -> void:
	if _usable():
		_on_use(player)


func fire_targets() -> void:
	for path in target_paths:
		var n: Node = get_node_or_null(path)
		if n == null:
			continue
		if n.has_method("activate"):
			n.activate()
		elif n.has_method("open_gate"):
			n.open_gate()


func toast(key: String, color: Color) -> void:
	var lvl := get_tree().current_scene
	if lvl != null and lvl.get_node_or_null("HUD") != null:
		lvl.get_node("HUD").call("show_toast", Loc.t(key), color, 2.4)


func add_sprite(tex: Texture2D, frames: int, offset: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.hframes = frames
	sp.position = offset
	add_child(sp)
	return sp

extends StaticBody2D

## Interactive Gate Lever (Option 4A: flips via [E] nearby OR by shooting it with any weapon!).
## Automatically links to the WorldGate matching target_gate_id and draws a subtle visual tether cable.

@export var target_gate_id: String = "gate_1"
@export var cable_color: Color = Color(0.95, 0.72, 0.25, 0.45)

const LEVER_TEX: Texture2D = preload("res://assets/sprites/world/world_lever.png")

var activated: bool = false
var _sprite: Sprite2D = null
var _prompt_lbl: Label = null
var _linked_gate: Node2D = null


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 4  # Layer 3 (Enemies) so player shots can flip levers at range!
	collision_mask = 0

	_sprite = Sprite2D.new()
	_sprite.texture = LEVER_TEX
	_sprite.hframes = 2
	_sprite.frame = 0
	_sprite.position = Vector2(0.0, -8.0)
	add_child(_sprite)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, 14.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -7.0)
	add_child(cs)

	_prompt_lbl = Label.new()
	_prompt_lbl.position = Vector2(-34.0, -28.0)
	_prompt_lbl.custom_minimum_size = Vector2(68.0, 12.0)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 7)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.42, 1.0))
	_prompt_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 1.0))
	_prompt_lbl.add_theme_constant_override("outline_size", 2)
	_prompt_lbl.visible = false
	add_child(_prompt_lbl)

	call_deferred("_resolve_gate")


func _resolve_gate() -> void:
	for g in get_tree().get_nodes_in_group("world_gates"):
		if g is Node2D and str(g.get("gate_id")) == target_gate_id:
			_linked_gate = g as Node2D
			queue_redraw()
			break


func _process(_delta: float) -> void:
	if activated:
		_prompt_lbl.visible = false
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Node2D
	var near: bool = p.global_position.distance_squared_to(global_position) <= 28.0 * 28.0
	_prompt_lbl.visible = near
	if near:
		_prompt_lbl.text = Loc.t("prompt_lever")


func can_interact(_actor: Node2D) -> bool:
	return not activated


func interact(_actor: Node2D) -> void:
	activate_lever()


func take_damage(_amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	activate_lever()


func activate_lever() -> void:
	if activated:
		return
	activated = true
	_sprite.frame = 1
	_prompt_lbl.visible = false
	collision_layer = 0
	AudioManager.play_sfx("lever_clunk", -2.5, 0.05)
	if _linked_gate == null:
		_resolve_gate()
	if _linked_gate != null and _linked_gate.has_method("register_unlock"):
		_linked_gate.register_unlock()
	queue_redraw()


func _draw() -> void:
	if _linked_gate == null or not is_instance_valid(_linked_gate):
		return
	var target_local: Vector2 = to_local(_linked_gate.global_position + Vector2(0.0, -24.0))
	var col: Color = Color(0.38, 0.96, 0.56, 0.55) if activated else cable_color
	draw_dashed_line(Vector2(0.0, -6.0), target_local, col, 1.0, 4.0)

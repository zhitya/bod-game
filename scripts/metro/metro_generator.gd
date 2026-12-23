extends StaticBody2D

## Dark-room generator. [E] starts it, opens the linked shutter, and lights the room.
@export var target_gate_id: String = "metro_dark_gate"
@export var dark_room_path: NodePath

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_metro_generator.png")

var started: bool = false
var _sprite: Sprite2D = null
var _prompt: Label = null


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 4
	collision_mask = 0
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 2
	_sprite.frame = 0
	_sprite.position = Vector2(0.0, -14.0)
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20.0, 26.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -13.0)
	add_child(cs)
	_prompt = Label.new()
	_prompt.position = Vector2(-40.0, -36.0)
	_prompt.custom_minimum_size = Vector2(80.0, 12.0)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.text = Loc.t("prompt_generator")
	add_child(_prompt)


func can_interact(_player: Node) -> bool:
	return not started


func interact(_player: Node) -> void:
	if started:
		return
	started = true
	_sprite.frame = 1
	_prompt.visible = false
	AudioManager.play_sfx("gate_open", -3.0, 0.05)
	for g in get_tree().get_nodes_in_group("world_gates"):
		if g is Node and str(g.get("gate_id")) == target_gate_id and g.has_method("open_gate"):
			g.open_gate()
			break
	var room: Node = get_node_or_null(dark_room_path)
	if room != null and room.has_method("set_light_radius"):
		room.set_light_radius(240.0)
	var lvl := get_tree().current_scene
	if lvl == null:
		lvl = owner
	if lvl != null and lvl.get_node_or_null("HUD") != null:
		lvl.get_node("HUD").call("show_toast", Loc.t("toast_generator_on"), Color(0.55, 0.95, 0.62, 1.0), 1.7)

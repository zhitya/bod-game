extends StaticBody2D

## Movable lab cabinet. [E] slides it aside and reveals the disinfection tunnel or covers a sensor.

signal pushed

## Slide distance; negative moves left.
var shift: float = -46.0
var pushed_aside: bool = false
var _prompt: Label = null
var _sprite: Sprite2D = null


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 1
	collision_mask = 0

	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/sprites/prop_lab_cabinet.png")
	_sprite.centered = true
	_sprite.position = Vector2(0.0, -18.0)
	add_child(_sprite)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28.0, 36.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -18.0)
	add_child(cs)

	_prompt = Label.new()
	_prompt.position = Vector2(-40.0, -52.0)
	_prompt.custom_minimum_size = Vector2(80.0, 12.0)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 7)
	_prompt.add_theme_color_override("font_color", Color(0.98, 0.92, 0.42, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 1.0))
	_prompt.add_theme_constant_override("outline_size", 2)
	_prompt.visible = false
	add_child(_prompt)


func _process(_delta: float) -> void:
	if pushed_aside or _prompt == null:
		if _prompt != null:
			_prompt.visible = false
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Node2D
	var near: bool = p.global_position.distance_squared_to(global_position) <= 28.0 * 28.0
	_prompt.visible = near
	if near:
		_prompt.text = Loc.t("lab_push_cabinet")


func can_interact(_actor: Node2D) -> bool:
	return not pushed_aside


func interact(_actor: Node2D) -> void:
	if pushed_aside:
		return
	pushed_aside = true
	_prompt.visible = false
	AudioManager.play_sfx("gate_open", -6.0, 0.02)
	var tween := create_tween()
	tween.tween_property(self, "position:x", position.x + shift, 0.45)
	pushed.emit()

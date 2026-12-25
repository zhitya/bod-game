class_name ShopCard
extends RefCounted

## Dresses a plain Name / Info / Button box as an illustrated upgrade card:
## framed panel, 92x50 artwork, level pips, wrapped description, and a coloured buy button.

const ART_DIR: String = "res://assets/sprites/shop/"
const CARD_SIZE := Vector2(98.0, 142.0)

var panel: PanelContainer = null
var box: VBoxContainer = null
var button: Button = null
var accent: Color = Color.WHITE
var _pips: Control = null
var _level: int = 0
var _max_level: int = 0
var _style: StyleBoxFlat = null


func _init(p_box: VBoxContainer, art: String, p_accent: Color) -> void:
	box = p_box
	accent = p_accent
	panel = PanelContainer.new()
	panel.custom_minimum_size = CARD_SIZE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.075, 0.085, 0.115, 0.96)
	_style.border_color = accent.darkened(0.35)
	_style.set_border_width_all(1)
	_style.border_width_top = 2
	_style.set_corner_radius_all(3)
	_style.set_content_margin_all(3.0)
	_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_style.shadow_size = 3
	panel.add_theme_stylebox_override("panel", _style)
	var parent: Node = box.get_parent()
	var idx: int = box.get_index()
	parent.add_child(panel)
	parent.move_child(panel, idx)
	box.reparent(panel, false)
	box.add_theme_constant_override("separation", 2)

	var pic := TextureRect.new()
	pic.texture = load(ART_DIR + art + ".png") as Texture2D
	pic.custom_minimum_size = Vector2(92.0, 50.0)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(pic)
	box.move_child(pic, 0)

	_pips = Control.new()
	_pips.custom_minimum_size = Vector2(92.0, 6.0)
	_pips.draw.connect(_draw_pips)
	box.add_child(_pips)
	box.move_child(_pips, 1)

	for c in box.get_children():
		if c is Button:
			button = c
		elif c is Label:
			var l := c as Label
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size.x = 92.0
			if l.get_index() > 2:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.size_flags_vertical = Control.SIZE_EXPAND_FILL
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				l.add_theme_font_size_override("font_size", 8)
				l.add_theme_constant_override("line_spacing", -2)
				l.add_theme_color_override("font_color", Color(0.80, 0.85, 0.84, 1.0))
			else:
				l.clip_text = true
				l.add_theme_font_size_override("font_size", 9)
				l.add_theme_color_override("font_color", accent.lightened(0.25))
	if button != null:
		button.add_theme_font_size_override("font_size", 9)
		_style_button()
	panel.mouse_entered.connect(func() -> void: _style.border_color = accent)
	panel.mouse_exited.connect(func() -> void: _style.border_color = accent.darkened(0.35))


func _style_button() -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(2)
		sb.set_border_width_all(1)
		sb.content_margin_top = 1.0
		sb.content_margin_bottom = 1.0
		match state:
			"normal":
				sb.bg_color = accent.darkened(0.62)
				sb.border_color = accent
			"hover":
				sb.bg_color = accent.darkened(0.40)
				sb.border_color = accent.lightened(0.4)
			"pressed":
				sb.bg_color = accent.darkened(0.72)
				sb.border_color = accent
			"disabled":
				sb.bg_color = Color(0.11, 0.12, 0.15, 1.0)
				sb.border_color = Color(0.24, 0.26, 0.30, 1.0)
		button.add_theme_stylebox_override(state, sb)
	button.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.56, 0.60, 0.62, 1.0))


## Level pips under the artwork; a full row is drawn bright.
func set_level(level: int, max_level: int) -> void:
	_level = level
	_max_level = max_level
	panel.visible = box.visible
	panel.modulate = Color.WHITE
	_pips.queue_redraw()


func _draw_pips() -> void:
	if _max_level <= 0:
		return
	var w: float = 10.0
	var gap: float = 3.0
	if _max_level > 5:
		w = 5.0
		gap = 2.0
	var total: float = float(_max_level) * w + float(_max_level - 1) * gap
	var x: float = (_pips.size.x - total) * 0.5
	for i in range(_max_level):
		var on: bool = i < _level
		_pips.draw_rect(Rect2(x, 1.0, w, 4.0), accent if on else Color(0.20, 0.22, 0.27, 1.0))
		if on:
			_pips.draw_rect(Rect2(x, 1.0, w, 1.0), accent.lightened(0.5))
		x += w + gap

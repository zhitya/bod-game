class_name RiddleSign
extends Node2D

## Small board with the riddle text. The text opens while the hero stands nearby.

const NEAR_PX: float = 46.0
const WIDTH: float = 176.0
## Screen height above which the touch buttons leave the text readable.
const THUMBS_TOP: float = 196.0

var key: String = ""
var style: int = 0
## Story papers use a clipboard and a cold frame, so nobody takes them for a riddle.
var is_log: bool = false
var bounds: Rect2 = Rect2()
var _box: PanelContainer = null
var _text: Label = null


func _ready() -> void:
	if is_log:
		LabKit.strip(self, "prop_clipboard", 1, 0, Vector2(0.0, -10.0))
	else:
		PuzzlePiece.add_strip(self, "sign", 4, style, Vector2(0.0, -12.0))
	_box = PanelContainer.new()
	_box.z_index = 12
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.92)
	sb.border_color = Color(0.46, 0.66, 0.74) if is_log else Color(0.78, 0.66, 0.38)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(5)
	_box.add_theme_stylebox_override("panel", sb)
	_text = Label.new()
	_text.custom_minimum_size.x = WIDTH
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", 8)
	_text.add_theme_color_override("font_color", Color(0.96, 0.93, 0.82))
	_box.add_child(_text)
	_box.visible = false
	add_child(_box)


## A sign the hero stood at must not hang over a story beat.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and StoryBeat.current != null and _box != null:
		_box.visible = false


func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var near: bool = p != null and p.global_position.distance_to(global_position) < NEAR_PX
	if near and not _box.visible:
		_text.text = Loc.t(key)
		_box.reset_size()
	_box.visible = near
	if near:
		var x: float = clampf(global_position.x - _box.size.x * 0.5, bounds.position.x + 4.0, bounds.end.x - _box.size.x - 4.0)
		var y: float = global_position.y - 44.0 - _box.size.y
		if TouchControls.is_enabled():
			# A board on the floor would open under the thumbs.
			var view: Transform2D = get_viewport().get_canvas_transform()
			var lift: float = (view * Vector2(x, y + _box.size.y)).y - THUMBS_TOP
			y = maxf(y - maxf(lift, 0.0) / view.get_scale().y, minf(y, (view.affine_inverse() * Vector2(0.0, 100.0)).y))
		_box.global_position = Vector2(x, y).round()

class_name LabIntercom
extends CanvasLayer

## The voice of the Head Caretaker. Lines queue up and never stop the game.
## The strip lies over the floor, below everything that moves.

const LINE_SEC: float = 5.2

var _box: PanelContainer = null
var _who: Label = null
var _line: Label = null
var _queue: Array[Array] = []
var _left: float = 0.0
var _key: Array = []
## Lower edge of the box. The boss arena moves it up, because the boss bar lies over the floor.
var bottom_y: float = 358.0


func _ready() -> void:
	layer = 9
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.08, 0.88)
	sb.border_color = Color(0.62, 0.32, 0.86)
	sb.border_width_left = 2
	sb.content_margin_left = 8.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 3.0
	_box.add_theme_stylebox_override("panel", sb)
	_box.position = Vector2(6.0, 324.0)
	_box.custom_minimum_size = Vector2(628.0, 0.0)
	add_child(_box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -3)
	_box.add_child(rows)
	_who = _label(rows, 7, Color(0.80, 0.52, 1.0))
	_line = _label(rows, 9, Color(0.95, 0.94, 0.97))
	_box.visible = false
	Loc.language_changed.connect(_on_language_changed)


func _exit_tree() -> void:
	Loc.language_changed.disconnect(_on_language_changed)


func _label(host: Node, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.custom_minimum_size.x = 612.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	host.add_child(l)
	return l


func say(who_key: String, line_key: String) -> void:
	_queue.append([who_key, line_key])


## Cuts the current line and forgets the rest.
func hush() -> void:
	_queue.clear()
	_left = 0.0
	_box.visible = false


func is_talking() -> bool:
	return _left > 0.0 or not _queue.is_empty()


func _on_language_changed(_lang: String) -> void:
	_write()


func _write() -> void:
	if _key.is_empty():
		return
	_who.text = Loc.t(_key[0])
	_line.text = Loc.t(_key[1])
	_box.reset_size()
	_box.position.y = bottom_y - _box.size.y


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_box.visible = false
		return
	if _queue.is_empty():
		return
	_key = _queue.pop_front()
	_left = LINE_SEC
	_box.visible = true
	_write()
	AudioManager.play_sfx("dialog_blip_ally", -5.0, 0.10, 30)

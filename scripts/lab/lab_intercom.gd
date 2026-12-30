class_name LabIntercom
extends CanvasLayer

## The voice of the Head Caretaker. Lines queue up and never stop the game.
## The strip lies over the floor, below everything that moves.

const FLOOR_EDGE: float = 358.0

var hud: Node = null
var _box: PanelContainer = null
var _who: Label = null
var _line: Label = null
var _queue: Array[Array] = []
var _left: float = 0.0
var _key: Array = []


func _ready() -> void:
	layer = 9
	_box = make_strip()
	_box.position = Vector2(6.0, 324.0)
	add_child(_box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -3)
	_box.add_child(rows)
	_who = _label(rows, 7, Color(0.80, 0.52, 1.0))
	_line = _label(rows, 9, Color(0.95, 0.94, 0.97))
	_box.visible = false
	Loc.language_changed.connect(_on_language_changed)
	TouchControls.settings_changed.connect(_place)


func _exit_tree() -> void:
	Loc.language_changed.disconnect(_on_language_changed)
	TouchControls.settings_changed.disconnect(_place)


## Dark strip with a violet edge. Story beats use the same one.
static func make_strip() -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.08, 0.88)
	sb.border_color = Color(0.62, 0.32, 0.86)
	sb.border_width_left = 2
	sb.content_margin_left = 8.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 3.0
	box.add_theme_stylebox_override("panel", sb)
	box.custom_minimum_size = Vector2(628.0, 0.0)
	return box


## On a PC the pause menu keeps the line readable at the bottom edge, so Esc also means "stop and read".
## The taller touch menu and story beats need the room.
func _place() -> void:
	var paused: bool = get_tree().paused
	_box.visible = _left > 0.0 and not (paused and (TouchControls.is_enabled() or StoryBeat.current != null))
	var edge: float = FLOOR_EDGE
	if not paused and hud != null and hud.has_method("voice_bottom"):
		edge = hud.call("voice_bottom")
	_box.reset_size()
	_box.position.y = edge - _box.size.y


func _notification(what: int) -> void:
	if (what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED) and _box != null and is_inside_tree():
		_place()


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
	_place()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_box.visible = false
		return
	if _queue.is_empty():
		return
	_key = _queue.pop_front()
	_left = StoryBeat.read_seconds(Loc.t(_key[1]))
	_write()
	AudioManager.play_sfx("dialog_blip_ally", -5.0, 0.10, 30)

class_name TouchSettings
extends CanvasLayer

## Controls menu for touch: one simple page with a live picture, a page of finer options, and an
## editor where buttons are dragged.
## Opened from the main menu and from the pause menu. Every change is saved at once.

const TOGGLES: Array[String] = ["assist", "stick_jump", "left_handed", "vibration"]
const SIMPLE: Array[String] = ["mode", "size", "left_handed", "aim"]
const MORE: Array[String] = ["fire", "assist", "move", "stick_jump", "vibration"]
const PRESETS: Array[String] = ["compact", "standard", "large"]
const SOFT := Color(0.76, 0.88, 0.90)
const TINT := Color(0.42, 0.96, 1.0)

var _page: Control = null
var _editor: Control = null
var _more: bool = false
var _reset_btn: Button = null
var _preview: Control = null
var _editor_labels: Dictionary = {}
var _confirm_reset: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _dragging: bool = false


func _ready() -> void:
	layer = 59
	process_mode = Node.PROCESS_MODE_ALWAYS
	_show_page()


func _exit_tree() -> void:
	TouchControls.editing = false
	TouchControls.set_testing(false)


func go_back() -> void:
	if _editor != null:
		_close_editor()
	elif _more:
		_open_page(false)
	else:
		queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		go_back()


# --- Options page -------------------------------------------------------------

func _backdrop(alpha: float) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.color = Color(0.05, 0.04, 0.08, alpha)
	add_child(r)
	return r


func _button(parent: Node, text: String, action: Callable, width: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 26.0)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		if action.is_valid():
			action.call())
	parent.add_child(b)
	return b


func _label(parent: Node, text: String, size_px: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", tint)
	parent.add_child(l)
	return l


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	return sb


## `lit` marks the value in use.
func _page_button(text: String, rect: Rect2, action: Callable, lit: bool = false) -> Button:
	var b := _button(_page, text, action)
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 9)
	var look := _box(Color(0.10, 0.30, 0.36), TINT) if lit else _box(Color(0.09, 0.11, 0.15), Color(0.28, 0.36, 0.42))
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, look)
	b.add_theme_stylebox_override("pressed", _box(Color(0.16, 0.42, 0.50), TINT))
	b.position = rect.position
	b.size = rect.size
	return b


func _page_label(text: String, rect: Rect2, size_px: int, tint: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _label(_page, text, size_px, tint)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _open_page(more: bool) -> void:
	_more = more
	if _page != null:
		_page.queue_free()
	_show_page()


## The page is built anew after every choice, so it never shows an old value.
func _show_page() -> void:
	_confirm_reset = false
	_preview = null
	_page = _backdrop(1.0)
	var frame := Panel.new()
	frame.position = Vector2(16.0, 30.0)
	frame.size = Vector2(608.0, 300.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _box(Color(0.06, 0.08, 0.11), Color(0.32, 0.78, 0.88)))
	_page.add_child(frame)
	_page_label(Loc.t("touch_title"), Rect2(16.0, 38.0, 608.0, 26.0), 16, TINT, HORIZONTAL_ALIGNMENT_CENTER)
	if _more:
		_build_more()
	else:
		_build_simple()


func _build_simple() -> void:
	var y: float = 74.0
	for key in SIMPLE:
		_add_row(key, y, 74.0, 272.0)
		y += 36.0
	_add_slider("opacity", Rect2(30.0, y, 74.0, 30.0), 200.0)

	_preview = Control.new()
	_preview.position = Vector2(396.0, 74.0)
	_preview.size = Vector2(214.0, 120.0)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.clip_contents = true
	_preview.draw.connect(_draw_preview.bind(_preview))
	_page.add_child(_preview)
	var own: bool = TouchControls.current_preset() == ""
	_page_label(Loc.t("touch_own_layout" if own else "touch_preview"), Rect2(396.0, 196.0, 214.0, 22.0), 8, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_page_button(Loc.t("touch_edit"), Rect2(396.0, 222.0, 214.0, 30.0), _open_editor)

	_page_button(Loc.t("touch_more"), Rect2(30.0, 286.0, 180.0, 32.0), _open_page.bind(true))
	_reset_btn = _page_button(Loc.t("touch_reset"), Rect2(218.0, 286.0, 160.0, 32.0), _reset)
	_page_button(Loc.t("touch_done"), Rect2(396.0, 286.0, 214.0, 32.0), queue_free, true)


func _build_more() -> void:
	var y: float = 72.0
	for key in MORE:
		_add_row(key, y, 150.0, 424.0)
		y += 34.0
	if TouchControls.settings["aim"] == "stick":
		_add_slider("sensitivity", Rect2(30.0, y, 110.0, 30.0), 110.0)
	_add_slider("dead_zone", Rect2(326.0, y, 110.0, 30.0), 110.0)
	_page_button(Loc.t("touch_back"), Rect2(30.0, 286.0, 180.0, 32.0), _open_page.bind(false))
	_page_button(Loc.t("touch_done"), Rect2(396.0, 286.0, 214.0, 32.0), queue_free, true)


## One setting: its name and all its values side by side.
func _add_row(key: String, y: float, name_w: float, width: float) -> void:
	_page_label(Loc.t("touch_" + key), Rect2(30.0, y, name_w, 30.0), 9, SOFT)
	var values: Array = _values_of(key)
	var now: Variant = TouchControls.current_preset() if key == "size" else TouchControls.settings[key]
	var w: float = (width - 4.0 * float(values.size() - 1)) / float(values.size())
	for i in values.size():
		var v: Variant = values[i]
		var b := _page_button(_value_text(key, v), Rect2(32.0 + name_w + float(i) * (w + 4.0), y, w, 30.0), Callable(), v == now)
		b.name = "%s_%s" % [key, v]
		b.pressed.connect(_choose.bind(key, v, b))


func _values_of(key: String) -> Array:
	if key == "size":
		return PRESETS
	if key == "left_handed":
		return [false, true]
	if key in TOGGLES:
		return [true, false]
	# On phones "never" is not offered: they have no other way to pause.
	if key == "mode" and TouchControls.has_method("mode_choices"):
		return TouchControls.call("mode_choices")
	return TouchControls.CHOICES[key]


func _value_text(key: String, v: Variant) -> String:
	if key == "size":
		return Loc.t("touch_preset_" + str(v))
	if key == "left_handed":
		return Loc.t("touch_hand_left" if v else "touch_hand_right")
	if key in TOGGLES:
		return Loc.t("touch_yes" if v else "touch_no")
	return Loc.t("touch_%s_%s" % [key, v])


func _choose(key: String, v: Variant, b: Button) -> void:
	if key != "size":
		TouchControls.set_option(key, v)
	elif TouchControls.current_preset() == "" and not b.has_meta("sure"):
		# A ready-made size replaces buttons the player has placed himself.
		b.set_meta("sure", true)
		b.text = Loc.t("btn_reset_sure")
		return
	else:
		TouchControls.use_preset(v)
	_open_page(_more)


func _add_slider(key: String, place: Rect2, width: float) -> void:
	_page_label(Loc.t("touch_" + key), place, 9, SOFT)
	var s := HSlider.new()
	s.name = key
	s.min_value = TouchControls.ALPHA_MIN if key == "opacity" else 0.0
	s.max_value = TouchControls.ALPHA_MAX if key == "opacity" else (0.6 if key == "dead_zone" else 1.0)
	s.step = 0.01
	s.focus_mode = Control.FOCUS_NONE
	s.position = Vector2(place.end.x + 2.0, place.position.y + 2.0)
	s.size = Vector2(width, 26.0)
	_page.add_child(s)
	s.set_value_no_signal(TouchControls.settings[key])
	var shown := _page_label("%d%%" % roundi(s.value * 100.0), Rect2(s.position.x + width + 4.0, place.position.y, 34.0, 30.0), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	s.value_changed.connect(func(v: float) -> void:
		TouchControls.settings[key] = v
		shown.text = "%d%%" % roundi(v * 100.0)
		if _preview != null:
			_preview.queue_redraw())
	s.drag_ended.connect(func(_changed: bool) -> void: TouchControls.set_option(key, s.value))


## Sky, floor and hero at a third of the screen, then the real buttons.
func _draw_preview(canvas: Control) -> void:
	var all := Rect2(Vector2.ZERO, canvas.size)
	canvas.draw_rect(all, Color(0.12, 0.20, 0.25))
	canvas.draw_rect(Rect2(0.0, 107.0, all.size.x, 13.0), Color(0.22, 0.28, 0.24))
	canvas.draw_rect(Rect2(104.0, 97.0, 5.0, 10.0), Color(0.90, 0.62, 0.30))
	TouchControls.draw_preview(canvas)
	canvas.draw_rect(all, Color(0.28, 0.36, 0.42), false, 1.0)


func _reset() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = Loc.t("touch_reset_sure")
		return
	TouchControls.reset_all()
	_open_page(false)


# --- Layout editor ------------------------------------------------------------

func _open_editor() -> void:
	_page.queue_free()
	_page = null
	_editor = _backdrop(1.0)
	_editor.draw.connect(_draw_free_zone)
	_editor.gui_input.connect(_on_editor_input)
	TouchControls.selected = "jump"
	TouchControls.editing = true

	var box := VBoxContainer.new()
	box.position = Vector2(176.0, 38.0)
	box.custom_minimum_size = Vector2(288.0, 0.0)
	box.add_theme_constant_override("separation", 5)
	_editor.add_child(box)
	_editor_labels["hint"] = _label(box, "", 9, Color(0.86, 0.92, 0.90))
	_editor_labels["hint"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_editor_labels["name"] = _label(box, "", 11, Color(1.0, 0.86, 0.36))
	var tools := GridContainer.new()
	tools.columns = 3
	tools.add_theme_constant_override("h_separation", 6)
	tools.add_theme_constant_override("v_separation", 5)
	box.add_child(tools)
	for spec in [["scale", "touch_size", 0.05], ["alpha", "touch_opacity", 0.10]]:
		_button(tools, "−", func() -> void: _change(spec[0], -spec[2]), 44.0).custom_minimum_size.y = 30.0
		_editor_labels[spec[0]] = _label(tools, "", 10, Color.WHITE)
		_editor_labels[spec[0]].custom_minimum_size = Vector2(186.0, 0.0)
		_editor_labels[spec[0]].set_meta("title", spec[1])
		_button(tools, "+", func() -> void: _change(spec[0], spec[2]), 44.0).custom_minimum_size.y = 30.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	_editor_labels["shown"] = _button(row, "", _toggle_shown)
	_editor_labels["test"] = _button(row, "", _toggle_test)
	_button(row, Loc.t("touch_done"), _close_editor)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_editor()


## Floor line and the part of the screen where the fight happens. Advice, not a limit.
func _draw_free_zone() -> void:
	var tint := Color(1.0, 1.0, 1.0, 0.16)
	_editor.draw_line(Vector2(0.0, 320.0), Vector2(640.0, 320.0), tint, 1.0)
	# Open at the top, because the tools of the editor stand there.
	var corners := [Vector2(180.0, 184.0), Vector2(180.0, 300.0), Vector2(460.0, 300.0), Vector2(460.0, 184.0)]
	for i in 3:
		_editor.draw_dashed_line(corners[i], corners[i + 1], tint, 1.0, 4.0)


func _close_editor() -> void:
	TouchControls.set_testing(false)
	TouchControls.editing = false
	TouchControls.save_settings()
	_dragging = false
	_editor.queue_free()
	_editor = null
	_show_page()


func _change(key: String, step: float) -> void:
	var id: String = TouchControls.selected
	TouchControls.change_item(id, key, float(TouchControls.layout[id][key]) + step)
	TouchControls.save_settings()
	_refresh_editor()


func _toggle_shown() -> void:
	var id: String = TouchControls.selected
	# Without these two the game cannot be played or paused.
	if id in ["move", "pause"]:
		return
	TouchControls.change_item(id, "shown", not TouchControls.layout[id]["shown"])
	TouchControls.save_settings()
	_refresh_editor()


func _toggle_test() -> void:
	TouchControls.set_testing(not TouchControls.testing)
	_refresh_editor()


func _refresh_editor() -> void:
	var item: Dictionary = TouchControls.layout[TouchControls.selected]
	_editor_labels["hint"].text = Loc.t("touch_test_hint" if TouchControls.testing else "touch_edit_hint")
	_editor_labels["name"].text = Loc.t("touch_el_" + TouchControls.selected)
	for key in ["scale", "alpha"]:
		_editor_labels[key].text = "%s: %d%%" % [Loc.t(_editor_labels[key].get_meta("title")), roundi(float(item[key]) * 100.0)]
	_editor_labels["shown"].text = Loc.t("touch_hide" if item["shown"] else "touch_show")
	_editor_labels["shown"].disabled = TouchControls.selected in ["move", "pause"]
	_editor_labels["test"].text = Loc.t("touch_test_stop" if TouchControls.testing else "touch_test")


func _on_editor_input(event: InputEvent) -> void:
	if TouchControls.testing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var id: String = TouchControls.element_at(event.position)
			if id != "":
				TouchControls.selected = id
				_drag_offset = TouchControls.center_of(id) - event.position
				_dragging = true
				_refresh_editor()
		elif _dragging:
			_dragging = false
			TouchControls.save_settings()
	elif event is InputEventMouseMotion and _dragging:
		TouchControls.move_item(TouchControls.selected, event.position + _drag_offset)

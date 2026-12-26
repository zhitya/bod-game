class_name TouchSettings
extends CanvasLayer

## Controls menu for touch: options, ready-made layouts and an editor where buttons are dragged.
## Opened from the main menu and from the pause menu. Every change is saved at once.

const TOGGLES: Array[String] = ["assist", "stick_jump", "left_handed", "vibration"]
const GRID: Array[String] = ["mode", "aim", "fire", "assist", "move", "stick_jump", "left_handed", "vibration"]
const SLIDERS: Array[String] = ["sensitivity", "dead_zone", "opacity"]
const TINT := Color(0.42, 0.96, 1.0)

var _page: Control = null
var _editor: Control = null
var _buttons: Dictionary = {}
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


func _show_page() -> void:
	_buttons.clear()
	_confirm_reset = false
	_page = _backdrop(1.0)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560.0, 0.0)
	box.add_theme_constant_override("separation", 7)
	center.add_child(box)
	_label(box, Loc.t("touch_title"), 16, TINT)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for key in GRID:
		_buttons[key] = _button(grid, "", func() -> void: _next_value(key), 276.0)

	var sliders := HBoxContainer.new()
	sliders.add_theme_constant_override("separation", 12)
	box.add_child(sliders)
	for key in SLIDERS:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		sliders.add_child(col)
		_label(col, Loc.t("touch_" + key), 9, Color(0.76, 0.88, 0.90))
		var s := HSlider.new()
		s.custom_minimum_size = Vector2(0.0, 20.0)
		s.min_value = TouchControls.ALPHA_MIN if key == "opacity" else 0.0
		s.max_value = TouchControls.ALPHA_MAX if key == "opacity" else (0.6 if key == "dead_zone" else 1.0)
		s.step = 0.01
		s.value = TouchControls.settings[key]
		s.value_changed.connect(func(v: float) -> void: TouchControls.settings[key] = v)
		s.drag_ended.connect(func(_changed: bool) -> void: TouchControls.set_option(key, s.value))
		col.add_child(s)

	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 8)
	box.add_child(presets)
	_label(presets, Loc.t("touch_presets"), 10, Color(0.76, 0.88, 0.90))
	for p in ["compact", "standard", "large"]:
		_button(presets, Loc.t("touch_preset_" + p), func() -> void:
			TouchControls.use_preset(p)
			_open_editor()).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_button(row, Loc.t("touch_edit"), _open_editor).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons["reset"] = _button(row, Loc.t("touch_reset"), _reset)
	_buttons["reset"].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row, Loc.t("touch_done"), queue_free).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh()


func _refresh() -> void:
	for key in GRID:
		var value: Variant = TouchControls.settings[key]
		var shown: String = Loc.t("touch_yes" if value else "touch_no") if key in TOGGLES else Loc.t("touch_%s_%s" % [key, value])
		_buttons[key].text = "%s: %s" % [Loc.t("touch_" + key), shown]


func _next_value(key: String) -> void:
	if key in TOGGLES:
		TouchControls.set_option(key, not TouchControls.settings[key])
	else:
		var list: Array = TouchControls.CHOICES[key]
		TouchControls.set_option(key, list[(list.find(TouchControls.settings[key]) + 1) % list.size()])
	_refresh()


func _reset() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_buttons["reset"].text = Loc.t("touch_reset_sure")
		return
	TouchControls.reset_all()
	_page.queue_free()
	_show_page()


# --- Layout editor ------------------------------------------------------------

func _open_editor() -> void:
	_page.queue_free()
	_page = null
	_editor = _backdrop(0.97)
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
		_button(tools, "−", func() -> void: _change(spec[0], -spec[2]), 44.0)
		_editor_labels[spec[0]] = _label(tools, "", 10, Color.WHITE)
		_editor_labels[spec[0]].custom_minimum_size = Vector2(186.0, 0.0)
		_editor_labels[spec[0]].set_meta("title", spec[1])
		_button(tools, "+", func() -> void: _change(spec[0], spec[2]), 44.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	_editor_labels["shown"] = _button(row, "", _toggle_shown)
	_editor_labels["test"] = _button(row, "", _toggle_test)
	_button(row, Loc.t("touch_done"), _close_editor)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_editor()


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

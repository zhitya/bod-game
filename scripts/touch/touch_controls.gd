extends CanvasLayer

## Touch overlay for phones (autoload `TouchControls`): twin sticks plus an arc of action buttons.
## Buttons send the same key events as a keyboard, so every scene keeps one input path.
## Only aiming is read directly: player.gd asks `aim_for()` and `fire_held`.
## Settings are kept per device in SETTINGS_PATH, apart from the campaign save.

signal settings_changed

enum Context { NONE, PLAY, WALK, CUTSCENE }

const SETTINGS_PATH: String = "user://touch_controls.json"
const VIEW: Vector2 = Vector2(640.0, 360.0)
const SCALE_MIN: float = 0.70
const SCALE_MAX: float = 1.45
const ALPHA_MIN: float = 0.25
const ALPHA_MAX: float = 0.95
## Extra reach around a drawn button: a thumb is less exact than a mouse.
const HIT_SLACK: float = 7.0
const TAP_SECONDS: float = 0.16
const AUTO_AIM_RANGE: float = 330.0
const ASSIST_CONE_DEG: float = 13.0
const ENEMY_MASK: int = 4
const WALL_MASK: int = 1
## Keys sent by the overlay carry this device number, so they are never taken for a real keyboard.
const TOUCH_DEVICE: int = 77
## A real mouse click counts only this long after the last touch.
const MOUSE_AFTER_TOUCH_MS: int = 800
const LEAVE_CONFIRM_MS: int = 2000
## Only these keys mean "I play on a keyboard". Volume, Back and typed text do not.
const GAME_KEYS: Array[Key] = [
	KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_SHIFT, KEY_CTRL,
	KEY_J, KEY_Z, KEY_X, KEY_E, KEY_Q, KEY_F, KEY_C, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5,
]

## Standard layout on the 640x360 screen: centre, radius, key sent, icon.
const ELEMENTS: Dictionary = {
	"move": {"pos": Vector2(76.0, 282.0), "r": 46.0},
	"aim": {"pos": Vector2(568.0, 288.0), "r": 42.0, "icon": "fire"},
	"jump": {"pos": Vector2(490.0, 276.0), "r": 23.0, "key": KEY_SPACE, "icon": "jump"},
	"dash": {"pos": Vector2(498.0, 222.0), "r": 19.0, "key": KEY_C, "icon": "dash"},
	"jetpack": {"pos": Vector2(546.0, 212.0), "r": 20.0, "key": KEY_SHIFT, "icon": "jetpack"},
	"slow": {"pos": Vector2(594.0, 212.0), "r": 18.0, "key": KEY_Q, "icon": "slow"},
	"use": {"pos": Vector2(148.0, 222.0), "r": 20.0, "key": KEY_E, "icon": "use"},
	"weapon": {"pos": Vector2(610.0, 166.0), "r": 17.0, "icon": "weapon"},
	"pause": {"pos": Vector2(320.0, 18.0), "r": 13.0, "key": KEY_ESCAPE, "icon": "pause"},
}
const PRESETS: Dictionary = {"standard": 1.0, "compact": 0.85, "large": 1.18}
const DEFAULTS: Dictionary = {
	"mode": "auto", "aim": "stick", "assist": true, "sensitivity": 0.6,
	"move": "fixed", "dead_zone": 0.22, "stick_jump": true, "fire": "hold",
	"left_handed": false, "vibration": true, "opacity": 0.65,
}
const CHOICES: Dictionary = {
	"mode": ["auto", "on", "off"], "aim": ["stick", "auto", "tap"],
	"move": ["fixed", "floating", "dpad"], "fire": ["hold", "toggle"],
}

var settings: Dictionary = {}
var layout: Dictionary = {}
var fire_held: bool = false
var context: Context = Context.NONE
## The layout editor shows every button; its test mode also moves them, without playing.
var editing: bool = false
var testing: bool = false
var selected: String = ""
## How ready an ability is, 0..1. The HUD reports it, the button shows it.
var charge: Dictionary = {}

var _view: Control = null
var _icons: Dictionary = {}
var _fingers: Dictionary = {}
var _held_keys: Dictionary = {}
var _move_base: Vector2 = Vector2.ZERO
var _move_vec: Vector2 = Vector2.ZERO
var _aim_vec: Vector2 = Vector2.ZERO
var _aim_time: float = 0.0
var _aim_dragged: bool = false
var _aim_latched: bool = false
var _tap_fire: float = 0.0
var _tap_point: Vector2 = Vector2.ZERO
var _panel: TouchSettings = null
## In `auto` the overlay follows the device in use. Phones start with it, everything else without.
var _touch_active: bool = false
var _pending_switch: bool = false
var _touches_down: Dictionary = {}
var _last_touch_ms: int = -100000
var _leave_ms: int = -100000
var _leave_label: Label = null
var _rotate_layer: CanvasLayer = null
## The stick is already pushed in this direction: it lets go later than it takes hold.
var _stick_on: bool = false
var _stick_h: bool = false
var _stick_v: bool = false
## A finger that slid onto the aim stick fires only after it leaves the dead zone.
var _aim_adopted: bool = false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in ELEMENTS:
		if ELEMENTS[id].has("icon"):
			_icons[id] = load("res://assets/sprites/touch/touch_%s.png" % ELEMENTS[id]["icon"])
	_icons["skip"] = load("res://assets/sprites/touch/touch_skip.png")
	_icons["exit"] = load("res://assets/sprites/touch/touch_exit.png")
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.draw.connect(_draw_overlay)
	add_child(_view)
	_touch_active = is_mobile()
	load_settings()
	if OS.has_feature("web"):
		get_window().size_changed.connect(_update_rotate_notice)
		settings_changed.connect(_update_rotate_notice)


# --- Settings -----------------------------------------------------------------

func load_settings() -> void:
	settings = DEFAULTS.duplicate(true)
	layout = make_layout("standard")
	var data: Variant = null
	if FileAccess.file_exists(SETTINGS_PATH):
		data = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if data is Dictionary:
		_read_settings(data.get("settings"))
		_read_layout(data.get("layout"))
	_apply()


## A damaged or hand-edited file must never leave the player without buttons.
func _read_settings(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	for key in DEFAULTS:
		var v: Variant = raw.get(key)
		if CHOICES.has(key):
			if v is String and v in (mode_choices() if key == "mode" else CHOICES[key]):
				settings[key] = v
		elif DEFAULTS[key] is bool:
			if v is bool:
				settings[key] = v
		elif v is float or v is int:
			settings[key] = clampf(float(v), ALPHA_MIN if key == "opacity" else 0.0, ALPHA_MAX if key == "opacity" else (0.6 if key == "dead_zone" else 1.0))


func _read_layout(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	for id in ELEMENTS:
		var e: Variant = raw.get(id)
		if not e is Dictionary:
			continue
		var item: Dictionary = layout[id]
		for k in ["x", "y", "scale", "alpha"]:
			if e.get(k) is float or e.get(k) is int:
				item[k] = float(e[k])
		if e.get("shown") is bool:
			item["shown"] = e["shown"] or id in ["move", "pause"]
		_clamp_item(id)


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Touch settings were not saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"version": 1, "settings": settings, "layout": layout}, "\t"))


## A phone has no other way to pause, so it cannot switch the overlay off for good.
func mode_choices() -> Array:
	return ["auto", "on"] if is_mobile() else CHOICES["mode"]


func set_option(key: String, value: Variant) -> void:
	if key == "mode" and not value in mode_choices():
		value = "auto"
	settings[key] = value
	_apply()
	save_settings()


func reset_all() -> void:
	settings = DEFAULTS.duplicate(true)
	layout = make_layout("standard")
	_apply()
	save_settings()


func use_preset(preset: String) -> void:
	layout = make_layout(preset)
	save_settings()
	_view.queue_redraw()


## Name of the preset in use, or "" when the player has moved something himself.
func current_preset() -> String:
	for preset: String in PRESETS:
		if make_layout(preset) == layout:
			return preset
	return ""


## A preset grows or shrinks everything from the nearest screen corner, so buttons never collide.
func make_layout(preset: String) -> Dictionary:
	var k: float = PRESETS.get(preset, 1.0)
	var out: Dictionary = {}
	for id in ELEMENTS:
		var p: Vector2 = ELEMENTS[id]["pos"]
		if id != "pause":
			var corner := Vector2(0.0 if p.x < VIEW.x * 0.5 else VIEW.x, VIEW.y)
			p = (corner + (p - corner) * k).round()
		out[id] = {"x": p.x, "y": p.y, "scale": k, "alpha": 1.0, "shown": true}
	return out


func _clamp_item(id: String) -> void:
	var item: Dictionary = layout[id]
	item["scale"] = clampf(item["scale"], SCALE_MIN, SCALE_MAX)
	item["alpha"] = clampf(item["alpha"], ALPHA_MIN, 1.0)
	var r: float = minf(radius_of(id), 40.0)
	item["x"] = clampf(item["x"], r * 0.6, VIEW.x - r * 0.6)
	item["y"] = clampf(item["y"], r * 0.6, VIEW.y - r * 0.6)


func change_item(id: String, key: String, value: Variant) -> void:
	layout[id][key] = value
	_clamp_item(id)
	_view.queue_redraw()


## The stored layout is right-handed. The mirror is applied only when it is shown or touched.
func center_of(id: String) -> Vector2:
	var p := Vector2(layout[id]["x"], layout[id]["y"])
	return _mirror(p)


func move_item(id: String, screen_pos: Vector2) -> void:
	var p := _mirror(screen_pos).round()
	layout[id]["x"] = p.x
	layout[id]["y"] = p.y
	_clamp_item(id)
	_view.queue_redraw()


func _mirror(p: Vector2) -> Vector2:
	return Vector2(VIEW.x - p.x, p.y) if settings["left_handed"] else p


func radius_of(id: String) -> float:
	return ELEMENTS[id]["r"] * float(layout[id]["scale"])


func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func is_enabled() -> bool:
	return settings["mode"] == "on" or (settings["mode"] == "auto" and _touch_active)


func _apply() -> void:
	_release_all()
	# On a PC the overlay can be tried out with the mouse. In `auto` the mouse must stay a mouse.
	if not is_mobile():
		Input.emulate_touch_from_mouse = testing or settings["mode"] == "on"
	Loc.set_touch_hints(is_enabled())
	settings_changed.emit()
	_view.queue_redraw()


func open_settings() -> void:
	if _panel != null and is_instance_valid(_panel):
		return
	_release_all()
	_panel = TouchSettings.new()
	add_child(_panel)


func is_settings_open() -> bool:
	return _panel != null and is_instance_valid(_panel) and not _panel.is_queued_for_deletion()


# --- What is on screen --------------------------------------------------------

## True while the overlay drives the hero, so the click made from a touch does not aim the gun.
func is_playing() -> bool:
	return context in [Context.PLAY, Context.WALK]


func _player() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player") as CharacterBody2D


func _find_context() -> Context:
	if not is_enabled() or is_settings_open():
		return Context.NONE
	if StoryBeat.current != null:
		return Context.CUTSCENE
	if get_tree().paused:
		return Context.NONE
	var scene: Node = get_tree().current_scene
	if scene == null:
		return Context.NONE
	if scene is CutsceneStage:
		return Context.CUTSCENE if scene.can_skip() else Context.NONE
	if scene.has_method("touch_context"):
		return scene.touch_context()
	for n in get_tree().get_nodes_in_group("touch_modal"):
		if n.is_touch_modal():
			return Context.NONE
	var p := _player()
	return Context.PLAY if p != null and not p.is_dead else Context.NONE


## Buttons of abilities the hero has not bought stay off the screen.
func is_shown(id: String) -> bool:
	if editing:
		return true
	if not layout[id]["shown"]:
		return false
	if context == Context.WALK:
		return id in ["move", "use", "pause"] or (id == "jump" and _player() != null)
	if context != Context.PLAY:
		return false
	var p := _player()
	if p == null:
		return false
	match id:
		"aim":
			return settings["aim"] != "tap"
		"dash":
			return GameState.dash_level > 0 and not GameState.is_endless_run()
		"slow":
			return GameState.slowmo_level > 0 and not GameState.is_endless_run()
		"jetpack":
			return p.has_jetpack
		"weapon":
			return p.owned_weapons.size() > 1
	return true


func skip_rect() -> Rect2:
	return Rect2(VIEW.x - 54.0, 26.0, 46.0, 28.0)


func _process(delta: float) -> void:
	var now := _find_context()
	if now != context:
		_release_all()
		context = now
	if _finger_of("aim") >= 0:
		_aim_time += delta
	var aiming: bool = _finger_of("aim") >= 0 and (_aim_dragged or (_aim_time > TAP_SECONDS and not _aim_adopted))
	fire_held = context == Context.PLAY and (aiming or _aim_latched or _tap_fire > 0.0 or _finger_of("tap") >= 0)
	# After the check: a slow frame must not swallow a quick shot.
	_tap_fire = maxf(0.0, _tap_fire - delta)
	if _leave_label != null and _leave_label.visible:
		_leave_label.visible = Time.get_ticks_msec() - _leave_ms < LEAVE_CONFIRM_MS and exits_here()
	if context != Context.NONE or editing:
		_view.queue_redraw()
		_view.visible = true
	elif _view.visible:
		_view.visible = false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if _view != null:
				_release_all()
				_touches_down.clear()
				if is_mobile() or (OS.has_feature("web") and _touch_active):
					_pause_for_background()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()


## A call or the Home button: progress is saved and the fight waits.
func _pause_for_background() -> void:
	if GameState.has_save_data():
		GameState.save_progress()
	if context == Context.PLAY and not get_tree().paused:
		var scene: Node = get_tree().current_scene
		for target in [scene, scene.get_node_or_null("HUD")]:
			if target != null and target.has_method("pause_for_background"):
				target.pause_for_background()
				return


## Android Back does what Escape does. Screens without an Escape action go one step up.
func go_back() -> void:
	if is_settings_open():
		_panel.go_back()
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	match scene.scene_file_path:
		GameState.MAIN_MENU_SCENE_PATH:
			for c in scene.get_children():
				if c is CreditsPanel:
					c.queue_free()
					return
			if GameState.has_save_data():
				GameState.save_progress()
			get_tree().quit()
		GameState.SHOP_SCENE_PATH, GameState.ENDLESS_MENU_SCENE_PATH:
			GameState.go_to_main_menu()
		_:
			if not _may_leave():
				return
			_send_key(KEY_ESCAPE, true)
			_send_key(KEY_ESCAPE, false)


## Rooms where Escape leaves at once instead of opening the pause menu.
func exits_here() -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and scene.has_method("touch_escape_exits") and scene.touch_escape_exits()


## A thumb slips easily: such a room is left only by a second press.
func _may_leave() -> bool:
	if not exits_here():
		return true
	var now: int = Time.get_ticks_msec()
	if now - _leave_ms < LEAVE_CONFIRM_MS:
		_leave_ms = -100000
		return true
	_leave_ms = now
	if _leave_label == null:
		_leave_label = Label.new()
		_leave_label.position = Vector2(120.0, 36.0)
		_leave_label.size = Vector2(400.0, 18.0)
		_leave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_leave_label.add_theme_font_size_override("font_size", 11)
		_leave_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
		_leave_label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.09))
		_leave_label.add_theme_constant_override("outline_size", 4)
		add_child(_leave_label)
	_leave_label.text = Loc.t("touch_leave_again")
	_leave_label.visible = true
	return false


# --- Device in use ------------------------------------------------------------

## The first real touch shows the overlay, a game key or a real click hides it.
## Mouse motion is ignored on purpose: browsers report a moving finger as motion too.
func _note_device(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.device != InputEvent.DEVICE_ID_EMULATION:
		_last_touch_ms = Time.get_ticks_msec()
		if event.pressed:
			_touches_down[event.index] = true
		else:
			_touches_down.erase(event.index)
	if settings["mode"] != "auto" or editing or testing:
		_pending_switch = false
		return
	if event is InputEventScreenTouch and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and not _touch_active:
			_show_for_touch()
		elif not event.pressed and _pending_switch and _touches_down.is_empty():
			_switch_device.call_deferred(true)
	elif not _touch_active:
		return
	elif event is InputEventKey:
		if event.pressed and not event.echo and event.device != TOUCH_DEVICE and event.physical_keycode in GAME_KEYS:
			var focus: Control = get_viewport().gui_get_focus_owner()
			if not (focus is LineEdit or focus is TextEdit):
				_switch_device(false)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _touches_down.is_empty() and Time.get_ticks_msec() - _last_touch_ms > MOUSE_AFTER_TOUCH_MS:
			# In a menu the labels change only after the click, or a rebuilt button would lose it.
			if event.pressed and context in [Context.PLAY, Context.WALK]:
				_switch_device(false)
			elif not event.pressed:
				_switch_device.call_deferred(false)


## In a fight the same touch already works; in menus the overlay waits until the finger lifts.
func _show_for_touch() -> void:
	_touch_active = true
	if _find_context() in [Context.PLAY, Context.WALK]:
		_touch_active = false
		_switch_device(true)
	else:
		_touch_active = false
		_pending_switch = true


func _switch_device(on: bool) -> void:
	_pending_switch = false
	if on == _touch_active or settings["mode"] != "auto":
		return
	_touch_active = on
	_apply()
	context = _find_context()


# --- Portrait notice (web) ----------------------------------------------------

## Android and iOS builds are locked to landscape; a browser is not.
static func needs_rotate(size: Vector2i, enabled: bool, web: bool) -> bool:
	return web and enabled and size.y > size.x


func _update_rotate_notice() -> void:
	set_rotate_notice(needs_rotate(DisplayServer.window_get_size(), is_enabled(), OS.has_feature("web")))


func set_rotate_notice(on: bool) -> void:
	if on == (_rotate_layer != null):
		return
	if not on:
		_rotate_layer.queue_free()
		_rotate_layer = null
		return
	_release_all()
	_pause_for_background()
	_rotate_layer = CanvasLayer.new()
	_rotate_layer.layer = 70
	add_child(_rotate_layer)
	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.05, 0.04, 0.08)
	back.draw.connect(func() -> void:
		back.draw_rect(Rect2(270.0, 104.0, 100.0, 56.0), Color(0.62, 0.92, 0.95), false, 4.0)
		back.draw_rect(Rect2(355.0, 126.0, 5.0, 12.0), Color(0.62, 0.92, 0.95)))
	_rotate_layer.add_child(back)
	var text := Label.new()
	text.position = Vector2(20.0, 186.0)
	text.size = Vector2(600.0, 80.0)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 28)
	text.text = Loc.t("touch_rotate")
	back.add_child(text)


# --- Fingers ------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	_note_device(event)
	if (context == Context.NONE and not testing) or _rotate_layer != null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _press(event.index, event.position):
				get_viewport().set_input_as_handled()
		elif _fingers.has(event.index):
			_lift(event.index, event.canceled)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if not _fingers.has(event.index) and not _adopt(event.index, event.position):
			return
		_drag(event.index, event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# The mouse click Godot makes from a touch must not reach the game behind a button.
		if context in [Context.PLAY, Context.WALK] or (context == Context.CUTSCENE and _hits_skip(event.position)):
			get_viewport().set_input_as_handled()


func element_at(pos: Vector2) -> String:
	var best: String = ""
	var best_d: float = INF
	for id in ELEMENTS:
		if not is_shown(id):
			continue
		var d: float = pos.distance_to(center_of(id)) - radius_of(id)
		if d <= HIT_SLACK and d < best_d:
			best_d = d
			best = id
	return best


func _finger_of(id: String) -> int:
	for f in _fingers:
		if _fingers[f] == id:
			return f
	return -1


func _hits_skip(pos: Vector2) -> bool:
	return skip_rect().grow(HIT_SLACK).has_point(pos)


## A thumb that stayed on a stick through a pause or a scene change goes on steering.
## Buttons are never taken over this way: nothing may jump or dash by itself.
func _adopt(finger: int, pos: Vector2) -> bool:
	if testing or not context in [Context.PLAY, Context.WALK]:
		return false
	var id := element_at(pos)
	if not id in ["move", "aim"] or _finger_of(id) >= 0:
		return false
	_fingers[finger] = id
	if id == "move":
		_move_base = center_of("move")
	else:
		_start_aim(true)
	return true


func _start_aim(adopted: bool) -> void:
	_aim_time = 0.0
	_aim_dragged = false
	_aim_adopted = adopted
	if not _aim_latched:
		_aim_vec = Vector2.ZERO


func _press(finger: int, pos: Vector2) -> bool:
	# The system sometimes loses a release. The old button must not stay down for good.
	if _fingers.has(finger):
		_lift(finger, true)
	if context == Context.CUTSCENE:
		if _hits_skip(pos):
			_buzz()
			_send_key(KEY_ESCAPE, true)
			_send_key(KEY_ESCAPE, false)
			return true
		return false
	var id := element_at(pos)
	if id == "" and settings["move"] == "floating" and layout["move"]["shown"] and pos.y > 110.0:
		var side: float = _mirror(pos).x
		if side < VIEW.x * 0.42:
			id = "move"
	if id == "" and context == Context.PLAY and settings["aim"] == "tap":
		id = "tap"
	if id == "":
		return false
	var older := _finger_of(id)
	if older >= 0:
		_lift(older, true)
	_fingers[finger] = id
	_buzz()
	match id:
		"move":
			_move_base = pos if settings["move"] == "floating" else center_of("move")
			_drag(finger, pos)
		"aim":
			_start_aim(false)
		"tap":
			_tap_point = pos
		"weapon":
			if context == Context.PLAY:
				_player().cycle_weapon(1)
		_:
			if id == "pause" and not testing and not _may_leave():
				return true
			_send_key(ELEMENTS[id]["key"], true)
	return true


func _drag(finger: int, pos: Vector2) -> void:
	match _fingers[finger]:
		"move":
			_move_vec = ((pos - _move_base) / radius_of("move")).limit_length(1.0)
			_update_move_keys()
		"aim":
			if settings["aim"] != "stick":
				return
			var v: Vector2 = (pos - center_of("aim")) / radius_of("aim")
			if v.length() > lerpf(0.60, 0.12, settings["sensitivity"]):
				_aim_dragged = true
				_aim_vec = v.limit_length(1.0)
		"tap":
			_tap_point = pos


## `cancelled`: the finger was taken away, not lifted, so it is no tap.
func _lift(finger: int, cancelled: bool = false) -> void:
	var id: String = _fingers[finger]
	_fingers.erase(finger)
	match id:
		"move":
			_move_vec = Vector2.ZERO
			_update_move_keys()
		"aim":
			var tapped: bool = not cancelled and not _aim_adopted and not _aim_dragged and _aim_time <= TAP_SECONDS
			if settings["fire"] == "toggle" and tapped:
				_aim_latched = not _aim_latched
			elif tapped:
				_tap_fire = 0.08
			if not _aim_latched:
				_aim_vec = Vector2.ZERO
		"tap", "weapon":
			pass
		_:
			_send_key(ELEMENTS[id]["key"], false)


## The stick presses A, D, W and S, so ladders, drops and jumps follow the keyboard rules exactly.
func _update_move_keys() -> void:
	var v: Vector2 = _move_vec
	_stick_on = v.length() > float(settings["dead_zone"]) * (0.8 if _stick_on else 1.0)
	var ax: float = absf(v.x)
	var ay: float = absf(v.y)
	# Up and down need a clear push: running with a sloppy thumb must not jump or drop.
	# Once pushed they hold a little longer, or a trembling thumb would jump again and again.
	_stick_v = _stick_on and ay > (0.38 if _stick_v else 0.5) and ay > ax * (0.7 if _stick_v else 0.9)
	_stick_h = _stick_on and ax > ay * (0.35 if _stick_h else 0.45)
	var vertical: bool = _stick_v
	var horizontal: bool = _stick_h
	_hold("move_x-", KEY_A, horizontal and v.x < 0.0)
	_hold("move_x+", KEY_D, horizontal and v.x > 0.0)
	_hold("move_y+", KEY_S, vertical and v.y > 0.0)
	var up: bool = vertical and v.y < 0.0
	if settings["stick_jump"]:
		_hold("move_y-", KEY_W, up)
	elif not testing:
		if up:
			Input.action_press("climb_up")
		else:
			Input.action_release("climb_up")


func _hold(slot: String, code: Key, down: bool) -> void:
	if down == _held_keys.has(slot):
		return
	if down:
		_held_keys[slot] = code
	else:
		_held_keys.erase(slot)
	_send_key(code, down)


func _send_key(code: Key, down: bool) -> void:
	if testing:
		return
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	e.device = TOUCH_DEVICE
	Input.parse_input_event(e)


func _release_all() -> void:
	for f in _fingers.keys():
		_lift(f)
	_fingers.clear()
	for slot in _held_keys.keys():
		_hold(slot, _held_keys[slot], false)
	if InputMap.has_action("climb_up"):
		Input.action_release("climb_up")
	_move_vec = Vector2.ZERO
	_aim_vec = Vector2.ZERO
	_aim_latched = false
	_aim_dragged = false
	_stick_on = false
	_stick_h = false
	_stick_v = false
	_tap_fire = 0.0
	fire_held = false


func set_testing(on: bool) -> void:
	_release_all()
	testing = on
	if not is_mobile():
		Input.emulate_touch_from_mouse = on or settings["mode"] == "on"


func _buzz() -> void:
	if settings["vibration"] and is_mobile():
		Input.vibrate_handheld(12)


# --- Aiming -------------------------------------------------------------------

## Direction of the shot from `origin`, or zero to shoot where the hero faces.
func aim_for(p: CharacterBody2D, origin: Vector2) -> Vector2:
	if not fire_held:
		return Vector2.ZERO
	match settings["aim"]:
		"tap":
			var target: Vector2 = p.get_viewport().get_canvas_transform().affine_inverse() * _tap_point
			return (target - origin).normalized()
		"auto":
			return _nearest_direction(p, origin, Vector2.ZERO)
	if _aim_vec == Vector2.ZERO:
		return _nearest_direction(p, origin, Vector2(p.facing, 0.0)) if settings["assist"] else Vector2.ZERO
	var want: Vector2 = _aim_vec.normalized()
	if settings["assist"]:
		var found := _nearest_direction(p, origin, want)
		if found != Vector2.ZERO:
			return found
	return want


## Closest visible enemy. With `want` set, only enemies within a narrow cone around it count.
func _nearest_direction(p: CharacterBody2D, origin: Vector2, want: Vector2) -> Vector2:
	var space := p.get_world_2d().direct_space_state
	var circle := CircleShape2D.new()
	circle.radius = AUTO_AIM_RANGE
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = circle
	q.transform = Transform2D(0.0, origin)
	q.collision_mask = ENEMY_MASK
	q.collide_with_areas = true
	var best := Vector2.ZERO
	var best_score: float = INF
	for hit in space.intersect_shape(q, 48):
		var body: CollisionObject2D = hit["collider"]
		if not (body.has_method("take_damage") or (body.get_parent() != null and body.get_parent().has_method("take_damage"))):
			continue
		var shape: Node2D = body.shape_owner_get_owner(body.shape_find_owner(hit["shape"]))
		var to: Vector2 = shape.global_position - origin
		var off: float = 0.0
		if want != Vector2.ZERO:
			off = absf(rad_to_deg(want.angle_to(to)))
			if off > ASSIST_CONE_DEG:
				continue
		var score: float = to.length() + off * 12.0
		if score >= best_score:
			continue
		var ray := PhysicsRayQueryParameters2D.create(origin, shape.global_position, WALL_MASK)
		if not space.intersect_ray(ray).is_empty():
			continue
		best_score = score
		best = to.normalized()
	return best


## The HUD puts its crosshair here instead of under the mouse.
func reticle_position() -> Vector2:
	var p := _player()
	if p == null:
		return Vector2.ZERO
	if settings["aim"] == "tap":
		return _tap_point
	return p.get_global_transform_with_canvas().origin + Vector2(p.MUZZLE_ORIGIN) + p.aim_direction * 74.0


# --- Drawing ------------------------------------------------------------------

func _draw_overlay() -> void:
	if context == Context.CUTSCENE and not editing:
		var r := skip_rect()
		_view.draw_rect(r, Color(0.05, 0.04, 0.09, 0.55))
		_view.draw_rect(r, Color(0.62, 0.92, 0.95, 0.55), false, 1.0)
		_view.draw_texture(_icons["skip"], (r.get_center() - Vector2(8.0, 8.0)).round(), Color(1.0, 1.0, 1.0, 0.8))
		return
	for id in ELEMENTS:
		if is_shown(id):
			_draw_element(_view, id)


func set_charge(id: String, ratio: float) -> void:
	charge[id] = clampf(ratio, 0.0, 1.0)


func _charge_of(id: String) -> float:
	if context != Context.PLAY:
		return 1.0
	if id == "jetpack":
		var p := _player()
		return clampf(p.jetpack_fuel / maxf(0.01, p.jetpack_max_fuel), 0.0, 1.0) if p != null else 1.0
	return charge.get(id, 1.0)


## The settings page shows the real layout at a third of its size, with the same drawing code.
func draw_preview(canvas: Control) -> void:
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / 3.0)
	for id in ELEMENTS:
		if layout[id]["shown"]:
			_draw_element(canvas, id, 3.0)
	canvas.draw_set_transform(Vector2.ZERO)


## In some rooms Escape leaves instead of pausing, and the button must say so.
func _icon_of(id: String) -> Texture2D:
	if id == "pause" and context != Context.NONE and not editing:
		var scene: Node = get_tree().current_scene
		if scene != null and scene.has_method("touch_escape_exits") and scene.touch_escape_exits():
			return _icons["exit"]
	return _icons[id]


## `line` is the width that looks like one pixel on this canvas.
func _draw_element(canvas: Control, id: String, line: float = 1.0) -> void:
	var c: Vector2 = center_of(id).round()
	var r: float = roundf(radius_of(id))
	var a: float = float(settings["opacity"]) * float(layout[id]["alpha"])
	if editing and not layout[id]["shown"]:
		a = 0.18
	var down: bool = _finger_of(id) >= 0
	var ring := Color(0.62, 0.92, 0.95, a)
	if id == "use":
		ring = Color(1.0, 0.86, 0.36, a)
	elif id == "aim":
		ring = Color(1.0, 0.52, 0.42, a)
	if editing and selected == id:
		ring = Color(1.0, 1.0, 1.0, 1.0)
	var is_stick: bool = id == "move" or (id == "aim" and settings["aim"] == "stick")
	if id == "move" and settings["move"] == "floating" and down:
		c = _move_base.round()
	canvas.draw_circle(c, r, Color(0.05, 0.04, 0.09, a * (0.72 if down and not is_stick else 0.50)))
	# Without the dark edge the light ring is lost on the bright laboratory walls.
	canvas.draw_arc(c, r + line, 0.0, TAU, 40, Color(0.03, 0.02, 0.06, a * 0.8), line)
	if id == "move" and settings["move"] == "dpad":
		_draw_dpad(canvas, c, r, a)
	canvas.draw_arc(c, r, 0.0, TAU, 40, ring, line * 2.0 if down else line)
	if is_stick:
		if id == "move" and settings["move"] == "dpad":
			return
		var v: Vector2 = _move_vec if id == "move" else _aim_vec
		var knob: Vector2 = (c + v * r * 0.62).round()
		canvas.draw_circle(knob, r * 0.40, Color(ring.r, ring.g, ring.b, a * (0.75 if down else 0.40)))
		if id == "move":
			return
		_draw_icon(canvas, id, knob, a)
		return
	if id == "aim" and _aim_latched:
		canvas.draw_arc(c, r - 4.0, 0.0, TAU, 32, ring, line)
	var ready: float = _charge_of(id)
	if ready < 0.99:
		var tint := Color(1.0, 0.72, 0.30, a) if id == "jetpack" else Color(0.54, 0.95, 1.0, a)
		canvas.draw_arc(c, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * ready, 32, tint, 2.0)
	_draw_icon(canvas, id, c, a, 1.0 if ready >= 0.99 else 0.45)


func _draw_icon(canvas: Control, id: String, c: Vector2, a: float, dim: float = 1.0) -> void:
	canvas.draw_texture(_icon_of(id), (c - Vector2(8.0, 8.0)).round(), Color(1.0, 1.0, 1.0, minf(1.0, a + 0.2) * dim))


func _draw_dpad(canvas: Control, c: Vector2, r: float, a: float) -> void:
	for d in [["move_x-", Vector2.LEFT], ["move_x+", Vector2.RIGHT], ["move_y-", Vector2.UP], ["move_y+", Vector2.DOWN]]:
		var lit: bool = _held_keys.has(d[0])
		var tip: Vector2 = c + d[1] * r * 0.80
		var side: Vector2 = d[1].orthogonal() * r * 0.26
		var back: Vector2 = c + d[1] * r * 0.42
		canvas.draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(0.62, 0.92, 0.95, a * (1.0 if lit else 0.55)))

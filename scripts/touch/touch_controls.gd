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
	load_settings()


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
			if v is String and v in CHOICES[key]:
				settings[key] = v
		elif DEFAULTS[key] is bool:
			if v is bool:
				settings[key] = v
		elif v is float or v is int:
			settings[key] = clampf(float(v), ALPHA_MIN if key == "opacity" else 0.0, ALPHA_MAX if key == "opacity" else 1.0)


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
			item["shown"] = e["shown"]
		_clamp_item(id)


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Touch settings were not saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"version": 1, "settings": settings, "layout": layout}, "\t"))


func set_option(key: String, value: Variant) -> void:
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
	return settings["mode"] == "on" or (settings["mode"] == "auto" and is_mobile())


func _apply() -> void:
	_release_all()
	# On a PC the overlay can be tried out with the mouse.
	if not is_mobile():
		Input.emulate_touch_from_mouse = is_enabled()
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

func is_playing() -> bool:
	return context == Context.PLAY


func _player() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player") as CharacterBody2D


func _find_context() -> Context:
	if not is_enabled() or is_settings_open() or get_tree().paused:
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
		return id in ["move", "use", "pause"]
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
	_tap_fire = maxf(0.0, _tap_fire - delta)
	if _finger_of("aim") >= 0:
		_aim_time += delta
	var aiming: bool = _finger_of("aim") >= 0 and (_aim_dragged or _aim_time > TAP_SECONDS)
	fire_held = is_playing() and (aiming or _aim_latched or _tap_fire > 0.0 or _finger_of("tap") >= 0)
	if context != Context.NONE or editing:
		_view.queue_redraw()
		_view.visible = true
	elif _view.visible:
		_view.visible = false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _view != null:
				_release_all()
				if is_mobile():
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
			_send_key(KEY_ESCAPE, true)
			_send_key(KEY_ESCAPE, false)


# --- Fingers ------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if context == Context.NONE and not testing:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _press(event.index, event.position):
				get_viewport().set_input_as_handled()
		elif _fingers.has(event.index):
			_lift(event.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_drag(event.index, event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# The mouse click Godot makes from a touch must not reach the game behind a button.
		if context in [Context.PLAY, Context.WALK] or (context == Context.CUTSCENE and skip_rect().has_point(event.position)):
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


func _press(finger: int, pos: Vector2) -> bool:
	if context == Context.CUTSCENE:
		if skip_rect().grow(HIT_SLACK).has_point(pos):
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
	if id == "" and is_playing() and settings["aim"] == "tap":
		id = "tap"
	if id == "" or _finger_of(id) >= 0:
		return id != ""
	_fingers[finger] = id
	_buzz()
	match id:
		"move":
			_move_base = pos if settings["move"] == "floating" else center_of("move")
			_drag(finger, pos)
		"aim":
			_aim_time = 0.0
			_aim_dragged = false
			if not _aim_latched:
				_aim_vec = Vector2.ZERO
		"tap":
			_tap_point = pos
		"weapon":
			if is_playing():
				_player().cycle_weapon(1)
		_:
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


func _lift(finger: int) -> void:
	var id: String = _fingers[finger]
	_fingers.erase(finger)
	match id:
		"move":
			_move_vec = Vector2.ZERO
			_update_move_keys()
		"aim":
			var tapped: bool = not _aim_dragged and _aim_time <= TAP_SECONDS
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
	var on: bool = v.length() > float(settings["dead_zone"])
	var ax: float = absf(v.x)
	var ay: float = absf(v.y)
	# Up and down need a clear push: running with a sloppy thumb must not jump or drop.
	var vertical: bool = on and ay > 0.5 and ay > ax * 0.9
	var horizontal: bool = on and (ax > ay * 0.45)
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
	_tap_fire = 0.0
	fire_held = false


func set_testing(on: bool) -> void:
	_release_all()
	testing = on
	if not is_mobile():
		Input.emulate_touch_from_mouse = on or is_enabled()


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

extends Node2D

## Second half of Sector 27: a playable four-storey survivor hall.
## Every storey runs its own life support: water at the bottom, power, food, then air and radio.
## Path: medic -> commander (weapon trade, +2 Max HP) -> wall map -> airlock -> Sector 28.

enum Step { MEDIC, COMMANDER, MAP, AIRLOCK, LEAVING }

const S: String = "res://assets/sprites/metro/settlement/"
const NPC_SCRIPT: Script = preload("res://scripts/metro/settlement_npc.gd")
const POSTER_SCRIPT: Script = preload("res://scripts/metro/settlement_poster.gd")
const LADDER_SCENE: PackedScene = preload("res://scenes/world/world_ladder.tscn")
const BOUNDS := Rect2(0.0, -136.0, 1536.0, 496.0)
const FLOORS: Array[float] = [320.0, 208.0, 96.0, -16.0]
## Deck spans per storey above the ground floor: [y, x_from, x_to].
const DECKS: Array = [
	[208.0, 0.0, 640.0], [208.0, 768.0, 1536.0],
	[96.0, 128.0, 896.0], [96.0, 1024.0, 1408.0],
	[-16.0, 0.0, 512.0], [-16.0, 640.0, 1536.0],
]
## [x, lower floor index]
const LADDERS: Array = [[600.0, 0], [1300.0, 0], [232.0, 1], [840.0, 1], [1376.0, 1], [480.0, 2], [1080.0, 2]]
const AIRLOCK_X: float = 1460.0

@onready var player: CharacterBody2D = $Player

var step: Step = Step.MEDIC
var _npcs: Dictionary = {}
var _poster: Node2D = null
var _airlock: Sprite2D = null
var _objective: Label = null
var _title: Label = null
var _dialog: Panel = null
var _dialog_name: Label = null
var _dialog_text: Label = null
var _dialog_more: Label = null
var _portrait: TextureRect = null
var _map_panel: Panel = null
var _fade: ColorRect = null
var _banner: Label = null
var _lines: Array[String] = []
var _line_idx: int = 0
var _speaker: Node2D = null
var _busy: bool = false
var _opened_frame: int = -1
var _anims: Array[Dictionary] = []


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	AudioManager.set_jetpack_active(false)
	AudioManager.play_music("bgm_safehouse", 1.0)
	AudioManager.play_ambience("amb_metro")
	GameState.mark_metro_story_stage(GameState.METRO_STORY_SETTLEMENT)
	_build_world()
	_build_props()
	_build_people()
	_build_ui()
	player.global_position = Vector2(96.0, 208.0)
	player.set_level_bounds(BOUNDS)
	player.weapons_locked = true
	Loc.language_changed.connect(_on_language_changed)
	_set_step(Step.MEDIC)
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 1.2)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


# --- World --------------------------------------------------------------------

func _tex(file: String) -> Texture2D:
	return load(S + file + ".png") as Texture2D


func _build_world() -> void:
	var bg := Sprite2D.new()
	bg.texture = _tex("bg_settlement_hall")
	bg.centered = false
	bg.position = BOUNDS.position
	bg.z_index = -10
	add_child(bg)
	_solid(Rect2(0.0, 320.0, 1536.0, 40.0), false)
	_solid(Rect2(-16.0, -136.0, 16.0, 496.0), false)
	_solid(Rect2(1536.0, -136.0, 16.0, 496.0), false)
	_solid(Rect2(0.0, -152.0, 1536.0, 16.0), false)
	var ground := Sprite2D.new()
	ground.texture = load("res://assets/sprites/tiles_metro_station.png") as Texture2D
	ground.centered = false
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	ground.region_enabled = true
	ground.region_rect = Rect2(0.0, 0.0, 16.0, 16.0)
	for x in range(0, 1536, 16):
		for row in range(3):
			var t: Sprite2D = ground.duplicate()
			t.region_rect = Rect2(0.0, 0.0, 16.0, 16.0) if row == 0 else Rect2(32.0, 16.0, 16.0, 16.0)
			t.position = Vector2(float(x), 320.0 + 16.0 * float(row))
			t.z_index = -5
			add_child(t)
	ground.free()
	for d in DECKS:
		var w: float = float(d[2]) - float(d[1])
		_solid(Rect2(float(d[1]), float(d[0]), w, 8.0), true)
		var deck := Sprite2D.new()
		deck.texture = _tex("hall_deck")
		deck.centered = false
		deck.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		deck.region_enabled = true
		deck.region_rect = Rect2(0.0, 0.0, w, 24.0)
		deck.position = Vector2(float(d[1]), float(d[0]))
		deck.z_index = -4
		add_child(deck)
	for l in LADDERS:
		var ladder := LADDER_SCENE.instantiate()
		ladder.height_tiles = 7
		ladder.style_id = 2
		ladder.position = Vector2(float(l[0]), FLOORS[int(l[1])])
		add_child(ladder)


func _solid(r: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	cs.one_way_collision = one_way
	body.add_child(cs)
	add_child(body)


func _prop(file: String, feet: Vector2, frames: int = 1, step_sec: float = 0.0) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _tex(file)
	sp.hframes = frames
	sp.position = feet - Vector2(0.0, float(sp.texture.get_height()) * 0.5)
	sp.z_index = -3
	add_child(sp)
	if step_sec > 0.0:
		_anims.append({"node": sp, "count": frames, "step": step_sec, "t": randf()})
	return sp


func _build_props() -> void:
	# Ground: water plant and the market.
	for i in range(4):
		_prop("prop_water_tank", Vector2(44.0 + 44.0 * float(i), 320.0), 4, 0.22)
	var kiosks: Array[String] = ["food", "parts", "tea", "cloth", "books", "food"]
	var xs: Array[float] = [300.0, 420.0, 700.0, 820.0, 1040.0, 1160.0]
	for i in range(6):
		_prop("kiosk_" + kiosks[i], Vector2(xs[i], 320.0))
	# Storey 2: clinic beds, then batteries and bicycle generators.
	for x in [56.0, 330.0, 400.0, 470.0]:
		_prop("prop_bed", Vector2(x, 208.0))
	for i in range(3):
		_prop("prop_battery_rack", Vector2(890.0 + 60.0 * float(i), 208.0), 4, 0.5)
	for i in range(3):
		_prop("prop_bike", Vector2(1090.0 + 58.0 * float(i), 208.0), 4, 0.09 + 0.02 * float(i))
	# Storey 3: farm racks.
	for x in [310.0, 390.0, 560.0, 640.0, 720.0, 1150.0, 1230.0]:
		_prop("prop_hydroponics", Vector2(x, 96.0), 4, 0.45)
	# Storey 4: air plant and radio post.
	for i in range(5):
		_prop("prop_fan", Vector2(70.0 + 72.0 * float(i), -16.0), 4, 0.05)
	for x in [760.0, 830.0]:
		_prop("prop_battery_rack", Vector2(x, -16.0), 4, 0.3)
	_prop("prop_radio", Vector2(940.0, -16.0), 2, 0.4)
	_airlock = _prop("prop_airlock", Vector2(AIRLOCK_X, 320.0), 2)
	_poster = Node2D.new()
	_poster.set_script(POSTER_SCRIPT)
	_poster.position = Vector2(1240.0, -16.0)
	_poster.z_index = -2
	add_child(_poster)
	_poster.read_map.connect(_on_map_read)


func _build_people() -> void:
	# id, sheet, position, works, number of lines
	for p in [
		["medic", "medic", Vector2(170.0, 208.0), false, 3],
		["commander", "commander", Vector2(960.0, 320.0), false, 4],
		["water", "elder", Vector2(236.0, 320.0), false, 2],
		["cook", "cook", Vector2(352.0, 320.0), true, 2],
		["trader", "trader", Vector2(470.0, 320.0), false, 2],
		["kid", "kid", Vector2(560.0, 320.0), false, 2],
		["tea", "trader", Vector2(756.0, 320.0), true, 1],
		["guard", "guard", Vector2(1390.0, 320.0), false, 2],
		["power", "engineer", Vector2(1040.0, 208.0), true, 2],
		["farmer", "farmer", Vector2(470.0, 96.0), true, 2],
		["farmer2", "elder", Vector2(1290.0, 96.0), false, 1],
		["air", "engineer", Vector2(420.0, -16.0), true, 2],
		["radio", "radio", Vector2(990.0, -16.0), true, 2],
	]:
		var n := Node2D.new()
		n.set_script(NPC_SCRIPT)
		n.sheet = _tex("npc_" + str(p[1]))
		n.name_key = "npc_%s_name" % p[0]
		var keys: Array[String] = []
		for i in range(int(p[4])):
			keys.append("npc_%s_%d" % [p[0], i + 1])
		n.line_keys = keys
		n.works = bool(p[3])
		n.position = p[2]
		add_child(n)
		n.talked.connect(_on_talked)
		_npcs[p[0]] = n


# --- UI -----------------------------------------------------------------------

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.07, 1.0))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	return sb


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_title = _label(10, Color(0.92, 0.88, 0.76, 1.0))
	_title.position = Vector2(10.0, 6.0)
	layer.add_child(_title)
	_objective = _label(10, Color(1.0, 0.82, 0.36, 1.0))
	_objective.position = Vector2(10.0, 21.0)
	layer.add_child(_objective)

	_dialog = Panel.new()
	_dialog.position = Vector2(40.0, 262.0)
	_dialog.size = Vector2(560.0, 88.0)
	_dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.07, 0.10, 0.96), Color(0.62, 0.50, 0.32, 1.0)))
	_dialog.visible = false
	layer.add_child(_dialog)
	_portrait = TextureRect.new()
	_portrait.position = Vector2(8.0, 2.0)
	_portrait.size = Vector2(66.0, 84.0)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dialog.add_child(_portrait)
	_dialog_name = _label(11, Color(1.0, 0.80, 0.42, 1.0))
	_dialog_name.position = Vector2(84.0, 6.0)
	_dialog.add_child(_dialog_name)
	_dialog_text = _label(10, Color(0.94, 0.94, 0.90, 1.0))
	_dialog_text.position = Vector2(84.0, 23.0)
	_dialog_text.size = Vector2(466.0, 46.0)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog.add_child(_dialog_text)
	_dialog_more = _label(8, Color(0.72, 0.74, 0.72, 1.0))
	_dialog_more.position = Vector2(84.0, 72.0)
	_dialog_more.size = Vector2(466.0, 12.0)
	_dialog_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dialog.add_child(_dialog_more)
	_build_map_panel(layer)

	_banner = _label(20, Color(0.45, 0.96, 0.78, 1.0))
	_banner.position = Vector2(0.0, 150.0)
	_banner.size = Vector2(640.0, 40.0)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0.02, 0.02, 0.03, 0.0)
	layer.add_child(_fade)
	layer.add_child(_banner)


func _build_map_panel(layer: CanvasLayer) -> void:
	_map_panel = Panel.new()
	_map_panel.position = Vector2(90.0, 34.0)
	_map_panel.size = Vector2(460.0, 296.0)
	_map_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.83, 0.77, 0.61, 1.0), Color(0.30, 0.22, 0.16, 1.0)))
	_map_panel.visible = false
	_map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_map_panel)
	var drawing := Control.new()
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawing.size = _map_panel.size
	drawing.draw.connect(_draw_map.bind(drawing))
	_map_panel.add_child(drawing)
	var specs: Array = [
		["Head", Vector2(20.0, 12.0), Vector2(420.0, 22.0), 14, Color(0.96, 0.90, 0.74, 1.0), true],
		["N28", Vector2(30.0, 118.0), Vector2(120.0, 40.0), 9, Color(0.20, 0.15, 0.12, 1.0), true],
		["N29", Vector2(170.0, 86.0), Vector2(120.0, 40.0), 9, Color(0.20, 0.15, 0.12, 1.0), true],
		["N30", Vector2(312.0, 118.0), Vector2(130.0, 40.0), 9, Color(0.55, 0.12, 0.10, 1.0), true],
		["Body", Vector2(24.0, 186.0), Vector2(412.0, 84.0), 10, Color(0.20, 0.15, 0.12, 1.0), false],
		["Close", Vector2(24.0, 276.0), Vector2(412.0, 14.0), 8, Color(0.36, 0.28, 0.22, 1.0), true],
	]
	for s in specs:
		var l := Label.new()
		l.name = s[0]
		l.position = s[1]
		l.size = s[2]
		l.add_theme_font_size_override("font_size", s[3])
		l.add_theme_color_override("font_color", s[4])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if s[5] else HORIZONTAL_ALIGNMENT_LEFT
		_map_panel.add_child(l)


func _draw_map(c: Control) -> void:
	c.draw_rect(Rect2(10.0, 8.0, 440.0, 30.0), Color(0.54, 0.20, 0.16, 1.0))
	c.draw_rect(Rect2(16.0, 46.0, 428.0, 132.0), Color(0.76, 0.69, 0.52, 1.0))
	var pts := PackedVector2Array([Vector2(24.0, 124.0), Vector2(90.0, 104.0), Vector2(230.0, 72.0), Vector2(376.0, 104.0)])
	c.draw_polyline(pts, Color(0.24, 0.34, 0.42, 1.0), 5.0)
	for i in range(1, 4):
		c.draw_circle(pts[i], 10.0, Color(0.24, 0.34, 0.42, 1.0) if i < 3 else Color(0.62, 0.14, 0.12, 1.0))
		c.draw_circle(pts[i], 6.0, Color(0.90, 0.84, 0.68, 1.0))
	# Spider mark over the nest station.
	for k in range(4):
		for side in [-1.0, 1.0]:
			var a: Vector2 = pts[3]
			var knee: Vector2 = a + Vector2(side * 12.0, -9.0 + 5.0 * float(k))
			c.draw_line(a, knee, Color(0.35, 0.06, 0.06, 1.0), 2.0)
			c.draw_line(knee, knee + Vector2(side * 6.0, 8.0), Color(0.35, 0.06, 0.06, 1.0), 2.0)
	c.draw_circle(pts[3], 4.0, Color(0.35, 0.06, 0.06, 1.0))


func _refresh_texts() -> void:
	_title.text = Loc.t("settle_title")
	_objective.text = Loc.t(["settle_obj_medic", "settle_obj_commander", "settle_obj_map", "settle_obj_airlock", "settle_obj_airlock"][step])
	_banner.text = Loc.t("settle_done")
	_dialog_more.text = Loc.t("settle_next")
	(_map_panel.get_node("Head") as Label).text = Loc.t("settle_map_head")
	for n in ["28", "29", "30"]:
		(_map_panel.get_node("N" + n) as Label).text = Loc.t("settle_map_" + n)
	(_map_panel.get_node("Body") as Label).text = Loc.t("settle_map_body")
	(_map_panel.get_node("Close") as Label).text = Loc.t("settle_next")
	if _dialog.visible:
		_show_line()


func _set_step(next: Step) -> void:
	step = next
	_npcs["medic"].marker = step == Step.MEDIC
	_npcs["commander"].marker = step == Step.COMMANDER
	_poster.marker = step == Step.MAP
	_refresh_texts()


# --- Dialogue and progress ------------------------------------------------------

func _freeze(on: bool) -> void:
	_busy = on
	if on:
		# The [E] press that opened a panel also reaches this node; do not let it advance.
		_opened_frame = Engine.get_process_frames()
	player.velocity = Vector2.ZERO
	player.set_physics_process(not on)
	player.set_process_unhandled_input(not on)


func _on_talked(npc: Node2D) -> void:
	if _busy:
		return
	_speaker = npc
	_lines = npc.line_keys.duplicate()
	if npc == _npcs["commander"] and step == Step.MEDIC:
		_lines = ["npc_commander_wait"]
	elif npc == _npcs["guard"] and step == Step.AIRLOCK:
		_lines = ["npc_guard_open"]
	_line_idx = 0
	_portrait.texture = AtlasTexture.new()
	(_portrait.texture as AtlasTexture).atlas = npc.sheet
	(_portrait.texture as AtlasTexture).region = Rect2(0.0, 0.0, 22.0, 28.0)
	_dialog.visible = true
	_freeze(true)
	_show_line()


func _show_line() -> void:
	_dialog_name.text = Loc.t(_speaker.name_key)
	var key: String = GameState.story_key(_lines[_line_idx])
	if key == "npc_commander_3":
		var removed_key: String = GameState.metro_weapon_removed_label
		var removed: String = Loc.t("settle_weapon_none") if removed_key.is_empty() else Loc.t(removed_key)
		_dialog_text.text = Loc.tf(key, [removed, GameState.METRO_SETTLEMENT_HP])
	else:
		_dialog_text.text = Loc.t(key)
	AudioManager.play_sfx("dialog_blip_ally", -5.0, 0.10, 30)


func _advance_dialog() -> void:
	_line_idx += 1
	# The trade happens the moment the commander names it, and only once per save.
	if _line_idx < _lines.size():
		if _lines[_line_idx] == "npc_commander_3":
			GameState.apply_metro_settlement_help()
			AudioManager.play_sfx("shield_ready", -3.0, 0.02)
		_show_line()
		return
	_dialog.visible = false
	_freeze(false)
	if _speaker == _npcs["medic"] and step == Step.MEDIC:
		_set_step(Step.COMMANDER)
	elif _speaker == _npcs["commander"] and step == Step.COMMANDER and _lines.size() > 1:
		_set_step(Step.MAP)


func _on_map_read() -> void:
	if _busy:
		return
	_map_panel.visible = true
	_freeze(true)
	AudioManager.play_sfx("code_ok", -5.0, 0.03)


func _close_map() -> void:
	_map_panel.visible = false
	_freeze(false)
	if step == Step.MAP:
		_set_step(Step.AIRLOCK)
		_airlock.frame = 1
		AudioManager.play_sfx("gate_open", 0.0, 0.03)


## Weapons are locked here, and the buttons would cover the dialogue and the map.
func touch_context() -> int:
	return TouchControls.Context.NONE if _busy or step == Step.LEAVING else TouchControls.Context.WALK


## Escape goes straight to the base, so on touch it asks for a second press.
func touch_escape_exits() -> bool:
	return not _busy and step != Step.LEAVING


func _next_page() -> void:
	if _map_panel.visible:
		_close_map()
	else:
		_advance_dialog()


func _unhandled_input(event: InputEvent) -> void:
	if _busy and step != Step.LEAVING and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		# The tap that opened the panel must not turn its first page.
		if Engine.get_process_frames() - _opened_frame > 8:
			_next_page()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo or step == Step.LEAVING:
		return
	var code: int = event.physical_keycode
	if _busy and code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		if Engine.get_process_frames() == _opened_frame:
			return
		_next_page()
	elif code == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		GameState.go_to_shop()


func _process(delta: float) -> void:
	for a in _anims:
		a["t"] += delta
		(a["node"] as Sprite2D).frame = int(a["t"] / a["step"]) % int(a["count"])
	if step == Step.AIRLOCK and not _busy and player.global_position.y > 300.0 and absf(player.global_position.x - AIRLOCK_X) < 14.0:
		_leave()


func _leave() -> void:
	_set_step(Step.LEAVING)
	_freeze(true)
	AudioManager.play_sfx("victory_jingle", -2.0, 0.0)
	_banner.visible = true
	var tw := create_tween()
	tw.tween_property(player, "modulate:a", 0.0, 0.5)
	tw.tween_property(_fade, "color:a", 1.0, 1.0)
	tw.tween_interval(0.9)
	tw.tween_callback(GameState.finish_metro_settlement)

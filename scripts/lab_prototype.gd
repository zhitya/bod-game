extends Node2D

## Ground Zero lab after Sector 30: the riddles planned for Sectors 31-39 in one walk-through.
## Rooms: laser and cabinet, cryo load, hazmat suit, toxic corridor, disinfection lock, energy formula,
## holo pendulum (optional), code door; then the cabinet and the disinfection tunnel,
## then a time-skip wander and a fall into the arena vista.
## The strongest boss fight is intentionally not started here.

const BOUNDS := Rect2(0.0, 0.0, 3560.0, 360.0)
const FLOOR_Y: float = 300.0
const CEILING_Y: float = 36.0
const SPAWN := Vector2(72.0, 292.0)
const DARK := Color(0.38, 0.38, 0.35, 1.0)

const CABINET_SCRIPT: Script = preload("res://scripts/lab_cabinet.gd")
const HAZMAT_TEX: Texture2D = preload("res://assets/sprites/player_hazmat.png")
const LOOT_SCENE: PackedScene = preload("res://scenes/world/dark_zone_pickup.tscn")
const DOOR_TEX: Texture2D = preload("res://assets/sprites/prop_lab_door.png")
const TUNNEL_TEX: Texture2D = preload("res://assets/sprites/prop_lab_tunnel.png")
const MAP_TEX: Texture2D = preload("res://assets/sprites/prop_lab_map.png")
const ARENA_TEX: Texture2D = preload("res://assets/sprites/bg_lab_arena.png")

@onready var player: CharacterBody2D = $Player

var _hint: Label = null
var _caption: Label = null
var _fade: ColorRect = null
var _arena: TextureRect = null
var _end_btn: Button = null
var _tunnel_area: Area2D = null
var _ending: bool = false
var _modulate: CanvasModulate = null
var _checkpoint: Vector2 = SPAWN
var _foes: Node2D = null
var _hp: Label = null
var _zone_title: Label = null
var _laser_on: bool = true
var _laser: Line2D = null
var gas: LabGasZone = null
var zones: LabZones = null
var pieces: Dictionary = {}
var _end_ready: bool = false


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	GameState.current_secret_stage = ""
	AudioManager.play_ambience("amb_metro")
	AudioManager.play_music("bgm_biome3_metro", 0.8)

	_build_maze()
	_build_hud()
	zones.build(CEILING_Y, FLOOR_Y, _zone_title)

	player.global_position = SPAWN
	player.set_level_bounds(BOUNDS)
	_attach_hero_light()
	GridOverlay.attach_to(self, BOUNDS)

	if not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	_refresh_texts()


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE and not _ending:
			GameState.go_to_shop()
			get_viewport().set_input_as_handled()
		elif _end_ready and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_finish_prototype()
			get_viewport().set_input_as_handled()


func _build_maze() -> void:
	_modulate = CanvasModulate.new()
	_modulate.color = DARK
	add_child(_modulate)
	var entities := Node2D.new()
	entities.name = "Entities"
	add_child(entities)
	_foes = Node2D.new()
	_foes.name = "Enemies"
	entities.add_child(_foes)
	player.shot_fired.connect(func(b: Node2D) -> void: add_child(b))
	player.died.connect(_on_player_died)

	zones = LabZones.new()
	add_child(zones)
	zones.modulate_node = _modulate
	_solid(Rect2(0, FLOOR_Y, BOUNDS.size.x, 60), Color.TRANSPARENT)
	_solid(Rect2(0, 0, BOUNDS.size.x, CEILING_Y), Color(0.10, 0.11, 0.13, 1))
	_solid(Rect2(0, 0, 16, 360), Color(0.12, 0.13, 0.15, 1))
	_solid(Rect2(BOUNDS.size.x - 16, 0, 16, 360), Color(0.12, 0.13, 0.15, 1))
	_prop(DOOR_TEX, Vector2(48, 228), -1)
	_prop(MAP_TEX, Vector2(150, 284), -1)

	# 1. Laser: the cabinet covers the sensor.
	var d1 := _door(600.0)
	_note("rz_lab_laser", 250.0)
	var sensor_x: float = 454.0
	var shelf := _cabinet(500.0)
	_laser = Line2D.new()
	_laser.width = 1.0
	_laser.default_color = Color(1.0, 0.25, 0.3, 0.85)
	_laser.points = PackedVector2Array([Vector2(sensor_x, CEILING_Y), Vector2(sensor_x, FLOOR_Y)])
	add_child(_laser)
	shelf.pushed.connect(func() -> void:
		_laser_on = false
		_laser.points = PackedVector2Array([Vector2(sensor_x, CEILING_Y), Vector2(sensor_x, FLOOR_Y - 36.0)])
		d1.register_unlock())

	# 2. Cryo container: carry it, set it down gently.
	var d2 := _door(920.0)
	_note("rz_lab_cryo", 640.0)
	_piece("cryo", PuzzleWeight.new(), {"kind": 6, "cargo": Vector2(700, 298), "plate": Vector2(870, 300)}, d2)
	_solid(Rect2(760, 276, 34, 24), Color(0.20, 0.24, 0.28, 1))

	# 3. Suit room with a light board.
	_note("rz_lab_suit", 960.0)
	_suit_locker(Vector2(1030, 300))
	_light_board(Vector2(1100, 300))

	# 4. Toxic corridor: two valves, a wall that forces the climb, one spare filter.
	var d3 := _door(1900.0)
	_note("rz_lab_gas", 1150.0)
	_solid(Rect2(1181, CEILING_Y, 18, FLOOR_Y - 96.0 - CEILING_Y), Color(0.16, 0.19, 0.22, 1))
	_solid(Rect2(1420, 210, 20, 90), Color(0.18, 0.21, 0.25, 1))
	for r: Rect2 in [Rect2(1310, 252, 60, 8), Rect2(1370, 208, 70, 8), Rect2(1560, 238, 80, 8), Rect2(1660, 188, 90, 8)]:
		_ledge(r)
	gas = LabGasZone.new()
	gas.style = 3
	_piece("gas", gas, {"rect": Rect2(1190, CEILING_Y, 702, FLOOR_Y - CEILING_Y + 8.0), "canisters": [Vector2(1500, 300)], "valves": [Vector2(1400, 208), Vector2(1705, 188)]}, d3)
	gas.solved.connect(func() -> void: _guards(["infected_soldier", "infected_man3"], 1800.0))

	# 5. Disinfection lock.
	var d4 := _door(2280.0)
	_note("rz_lab_clean", 1930.0)
	_piece("clean", LabDisinfection.new(), {"zone": Rect2(2000, CEILING_Y, 270, FLOOR_Y - CEILING_Y + 8.0), "niche": Rect2(2110, 240, 44, 68), "console": Vector2(1972, 300), "door": d4}, null)

	# 6. Energy formula.
	var d5 := _door(2640.0)
	_note("rz_lab_energy", 2330.0)
	_piece("energy", LabFormula.new(), {"plate": Vector2(2590, 300), "board": Vector2(2590, 226), "blocks": [Vector2(2380, 298), Vector2(2440, 298)]}, d5)
	pieces["energy"].solved.connect(func() -> void: _guards(["infected_sbu"], 2500.0))

	# 7. Holo pendulum, a bonus that never blocks the way.
	_note("rz_lab_pendulum", 2680.0)
	_piece("pendulum", PuzzleTargets.new(), {"kind": "disc", "need": 125, "center": Vector2(2800, 200), "span": 120.0, "bell": Vector2(2720, 300)}, null)
	pieces["pendulum"].solved.connect(func() -> void:
		for i in 3:
			var item := LOOT_SCENE.instantiate()
			item.set("bonus_type", 2)
			item.position = Vector2(2780.0 + 26.0 * i, 280.0)
			add_child.call_deferred(item))

	# 8. Code door.
	var d6 := _door(3240.0)
	_note("rz_lab_code", 2920.0)
	_piece("code", LabCode.new(), {"terminals": [Vector2(2960, 300), Vector2(3020, 300)], "buttons": [Vector2(3090, 300), Vector2(3140, 300), Vector2(3190, 300)]}, d6)

	# The library starts behind an open arch.
	_solid(Rect2(2881, CEILING_Y, 18, FLOOR_Y - 96.0 - CEILING_Y), Color(0.30, 0.21, 0.15, 1))

	# 9. The old finale: cabinet and tunnel.
	var cabinet := _cabinet(3380.0)
	_prop(TUNNEL_TEX, Vector2(3440, 244), 1)
	_tunnel_area = Area2D.new()
	_tunnel_area.collision_layer = 0
	_tunnel_area.collision_mask = 2
	_tunnel_area.monitoring = false
	var tcs := CollisionShape2D.new()
	var tshape := RectangleShape2D.new()
	tshape.size = Vector2(36, 52)
	tcs.shape = tshape
	_tunnel_area.position = Vector2(3464, 274)
	_tunnel_area.add_child(tcs)
	_tunnel_area.body_entered.connect(_on_tunnel_entered)
	add_child(_tunnel_area)
	cabinet.pushed.connect(_on_cabinet_pushed)

	for x: float in [180.0, 760.0, 1040.0, 1960.0, 2500.0, 3060.0]:
		_lamp(Vector2(x, 80))


func _prop(tex: Texture2D, at: Vector2, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = at
	s.z_index = z
	add_child(s)


## A wall with a doorway 96 px high, closed by a sliding door. Entering the next room saves the respawn point.
func _door(x: float) -> LabDoor:
	_solid(Rect2(x - 9.0, CEILING_Y, 18, FLOOR_Y - 96.0 - CEILING_Y), Color(0.16, 0.19, 0.22, 1))
	var d := LabDoor.new()
	add_child(d)
	d.position = Vector2(x, FLOOR_Y)
	return d


func _note(key: String, x: float) -> void:
	var s := RiddleSign.new()
	s.key = key
	s.style = 3
	s.bounds = BOUNDS
	s.position = Vector2(x, FLOOR_Y)
	add_child(s)


func _piece(id: String, piece: PuzzlePiece, def: Dictionary, door: LabDoor) -> void:
	piece.style = 3
	add_child(piece)
	piece.setup(def)
	pieces[id] = piece
	if door != null:
		piece.solved.connect(door.register_unlock)


func _cabinet(x: float) -> StaticBody2D:
	var c := StaticBody2D.new()
	c.set_script(CABINET_SCRIPT)
	c.position = Vector2(x, FLOOR_Y)
	c.z_index = 2
	add_child(c)
	return c


func _ledge(r: Rect2) -> void:
	_solid(r, Color(0.36, 0.42, 0.46, 1), true)


func _suit_locker(at: Vector2) -> void:
	var s := PuzzleSwitch.new()
	s.prompt_key = "lab_take_suit"
	s.prompt_offset = Vector2(0.0, -60.0)
	add_child(s)
	s.position = at
	s.strip = PuzzlePiece.add_strip(s, "suit_locker", 2, 0, Vector2(0.0, -23.0))
	s.used.connect(func(_i: int) -> void:
		s.live = false
		s.strip.frame = 1
		gas.has_suit = true
		(player.get_node("Sprite2D") as Sprite2D).texture = HAZMAT_TEX
		AudioManager.play_sfx("shield_ready", -2.0, 0.03)
		_hint.text = Loc.t("lab_hint_suit"))


func _light_board(at: Vector2) -> void:
	var s := PuzzleSwitch.new()
	s.prompt_key = "pz_light_on"
	add_child(s)
	s.position = at
	s.strip = PuzzlePiece.add_strip(s, "breaker", 6, 2, Vector2(0.0, -15.0))
	s.used.connect(func(_i: int) -> void:
		s.live = false
		s.strip.frame = 3
		AudioManager.play_sfx("lever_clunk", 0.0, 0.03)
		zones.powered = true)


func _guards(names: Array, x: float) -> void:
	for i in names.size():
		var e: Node2D = load("res://scenes/enemy_%s.tscn" % names[i]).instantiate()
		e.position = Vector2(x - 40.0 * i, FLOOR_Y - 4.0)
		if absf(e.position.x - player.global_position.x) < 70.0:
			e.position.x -= 160.0
		if e.has_signal("projectile_fired"):
			e.connect("projectile_fired", func(b: Node2D) -> void: add_child(b))
		PuzzlePiece.burst(self, e.position, Color(0.78, 0.38, 0.95), 14)
		_foes.add_child.call_deferred(e)


## Rooms start right behind each door; the hero returns to the last one he reached.
func _physics_process(_delta: float) -> void:
	if _ending or player.is_dead:
		return
	for x: float in [620.0, 940.0, 1920.0, 2300.0, 2660.0, 3260.0]:
		if player.global_position.x > x and _checkpoint.x < x:
			_checkpoint = Vector2(x + 14.0, FLOOR_Y - 8.0)
			player.heal(2)
	if _laser_on and absf(player.global_position.x - _laser.points[0].x) < 5.0:
		player.take_damage(1.0, player.global_position + Vector2(8.0, 0.0), false)
	_hp.text = "HP %d/%d" % [ceili(player.current_hp), player.max_hp]


func _on_player_died() -> void:
	AudioManager.play_sfx("gameover_sting", -6.0, 0.0)
	_hint.text = Loc.t("lab_died")
	await get_tree().create_timer(1.4).timeout
	for e in _foes.get_children():
		e.queue_free()
	player.revive_at_checkpoint(_checkpoint)
	gas.filter_left = LabGasZone.FILTER_SEC
	_hint.text = Loc.t("lab_hint")


func _solid(rect: Rect2, color: Color, one_way: bool = false) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	cs.shape = shape
	cs.one_way_collision = one_way
	body.add_child(cs)
	var poly := Polygon2D.new()
	var hx: float = rect.size.x * 0.5
	var hy: float = rect.size.y * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)
	])
	poly.color = color
	body.add_child(poly)
	add_child(body)


func _lamp(pos: Vector2) -> void:
	var light := PointLight2D.new()
	light.position = pos
	light.energy = 0.55
	light.texture = _light_texture()
	light.texture_scale = 1.4
	light.color = Color(0.72, 0.62, 0.42, 1)
	add_child(light)


func _attach_hero_light() -> void:
	var light := PointLight2D.new()
	light.name = "HeroLight"
	light.position = Vector2(0, -8)
	light.energy = 1.15
	light.texture = _light_texture()
	light.texture_scale = 1.8
	light.color = Color(0.78, 0.86, 0.92, 1)
	player.add_child(light)


func _light_texture() -> Texture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	_hint = Label.new()
	_hint.position = Vector2(12, 8)
	_hint.add_theme_font_size_override("font_size", 8)
	_hint.add_theme_color_override("font_color", Color(0.86, 0.9, 0.88, 1))
	_hint.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 1))
	_hint.add_theme_constant_override("outline_size", 2)
	layer.add_child(_hint)

	_zone_title = Label.new()
	_zone_title.position = Vector2(120, 52)
	_zone_title.size = Vector2(400, 40)
	_zone_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_title.add_theme_font_size_override("font_size", 11)
	_zone_title.add_theme_color_override("font_color", Color(0.98, 0.95, 0.84, 1))
	_zone_title.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 1))
	_zone_title.add_theme_constant_override("outline_size", 4)
	_zone_title.modulate.a = 0.0
	layer.add_child(_zone_title)

	_hp = Label.new()
	_hp.position = Vector2(560, 8)
	_hp.add_theme_font_size_override("font_size", 9)
	_hp.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1))
	layer.add_child(_hp)

	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

	_arena = TextureRect.new()
	_arena.texture = ARENA_TEX
	_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arena.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arena.stretch_mode = TextureRect.STRETCH_SCALE
	_arena.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arena.visible = false
	layer.add_child(_arena)

	_caption = Label.new()
	_caption.position = Vector2(24, 292)
	_caption.size = Vector2(592, 40)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 9)
	_caption.add_theme_color_override("font_color", Color(0.94, 0.95, 0.92, 1))
	_caption.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 1))
	_caption.add_theme_constant_override("outline_size", 3)
	_caption.visible = false
	layer.add_child(_caption)

	_end_btn = Button.new()
	_end_btn.position = Vector2(230, 328)
	_end_btn.size = Vector2(180, 22)
	_end_btn.visible = false
	_end_btn.pressed.connect(_finish_prototype)
	layer.add_child(_end_btn)


func _refresh_texts() -> void:
	if _hint != null and not _ending:
		_hint.text = Loc.t("lab_hint")
	if _end_btn != null:
		_end_btn.text = Loc.t("lab_end_btn")


func _on_cabinet_pushed() -> void:
	if _tunnel_area != null:
		_tunnel_area.monitoring = true
	if _hint != null:
		_hint.text = Loc.t("lab_hint_tunnel")


func _on_tunnel_entered(body: Node) -> void:
	if _ending or body != player:
		return
	_start_ending()


func _start_ending() -> void:
	_ending = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	AudioManager.set_jetpack_active(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _hint != null:
		_hint.visible = false
	_run_ending_sequence()


func _run_ending_sequence() -> void:
	# Real wandering would take about ten minutes; the prototype compresses it to captions.
	await _show_caption_beat("lab_end_curiosity", 2.4)
	await _fade_to(1.0, 0.6)
	await _show_caption_beat("lab_end_wander", 2.8)
	await _show_caption_beat("lab_end_floor", 2.4)
	await _show_caption_beat("lab_end_fall", 2.2)
	_arena.visible = true
	await _fade_to(0.0, 0.5)
	await _show_caption_beat("lab_end_arena", 3.2)
	_caption.text = Loc.t("lab_end_hold")
	_caption.visible = true
	_end_btn.visible = true
	_end_ready = true


func _show_caption_beat(key: String, hold: float) -> void:
	_caption.text = Loc.t(key)
	_caption.visible = true
	await get_tree().create_timer(hold).timeout


func _fade_to(alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, duration)
	await tween.finished


func _finish_prototype() -> void:
	if not _end_ready:
		return
	_end_ready = false
	GameState.lab_prototype_seen = true
	GameState.save_progress()
	GameState.go_to_shop()

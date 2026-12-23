extends Node2D

## Story-only Ground Zero Lab prototype after Sector 30.
## Walk the dark maze, push the cabinet, enter the disinfection tunnel,
## then a time-skip wander and a fall into the arena vista.
## The strongest boss fight is intentionally not started here.

const BOUNDS := Rect2(0.0, 0.0, 1920.0, 360.0)
const FLOOR_Y: float = 320.0
const SPAWN := Vector2(72.0, 312.0)

const CABINET_SCRIPT: Script = preload("res://scripts/lab_cabinet.gd")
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
	var modulate := CanvasModulate.new()
	modulate.color = Color(0.16, 0.18, 0.22, 1.0)
	add_child(modulate)

	# Outer shell and floor. Ceiling stays low so the maze reads as enclosed rooms.
	_solid(Rect2(0, 300, 1920, 60), Color(0.16, 0.17, 0.18, 1))
	_solid(Rect2(0, 0, 1920, 36), Color(0.10, 0.11, 0.13, 1))
	_solid(Rect2(0, 0, 16, 360), Color(0.12, 0.13, 0.15, 1))
	_solid(Rect2(1904, 0, 16, 360), Color(0.12, 0.13, 0.15, 1))

	# Floor doorways keep the story maze walkable. Side walls make the route bend.
	_divider(340.0)
	_divider(620.0)
	_divider(900.0)
	_divider(1180.0)
	_divider(1460.0)

	_solid(Rect2(470, 36, 18, 212), Color(0.13, 0.14, 0.16, 1))
	_solid(Rect2(760, 36, 18, 212), Color(0.13, 0.14, 0.16, 1))
	_solid(Rect2(1040, 36, 18, 212), Color(0.13, 0.14, 0.16, 1))
	_solid(Rect2(1320, 36, 18, 212), Color(0.13, 0.14, 0.16, 1))

	# Dark shrouds over several rooms. The hero light still cuts a readable circle.
	_dark_pocket(Rect2(350, 36, 260, 264))
	_dark_pocket(Rect2(910, 36, 260, 264))
	_dark_pocket(Rect2(1470, 36, 420, 264))

	var door := Sprite2D.new()
	door.texture = DOOR_TEX
	door.centered = false
	door.position = Vector2(48, 248)
	door.z_index = -1
	add_child(door)

	var map_spr := Sprite2D.new()
	map_spr.texture = MAP_TEX
	map_spr.centered = false
	map_spr.position = Vector2(150, 292)
	add_child(map_spr)

	var cabinet := StaticBody2D.new()
	cabinet.set_script(CABINET_SCRIPT)
	cabinet.position = Vector2(1688, FLOOR_Y)
	cabinet.z_index = 2
	add_child(cabinet)

	var tunnel := Sprite2D.new()
	tunnel.texture = TUNNEL_TEX
	tunnel.centered = false
	tunnel.position = Vector2(1768, 264)
	tunnel.z_index = 1
	add_child(tunnel)

	_tunnel_area = Area2D.new()
	_tunnel_area.collision_layer = 0
	_tunnel_area.collision_mask = 2
	_tunnel_area.monitoring = false
	var tcs := CollisionShape2D.new()
	var tshape := RectangleShape2D.new()
	tshape.size = Vector2(36, 52)
	tcs.shape = tshape
	_tunnel_area.position = Vector2(1792, 294)
	_tunnel_area.add_child(tcs)
	_tunnel_area.body_entered.connect(_on_tunnel_entered)
	add_child(_tunnel_area)
	cabinet.pushed.connect(_on_cabinet_pushed)

	# A few weak lamps so not every corridor is equally black.
	_lamp(Vector2(180, 80))
	_lamp(Vector2(780, 80))
	_lamp(Vector2(1280, 80))


func _solid(rect: Rect2, color: Color) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	cs.shape = shape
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


func _divider(x: float) -> void:
	# Leave a doorway above the floor.
	_solid(Rect2(x, 36, 16, 212), Color(0.14, 0.15, 0.17, 1))


func _dark_pocket(rect: Rect2) -> void:
	var shroud := Polygon2D.new()
	shroud.polygon = PackedVector2Array([
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.position + rect.size,
		rect.position + Vector2(0, rect.size.y),
	])
	shroud.color = Color(0.02, 0.03, 0.05, 0.72)
	# Keep the shroud behind the hero so the player silhouette stays readable.
	shroud.z_index = -2
	add_child(shroud)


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

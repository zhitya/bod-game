class_name LabZones
extends Node2D

## Painted lab rooms with their own light, title and small living details. LabSector passes the list.
## World rule: the deeper the hero goes, the cleaner it gets, because the caretaker bots never stopped working.

const NO_POWER: float = 0.42
const PATH: String = "res://assets/sprites/lab/%s_%s.png"
const BOT_TEX: Texture2D = preload("res://assets/sprites/lab/caretaker_bot.png")
const BOT_SPEED: float = 34.0

## id, left edge, width, light colour, true = lit by its own power (no light board needed)
var rooms: Array = []
var _dark_left: float = 0.0
var powered: bool = false
var modulate_node: CanvasModulate = null
var _title: Label = null
var _title_tween: Tween = null
var _seen: Dictionary = {}
var _current: int = -1
var _bots: Array[Dictionary] = []
var _tubes: Array[ColorRect] = []
var _t: float = 0.0


func build(ceiling_y: float, floor_y: float, title: Label) -> void:
	_title = title
	for r: Array in rooms:
		_paint("wall", r, ceiling_y, -4)
		_paint("floor", r, floor_y, 0)
	for i in rooms.size():
		_decorate(i, ceiling_y, floor_y)


## Small moving details by room id.
func _decorate(i: int, ceiling_y: float, floor_y: float) -> void:
	var left: float = rooms[i][1]
	var width: float = rooms[i][2]
	var center := Vector2(left + width * 0.5, (ceiling_y + floor_y) * 0.5)
	var half := Vector2(width * 0.5 - 12.0, 96.0)
	match str(rooms[i][0]):
		"corridor", "reception", "ward":
			_dust(center, half, 26, Color(0.80, 0.78, 0.66, 0.35), 3.0)
			_drip(left + width * 0.22, ceiling_y + 24.0)
			_drip(left + width * 0.77, ceiling_y + 24.0)
			if rooms[i][0] == "corridor":
				for k in 3:
					_tube(Vector2(left + 70.0 + 192.0 * k, ceiling_y + 11.0))
		"wetlab", "specimens":
			_drip(left + width * 0.3, ceiling_y + 14.0)
			_drip(left + width * 0.66, ceiling_y + 14.0)
		"morgue", "cryo":
			_dust(center + Vector2(0.0, 70.0), Vector2(half.x, 26.0), 34, Color(0.80, 0.93, 1.0, 0.45), 5.0)
		"boiler", "pumps":
			_steam(Vector2(left + 24.0, ceiling_y + 130.0))
			_steam(Vector2(left + width - 26.0, ceiling_y + 130.0))
		"potting", "tropics", "desert", "fungus":
			_dust(center, half, 40, Color(0.96, 0.84, 0.42, 0.55), 5.0)
		"holohall", "bridges", "mirrors", "orbit":
			_dust(center, half, 24, Color(0.50, 0.92, 1.0, 0.6), 4.0)
		"readroom", "stacks", "archive", "vault":
			_dust(center, half, 18, Color(1.0, 0.86, 0.56, 0.45), 4.0)
	if rooms[i][0] in ["modern", "control", "scan", "gene", "flat", "dining", "classroom"]:
		_add_bot(i, floor_y)


## The archivist puts the lamps out for a while; the hero keeps his own lamp.
func blackout(sec: float) -> void:
	_dark_left = sec
	AudioManager.play_sfx("lever_clunk", -2.0, 0.03)


func _paint(part: String, r: Array, y: float, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = load(PATH % [part, r[0]])
	s.centered = false
	s.position = Vector2(r[1], y)
	s.z_index = z
	add_child(s)


func _dust(at: Vector2, half: Vector2, amount: int, color: Color, speed: float) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.z_index = -2
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = half
	p.spread = 180.0
	p.gravity = Vector2(0.0, 0.8)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed * 1.6
	p.color = color
	add_child(p)


func _drip(x: float, y: float) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(x, y)
	p.z_index = -2
	p.amount = 1
	p.lifetime = 0.85
	p.explosiveness = 1.0
	p.speed_scale = randf_range(0.5, 0.8)
	p.gravity = Vector2(0.0, 640.0)
	p.initial_velocity_max = 0.0
	p.color = Color(0.56, 0.74, 0.76, 0.9)
	add_child(p)


func _steam(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.z_index = -2
	p.amount = 14
	p.lifetime = 1.3
	p.direction = Vector2(0.4, -1.0)
	p.spread = 16.0
	p.gravity = Vector2(0.0, -14.0)
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 34.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = Color(0.82, 0.84, 0.86, 0.20)
	add_child(p)


func _tube(at: Vector2) -> void:
	var c := ColorRect.new()
	c.position = at
	c.size = Vector2(34.0, 2.0)
	c.color = Color(1.5, 1.5, 1.3)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.z_index = -2
	add_child(c)
	_tubes.append(c)


func _add_bot(room: int, floor_y: float) -> void:
	var s := Sprite2D.new()
	s.texture = BOT_TEX
	s.hframes = 4
	s.z_index = -1
	var left: float = rooms[room][1] + 34.0
	var right: float = rooms[room][1] + rooms[room][2] - 34.0
	s.position = Vector2(left + 60.0, floor_y - 8.0)
	add_child(s)
	_bots.append({"s": s, "l": left, "r": right, "dir": 1.0})


func _process(delta: float) -> void:
	_t += delta
	_dark_left -= delta * GameState.enemy_time_scale
	for i in _tubes.size():
		# Dying tubes: long dark pauses with a stutter before each flash.
		var k: float = fmod(_t * 0.9 + i * 1.7, 5.0)
		_tubes[i].visible = powered or (k > 3.7 and int(_t * 17.0 + i) % 3 != 0)
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero == null:
		return
	_move_bots(hero, delta)
	var x: float = hero.global_position.x
	for i in rooms.size():
		var r: Array = rooms[i]
		if x >= r[1] and x < r[1] + r[2]:
			var light: Color = r[3]
			if not r[4] and not powered:
				light = Color(light.r * NO_POWER, light.g * NO_POWER, light.b * NO_POWER)
			var dark: bool = _dark_left > 0.0
			if dark:
				light = Color(0.10, 0.09, 0.16)
			if modulate_node != null:
				modulate_node.color = modulate_node.color.lerp(light, minf(1.0, delta * (9.0 if dark else 3.0)))
			# The hero's lamp fades in bright rooms, otherwise it bleaches him.
			var lamp := hero.get_node_or_null("HeroLight") as PointLight2D
			if lamp != null:
				lamp.energy = move_toward(lamp.energy, 0.25 if (r[4] or powered) and not dark else 1.15, delta * 2.0)
			if i != _current:
				_current = i
				_announce(str(r[0]))


## The bot scrubs its room; when the hero walks in, it trails him and wipes his footprints.
func _move_bots(hero: Node2D, delta: float) -> void:
	for b in _bots:
		var s: Sprite2D = b["s"]
		var guest: bool = hero.global_position.x > b["l"] - 30.0 and hero.global_position.x < b["r"] + 30.0
		if guest:
			var gap: float = hero.global_position.x - s.position.x
			b["dir"] = 0.0 if absf(gap) < 30.0 else signf(gap)
		elif b["dir"] == 0.0:
			b["dir"] = 1.0
		s.position.x = clampf(s.position.x + b["dir"] * BOT_SPEED * delta, b["l"], b["r"])
		if not guest and (s.position.x <= b["l"] or s.position.x >= b["r"]):
			b["dir"] = -b["dir"]
		if b["dir"] != 0.0:
			s.flip_h = b["dir"] < 0.0
			s.frame = int(_t * 8.0) % 4


func _announce(id: String) -> void:
	if _title == null or _seen.has(id):
		return
	_seen[id] = true
	_title.text = "%s\n%s" % [Loc.t("labz_" + id), Loc.t("labz_%s_line" % id)]
	_title.modulate.a = 0.0
	if _title_tween != null:
		_title_tween.kill()
	_title_tween = _title.create_tween()
	var tw := _title_tween
	tw.tween_property(_title, "modulate:a", 1.0, 0.4)
	tw.tween_interval(3.6)
	tw.tween_property(_title, "modulate:a", 0.0, 0.8)


## The arena needs this place for its warnings.
func hide_title() -> void:
	if _title_tween != null:
		_title_tween.kill()
	if _title != null:
		_title.modulate.a = 0.0

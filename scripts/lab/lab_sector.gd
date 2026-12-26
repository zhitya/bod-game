class_name LabSector
extends Node2D

## Builds a Biome 4 sector from LabSectorData inside a regular level.gd scene, so coins, weapons,
## checkpoints, the shop and the exit work exactly as in the other biomes.

const FLOOR_Y: float = 320.0
const CEILING_Y: float = 56.0
const DOORWAY: float = 96.0
const CABINET_SCRIPT: Script = preload("res://scripts/lab_cabinet.gd")
const BEACON_SCENE: PackedScene = preload("res://scenes/world/checkpoint_beacon.tscn")
const LOOT_SCENE: PackedScene = preload("res://scenes/world/dark_zone_pickup.tscn")
const LOOT: Dictionary = {"heart": 0, "armor": 1, "coins": 2}
const GUARD_VIOLET := Color(0.78, 0.38, 0.95)
## The vaccinated staff is quicker and tougher than the infected people upstairs.
const CAST: Dictionary = {
	"orderly": {"scene": "enemy_infected_man1", "skin": "lab_orderly", "set": {"max_hp": 14, "chase_speed": 98.0, "coin_reward": 22}},
	"porter": {"scene": "enemy_infected_man2", "skin": "lab_porter", "set": {"max_hp": 20, "coin_reward": 28}},
	"specimen": {"scene": "enemy_infected_man1", "skin": "lab_specimen", "set": {"max_hp": 11, "chase_speed": 112.0, "lunge_speed": 185.0, "coin_reward": 24}},
	"worker": {"scene": "enemy_infected_man3", "skin": "lab_worker", "set": {"max_hp": 18, "coin_reward": 32}},
	"rat": {"scene": "enemy_proto_rat", "skin": "", "set": {}},
	"drone": {"scene": "enemy_virus2", "skin": "lab_drone", "set": {"max_hp": 60, "coin_reward": 90, "shoot_cooldown": 1.15, "projectile_speed": 190.0, "move_speed": 84.0, "detect_radius": 360.0}},
}

var level: Node2D = null
var data: Dictionary = {}
var doors: Dictionary = {}
var pieces: Dictionary = {}
var zones: LabZones = null
var intercom: LabIntercom = null
var sensor: LabLaser = null
var _bounds: Rect2 = Rect2()
var _wave_left: int = -1
var _voice_done: Dictionary = {}


static func install(p_level: Node2D) -> void:
	var n: int = int(p_level.get("level_index"))
	if not LabSectorData.SECTORS.has(n):
		return
	var s := LabSector.new()
	s.name = "LabSector"
	s.level = p_level
	s.data = LabSectorData.SECTORS[n]
	p_level.get_node("World").add_child(s)
	s.build()


func build() -> void:
	_bounds = level.get("level_bounds")
	_shell()
	_hazards()
	_riddles()
	_story()
	for f: Array in data["foes"]:
		spawn(f[0], Vector2(f[1], FLOOR_Y - 4.0 - f[2]))
	if data.has("guard"):
		var g: Array = data["guard"]
		spawn(g[0], Vector2(g[1], FLOOR_Y - g[2])).connect("died", func(_e: Node2D) -> void:
			_open("drone")
			_speak(data["after_guard"]))


#region shell
func _shell() -> void:
	var w: float = data["width"]
	LabKit.solid(self, Rect2(-40.0, FLOOR_Y, w + 80.0, 60.0))
	LabKit.solid(self, Rect2(-40.0, 0.0, w + 80.0, CEILING_Y), "block_duct").modulate = Color(0.42, 0.44, 0.48)
	for x: float in [-16.0, w - 16.0]:
		LabKit.solid(self, Rect2(x, CEILING_Y, 32.0, FLOOR_Y - CEILING_Y), data["block"])
	for x: float in data["walls"]:
		_lintel(x)
	for id: String in data["doors"]:
		var x: float = data["doors"][id]
		_lintel(x)
		var d := LabDoor.new()
		add_child(d)
		d.position = Vector2(x, FLOOR_Y)
		doors[id] = d
	var ducts: Array = data.get("duct", [])
	for r: Rect2 in data["solids"]:
		LabKit.solid(self, r, "block_duct" if r in ducts else data["block"])
	for r: Rect2 in data["ledges"]:
		LabKit.solid(self, r, "ledge", true)

	var tint := CanvasModulate.new()
	add_child(tint)
	zones = LabZones.new()
	zones.rooms = data["rooms"]
	add_child(zones)
	zones.modulate_node = tint
	var title := Label.new()
	title.position = Vector2(120.0, 92.0)
	title.size = Vector2(400.0, 40.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.98, 0.95, 0.84))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06))
	title.add_theme_constant_override("outline_size", 4)
	title.modulate.a = 0.0
	level.get("hud").add_child(title)
	zones.build(CEILING_Y, FLOOR_Y, title)
	LabKit.hero_light(level.get("player"))
	for r: Array in data["rooms"]:
		LabKit.light(self, Vector2(r[1] + r[2] * 0.5, 110.0), r[3], 0.35, 2.2)


func _lintel(x: float) -> void:
	LabKit.solid(self, Rect2(x - 9.0, CEILING_Y, 18.0, FLOOR_Y - DOORWAY - CEILING_Y), data["block"])


func _open(id: String) -> void:
	(doors[id] as LabDoor).register_unlock()
#endregion


#region hazards
func _hazards() -> void:
	for l: Array in data.get("lasers", []):
		_laser(l[0]).setup(CEILING_Y, l[1], l[2], l[3])
	for s: Array in data.get("steam", []):
		_steam(s[0]).setup(s[2], s[1], s[3], s[4], s[5])
	for i: Array in data.get("ice", []):
		var ice := LabIce.new()
		add_child(ice)
		ice.position = Vector2(i[0] + i[1] * 0.5, FLOOR_Y)
		ice.setup(i[1])
	for d: Array in data.get("drawers", []):
		var drawer := LabDrawer.new()
		add_child(drawer)
		# Rows of the painted cabinet: 0 = lowest, 1 = the one above it.
		drawer.position = Vector2(d[0], CEILING_Y + 237.0 - 42.0 * d[1])
		drawer.setup(d[2])
		drawer.opened.connect(_on_drawer.bind(drawer.position))


func _laser(x: float) -> LabLaser:
	var l := LabLaser.new()
	add_child(l)
	l.position = Vector2(x, FLOOR_Y)
	return l


func _steam(at: Vector2) -> LabSteam:
	var s := LabSteam.new()
	add_child(s)
	s.position = at
	return s


func _on_drawer(content: String, at: Vector2) -> void:
	if content == "specimen":
		spawn("specimen", Vector2(at.x, FLOOR_Y - 26.0), true)
	elif LOOT.has(content):
		_loot(content, Vector2(at.x, FLOOR_Y - 20.0))
#endregion


#region riddles
func _riddles() -> void:
	for r: Array in data["riddles"]:
		_sign(r[0], r[1], false)
	if data.has("board"):
		_light_board(data["board"])
	if data.has("sensor"):
		_sensor(data["sensor"])
	if data.has("cards"):
		var cards := _piece("cards", PuzzleChoice.new(), data["cards"], "cards")
		cards.failed.connect(func() -> void: spawn("orderly", _behind_hero(), true))
	if data.has("cryo"):
		_piece("cryo", PuzzleWeight.new(), data["cryo"], "cryo")
	if data.has("capsules"):
		var caps := LabCapsules.new()
		_piece("capsules", caps, data["capsules"], "capsules")
		# Deferred: the glass breaks inside a bullet's physics callback.
		caps.broken.connect(func(at: Vector2) -> void: spawn("specimen", at + Vector2(0.0, -10.0), true), CONNECT_DEFERRED)
		caps.solved.connect(func() -> void: _speak(data["spared"] if caps.spared == 3 else data["killed"]))
		caps.all_spared.connect(func() -> void: _loot("armor", Vector2(2090.0, FLOOR_Y - 20.0)))
	if data.has("valves"):
		var jets: Array[LabSteam] = []
		for at: Vector2 in data["jet_wall"]:
			var jet := _steam(at)
			jet.setup(FLOOR_Y - CEILING_Y - 20.0, -1.0, 1.0, 0.0, 0.0)
			jets.append(jet)
		_piece("valves", LabValves.new(), data["valves"], "valves").solved.connect(func() -> void:
			for jet in jets:
				jet.shut_down())


func _piece(id: String, piece: PuzzlePiece, def: Dictionary, door: String) -> PuzzlePiece:
	piece.style = 3
	add_child(piece)
	piece.setup(def)
	pieces[id] = piece
	piece.solved.connect(_open.bind(door))
	return piece


## The cabinet slides forward into the beam and blinds the floor sensor.
func _sensor(def: Dictionary) -> void:
	sensor = _laser(def["x"])
	sensor.setup(CEILING_Y)
	var c := StaticBody2D.new()
	c.set_script(CABINET_SCRIPT)
	c.set("shift", float(def["x"]) - float(def["cabinet"]))
	c.position = Vector2(def["cabinet"], FLOOR_Y)
	c.z_index = 2
	add_child(c)
	c.connect("pushed", func() -> void:
		await get_tree().create_timer(0.4).timeout
		if not is_inside_tree():
			return
		sensor.shut_down()
		_open("laser"))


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


func _sign(key: String, x: float, is_log: bool) -> void:
	var s := RiddleSign.new()
	s.key = key
	s.style = 3
	s.is_log = is_log
	s.bounds = _bounds
	s.position = Vector2(x, FLOOR_Y)
	add_child(s)
#endregion


#region story
func _story() -> void:
	for l: Array in data["logs"]:
		_sign(l[0], l[1], true)
	for x: float in data["beacons"]:
		var b := BEACON_SCENE.instantiate()
		b.position = Vector2(x, FLOOR_Y)
		add_child(b)
	for l: Array in data["loot"]:
		_loot(l[0], l[1])
	intercom = LabIntercom.new()
	add_child(intercom)
	for v: Array in data["voice"]:
		LabKit.strip(self, "prop_intercom", 2, 0, Vector2(v[0] + 60.0, 176.0)).z_index = -2


func _speak(pair: Array) -> void:
	intercom.say(pair[0], pair[1])


func _physics_process(_delta: float) -> void:
	var p := level.get("player") as Node2D
	if p == null or bool(p.get("is_dead")):
		return
	for v: Array in data["voice"]:
		if p.global_position.x > v[0] and not _voice_done.has(v[2]):
			_voice_done[v[2]] = true
			intercom.say(v[1], v[2])
			if data.has("keeper") and data["keeper"]["at"] == v[0]:
				_show_keeper(data["keeper"])
	if data.has("wave") and _wave_left < 0 and p.global_position.x > data["wave"]["x"]:
		_start_wave()


## A man in a pale coat walks past behind the observation window.
func _show_keeper(def: Dictionary) -> void:
	var man := LabKit.strip(self, "head_caretaker", 6, 2, def["from"])
	man.z_index = -3
	man.self_modulate = Color(0.62, 0.72, 0.82, 0.0)
	var walk := create_tween()
	walk.tween_property(man, "self_modulate:a", 0.95, 0.5)
	walk.parallel().tween_property(man, "position", def["to"], 5.0)
	walk.parallel().tween_method(func(t: float) -> void: man.frame = 2 + int(t) % 4, 0.0, 28.0, 5.0)
	walk.tween_property(man, "self_modulate:a", 0.0, 0.5)
	walk.tween_callback(man.queue_free)


func _start_wave() -> void:
	var foes: Array = data["wave"]["foes"]
	_wave_left = foes.size()
	AudioManager.play_sfx("code_bad", 0.0, 0.0)
	level.get("hud").show_toast(Loc.t("lab_lockdown"), Color(1.0, 0.45, 0.35), 2.4)
	for f: Array in foes:
		var e := spawn(f[0], Vector2(f[1], FLOOR_Y - 4.0))
		PuzzlePiece.burst(self, e.position + Vector2(0.0, -8.0), GUARD_VIOLET, 14)
		e.connect("died", func(_d: Node2D) -> void:
			_wave_left -= 1
			if _wave_left == 0:
				_open("wave")
				_speak(data["after_wave"]))
#endregion


func _loot(what: String, at: Vector2) -> void:
	var item := LOOT_SCENE.instantiate()
	item.set("bonus_type", LOOT[what])
	item.position = at
	level.get_node("Pickups").call_deferred("add_child", item)


func _behind_hero() -> Vector2:
	var x: float = (level.get("player") as Node2D).global_position.x
	return Vector2(clampf(x - 150.0, 1180.0, 1660.0), FLOOR_Y - 4.0)


## optional foes come from traps and mistakes; they never count towards the sector total.
func spawn(kind: String, at: Vector2, optional: bool = false) -> Node2D:
	var c: Dictionary = CAST[kind]
	var e: Node2D = load("res://scenes/%s.tscn" % c["scene"]).instantiate()
	for key: String in c["set"]:
		e.set(key, c["set"][key])
	if not str(c["skin"]).is_empty():
		e.set_meta("skin", c["skin"])
	if optional:
		e.set_meta("optional_ambush", true)
		PuzzlePiece.burst(self, at + Vector2(0.0, -8.0), GUARD_VIOLET, 14)
	e.position = at
	level.call("register_spawned_enemy", e)
	return e

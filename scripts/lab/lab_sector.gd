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
const HAZMAT_TEX: Texture2D = preload("res://assets/sprites/player_hazmat.png")
const LOOT: Dictionary = {"heart": 0, "armor": 1, "coins": 2}
const GUARD_VIOLET := Color(0.78, 0.38, 0.95)
## The vaccinated staff is quicker and tougher than the infected people upstairs.
const CAST: Dictionary = {
	"orderly": {"scene": "enemy_infected_man1", "skin": "lab_orderly", "set": {"max_hp": 14, "chase_speed": 98.0, "coin_reward": 22}},
	"porter": {"scene": "enemy_infected_man2", "skin": "lab_porter", "set": {"max_hp": 20, "coin_reward": 28}},
	"specimen": {"scene": "enemy_infected_man1", "skin": "lab_specimen", "set": {"max_hp": 11, "chase_speed": 112.0, "lunge_speed": 185.0, "coin_reward": 24}},
	"worker": {"scene": "enemy_infected_man3", "skin": "lab_worker", "set": {"max_hp": 18, "coin_reward": 32}},
	"rat": {"scene": "enemy_proto_rat", "skin": "", "set": {}},
	"clone": {"scene": "enemy_infected_soldier", "skin": "lab_clone", "set": {"coin_reward": 40}},
	"clone_guard": {"scene": "enemy_infected_sbu", "skin": "lab_clone_guard", "set": {"coin_reward": 60}},
	"archivist": {"script": "enemy_lab_archivist", "skin": "", "set": {}},
	"bot": {"script": "enemy_lab_bot", "skin": "", "set": {}},
	"double": {"script": "enemy_lab_double", "skin": "", "set": {}},
	"drone_small": {"scene": "enemy_virus2", "skin": "lab_drone", "set": {"max_hp": 14, "coin_reward": 34, "projectile_speed": 170.0}},
	"snapper": {"script": "enemy_lab_plant", "skin": "", "set": {}},
	"mortar": {"script": "enemy_lab_plant", "skin": "", "set": {"mortar": true, "max_hp": 20, "coin_reward": 32}},
	"robot": {"script": "enemy_lab_robot", "skin": "", "set": {}},
	"drone": {"scene": "enemy_virus2", "skin": "lab_drone", "set": {"max_hp": 60, "coin_reward": 90, "shoot_cooldown": 1.15, "projectile_speed": 190.0, "move_speed": 84.0, "detect_radius": 360.0}},
}

## The alarm lets the voice finish, but only for this long.
const WAVE_WAIT: float = 6.0

var level: Node2D = null
var data: Dictionary = {}
var doors: Dictionary = {}
var pieces: Dictionary = {}
var zones: LabZones = null
var intercom: LabIntercom = null
var sensor: LabLaser = null
var gas: LabGasZone = null
var sweep: LabSweep = null
var _bounds: Rect2 = Rect2()
var _wave_left: int = -1
var _voice_done: Dictionary = {}
var _wave_wait: float = -1.0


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
	if data.has("arena"):
		var arena := LabArena.new()
		add_child(arena)
		arena.setup(self, data["arena"])
		pieces["arena"] = arena
	if data.has("guard"):
		var g: Array = data["guard"]
		spawn(g[0], Vector2(g[1], FLOOR_Y - g[2])).connect("died", func(_e: Node2D) -> void:
			_open(data.get("guard_door", "drone"))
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
	title.position = Vector2(120.0, 116.0)
	title.size = Vector2(400.0, 40.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.98, 0.95, 0.84))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06))
	title.add_theme_constant_override("outline_size", 4)
	title.modulate.a = 0.0
	level.get("hud").add_child(title)
	# Below the pause menu.
	level.get("hud").move_child(title, 0)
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
	for v: Array in data.get("vines", []):
		var vine := LabVine.new()
		add_child(vine)
		vine.position = Vector2(v[0], FLOOR_Y)
		vine.setup(FLOOR_Y - CEILING_Y, v[1], v[2])
	if data.has("weeds"):
		var weeds := LabWeeds.new()
		add_child(weeds)
		weeds.position.y = FLOOR_Y
		weeds.setup(data["weeds"][0], data["weeds"][1], data["weeds"][2])
	if data.has("sweep"):
		sweep = LabSweep.new()
		add_child(sweep)
		sweep.setup(data["sweep"]["rect"], data["sweep"]["niches"], data["sweep"]["pause"])
	for q: Array in data.get("pools", []):
		var pool := LabPool.new()
		add_child(pool)
		pool.position = Vector2(q[0] + q[1] * 0.5, FLOOR_Y)
		pool.setup(q[1], Vector2(q[0] - 40.0, FLOOR_Y - 8.0), q[2] if q.size() > 2 else Color(0.36, 0.86, 0.42, 0.72))
	for h: Array in data.get("holo_bridges", []):
		var bridge := LabHoloBridge.new()
		add_child(bridge)
		bridge.position = h[0]
		bridge.setup(h[1], h[2], h[3])
	for h: Array in data.get("holograms", []):
		var holo := LabHologram.new()
		add_child(holo)
		holo.position = Vector2(h[1], FLOOR_Y)
		holo.setup(h[0], h[2])
	for b: Array in data.get("books", []):
		var books := LabBooks.new()
		add_child(books)
		books.position = Vector2(b[0], FLOOR_Y)
		books.setup(b[1])
	for l: Array in data.get("ladders", []):
		var ladder := LabLadder.new()
		add_child(ladder)
		ladder.position.y = FLOOR_Y
		ladder.setup(l[0], l[1])
	for c: Array in data.get("claws", []):
		var claw := LabClaw.new()
		add_child(claw)
		claw.setup(c[0], c[1], c[2], CEILING_Y + 34.0, c[3], c[4])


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
	if data.has("gas"):
		gas = LabGasZone.new()
		_piece("gas", gas, data["gas"], "gas")
	if data.has("suit"):
		_suit_locker(data["suit"])
	if data.has("spray"):
		var spray := PuzzleOrbs.new()
		# The orb sheet has frames for the first three biomes; the beacon look fits a sprinkler head.
		spray.style = 2
		add_child(spray)
		spray.setup(data["spray"])
		pieces["spray"] = spray
		spray.solved.connect(_open.bind("spray"))
	if data.has("clean"):
		var clean := LabDisinfection.new()
		clean.style = 3
		add_child(clean)
		var def: Dictionary = (data["clean"] as Dictionary).duplicate()
		def["door"] = doors["clean"]
		clean.setup(def)
		pieces["clean"] = clean
	if data.has("airlocks"):
		var locks := LabAirlocks.new()
		locks.style = 3
		add_child(locks)
		locks.setup({"doors": (data["airlocks"]["doors"] as Array).map(func(id: String) -> LabDoor: return doors[id]), "consoles": data["airlocks"]["consoles"]})
		pieces["airlocks"] = locks
	if data.has("records"):
		_piece("records", LabRecords.new(), data["records"], "records")
	if data.has("code"):
		_piece("code", LabCode.new(), data["code"], "code")
	if data.has("pendulum"):
		_pendulum(data["pendulum"])
	if data.has("anomalies"):
		_anomalies(data["anomalies"])
	if data.has("energy"):
		_piece("energy", LabFormula.new(), data["energy"], "energy")
	if data.has("vats"):
		var vats := LabVats.new()
		_piece("vats", vats, data["vats"], "vats")
		vats.may_spawn = func() -> bool: return get_tree().get_nodes_in_group("lab_clones").size() < 2
		vats.clone_ready.connect(func(at: Vector2) -> void: spawn("clone", at + Vector2(0.0, -10.0), true).add_to_group("lab_clones"))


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


## Bonus gallery: never blocks the way.
func _pendulum(def: Dictionary) -> void:
	var t := PuzzleTargets.new()
	t.style = 3
	add_child(t)
	t.setup(def)
	pieces["pendulum"] = t
	t.solved.connect(func() -> void:
		for i in 3:
			_loot("coins", (def["bell"] as Vector2) + Vector2(24.0 + 24.0 * i, -20.0)))


## Every room hides one digit. The first two open their own door, all three wake the keypad.
func _anomalies(def: Dictionary) -> void:
	var pad := _piece("keypad", LabKeypad.new(), {"pts": def["keypad"]}, "keypad") as LabKeypad
	var rooms: Array[LabAnomaly] = []
	for r: Dictionary in def["rooms"]:
		var a := LabAnomaly.new()
		a.style = 3
		add_child(a)
		a.setup({"items": r["items"], "floor": FLOOR_Y})
		rooms.append(a)
		a.solved.connect(func() -> void:
			if r.has("door"):
				_open(r["door"])
			if rooms.all(func(q: LabAnomaly) -> bool: return q.done):
				var digits: Array[int] = []
				for q in rooms:
					digits.append(q.digit)
				pad.wake(digits))
	pieces["anomalies"] = rooms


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
		(level.get("player").get_node("Sprite2D") as Sprite2D).texture = HAZMAT_TEX
		AudioManager.play_sfx("shield_ready", -2.0, 0.03)
		level.get("hud").show_toast(Loc.t("lab_hint_suit"), Color(0.96, 0.92, 0.5), 3.0)
		_open("suit"))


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
	intercom.hud = level.get("hud")
	add_child(intercom)
	if data.has("npc"):
		_gardener(data["npc"])
	for v: Array in data["voice"]:
		LabKit.strip(self, "prop_intercom", 2, 0, Vector2(v[0] + 60.0, 176.0)).z_index = -2


## A vaccinated neighbour who does not fight. Talks, one line per question.
func _gardener(def: Dictionary) -> void:
	var s := PuzzleSwitch.new()
	s.prompt_key = "lab_talk"
	add_child(s)
	s.position = def["at"]
	var who: String = def.get("who", "gardener")
	s.strip = LabKit.strip(s, who, 4, 0, Vector2(0.0, -15.0))
	var idle := create_tween().set_loops()
	for f in 4:
		idle.tween_callback(func() -> void: s.strip.frame = f)
		idle.tween_interval(0.28)
	var lines: Array = def["lines"]
	var told: Array[int] = [0]
	s.used.connect(func(_i: int) -> void:
		if intercom.is_talking():
			return
		intercom.say("voice_" + who, lines[told[0]])
		told[0] = mini(told[0] + 1, lines.size() - 1))


func _speak(pair: Array) -> void:
	intercom.say(pair[0], pair[1])


func _physics_process(delta: float) -> void:
	var p := level.get("player") as Node2D
	if p == null or bool(p.get("is_dead")):
		return
	for v: Array in data["voice"]:
		if p.global_position.x > v[0] and not _voice_done.has(v[2]):
			_voice_done[v[2]] = true
			if data.has("keeper") and data["keeper"]["at"] == v[0]:
				_show_keeper(data["keeper"], v)
			else:
				intercom.say(v[1], v[2])
	if pieces.has("vats") and p.global_position.x > 1110.0:
		(pieces["vats"] as LabVats).awake = true
	if data.has("wave") and _wave_left < 0 and p.global_position.x > data["wave"]["x"]:
		if _wave_wait < 0.0:
			_wave_wait = WAVE_WAIT if StoryBeat.first_time("wave%d" % level.get("level_index"), level.get("level_index")) else 0.0
		_wave_wait = maxf(0.0, _wave_wait - delta)
		if _wave_wait <= 0.0 or not intercom.is_talking():
			_start_wave()


## A man in a pale coat walks past behind the observation window.
## The first time the fight waits and the camera shows him: he is far ahead of a busy hero.
func _show_keeper(def: Dictionary, voice: Array) -> void:
	var n: int = level.get("level_index")
	var beat: StoryBeat = StoryBeat.open(level) if StoryBeat.first_time("keeper%d" % n, n) else null
	if beat == null:
		intercom.say(voice[1], voice[2])
		_pass_by(def)
		return
	intercom.hush()
	var man := LabKit.strip(self, "head_caretaker", 6, 2, def["from"])
	man.process_mode = Node.PROCESS_MODE_ALWAYS
	man.z_index = -3
	man.self_modulate = Color(0.85, 0.92, 1.0, 0.0)
	var mid: Vector2 = ((def["from"] as Vector2) + (def["to"] as Vector2)) * 0.5
	await beat.look(Vector2(mid.x, 180.0), 0.6)
	await beat.glide(1.6, func(k: float) -> void:
		man.self_modulate.a = minf(1.0, k * 4.0)
		man.position = (def["from"] as Vector2).lerp(mid, k).round()
		man.frame = 2 + int(k * 10.0) % 4)
	if not is_inside_tree() or not is_instance_valid(beat):
		return
	# He stops and looks at the hero.
	man.frame = 0
	man.flip_h = true
	await beat.say(voice[1], voice[2])
	if not is_inside_tree() or not is_instance_valid(beat):
		return
	man.flip_h = false
	man.process_mode = Node.PROCESS_MODE_INHERIT
	await beat.close()
	if not is_inside_tree():
		return
	var walk := man.create_tween()
	walk.tween_property(man, "position", def["to"], 1.8)
	walk.parallel().tween_method(func(t: float) -> void: man.frame = 2 + int(t) % 4, 0.0, 11.0, 1.8)
	walk.tween_property(man, "self_modulate:a", 0.0, 0.4)
	walk.tween_callback(man.queue_free)


func _pass_by(def: Dictionary) -> void:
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


## Used by the boss arena.
func drop_loot(what: String, at: Vector2) -> void:
	_loot(what, at)


func _loot(what: String, at: Vector2) -> void:
	var item := LOOT_SCENE.instantiate()
	item.set("bonus_type", LOOT[what])
	item.position = at
	level.get_node("Pickups").call_deferred("add_child", item)


func _behind_hero() -> Vector2:
	var x: float = (level.get("player") as Node2D).global_position.x
	return Vector2(clampf(x - 150.0, 1180.0, 1660.0), FLOOR_Y - 4.0)


## Foes that jump around the hero stay inside the room they were born in.
func _fit_room(e: Node2D, x: float) -> void:
	for r: Array in data["rooms"]:
		if x >= r[1] and x < r[1] + r[2]:
			e.set("left_x", r[1] + 22.0)
			e.set("right_x", r[1] + r[2] - 22.0)
			if "axis_x" in e:
				e.set("axis_x", r[1] + r[2] * 0.5)


## optional foes come from traps and mistakes; they never count towards the sector total.
func spawn(kind: String, at: Vector2, optional: bool = false) -> Node2D:
	var c: Dictionary = CAST[kind]
	var e: Node2D = load("res://scripts/lab/%s.gd" % c["script"]).new() if c.has("script") else load("res://scenes/%s.tscn" % c["scene"]).instantiate()
	for key: String in c["set"]:
		e.set(key, c["set"][key])
	if not str(c["skin"]).is_empty():
		e.set_meta("skin", c["skin"])
	if optional:
		e.set_meta("optional_ambush", true)
		PuzzlePiece.burst(self, at + Vector2(0.0, -8.0), GUARD_VIOLET, 14)
	e.position = at
	if kind in ["archivist", "double"]:
		_fit_room(e, at.x)
	if e.has_signal("hushed"):
		e.connect("hushed", func() -> void: zones.blackout(4.5))
	level.call("register_spawned_enemy", e)
	return e

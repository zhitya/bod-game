class_name PuzzleDirector
extends Node2D

## Builds the riddles and lit-up dens of a sector from PuzzleData, links them to gates and rewards,
## and brings in the enemies that belong to a riddle. Runtime building keeps 30 level scenes free of copies.

const GATE_SCRIPT: Script = preload("res://scripts/world/world_gate.gd")
const DEN_SCRIPT: Script = preload("res://scripts/world/dark_subroom.gd")
const LOOT_SCENE: PackedScene = preload("res://scenes/world/dark_zone_pickup.tscn")
const MAX_FAIL_WAVES: int = 2
const SPAWN_CLEAR_PX: float = 64.0

var level: Node2D = null
var style: int = 0
var pieces: Array[PuzzlePiece] = []


static func install(p_level: Node2D) -> void:
	var n: int = int(p_level.get("level_index"))
	if not PuzzleData.SECTORS.has(n):
		return
	var d := PuzzleDirector.new()
	d.name = "Puzzles"
	d.level = p_level
	d.style = clampi((n - 1) / 10, 0, 2)
	p_level.get_node("World").add_child(d)
	for def: Dictionary in PuzzleData.SECTORS[n]:
		d._build(def)
	if PuzzleData.DENS.has(n):
		d._build_den(PuzzleData.DENS[n])


func _build(def: Dictionary) -> void:
	var note: Array = def.get("sign", [])
	if not note.is_empty():
		var s := RiddleSign.new()
		s.key = note[0]
		s.style = style
		s.bounds = level.get("level_bounds")
		s.position = note[1]
		add_child(s)
	var piece: PuzzlePiece = null
	match str(def["t"]):
		"orbs": piece = PuzzleOrbs.new()
		"weight": piece = PuzzleWeight.new()
		"cipher", "hatch": piece = PuzzleChoice.new()
		"windows": piece = PuzzleWindows.new()
		"drop": piece = PuzzleDrop.new()
		"targets": piece = PuzzleTargets.new()
	if piece == null:
		return
	piece.style = style
	add_child(piece)
	piece.setup(def)
	pieces.append(piece)

	var gate: Node = null
	if def.has("new_gate"):
		gate = _make_gate(def["new_gate"])
	elif def.has("gate"):
		for g in get_tree().get_nodes_in_group("world_gates"):
			if level.is_ancestor_of(g) and str(g.get("gate_id")) == def["gate"]:
				gate = g
				gate.set("required_unlocks", int(gate.get("required_unlocks")) + 1)

	var at: Vector2 = _anchor(def)
	var wave: String = str(def.get("wave", "solve"))
	var foes: Array = def.get("foes", [])
	var fails: Array[int] = [0]
	piece.solved.connect(func() -> void:
		if gate != null:
			gate.call("register_unlock")
			if not gate.get("is_open"):
				_toast("pz_lock_done", Color(0.6, 0.95, 0.7))
		else:
			_toast("pz_solved", Color(0.6, 0.95, 0.7))
		if def.has("loot"):
			_drop_loot(str(def["loot"]), at)
		if wave == "solve":
			_send(foes, at))
	if wave == "lift":
		piece.lifted.connect(func() -> void:
			if fails[0] == 0:
				fails[0] = 1
				_send(foes, at))
	elif wave == "fail":
		piece.failed.connect(func() -> void:
			if fails[0] < MAX_FAIL_WAVES:
				fails[0] += 1
				_send(foes, at))


func _anchor(def: Dictionary) -> Vector2:
	if def.has("plate"):
		return def["plate"]
	if def.has("bell"):
		return def["bell"]
	var pts: Array = def.get("pts", [])
	return pts[pts.size() / 2] if not pts.is_empty() else Vector2.ZERO


func _make_gate(spec: Array) -> Node:
	var g := StaticBody2D.new()
	g.set_script(GATE_SCRIPT)
	g.set("gate_id", "riddle_%d" % int(spec[0]))
	g.set("height_tiles", int(spec[1]))
	g.set("biome_style", 1 if style == 0 else 2)
	add_child(g)
	g.global_position = Vector2(float(spec[0]), 320.0)
	# A hanging vine or wire in the same column would poke through the closed gate.
	for box: String in ["World/Mechanics", "World/Hazards", "World"]:
		var host := level.get_node_or_null(box)
		if host == null:
			continue
		for h in host.get_children():
			if h is Node2D and absf((h as Node2D).global_position.x - float(spec[0])) < 12.0 and h.scene_file_path.contains("hazard_") and not h.scene_file_path.contains("pit"):
				h.queue_free()
	return g


func _build_den(def: Dictionary) -> void:
	var room: Node2D = null
	for host in [level.get_node_or_null("World/Mechanics"), level.get_node_or_null("World")]:
		if host == null or room != null:
			continue
		for c in host.get_children():
			if c.get_script() == DEN_SCRIPT:
				room = c
				break
	if room == null:
		room = Node2D.new()
		room.set_script(DEN_SCRIPT)
		add_child(room)
	room.call("resize", def["center"], def["size"])
	room.set("flicker", bool(def.get("flicker", false)))
	var light := DarkRoomLight.new()
	light.style = style
	light.room = room
	add_child(light)
	light.setup(def)
	pieces.append(light)
	light.solved.connect(func() -> void: _toast("pz_light_done", Color(1.0, 0.92, 0.6)))


func _toast(key: String, color: Color) -> void:
	level.get("hud").show_toast(Loc.t(key), color, 2.0)


func _drop_loot(what: String, at: Vector2) -> void:
	var item := LOOT_SCENE.instantiate()
	item.set("bonus_type", {"heart": 0, "armor": 1, "coins": 2}[what])
	item.position = at + Vector2(0.0, -14.0)
	level.get_node("Pickups").call_deferred("add_child", item)


## Puzzle enemies are optional kills: they must never block an "eliminate all" sector.
func _send(foes: Array, at: Vector2) -> void:
	if foes.is_empty():
		return
	_toast("pz_ambush", Color(1.0, 0.45, 0.35))
	var side: float = 1.0
	var step: int = 0
	for pair: Array in foes:
		var file: String = "enemy_%s.tscn" % pair[0]
		var scene: PackedScene = load(("res://scenes/metro/" if str(pair[0]).begins_with("metro_") else "res://scenes/") + file)
		for i in int(pair[1]):
			var spot: Vector2 = _free_spot(at, side, 70.0 + 26.0 * step, str(pair[0]) in ["virus", "virus2", "metro_fly", "metro_wasp"])
			side = -side
			step += 1
			PuzzlePiece.burst(self, spot + Vector2(0.0, -8.0), Color(0.78, 0.38, 0.95), 14)
			get_tree().create_timer(0.55 + 0.25 * step).timeout.connect(_spawn.bind(scene, spot))


func _spawn(scene: PackedScene, spot: Vector2) -> void:
	if not is_inside_tree() or bool(level.get("level_finished")):
		return
	var e: Node2D = scene.instantiate()
	e.set_meta("optional_ambush", true)
	e.position = spot
	level.call("register_spawned_enemy", e)
	if "brain" in e and e.get("brain") != null:
		(e.get("brain") as FoeBrain).alert(6.0)


## Standing room near the riddle, away from the hero and not over a pit or inside a wall.
func _free_spot(at: Vector2, side: float, start: float, flies: bool) -> Vector2:
	var hero := level.get("player") as Node2D
	var b: Rect2 = level.get("level_bounds")
	var space := get_world_2d().direct_space_state
	for ring in 6:
		for s: float in [side, -side]:
			var x: float = at.x + s * (start + ring * 28.0)
			if x < b.position.x + 30.0 or x > b.end.x - 30.0 or absf(x - hero.global_position.x) < SPAWN_CLEAR_PX:
				continue
			var from := Vector2(at.x, at.y - 16.0)
			if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, Vector2(x, at.y - 16.0), 1)).is_empty():
				continue
			if flies:
				return Vector2(x, at.y - 48.0)
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, at.y - 16.0), Vector2(x, at.y + 130.0), 1))
			if not hit.is_empty() and (hit["position"] as Vector2).y < FoeBrain.PIT_Y:
				return hit["position"] + Vector2(0.0, -2.0)
	return at + Vector2(0.0, -20.0)

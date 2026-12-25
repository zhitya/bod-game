class_name PuzzleWeight
extends PuzzlePiece

## Weight riddle: put the load on the plate. With "hero_plate" the hero must stand on a second plate at the same moment.
## "bridge" lowers a small deck over a pit once the plate is down.

const PLATE_OF: Dictionary = {0: 0, 1: 0, 2: 1, 3: 1, 4: 2, 5: 2, 6: 3, 7: 3, 8: 3}

var cargo: HeavyCargo = null
var plate_at: Vector2 = Vector2.ZERO
var hero_at: Vector2 = Vector2.INF
var _plate: Sprite2D = null
var _hero_plate: Sprite2D = null
var _bridge: Dictionary = {}


func setup(def: Dictionary) -> void:
	var kind: int = int(def.get("kind", 0))
	var frame: int = int(PLATE_OF[kind]) * 2
	plate_at = def["plate"]
	_plate = add_strip(self, "plate", 8, frame, Vector2.ZERO)
	_plate.global_position = plate_at + Vector2(0.0, -5.0)
	if def.has("hero_plate"):
		hero_at = def["hero_plate"]
		_hero_plate = add_strip(self, "plate", 8, frame, Vector2.ZERO)
		_hero_plate.global_position = hero_at + Vector2(0.0, -5.0)
	_bridge = def.get("bridge", {})
	cargo = HeavyCargo.make(self, kind, def["cargo"])
	cargo.lifted.connect(func() -> void: lifted.emit())


func _physics_process(_delta: float) -> void:
	if done:
		return
	var d: Vector2 = cargo.global_position - plate_at
	var loaded: bool = cargo.resting() and absf(d.x) <= 17.0 and absf(d.y) <= 6.0
	_plate.frame = _plate.frame - _plate.frame % 2 + (1 if loaded else 0)
	var stands: bool = true
	if _hero_plate != null:
		var p := hero()
		stands = p != null and p.is_on_floor() and absf(p.global_position.x - hero_at.x) <= 17.0 and absf(p.global_position.y - hero_at.y) <= 8.0
		_hero_plate.frame = _hero_plate.frame - _hero_plate.frame % 2 + (1 if stands else 0)
	if loaded and stands:
		cargo.locked = true
		AudioManager.play_sfx("lever_clunk", -2.0, 0.04)
		if not _bridge.is_empty():
			_lower_bridge()
		finish()


func _lower_bridge() -> void:
	var w: float = float(_bridge["w"])
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, 6.0)
	cs.shape = r
	cs.one_way_collision = true
	b.add_child(cs)
	add_child(b)
	b.global_position = (_bridge["at"] as Vector2) + Vector2(0.0, 3.0)
	for i in int(w / 8.0):
		var plank := Polygon2D.new()
		plank.polygon = PackedVector2Array([Vector2(0, -3), Vector2(7, -3), Vector2(7, 2), Vector2(0, 2)])
		plank.color = Color(0.49, 0.34, 0.19) if i % 2 == 0 else Color(0.42, 0.28, 0.15)
		plank.position.x = -w * 0.5 + 8.0 * i
		b.add_child(plank)
	var y: float = b.position.y
	b.position.y = y - 60.0
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(b, "position:y", y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

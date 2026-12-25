class_name PuzzleDrop
extends PuzzlePiece

## Chain weight: shoot the hook, the concrete block falls through rotten boards onto the plate and crushes whoever stands below.

const GRAVITY: float = 700.0
const CRUSH: int = 14

var _hook: ShootNode = null
var _block: Sprite2D = null
var _plate: Sprite2D = null
var _plate_at: Vector2 = Vector2.ZERO
var _boards: Array[Polygon2D] = []
var _v: float = 0.0
var _falling: bool = false
var _crushed: Array[Node] = []


func setup(def: Dictionary) -> void:
	_plate_at = def["plate"]
	var top: float = float(def["top"])
	_plate = add_strip(self, "plate", 8, 2, Vector2.ZERO)
	_plate.global_position = _plate_at + Vector2(0.0, -5.0)
	_block = add_strip(self, "cargo", 9, 3, Vector2.ZERO)
	_block.global_position = Vector2(_plate_at.x, top + 34.0)
	for y: float in def.get("boards", []):
		var b := Polygon2D.new()
		b.polygon = PackedVector2Array([Vector2(-20, -5), Vector2(20, -5), Vector2(20, -1), Vector2(-20, -1)])
		b.color = Color(0.45, 0.30, 0.17)
		add_child(b)
		b.global_position = Vector2(_plate_at.x, y)
		_boards.append(b)
	_hook = ShootNode.make(self, "hook", 2, 0, Vector2(_plate_at.x, top), Vector2(16.0, 16.0))
	_hook.shot.connect(_on_shot)


func _on_shot(_n: ShootNode, _from: Vector2) -> void:
	if _falling or done:
		return
	_falling = true
	_hook.strip.frame = 1
	_hook.mute()
	AudioManager.play_sfx("vine_cut", -2.0, 0.05)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _falling or done:
		return
	_v += GRAVITY * delta
	_block.global_position.y += _v * delta
	var y: float = _block.global_position.y + 9.0
	for b in _boards.duplicate():
		if y >= (b as Polygon2D).global_position.y - 5.0:
			burst(self, (b as Polygon2D).global_position, Color(0.55, 0.38, 0.22), 14)
			AudioManager.play_sfx("cargo_hit", -3.0, 0.1)
			_boards.erase(b)
			(b as Polygon2D).queue_free()
	var foes := get_tree().current_scene.get_node_or_null("Entities/Enemies")
	if foes != null:
		for e in foes.get_children():
			if e is Node2D and not (e in _crushed) and e.has_method("take_damage") and absf((e as Node2D).global_position.x - _plate_at.x) < 20.0 and absf((e as Node2D).global_position.y - y) < 16.0:
				_crushed.append(e)
				e.take_damage(CRUSH, _block.global_position)
	if y >= _plate_at.y - 4.0:
		_block.global_position.y = _plate_at.y - 13.0
		_plate.frame = 3
		burst(self, _plate_at, Color(0.7, 0.7, 0.66), 16)
		AudioManager.play_sfx("xmas_rpg_boom", -9.0, 0.05)
		finish()


func _draw() -> void:
	if not _falling and _block != null:
		draw_line(to_local(_hook.global_position), to_local(_block.global_position + Vector2(0.0, -8.0)), Color(0.55, 0.42, 0.28), 1.0)

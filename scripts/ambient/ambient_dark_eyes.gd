extends Node2D

## Grounded creature burrow / wall grate watcher: renders a biome-matched hollow
## (mossy tree-root den in Biome 1, broken brick storm-drain grate in Biome 2) resting
## flush on terrain, with blinking animal eyes inside that retreat when the Hero approaches.

@export var eye_color: Color = Color(0.95, 0.26, 0.24, 1.0)
@export var flee_distance: float = 68.0
## 0 = auto-detect from owning Level's level_index, 1 = Forest Root Hollow, 2 = City Brick Grate.
@export var biome_style: int = 0

const HOLLOW_TEX: Texture2D = preload("res://assets/sprites/ambient/ambient_hollow.png")

var _hidden: bool = false
var _blink_t: float = 1.6
var _blink_closed: bool = false
var _shift_x: float = 0.0
var _hollow_sprite: Sprite2D = null
var _eye_canvas: Node2D = null


func _ready() -> void:
	z_index = -1
	_blink_t = randf_range(1.1, 3.2)
	var use_city: bool = _resolve_is_city()

	# Grounded hollow sprite: row 17 of 20 is the bottom ground outline, so offset y = -8 aligns flush to floor Y.
	_hollow_sprite = Sprite2D.new()
	_hollow_sprite.texture = HOLLOW_TEX
	_hollow_sprite.hframes = 2
	_hollow_sprite.frame = 1 if use_city else 0
	_hollow_sprite.position = Vector2(0.0, -8.0)
	add_child(_hollow_sprite)

	# Draw eyes on a child node above the hollow backing so they gleam out of the dark cavity.
	_eye_canvas = Node2D.new()
	_eye_canvas.position = Vector2(0.0, -7.0 if use_city else -6.0)
	_eye_canvas.draw.connect(_on_eyes_draw)
	add_child(_eye_canvas)


func _resolve_is_city() -> bool:
	if biome_style == 2:
		return true
	if biome_style == 1:
		return false
	var cur: Node = self
	while cur != null:
		if "level_index" in cur:
			return int(cur.get("level_index")) >= 11
		cur = cur.get_parent()
	return GameState.current_level_index >= 11


func _process(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p := players[0] as Node2D
		var d: float = p.global_position.distance_to(global_position)
		if d < flee_distance:
			if not _hidden:
				_hidden = true
				_eye_canvas.queue_redraw()
			return
		elif _hidden and d > flee_distance * 1.65:
			_hidden = false
			_eye_canvas.queue_redraw()

	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink_closed = not _blink_closed
		_blink_t = 0.13 if _blink_closed else randf_range(1.7, 3.6)
		if not _blink_closed:
			_shift_x = float(randi_range(-2, 2))
		_eye_canvas.queue_redraw()


func _on_eyes_draw() -> void:
	if _hidden or _blink_closed:
		return
	var glow_col := Color(eye_color.r, eye_color.g, eye_color.b, 0.26)
	# Subtle outer eye glow inside the dark cavity
	_eye_canvas.draw_rect(Rect2(_shift_x - 4.0, -2.0, 4.0, 3.0), glow_col)
	_eye_canvas.draw_rect(Rect2(_shift_x + 1.0, -2.0, 4.0, 3.0), glow_col)
	# Crisp 2x1 / 2x2 glowing pupils
	_eye_canvas.draw_rect(Rect2(_shift_x - 3.0, -1.0, 2.0, 1.5), eye_color)
	_eye_canvas.draw_rect(Rect2(_shift_x + 2.0, -1.0, 2.0, 1.5), eye_color)

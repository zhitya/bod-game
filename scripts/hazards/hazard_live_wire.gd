extends Node2D

## Biome 2 Ceiling Hazard: Hanging Frayed High-Voltage Live Wire descending from
## overpass girders and ruined roofs. Sways like a flexible cable pinned to its
## ceiling insulator and emits periodic electric arc discharges at the exposed tip,
## blocking blind upper-ceiling Jetpack flyovers while rewarding careful timing.

@export var height_tiles: int = 3
@export var contact_damage: int = 1
@export var sway_amplitude_px: float = 5.5
@export var sway_speed: float = 2.05
@export var spark_cycle_sec: float = 2.2

const WIRE_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_live_wire.png")

var _sway_t: float = 0.0
var _phase_offset: float = 0.0
var _spark_timer: float = 0.0
var _is_arcing: bool = false
var _segments: Array[Sprite2D] = []
var _hurt_area: Area2D = null
var _arc_canvas: Node2D = null
var _height_px: float = 48.0
var _tip_pos: Vector2 = Vector2(0.0, 44.0)


func _ready() -> void:
	_phase_offset = global_position.x * 0.047 + global_position.y * 0.031
	_spark_timer = fmod(abs(global_position.x * 0.013), max(0.5, spark_cycle_sec))
	_build_wire()
	_apply_sway_pose(_phase_offset)


func _build_wire() -> void:
	var seg_count: int = max(2, height_tiles)
	_height_px = float(seg_count) * 16.0
	_segments.clear()

	for i in range(seg_count):
		var sp := Sprite2D.new()
		sp.texture = WIRE_TEX
		sp.hframes = 3
		sp.frame = 0 if i == 0 else (2 if i == seg_count - 1 else 1)
		sp.flip_h = (i % 2 == 1) and i > 0 and i < seg_count - 1
		sp.position = Vector2(0.0, 8.0 + float(i) * 16.0)
		add_child(sp)
		_segments.append(sp)

	_arc_canvas = Node2D.new()
	_arc_canvas.z_index = 2
	_arc_canvas.draw.connect(_on_arc_draw)
	add_child(_arc_canvas)

	_hurt_area = Area2D.new()
	_hurt_area.collision_layer = 16
	_hurt_area.collision_mask = 2
	_hurt_area.set_meta("contact_damage", contact_damage)
	var hcs := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(13.0, _height_px - 2.0)
	hcs.shape = hrect
	hcs.position = Vector2(0.0, _height_px * 0.5)
	_hurt_area.add_child(hcs)
	_hurt_area.body_entered.connect(func(b: Node2D) -> void:
		if b != null and b.is_in_group("player") and b.has_method("take_damage"):
			b.take_damage(contact_damage, global_position + _tip_pos, true)
	)
	add_child(_hurt_area)


func _process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_sway_t += dt * sway_speed
	_apply_sway_pose(_sway_t + _phase_offset)

	_spark_timer += dt
	if _spark_timer >= spark_cycle_sec:
		_spark_timer -= spark_cycle_sec
	var now_arcing: bool = _spark_timer >= (spark_cycle_sec - 0.65)
	if now_arcing != _is_arcing or now_arcing:
		_is_arcing = now_arcing
		_arc_canvas.queue_redraw()


func _apply_sway_pose(phase: float) -> void:
	var n: int = _segments.size()
	if n <= 0:
		return
	var primary: float = sin(phase)
	for i in range(n):
		var sp: Sprite2D = _segments[i]
		var t: float = float(i) / float(max(1, n - 1))
		var dx: float = (primary * pow(t, 1.45) + sin(phase * 2.1 - t * 1.8) * 0.18 * t) * sway_amplitude_px
		if i == 0:
			dx *= 0.08
		sp.position.x = dx
		sp.rotation = clampf(-(primary * 0.10 * t), -0.15, 0.15)
		if i == n - 1:
			_tip_pos = Vector2(dx, sp.position.y + 3.0)

	var mid_dx: float = _tip_pos.x * 0.48
	var tilt: float = atan2(-_tip_pos.x, max(16.0, _height_px)) * 0.55
	if _hurt_area != null:
		_hurt_area.position.x = mid_dx
		_hurt_area.rotation = tilt


func _on_arc_draw() -> void:
	if not _is_arcing:
		return
	# Crisp pixel electric arc crackle at the dangling copper tip
	var c_cyan := Color(0.42, 0.96, 1.0, 0.95)
	var c_core := Color(1.0, 0.95, 0.52, 1.0)
	var jitter: float = -2.0 if int(_spark_timer * 24.0) % 2 == 0 else 2.0
	_arc_canvas.draw_line(_tip_pos + Vector2(-4.0, -1.0), _tip_pos + Vector2(jitter, 3.0), c_cyan, 1.5)
	_arc_canvas.draw_line(_tip_pos + Vector2(jitter, 3.0), _tip_pos + Vector2(4.0, -1.0), c_cyan, 1.5)
	_arc_canvas.draw_rect(Rect2(_tip_pos.x + jitter - 1.0, _tip_pos.y + 1.0, 2.0, 2.0), c_core)

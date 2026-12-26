extends Node2D

## Drain that pours in portions. Biome 2: a house drainpipe. Biome 3: a sewer mouth in the tunnel wall.
## Rhythm of the lab steam: drops for WARN_SEC, a stream that hurts for flow_sec, then a pause to run through.
## Colour types: 0 = acid green, 1 = toxic violet (also slows), 2 = rust amber.

enum DripType { ACID_GREEN, TOXIC_VIOLET, RUST_AMBER }

@export var drip_type: DripType = DripType.ACID_GREEN
## Length of the pause between two streams.
@export var interval_sec: float = 2.4
@export var phase_offset: float = 0.0
@export var max_fall_dist: float = 240.0
@export var flow_sec: float = 1.3
@export var sewer: bool = false

const SPOUT_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_spout.png")
const OUTFALL_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_outfall.png")
const FLOW_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_flow.png")
const DROP_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_drip_drop.png")
const WARN_SEC: float = 0.75
const FALL_SPEED: float = 420.0
const HALF_WIDTH: float = 8.0

var _t: float = 0.0
var _anim: float = 0.0
var _floor: float = 0.0
## Upper and lower end of the falling water, measured from the mouth.
var _top: float = 0.0
var _bottom: float = 0.0
var _stream: Sprite2D = null
var _drop: Sprite2D = null
var _splash: CPUParticles2D = null
var _pouring: bool = false

static var _atlas: Array[ImageTexture] = []


func _ready() -> void:
	_t = fposmod(phase_offset + global_position.x * 0.013, cycle())
	var pipe := Sprite2D.new()
	pipe.texture = OUTFALL_TEX if sewer else SPOUT_TEX
	pipe.centered = false
	pipe.position = Vector2(-22.0, -34.0) if sewer else Vector2(-22.0, -92.0)
	# Behind walkways and actors: the pipe belongs to the wall.
	pipe.z_index = -2
	add_child(pipe)
	_stream = Sprite2D.new()
	_stream.texture = _flow_atlas(0)
	_stream.centered = false
	_stream.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_stream.region_enabled = true
	_stream.modulate = _color()
	_stream.z_index = 1
	add_child(_stream)
	_drop = Sprite2D.new()
	_drop.texture = DROP_TEX
	_drop.modulate = _color()
	_drop.visible = false
	add_child(_drop)
	_splash = CPUParticles2D.new()
	_splash.emitting = false
	_splash.amount = 16
	_splash.lifetime = 0.35
	_splash.direction = Vector2(0.0, -1.0)
	_splash.spread = 60.0
	_splash.initial_velocity_min = 25.0
	_splash.initial_velocity_max = 70.0
	_splash.gravity = Vector2(0.0, 260.0)
	_splash.scale_amount_max = 2.0
	_splash.color = _color()
	add_child(_splash)


func cycle() -> float:
	return interval_sec + WARN_SEC + flow_sec


func is_pouring() -> bool:
	return _pouring


## The strip holds four frames side by side; vertical tiling needs each of them as its own texture.
static func _flow_atlas(i: int) -> ImageTexture:
	if _atlas.is_empty():
		var img: Image = FLOW_TEX.get_image()
		for k in 4:
			_atlas.append(ImageTexture.create_from_image(img.get_region(Rect2i(k * 14, 0, 14, 24))))
	return _atlas[i]


func _color() -> Color:
	match drip_type:
		DripType.TOXIC_VIOLET:
			return Color(0.84, 0.34, 1.0, 0.92)
		DripType.RUST_AMBER:
			return Color(1.0, 0.64, 0.22, 0.92)
		_:
			return Color(0.42, 0.98, 0.36, 0.92)


func _measure() -> void:
	var from: Vector2 = global_position + Vector2(0.0, 6.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, max_fall_dist), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
	_floor = max_fall_dist if hit.is_empty() else (hit["position"] as Vector2).y - global_position.y


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_t = fmod(_t + dt, cycle())
	_anim += dt
	var warn: bool = _t >= interval_sec and _t < interval_sec + WARN_SEC
	var was: bool = _pouring
	_pouring = _t >= interval_sec + WARN_SEC
	_drop.visible = warn
	if warn:
		if _floor <= 0.0 or _t - dt < interval_sec:
			_measure()
		var k: float = fmod((_t - interval_sec) / 0.25, 1.0)
		_drop.position.y = k * k * _floor
	if _pouring and not was:
		_top = 0.0
		_bottom = 0.0
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p != null and p.global_position.distance_to(global_position) < 300.0:
			AudioManager.play_sfx("drip_plop", -3.0, 0.08, 120)
	if _pouring:
		_bottom = minf(_floor, _bottom + FALL_SPEED * dt)
	else:
		_top = minf(_floor, _top + FALL_SPEED * dt)
	var len_px: float = maxf(0.0, _bottom - _top)
	_stream.visible = len_px > 1.0
	_splash.emitting = _stream.visible and _bottom >= _floor - 1.0
	if not _stream.visible:
		return
	_stream.texture = _flow_atlas(3 - int(_anim * 16.0) % 4)
	_stream.position = Vector2(-7.0, _top)
	_stream.region_rect = Rect2(0.0, 0.0, 14.0, len_px)
	_splash.position.y = _floor - 2.0
	_hurt()


func _hurt() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null or bool(p.get("is_dead")):
		return
	var d: Vector2 = p.global_position + Vector2(0.0, -7.0) - global_position
	if absf(d.x) > HALF_WIDTH + 3.0 or d.y < _top - 6.0 or d.y > _bottom + 6.0:
		return
	if float(p.get("invuln_timer")) <= 0.0:
		p.call("take_damage", 1.0, global_position + Vector2(0.0, d.y), true)
		if drip_type == DripType.TOXIC_VIOLET:
			p.call("apply_slow_debuff", 1.5)

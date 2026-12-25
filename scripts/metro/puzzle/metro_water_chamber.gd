extends Node2D

## Pump chamber: activate() moves the water between low_y and high_y (level-space heights).
## A trolley floats on the surface and carries the hero; done_paths fire when the level settles.
## Position marks the chamber's left edge at y = 0.

@export var width_px: float = 240.0
@export var low_y: float = 320.0
@export var high_y: float = 160.0
@export var starts_high: bool = false
@export var move_sec: float = 5.0
@export var has_trolley: bool = true
@export var trolley_x: float = 120.0
## Optional prop that rides on the trolley deck, such as the pump valve itself.
@export var passenger_path: NodePath
@export var done_paths: Array[NodePath] = []

const SURFACE_TEX: Texture2D = preload("res://assets/sprites/metro/prop_water_surface.png")
const TROLLEY_TEX: Texture2D = preload("res://assets/sprites/metro/prop_float_trolley.png")
const DRAFT: float = 6.0

var level_y: float = 320.0
var moving: bool = false
var _bottom: float = 320.0
var _area: Area2D = null
var _shape: CollisionShape2D = null
var _trolley: AnimatableBody2D = null
var _anim: float = 0.0


func _ready() -> void:
	z_index = 3
	_bottom = maxf(low_y, high_y)
	level_y = high_y if starts_high else low_y
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	_area.add_child(_shape)
	add_child(_area)
	_area.body_entered.connect(func(b: Node2D) -> void:
		if b.has_method("enter_water"):
			b.enter_water())
	_area.body_exited.connect(func(b: Node2D) -> void:
		if b.has_method("exit_water"):
			b.exit_water())
	if has_trolley:
		_trolley = AnimatableBody2D.new()
		_trolley.collision_layer = 1
		_trolley.collision_mask = 0
		_trolley.sync_to_physics = false
		var sp := Sprite2D.new()
		sp.texture = TROLLEY_TEX
		sp.position = Vector2(0.0, 7.0)
		_trolley.add_child(sp)
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(96.0, 16.0)
		cs.shape = rect
		cs.position = Vector2(0.0, 8.0)
		_trolley.add_child(cs)
		add_child(_trolley)
	_sync()


func activate() -> void:
	if moving:
		return
	moving = true
	AudioManager.play_sfx("boss2_overheat", -4.0, 0.05)
	var goal: float = low_y if is_equal_approx(level_y, high_y) else high_y
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(_set_level, level_y, goal, move_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		moving = false
		for path in done_paths:
			var n: Node = get_node_or_null(path)
			if n != null and n.has_method("open_gate"):
				n.open_gate()
			elif n != null and n.has_method("activate"):
				n.activate())


func _set_level(y: float) -> void:
	level_y = y
	_sync()


func _sync() -> void:
	var depth: float = maxf(0.0, _bottom - level_y)
	(_shape.shape as RectangleShape2D).size = Vector2(width_px, maxf(1.0, depth - 4.0))
	_shape.position = Vector2(width_px * 0.5, _bottom - maxf(1.0, depth - 4.0) * 0.5)
	_shape.disabled = depth < 8.0
	if _trolley != null:
		# The deck rests on the floor until the water is deep enough to lift it.
		_trolley.position = Vector2(trolley_x, minf(_bottom - 16.0, level_y - DRAFT))
		var rider: Node2D = get_node_or_null(passenger_path) as Node2D
		if rider != null:
			rider.global_position = _trolley.global_position
	queue_redraw()


func _process(delta: float) -> void:
	_anim += delta
	queue_redraw()


func _draw() -> void:
	var depth: float = _bottom - level_y
	if depth < 2.0:
		return
	var f: float = float(int(_anim / 0.28) % 2) * 32.0
	var x: float = 0.0
	while x < width_px:
		var w: float = minf(32.0, width_px - x)
		draw_texture_rect_region(SURFACE_TEX, Rect2(x, level_y - 1.0, w, minf(16.0, depth + 1.0)), Rect2(f, 0.0, w, minf(16.0, depth + 1.0)))
		x += 32.0
	if depth > 15.0:
		draw_rect(Rect2(0.0, level_y + 15.0, width_px, depth - 15.0), Color(0.18, 0.44, 0.48, 0.588))

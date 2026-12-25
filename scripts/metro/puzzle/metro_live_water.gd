extends Area2D

## Shallow flood with a live cable in it: hurts every contact until activate() cuts the power.
## Position marks the BOTTOM-LEFT corner on the floor.

@export var width_px: float = 320.0
@export var depth_px: float = 18.0
@export var damage: float = 1.0

const SURFACE_TEX: Texture2D = preload("res://assets/sprites/metro/prop_water_surface.png")

var live: bool = true
var _player: Node2D = null
var _anim: float = 0.0
var _hit_timer: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = 3
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width_px, depth_px - 4.0)
	cs.shape = rect
	cs.position = Vector2(width_px * 0.5, -(depth_px - 4.0) * 0.5)
	add_child(cs)
	body_entered.connect(func(b: Node2D) -> void:
		if b.is_in_group("player"):
			_player = b
			_hit_timer = 0.0
			b.enter_water())
	body_exited.connect(func(b: Node2D) -> void:
		if b == _player:
			b.exit_water()
			_player = null)


func activate() -> void:
	live = false
	AudioManager.play_sfx("boss2_overheat", -6.0, 0.05)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not live or _player == null:
		return
	_hit_timer -= delta
	if _hit_timer <= 0.0:
		_hit_timer = 0.9
		_player.take_damage(damage, Vector2.ZERO)
		AudioManager.play_sfx("hit_armor_ricochet", -4.0, 0.2, 200)


func _process(delta: float) -> void:
	_anim += delta
	queue_redraw()


func _draw() -> void:
	var f: float = float(int(_anim / 0.28) % 2) * 32.0
	var x: float = 0.0
	while x < width_px:
		var w: float = minf(32.0, width_px - x)
		draw_texture_rect_region(SURFACE_TEX, Rect2(x, -depth_px, w, minf(16.0, depth_px)), Rect2(f, 0.0, w, minf(16.0, depth_px)))
		x += 32.0
	if depth_px > 15.0:
		draw_rect(Rect2(0.0, -depth_px + 16.0, width_px, depth_px - 16.0), Color(0.18, 0.44, 0.48, 0.588))
	if not live:
		return
	# Crawling arcs mark the danger; the pattern jumps every few frames.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_anim * 12.0)
	for i in range(int(width_px / 46.0)):
		var p := Vector2(rng.randf_range(4.0, width_px - 30.0), -depth_px + rng.randf_range(-3.0, 2.0))
		for k in range(4):
			var q: Vector2 = p + Vector2(rng.randf_range(4.0, 8.0), rng.randf_range(-5.0, 5.0))
			q.y = clampf(q.y, -depth_px - 8.0, -depth_px + 4.0)
			draw_line(p, q, Color(0.72, 0.94, 1.0, 0.9), 1.0)
			p = q

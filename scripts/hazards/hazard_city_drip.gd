extends Node2D

## Biome 2 City Hazard: Colored Dripping Drops from buildings, pipes, and bridge trusses.
## Color-coded types: 0 = Acid Green (1 dmg), 1 = Toxic Violet (1 dmg + slow), 2 = Rust Amber (cosmetic/splash knock).
## Droplet visibly swells for 0.65s before detaching and falls scaled by GameState.enemy_time_scale.

enum DripType { ACID_GREEN, TOXIC_VIOLET, RUST_AMBER }

@export var drip_type: DripType = DripType.ACID_GREEN
@export var interval_sec: float = 2.4
@export var phase_offset: float = 0.0
@export var max_fall_dist: float = 240.0

const EMITTER_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_drip_emitter.png")
const DROP_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_drip_drop.png")

var _timer: float = 1.0
var _swelling: bool = false
var _swell_t: float = 0.0
var _preview_drop: Sprite2D = null
var _active_drops: Array[Dictionary] = []


func _ready() -> void:
	var em := Sprite2D.new()
	em.texture = EMITTER_TEX
	em.position = Vector2(0.0, 4.0)
	add_child(em)

	_preview_drop = Sprite2D.new()
	_preview_drop.texture = DROP_TEX
	_preview_drop.position = Vector2(0.0, 9.0)
	_preview_drop.modulate = _get_color()
	_preview_drop.scale = Vector2.ZERO
	add_child(_preview_drop)
	_timer = max(0.3, interval_sec * 0.5 + phase_offset)


func _get_color() -> Color:
	match drip_type:
		DripType.TOXIC_VIOLET:
			return Color(0.84, 0.34, 1.0, 1.0)
		DripType.RUST_AMBER:
			return Color(1.0, 0.64, 0.22, 1.0)
		_:
			return Color(0.42, 0.98, 0.36, 1.0)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	if not _swelling:
		_timer -= dt
		if _timer <= 0.0:
			_swelling = true
			_swell_t = 0.0
	else:
		_swell_t += dt
		var s: float = clampf(_swell_t / 0.65, 0.1, 1.15)
		_preview_drop.scale = Vector2(s, s)
		if _swell_t >= 0.65:
			_swelling = false
			_preview_drop.scale = Vector2.ZERO
			_timer = interval_sec
			_spawn_falling_drop()

	# Advance falling drops and check World floor / Player hits
	var space := get_world_2d().direct_space_state
	var col: Color = _get_color()
	var i: int = _active_drops.size() - 1
	while i >= 0:
		var d_rec: Dictionary = _active_drops[i]
		var sp: Sprite2D = d_rec["sprite"]
		var vy: float = min(215.0, float(d_rec["vy"]) + 380.0 * dt)
		d_rec["vy"] = vy
		var prev_g: Vector2 = sp.global_position
		var next_g: Vector2 = prev_g + Vector2(0.0, vy * dt)
		var q := PhysicsRayQueryParameters2D.create(prev_g, next_g, 1 | 2)
		var hit: Dictionary = space.intersect_ray(q)
		var remove_drop: bool = false
		if not hit.is_empty():
			var collider: Object = hit.get("collider")
			if collider is Node2D and (collider as Node2D).is_in_group("player"):
				_hit_player(collider as Node2D, hit["position"])
			_spawn_splash(hit["position"], col)
			remove_drop = true
		elif next_g.y - global_position.y > max_fall_dist:
			remove_drop = true
		else:
			sp.global_position = next_g
		if remove_drop:
			sp.queue_free()
			_active_drops.remove_at(i)
		i -= 1


func _spawn_falling_drop() -> void:
	var sp := Sprite2D.new()
	sp.texture = DROP_TEX
	sp.modulate = _get_color()
	sp.position = Vector2(0.0, 10.0)
	add_child(sp)
	_active_drops.append({"sprite": sp, "vy": 28.0})


func _hit_player(player_node: Node2D, hit_pos: Vector2) -> void:
	if drip_type == DripType.RUST_AMBER:
		if player_node.has_method("apply_slow_debuff"):
			player_node.apply_slow_debuff(1.0)
		AudioManager.play_sfx("drip_plop", -4.0, 0.12, 90)
		return
	if player_node.has_method("take_damage"):
		player_node.take_damage(1, hit_pos, true)
	if drip_type == DripType.TOXIC_VIOLET and player_node.has_method("apply_slow_debuff"):
		player_node.apply_slow_debuff(1.5)


func _spawn_splash(pos: Vector2, col: Color) -> void:
	var p := CPUParticles2D.new()
	p.global_position = pos
	p.one_shot = true
	p.emitting = true
	p.amount = 5
	p.lifetime = 0.22
	p.explosiveness = 0.95
	p.direction = Vector2(0.0, -1.0)
	p.spread = 75.0
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 42.0
	p.gravity = Vector2(0.0, 160.0)
	p.color = col
	get_tree().current_scene.add_child(p)
	get_tree().create_timer(0.28).timeout.connect(p.queue_free)
	AudioManager.play_sfx("drip_plop", -13.0, 0.18, 220)

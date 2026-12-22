extends StaticBody2D

## Biome 1 Hazard Tier 3: Organic Thorny Hanging Vine suspended flush from ceilings,
## canopy arches, or platform undersides. Features a 3-part braided vine sprite
## (root crown, alternating thorny stem segments, curled tendril tip) and natural
## pendulum wave swaying. When severable=true, shooting its pulsing amber spore bulb severs it.

@export var height_tiles: int = 4
@export var contact_damage: int = 1
@export var severable: bool = false
@export var bulb_hp: float = 6.0
@export var sway_amplitude_px: float = 5.0
@export var sway_speed: float = 1.85

const VINE_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_thorny_vine.png")
const BULB_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_vine_bulb.png")

var _cut: bool = false
var _hp: float = 6.0
var _sway_t: float = 0.0
var _phase_offset: float = 0.0
var _segments: Array[Sprite2D] = []
var _bulb_sprite: Sprite2D = null
var _solid_shape: CollisionShape2D = null
var _hurt_area: Area2D = null
var _flash_t: float = 0.0
var _height_px: float = 64.0


func _ready() -> void:
	_hp = bulb_hp
	_phase_offset = global_position.x * 0.041 + global_position.y * 0.023
	# Layer 1 (World) blocks movement & bullets; Layer 3 (Enemies) when severable so bullets call take_damage.
	collision_layer = 5 if severable else 1
	collision_mask = 0
	_build_vine()
	_apply_sway_pose(0.0)


func _build_vine() -> void:
	var seg_count: int = max(2, height_tiles)
	_height_px = float(seg_count) * 16.0
	_segments.clear()

	for i in range(seg_count):
		var sp := Sprite2D.new()
		sp.texture = VINE_TEX
		sp.hframes = 3
		if i == 0:
			sp.frame = 0
		elif i == seg_count - 1:
			sp.frame = 2
			sp.flip_h = (i % 2 == 1)
		else:
			sp.frame = 1
			sp.flip_h = (i % 2 == 1)
		sp.position = Vector2(0.0, 8.0 + float(i) * 16.0)
		add_child(sp)
		_segments.append(sp)

	if severable:
		_bulb_sprite = Sprite2D.new()
		_bulb_sprite.texture = BULB_TEX
		_bulb_sprite.position = Vector2(0.0, 10.0)
		add_child(_bulb_sprite)

	# Solid inner stem collision blocking hero & enemies
	_solid_shape = CollisionShape2D.new()
	var srect := RectangleShape2D.new()
	srect.size = Vector2(8.0, _height_px - 2.0)
	_solid_shape.shape = srect
	_solid_shape.position = Vector2(0.0, _height_px * 0.5)
	add_child(_solid_shape)

	# Thorn hurtbox tracking the swaying vine curve
	_hurt_area = Area2D.new()
	_hurt_area.collision_layer = 16
	_hurt_area.collision_mask = 2
	_hurt_area.set_meta("contact_damage", contact_damage)
	var hcs := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(14.0, _height_px - 2.0)
	hcs.shape = hrect
	hcs.position = Vector2(0.0, _height_px * 0.5)
	_hurt_area.add_child(hcs)
	_hurt_area.body_entered.connect(func(b: Node2D) -> void:
		if not _cut and b != null and b.is_in_group("player") and b.has_method("take_damage"):
			b.take_damage(contact_damage, global_position + Vector2(0.0, _height_px * 0.5), true)
	)
	add_child(_hurt_area)


func _process(delta: float) -> void:
	if _cut:
		return
	_sway_t += delta * GameState.enemy_time_scale * sway_speed
	_apply_sway_pose(_sway_t + _phase_offset)

	if _bulb_sprite != null:
		if _flash_t > 0.0:
			_flash_t -= delta
			_bulb_sprite.modulate = Color(2.0, 2.0, 1.4, 1.0) if _flash_t > 0.0 else Color.WHITE
			_bulb_sprite.scale = Vector2.ONE
		else:
			var pulse: float = 1.0 + 0.07 * sin((_sway_t + _phase_offset) * 2.4)
			_bulb_sprite.scale = Vector2(pulse, pulse)


## Apply natural pendulum-like flexible wave sway pinned at (0, 0) ceiling anchor.
func _apply_sway_pose(phase: float) -> void:
	var n: int = _segments.size()
	if n <= 0:
		return
	var primary: float = sin(phase)
	var tip_dx: float = 0.0
	for i in range(n):
		var sp: Sprite2D = _segments[i]
		# Keep ceiling crown anchored flush at top while lower vine segments swing smoothly
		var t: float = float(i) / float(max(1, n - 1))
		var bend: float = pow(t, 1.35)
		var flutter: float = sin(phase * 1.85 - t * 2.1) * 0.24 * t
		var dx: float = (primary * bend + flutter) * sway_amplitude_px
		if i == 0:
			dx *= 0.12
		sp.position.x = dx
		sp.rotation = clampf(-(primary * 0.09 * (0.3 + 0.7 * t)), -0.14, 0.14)
		if i == n - 1:
			tip_dx = dx

	if _bulb_sprite != null:
		_bulb_sprite.position.x = primary * 0.45

	# Tilt and shift collision slightly around top anchor so hitbox matches the visible swaying liana
	var mid_dx: float = tip_dx * 0.46
	var tilt: float = atan2(-tip_dx, max(16.0, _height_px)) * 0.55
	if _solid_shape != null:
		_solid_shape.position.x = mid_dx
		_solid_shape.rotation = tilt
	if _hurt_area != null:
		_hurt_area.position.x = mid_dx
		_hurt_area.rotation = tilt


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if not severable or _cut or amount <= 0.0:
		return
	_hp -= amount
	_flash_t = 0.09
	AudioManager.play_sfx("enemy_hit", -6.0, 0.08, 60)
	if _hp <= 0.0:
		_cut = true
		AudioManager.play_sfx("vine_cut", -2.5, 0.05)
		_spawn_cut_particles()
		queue_free()


func _spawn_cut_particles() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0.0, _height_px * 0.4)
	p.one_shot = true
	p.emitting = true
	p.amount = 10
	p.lifetime = 0.36
	p.explosiveness = 0.92
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(4.0, _height_px * 0.35)
	p.spread = 180.0
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 52.0
	p.gravity = Vector2(0.0, 180.0)
	p.color = Color(0.38, 0.72, 0.32, 0.95)
	scene_root.add_child(p)
	get_tree().create_timer(0.42).timeout.connect(p.queue_free)

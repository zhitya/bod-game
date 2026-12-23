extends Area2D

## Closed-bottom Pit Hazard placed inside ground pits across Biome 1 and Biome 2:
## pit_style 0 = Bubbling Toxic Acid Basin (Biome 1, animated 3-frame meniscus + rising vapor bubbles).
## pit_style 1 = Crushed Urban Trash & Jagged Rebar Pit (Biome 2, varied rubble & steel spikes).
## pit_style 2 = Dump-metro refuse pit (Biome 3, wet trash and insect husks).
## Position marks the BOTTOM-CENTER of the pit floor (y = 352.0); sprites span 28px upward (y = 324..352).

@export var width_tiles: int = 3
@export var pit_style: int = 0

const TEX_ACID: Texture2D = preload("res://assets/sprites/hazards/hazard_pit_acid.png")
const TEX_REBAR: Texture2D = preload("res://assets/sprites/hazards/hazard_pit_rebar.png")
const TEX_DUMP: Texture2D = preload("res://assets/sprites/hazards/hazard_pit_dump.png")

var _sprites: Array[Sprite2D] = []
var _anim_t: float = 0.0
var _frame_offset: int = 0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 6  # Detect Player (Layer 2) and Enemies (Layer 3)
	z_index = 2

	var count: int = max(1, width_tiles)
	var total_w: float = float(count) * 16.0
	var tex: Texture2D = TEX_ACID if pit_style == 0 else (TEX_DUMP if pit_style == 2 else TEX_REBAR)
	for i in range(count):
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.hframes = 3
		sp.frame = (i * 2 + count) % 3
		sp.position = Vector2(-total_w * 0.5 + 8.0 + float(i) * 16.0, -14.0)
		add_child(sp)
		_sprites.append(sp)

	# Recessed hitbox (10px below the y=320 cliff edge) so ledge coyote-jumps never clip unfairly
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(max(10.0, total_w - 6.0), 18.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -9.0)
	add_child(cs)

	if pit_style == 0:
		var fumes := CPUParticles2D.new()
		fumes.position = Vector2(0.0, -24.0)
		fumes.amount = max(4, count * 2)
		fumes.lifetime = 0.95
		fumes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fumes.emission_rect_extents = Vector2(max(6.0, total_w * 0.42), 2.0)
		fumes.direction = Vector2(0.0, -1.0)
		fumes.spread = 18.0
		fumes.gravity = Vector2(0.0, -10.0)
		fumes.initial_velocity_min = 7.0
		fumes.initial_velocity_max = 16.0
		fumes.color = Color(0.68, 1.0, 0.28, 0.70)
		fumes.scale_amount_min = 1.0
		fumes.scale_amount_max = 2.0
		add_child(fumes)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if pit_style != 0:
		return
	var dt: float = delta * GameState.enemy_time_scale
	_anim_t += dt
	if _anim_t >= 0.24:
		_anim_t = 0.0
		_frame_offset = (_frame_offset + 1) % 3
		for i in range(_sprites.size()):
			_sprites[i].frame = (_frame_offset + i) % 3


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body != null and is_instance_valid(body):
			_trigger_contact(body)


func _on_body_entered(body: Node2D) -> void:
	if body != null and is_instance_valid(body):
		_spawn_contact_fx(body.global_position)
		_trigger_contact(body)


func _trigger_contact(body: Node2D) -> void:
	var lvl: Node = null
	var cur: Node = get_parent()
	while cur != null:
		if cur.has_method("trigger_pit_fall"):
			lvl = cur
			break
		cur = cur.get_parent()
	if lvl == null and get_tree() != null:
		var cs_root := get_tree().current_scene
		if cs_root != null and cs_root.has_method("trigger_pit_fall"):
			lvl = cs_root
	if lvl != null:
		lvl.trigger_pit_fall(body, pit_style == 0)
	elif body.has_method("take_damage"):
		body.take_damage(1.0 if body.is_in_group("player") else 9999.0)


func _spawn_contact_fx(hit_pos: Vector2) -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = Vector2(clampf(hit_pos.x, global_position.x - width_tiles * 8.0, global_position.x + width_tiles * 8.0), global_position.y - 22.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 14
	burst.lifetime = 0.34
	burst.explosiveness = 0.92
	burst.direction = Vector2(0.0, -1.0)
	burst.spread = 58.0
	burst.initial_velocity_min = 38.0
	burst.initial_velocity_max = 88.0
	burst.gravity = Vector2(0.0, 190.0)
	burst.color = Color(0.62, 1.0, 0.24, 0.95) if pit_style == 0 else (Color(0.62, 0.52, 0.38, 0.95) if pit_style == 2 else Color(0.88, 0.62, 0.36, 0.95))
	burst.scale_amount_min = 1.4
	burst.scale_amount_max = 2.4
	parent_node.add_child(burst)
	get_tree().create_timer(0.42).timeout.connect(burst.queue_free)

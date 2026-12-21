extends Area2D

## Sticky Slime puddle placed across Biomes 1 & 2.
## Slows hero movement (~48%) and jump (~74%) and disables dash while wading;
## when is_acidic=true (late sectors), also deals 1 damage every 1.3s to lingering players.

@export var width_tiles: int = 2
@export var is_acidic: bool = false
@export var slime_tint: Color = Color(0.55, 0.96, 0.36, 0.92)
@export var acid_damage: int = 1

const SLIME_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_slime.png")

var _sprites: Array[Sprite2D] = []
var _anim_t: float = 0.0
var _frame_idx: int = 0
var _player_inside: Node2D = null
var _acid_timer: float = 0.65


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # Detect Player body
	var count: int = max(1, int(ceil(float(width_tiles) / 2.0)))
	var total_w: float = float(count) * 32.0
	var tint: Color = Color(0.84, 0.98, 0.22, 0.95) if is_acidic else slime_tint
	for i in range(count):
		var sp := Sprite2D.new()
		sp.texture = SLIME_TEX
		sp.hframes = 3
		sp.frame = i % 3
		sp.modulate = tint
		sp.position = Vector2(-total_w * 0.5 + 16.0 + float(i) * 32.0, -4.0)
		add_child(sp)
		_sprites.append(sp)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(max(14.0, total_w - 4.0), 8.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -4.0)
	add_child(cs)

	if is_acidic:
		var fumes := CPUParticles2D.new()
		fumes.position = Vector2(0.0, -6.0)
		fumes.amount = 6
		fumes.lifetime = 0.85
		fumes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fumes.emission_rect_extents = Vector2(total_w * 0.45, 2.0)
		fumes.direction = Vector2(0.0, -1.0)
		fumes.gravity = Vector2(0.0, -8.0)
		fumes.initial_velocity_min = 8.0
		fumes.initial_velocity_max = 18.0
		fumes.color = Color(0.82, 1.0, 0.28, 0.72)
		add_child(fumes)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_anim_t += dt
	if _anim_t >= 0.28:
		_anim_t = 0.0
		_frame_idx = (_frame_idx + 1) % 3
		for i in range(_sprites.size()):
			_sprites[i].frame = (_frame_idx + i) % 3

	if is_acidic and _player_inside != null and is_instance_valid(_player_inside):
		_acid_timer -= dt
		if _acid_timer <= 0.0:
			_acid_timer = 1.30
			if _player_inside.has_method("take_damage"):
				_player_inside.take_damage(acid_damage, global_position, true)


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		_player_inside = body
		_acid_timer = 0.65
		if body.has_method("enter_slime"):
			body.enter_slime()


func _on_body_exited(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		if _player_inside == body:
			_player_inside = null
		if body.has_method("exit_slime"):
			body.exit_slime()

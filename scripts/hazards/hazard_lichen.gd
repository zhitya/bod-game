extends Area2D

## Biome 1 Hazard Tier 1: Surface Lichen (must be jumped over).
## Deals contact damage to the player and flags unsafe ground so pit-respawn never saves on lichen.

@export var contact_damage: int = 1
@export var width_tiles: int = 2

const LICHEN_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_lichen.png")

var _sprites: Array[Sprite2D] = []
var _anim_timer: float = 0.0
var _frame_idx: int = 0


func _ready() -> void:
	collision_layer = 16  # Layer 5 (EnemyBullets/Hazards) so player Hurtbox detects contact_damage
	collision_mask = 2    # Detect Player body for unsafe-ground tracking
	set_meta("contact_damage", contact_damage)
	_build_visual_and_shape()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _build_visual_and_shape() -> void:
	var count: int = max(1, int(ceil(float(width_tiles) / 2.0)))
	var total_w: float = float(count) * 32.0
	for i in range(count):
		var sp := Sprite2D.new()
		sp.texture = LICHEN_TEX
		sp.hframes = 2
		sp.frame = i % 2
		sp.position = Vector2(-total_w * 0.5 + 16.0 + float(i) * 32.0, -5.0)
		add_child(sp)
		_sprites.append(sp)

	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(max(12.0, total_w - 6.0), 6.0)
	cs.shape = shape
	cs.position = Vector2(0.0, -3.0)
	add_child(cs)


func _process(delta: float) -> void:
	_anim_timer += delta * GameState.enemy_time_scale
	if _anim_timer >= 0.45:
		_anim_timer = 0.0
		_frame_idx = 1 - _frame_idx
		for i in range(_sprites.size()):
			_sprites[i].frame = (_frame_idx + i) % 2


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		if body.has_method("enter_unsafe_ground"):
			body.enter_unsafe_ground()
		if body.has_method("take_damage"):
			body.take_damage(contact_damage, global_position, true)


func _on_body_exited(body: Node2D) -> void:
	if body != null and body.is_in_group("player") and body.has_method("exit_unsafe_ground"):
		body.exit_unsafe_ground()

extends StaticBody2D

## Biome 1 Hazard Tier 2: Predatory Long-Leaf ambush plant.
## Lies low until the player approaches (or periodic readiness), telegraphs with a 0.55s magenta shudder,
## then snaps upright to 42px. Shooting it during telegraph/strike wilts it for 4.0s.

enum PlantState { IDLE, TELEGRAPH, STRIKE, COOLDOWN, WILTED }

@export var detect_radius: float = 92.0
@export var contact_damage: int = 1
@export var max_hp: float = 4.0
@export var periodic_interval: float = 3.4

const PLANT_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_longleaf.png")

var state: PlantState = PlantState.IDLE
var state_timer: float = 0.0
var periodic_timer: float = 1.6
var hp: float = 4.0
var _sprite: Sprite2D = null
var _hurt_area: Area2D = null
var _hurt_shape: CollisionShape2D = null
var _shoot_shape: CollisionShape2D = null
var _flash_timer: float = 0.0


func _ready() -> void:
	hp = max_hp
	collision_layer = 4   # Layer 3 (Enemies) so player bullets can wilt it!
	collision_mask = 0
	periodic_timer = randf_range(0.8, periodic_interval)

	_sprite = Sprite2D.new()
	_sprite.texture = PLANT_TEX
	_sprite.hframes = 4
	_sprite.frame = 0
	_sprite.position = Vector2(0.0, -22.0)
	add_child(_sprite)

	_shoot_shape = CollisionShape2D.new()
	var srect := RectangleShape2D.new()
	srect.size = Vector2(14.0, 14.0)
	_shoot_shape.shape = srect
	_shoot_shape.position = Vector2(0.0, -8.0)
	add_child(_shoot_shape)

	_hurt_area = Area2D.new()
	_hurt_area.collision_layer = 16
	_hurt_area.collision_mask = 2
	_hurt_area.set_meta("contact_damage", 0)
	_hurt_shape = CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(12.0, 36.0)
	_hurt_shape.shape = hrect
	_hurt_shape.position = Vector2(0.0, -20.0)
	_hurt_shape.disabled = true
	_hurt_area.add_child(_hurt_shape)
	_hurt_area.body_entered.connect(_on_hurt_body_entered)
	add_child(_hurt_area)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	if _flash_timer > 0.0:
		_flash_timer -= delta
		_sprite.modulate = Color(2.0, 1.4, 1.8, 1.0) if _flash_timer > 0.0 else Color.WHITE

	match state:
		PlantState.IDLE:
			_sprite.frame = 0
			_sprite.position.x = 0.0
			_set_strike_active(false)
			periodic_timer -= dt
			var player := _get_player()
			var near: bool = player != null and player.global_position.distance_to(global_position) <= detect_radius and abs(player.global_position.y - global_position.y) <= 64.0
			if near or periodic_timer <= 0.0:
				state = PlantState.TELEGRAPH
				state_timer = 0.55
		PlantState.TELEGRAPH:
			_sprite.frame = 1
			_sprite.position.x = sin(state_timer * 65.0) * 1.6
			state_timer -= dt
			if state_timer <= 0.0:
				state = PlantState.STRIKE
				state_timer = 0.65
				_sprite.position.x = 0.0
				_set_strike_active(true)
				AudioManager.play_sfx("plant_snap", -5.0, 0.08, 120)
		PlantState.STRIKE:
			_sprite.frame = 2
			state_timer -= dt
			if state_timer <= 0.0:
				state = PlantState.COOLDOWN
				state_timer = 1.65
				_set_strike_active(false)
		PlantState.COOLDOWN:
			_sprite.frame = 0
			state_timer -= dt
			if state_timer <= 0.0:
				state = PlantState.IDLE
				periodic_timer = periodic_interval
		PlantState.WILTED:
			_sprite.frame = 3
			_sprite.position.x = 0.0
			_set_strike_active(false)
			state_timer -= dt
			if state_timer <= 0.0:
				hp = max_hp
				state = PlantState.IDLE
				periodic_timer = periodic_interval


func _set_strike_active(active: bool) -> void:
	_hurt_shape.disabled = not active
	_hurt_area.set_meta("contact_damage", contact_damage if active else 0)
	var rect := _shoot_shape.shape as RectangleShape2D
	if rect != null:
		rect.size = Vector2(14.0, 38.0) if active else Vector2(14.0, 14.0)
		_shoot_shape.position = Vector2(0.0, -20.0) if active else Vector2(0.0, -8.0)


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if state == PlantState.WILTED or amount <= 0.0:
		return
	hp -= amount
	_flash_timer = 0.10
	AudioManager.play_sfx("enemy_hit", -7.0, 0.10, 60)
	if hp <= 0.0:
		state = PlantState.WILTED
		state_timer = 4.0
		AudioManager.play_sfx("vine_cut", -4.0, 0.06)


func _on_hurt_body_entered(body: Node2D) -> void:
	if state == PlantState.STRIKE and body != null and body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(contact_damage, global_position, true)


func _get_player() -> Node2D:
	var list := get_tree().get_nodes_in_group("player")
	return list[0] as Node2D if not list.is_empty() else null

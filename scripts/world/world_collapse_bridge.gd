extends StaticBody2D

## Creative Extra #3: Collapsing Rotted Bridge (Biome 1) / Cracked Concrete Catwalk (Biome 2).
## Stepping on it triggers a 0.55s tremble warning with falling dust, collapses for 4.5s, then reforms.

enum BridgeState { SOLID, SHAKING, GONE }

@export var biome_style: int = 1
@export var shake_duration: float = 0.55
@export var respawn_duration: float = 4.5

const TEX_B1: Texture2D = preload("res://assets/sprites/world/world_collapse_b1.png")
const TEX_B2: Texture2D = preload("res://assets/sprites/world/world_collapse_b2.png")

var state: BridgeState = BridgeState.SOLID
var _timer: float = 0.0
var _sprite: Sprite2D = null
var _col: CollisionShape2D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0

	_sprite = Sprite2D.new()
	_sprite.texture = TEX_B2 if biome_style >= 2 else TEX_B1
	add_child(_sprite)

	_col = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(46.0, 8.0)
	_col.shape = rect
	_col.one_way_collision = true
	add_child(_col)

	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var scs := CollisionShape2D.new()
	var srect := RectangleShape2D.new()
	srect.size = Vector2(44.0, 6.0)
	scs.shape = srect
	scs.position = Vector2(0.0, -6.0)
	sensor.add_child(scs)
	sensor.body_entered.connect(_on_stepped_on)
	add_child(sensor)


func _on_stepped_on(body: Node2D) -> void:
	if state == BridgeState.SOLID and body != null and body.is_in_group("player"):
		state = BridgeState.SHAKING
		_timer = shake_duration
		AudioManager.play_sfx("lever_clunk", -8.0, 0.14, 140)


func _process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	match state:
		BridgeState.SHAKING:
			_timer -= dt
			_sprite.position.x = sin(_timer * 70.0) * 1.8
			if _timer <= 0.0:
				state = BridgeState.GONE
				_timer = respawn_duration
				_sprite.visible = false
				_sprite.position.x = 0.0
				_col.set_deferred("disabled", true)
				AudioManager.play_sfx("vine_cut", -5.0, 0.08)
		BridgeState.GONE:
			_timer -= dt
			if _timer <= 0.0:
				state = BridgeState.SOLID
				_sprite.visible = true
				_sprite.modulate = Color(1.0, 1.0, 1.0, 0.3)
				_col.set_deferred("disabled", false)
				var tw := create_tween()
				tw.tween_property(_sprite, "modulate:a", 1.0, 0.35)

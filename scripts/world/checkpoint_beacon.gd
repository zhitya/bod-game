extends Area2D

## Mid-level Checkpoint Beacon (Option 1A) for long multi-floor sectors.
## Touching the beacon lights it cyan, plays a chime, registers the respawn point in level.gd,
## and heals +1 HP on Normal difficulty on first activation.

const CP_TEX: Texture2D = preload("res://assets/sprites/world/world_checkpoint.png")

var activated: bool = false
var _sprite: Sprite2D = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # Detect Player
	z_index = -1

	_sprite = Sprite2D.new()
	_sprite.texture = CP_TEX
	_sprite.hframes = 2
	_sprite.frame = 0
	_sprite.position = Vector2(0.0, -14.0)
	add_child(_sprite)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18.0, 28.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -14.0)
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if activated or body == null or not body.is_in_group("player"):
		return
	activated = true
	_sprite.frame = 1
	AudioManager.play_sfx("checkpoint_chime", -2.5, 0.04)
	_spawn_burst()
	var lvl := get_tree().current_scene
	if lvl != null and lvl.has_method("activate_checkpoint"):
		lvl.activate_checkpoint(global_position + Vector2(0.0, -8.0))


func _spawn_burst() -> void:
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0.0, -22.0)
	p.one_shot = true
	p.emitting = true
	p.amount = 14
	p.lifetime = 0.45
	p.explosiveness = 0.92
	p.spread = 180.0
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 70.0
	p.gravity = Vector2(0.0, -20.0)
	p.color = Color(0.42, 0.96, 1.0, 1.0)
	get_tree().current_scene.add_child(p)
	get_tree().create_timer(0.55).timeout.connect(p.queue_free)

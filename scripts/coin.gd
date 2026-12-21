extends CharacterBody2D

@export var value: int = 10
@export var gravity: float = 520.0
@export var magnet_radius: float = 72.0
@export var magnet_speed: float = 215.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var pickup_area: Area2D = $PickupArea

var _anim_timer: float = 0.0
var _collected: bool = false
var _player: Node2D = null


func _ready() -> void:
	pickup_area.body_entered.connect(_on_pickup_body_entered)
	# Small upward pop so coins scatter satisfyingly on enemy defeat
	velocity = Vector2(randf_range(-42.0, 42.0), randf_range(-145.0, -95.0))


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_anim_timer += delta
	if _anim_timer >= 0.11:
		_anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % 4

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D

	var pulled: bool = false
	if _player != null and not _player.get("is_dead"):
		var target: Vector2 = _player.global_position + Vector2(0.0, -7.0)
		var dist: float = global_position.distance_to(target)
		var effective_radius: float = max(magnet_radius, GameState.get_magnet_radius())
		if dist <= effective_radius:
			pulled = true
			var dir: Vector2 = (target - global_position).normalized()
			var effective_speed: float = magnet_speed * (1.28 if GameState.magnet_level >= 2 else (1.14 if GameState.magnet_level == 1 else 1.0))
			velocity = velocity.move_toward(dir * effective_speed, 1050.0 * delta)

	if not pulled:
		if not is_on_floor():
			velocity.y += gravity * delta
		else:
			velocity.x = move_toward(velocity.x, 0.0, 260.0 * delta)

	move_and_slide()


func _on_pickup_body_entered(body: Node2D) -> void:
	if _collected:
		return
	if body.is_in_group("player") and not body.get("is_dead"):
		_collected = true
		GameState.add_run_coins(value)
		AudioManager.play_coin_pickup()
		_spawn_sparkle()
		queue_free()


func _spawn_sparkle() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = global_position
	p.one_shot = true
	p.emitting = true
	p.amount = 6
	p.lifetime = 0.2
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 50.0
	p.gravity = Vector2.ZERO
	p.color = Color(0.96, 0.77, 0.24, 1.0)
	parent_node.add_child(p)
	get_tree().create_timer(0.28).timeout.connect(p.queue_free)

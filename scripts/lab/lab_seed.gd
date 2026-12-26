class_name LabSeed
extends Area2D

## Thorny seed on a ballistic arc. A bullet cannot stop it, a step aside can.

const GRAVITY: float = 520.0

var velocity: Vector2 = Vector2.ZERO
var _life: float = 3.0


func launch(from: Vector2, to: Vector2, time: float) -> void:
	position = from
	velocity = Vector2((to.x - from.x) / time, (to.y - from.y) / time - 0.5 * GRAVITY * time)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 3
	z_index = 3
	set_meta("contact_damage", 1)
	LabKit.strip(self, "seed_shot", 1, 0, Vector2.ZERO)
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	velocity.y += GRAVITY * dt
	position += velocity * dt
	rotation += 9.0 * dt
	_life -= dt
	if _life <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.call("take_damage", 1.0, global_position, false)
	elif velocity.y < 0.0:
		return
	PuzzlePiece.burst(get_parent(), global_position, Color(0.9, 0.75, 0.35), 8)
	queue_free()

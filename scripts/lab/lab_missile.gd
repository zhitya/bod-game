class_name LabMissile
extends Area2D

## Simple straight missile with its own picture: thrown books and the Caretaker's syringes.

var velocity: Vector2 = Vector2.ZERO
var _spin: float = 0.0
var _life: float = 3.2
var _prop: String = ""
var _frames: int = 1
var _strip: Sprite2D = null


func launch(prop: String, frames: int, from: Vector2, p_velocity: Vector2, spin: float = 0.0) -> void:
	_prop = prop
	_frames = frames
	position = from
	velocity = p_velocity
	_spin = spin


func _ready() -> void:
	collision_layer = 16
	collision_mask = 3
	z_index = 3
	set_meta("contact_damage", 1)
	_strip = LabKit.strip(self, _prop, _frames, 0, Vector2.ZERO)
	if _spin == 0.0:
		rotation = velocity.angle()
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	position += velocity * dt
	rotation += _spin * dt
	_life -= dt
	_strip.frame = int(_life * 10.0) % _frames
	if _life <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.call("take_damage", 1.0, global_position, false)
	PuzzlePiece.burst(get_parent(), global_position, Color(0.84, 0.7, 0.95), 7)
	queue_free()

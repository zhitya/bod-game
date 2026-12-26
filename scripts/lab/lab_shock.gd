class_name LabShock
extends Area2D

## Low wave of violet spikes that runs along the floor after the mutant lands. One jump clears it.

const SPEED: float = 175.0

var dir: float = 1.0
var _life: float = 2.0
var _strip: Sprite2D = null


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	z_index = 2
	set_meta("contact_damage", 1)
	_strip = LabKit.strip(self, "prop_shock", 2, 0, Vector2(0.0, -11.0))
	_strip.flip_h = dir < 0.0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20.0, 14.0)
	cs.shape = r
	cs.position.y = -7.0
	add_child(cs)
	body_entered.connect(func(b: Node2D) -> void: b.call("take_damage", 1.0, global_position, false))


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	position.x += SPEED * dir * dt
	_life -= dt
	_strip.frame = int(_life * 12.0) % 2
	_strip.modulate.a = minf(1.0, _life * 2.5)
	if _life <= 0.0 or position.x < 20.0 or position.x > 780.0:
		queue_free()

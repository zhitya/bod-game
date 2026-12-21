extends Area2D

## Inter Virus sweeping tentacle slash (bigger & longer reach, base 2 damage).
@export var damage: int = 2
@export var duration: float = 0.42
@export var lunge_speed: float = 95.0

@onready var sprite: Sprite2D = $Sprite2D

var facing: float = -1.0
var _elapsed: float = 0.0
var _hit_player: bool = false


func setup(p_facing: float, p_damage: int = 2) -> void:
	facing = -1.0 if p_facing < 0.0 else 1.0
	damage = p_damage


func _ready() -> void:
	set_meta("contact_damage", damage)
	sprite.flip_h = facing < 0.0
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_elapsed += dt
	# Sweeps forward aggressively to extend reach!
	position.x += facing * lunge_speed * dt
	var t: float = clampf(_elapsed / max(0.01, duration), 0.0, 1.0)
	if t < 0.30:
		sprite.frame = 0
	elif t < 0.72:
		sprite.frame = 1
	else:
		sprite.frame = 2
	if _elapsed >= duration:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _hit_player:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		_hit_player = true
		body.take_damage(damage, global_position, true)


func _on_area_entered(area: Area2D) -> void:
	if _hit_player:
		return
	var p := area.get_parent()
	if p != null and p.is_in_group("player") and p.has_method("take_damage"):
		_hit_player = true
		p.take_damage(damage, global_position, true)

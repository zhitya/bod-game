extends Area2D

## Blazing crescent sword wave unleashed by Boss Hell Lord.
## Travels horizontally across the arena, forcing jumps/jetpack dodges, and respects enemy_time_scale.

@export var speed: float = 225.0
@export var damage: int = 2
@export var lifetime: float = 2.4

@onready var sprite: Sprite2D = $Sprite2D

var direction: float = -1.0
var _anim_timer: float = 0.0
var _life_timer: float = 0.0
var _has_hit_player: bool = false


func setup(p_facing: float, p_speed: float = 225.0, p_damage: int = 2) -> void:
	direction = -1.0 if p_facing < 0.0 else 1.0
	speed = p_speed
	damage = p_damage


func _ready() -> void:
	set_meta("contact_damage", damage)
	sprite.flip_h = direction < 0.0
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_life_timer += dt
	if _life_timer >= lifetime:
		queue_free()
		return
	position.x += direction * speed * dt
	_anim_timer += dt
	if _anim_timer >= 0.08:
		_anim_timer = 0.0
		sprite.frame = 1 if sprite.frame == 0 else 0


func _on_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if body.is_in_group("player") and not _has_hit_player:
		_has_hit_player = true
		if body.has_method("take_damage"):
			body.take_damage(damage, global_position, true)
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit_player or area == null:
		return
	var p: Node = area.get_parent()
	if p != null and p.is_in_group("player") and p.has_method("take_damage"):
		_has_hit_player = true
		p.take_damage(damage, global_position, true)
		queue_free()

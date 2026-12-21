extends Area2D

## Telegraphed volcanic lava geyser spawned by Boss Hell Lord during Phase 3.
## Displays a bubbling ground fissure (frame 0) for 0.75 s before erupting into a vertical
## damaging magma column (frames 1-2) for 0.65 s. Respects GameState.enemy_time_scale.

@export var telegraph_duration: float = 0.75
@export var erupt_duration: float = 0.65
@export var damage: int = 2

@onready var sprite: Sprite2D = $Sprite2D
@onready var collider: CollisionShape2D = $CollisionShape2D

var _phase: int = 0  # 0 = telegraph, 1 = erupting
var _timer: float = 0.75
var _anim_timer: float = 0.0
var _dealt_hit: bool = false


func _ready() -> void:
	set_meta("contact_damage", 0)
	_timer = telegraph_duration
	sprite.frame = 0
	collider.disabled = true
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_timer -= dt
	if _phase == 0:
		# Rapid orange-gold pulse warning on the floor before eruption
		_anim_timer += dt
		sprite.modulate = Color(1.6, 1.1, 0.7, 1.0) if int(_anim_timer * 14.0) % 2 == 0 else Color.WHITE
		if _timer <= 0.0:
			_phase = 1
			_timer = erupt_duration
			sprite.modulate = Color.WHITE
			sprite.frame = 1
			set_meta("contact_damage", damage)
			collider.disabled = false
			AudioManager.play_sfx("hell_lava_geyser", -2.5, 0.08, 90, true)
	else:
		_anim_timer += dt
		if _anim_timer >= 0.08:
			_anim_timer = 0.0
			sprite.frame = 2 if sprite.frame == 1 else 1
		if not _dealt_hit:
			for b in get_overlapping_bodies():
				_try_hit_player(b)
		if _timer <= 0.0:
			queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _phase == 1:
		_try_hit_player(body)


func _try_hit_player(body: Node2D) -> void:
	if _dealt_hit or body == null:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		_dealt_hit = true
		body.take_damage(damage, global_position, true)

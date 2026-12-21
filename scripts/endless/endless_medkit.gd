extends Area2D

## Endless Mode Bio-Medkit drop: restores heal_amount HP on touch and bobs gently in place.

@export var heal_amount: int = 1
const TEX: Texture2D = preload("res://assets/sprites/endless/pickup_medkit.png")

var _sprite: Sprite2D = null
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 2
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18.0, 18.0)
	cs.shape = rect
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	_sprite.frame = int(_t * 3.0) % 2
	_sprite.position.y = sin(_t * 4.0) * 2.0


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player") and body.has_method("heal"):
		body.heal(heal_amount)
		AudioManager.play_sfx("checkpoint_chime", -4.0, 0.08)
		queue_free()

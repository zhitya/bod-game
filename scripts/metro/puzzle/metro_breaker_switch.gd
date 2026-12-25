extends MetroInteractable

## One breaker of a MetroBreakerPanel. Frames: symbol * 2 (open), symbol * 2 + 1 (closed).

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_breaker.png")

var symbol: int = 0
var panel: Node = null
var closed: bool = false
var _sprite: Sprite2D = null


func _build() -> void:
	prompt_key = "prompt_breaker"
	_sprite = add_sprite(TEX, 6, Vector2(0.0, -20.0))
	set_closed(false)


func set_closed(on: bool) -> void:
	closed = on
	_sprite.frame = symbol * 2 + (1 if on else 0)


func spark() -> void:
	var burst := CPUParticles2D.new()
	burst.position = Vector2(0.0, -22.0)
	burst.one_shot = true
	burst.amount = 10
	burst.lifetime = 0.35
	burst.explosiveness = 0.95
	burst.spread = 180.0
	burst.initial_velocity_min = 30.0
	burst.initial_velocity_max = 85.0
	burst.gravity = Vector2(0.0, 180.0)
	burst.color = Color(1.0, 0.86, 0.42, 1.0)
	burst.finished.connect(burst.queue_free)
	add_child(burst)
	burst.emitting = true


func _usable() -> bool:
	return not closed and panel != null and not panel.is_solved


func _on_use(_player: Node) -> void:
	panel.press(symbol)

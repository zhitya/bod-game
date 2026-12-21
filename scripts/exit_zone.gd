extends Area2D

## Level exit beacon Area2D that pulses visually and emits reached() once the live player enters.
signal reached

@onready var sprite: Sprite2D = $Sprite2D
var _anim_timer: float = 0.0
var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func reset_trigger() -> void:
	_triggered = false


func _process(delta: float) -> void:
	_anim_timer += delta
	if _anim_timer >= 0.45:
		_anim_timer = 0.0
		sprite.frame = 1 if sprite.frame == 0 else 0


func _on_body_entered(body: Node2D) -> void:
	if _triggered:
		return
	if body.is_in_group("player") and not body.get("is_dead"):
		_triggered = true
		reached.emit()

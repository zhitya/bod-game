extends MetroInteractable

## Pump valve wheel. Turning it activates its targets; reusable valves can be turned again.

@export var reusable: bool = false

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_valve.png")

var used: bool = false
var _sprite: Sprite2D = null
var _spin: float = 0.0


func _build() -> void:
	prompt_key = "prompt_valve"
	_sprite = add_sprite(TEX, 4, Vector2(0.0, -20.0))


func _usable() -> bool:
	return not used


func _process(delta: float) -> void:
	super._process(delta)
	if _spin > 0.0:
		_spin -= delta
		_sprite.frame = int(_spin * 16.0) % 4


func _on_use(_player: Node) -> void:
	used = not reusable
	_spin = 1.1
	AudioManager.play_sfx("lever_clunk", -2.0, 0.08)
	fire_targets()

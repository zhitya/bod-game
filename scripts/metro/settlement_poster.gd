extends MetroInteractable

## Wall map with the road ahead. Reading it unlocks the airlock.

signal read_map

const TEX: Texture2D = preload("res://assets/sprites/metro/settlement/prop_info_poster.png")

var marker: bool = false
var _t: float = 0.0


func _build() -> void:
	prompt_key = "prompt_read"
	prompt_offset = Vector2(0.0, -84.0)
	_prompt.position = prompt_offset - Vector2(60.0, 0.0)
	add_sprite(TEX, 1, Vector2(0.0, -46.0))


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	queue_redraw()


func _on_use(_player: Node) -> void:
	read_map.emit()


func _draw() -> void:
	if marker:
		var y: float = -78.0 + sin(_t * 4.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(-5.0, y - 6.0), Vector2(5.0, y - 6.0), Vector2(0.0, y + 1.0)]), Color(1.0, 0.82, 0.32, 1.0))

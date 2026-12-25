extends MetroInteractable

## Settlement survivor: idles, turns to the hero, and gives lines through the hall's dialogue box.

signal talked(npc: Node2D)

@export var sheet: Texture2D
@export var name_key: String = ""
@export var line_keys: Array[String] = []
## Working survivors loop their gesture frames when nobody is talking to them.
@export var works: bool = false

var visits: int = 0
var marker: bool = false
var _sprite: Sprite2D = null
var _t: float = 0.0


func _build() -> void:
	prompt_key = "prompt_talk"
	_sprite = add_sprite(sheet, 4, Vector2(0.0, -13.0))
	_t = randf() * 3.0


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var near: bool = p != null and absf(p.global_position.x - global_position.x) < 60.0 and absf(p.global_position.y - global_position.y) < 40.0
	if near:
		_sprite.flip_h = p.global_position.x < global_position.x
	if works and not near:
		_sprite.frame = 2 + int(_t / 0.45) % 2
	else:
		_sprite.frame = int(_t / 0.6) % 2
	queue_redraw()


func _on_use(_player: Node) -> void:
	visits += 1
	talked.emit(self)


func _draw() -> void:
	if marker:
		var y: float = -36.0 + sin(_t * 4.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(-5.0, y - 6.0), Vector2(5.0, y - 6.0), Vector2(0.0, y + 1.0)]), Color(1.0, 0.82, 0.32, 1.0))

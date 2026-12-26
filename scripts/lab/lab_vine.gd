class_name LabVine
extends Node2D

## Thorny curtain that grows from the ceiling. The violet lamp makes it curl up for a few seconds.

const WIDTH: float = 28.0

var open_sec: float = 6.0
var height: float = 0.0
var _left: float = 0.0
var _len: float = 0.0
var _strip: Sprite2D = null
var _shape: CollisionShape2D = null
var _lamp: Sprite2D = null
var _switch: PuzzleSwitch = null


## Local origin sits on the floor under the curtain; switch_at is in the parent's space.
func setup(p_height: float, switch_at: Vector2, p_open_sec: float) -> void:
	height = p_height
	_len = height
	open_sec = p_open_sec
	z_index = 1
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(WIDTH - 8.0, height)
	_shape.shape = r
	_shape.position.y = -height * 0.5
	body.add_child(_shape)
	add_child(body)
	_strip = Sprite2D.new()
	_strip.texture = load(LabKit.BLOCK_PATH % "prop_vine")
	_strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_strip.region_enabled = true
	_strip.centered = false
	_strip.position = Vector2(-WIDTH * 0.5, -height)
	add_child(_strip)
	_lamp = LabKit.strip(self, "prop_growlamp", 2, 0, Vector2(0.0, -height + 8.0))
	_lamp.z_index = 1
	_switch = PuzzleSwitch.new()
	_switch.prompt_key = "lab_grow_light"
	add_child(_switch)
	_switch.position = switch_at - position
	_switch.strip = PuzzlePiece.add_strip(_switch, "breaker", 6, 2, Vector2(0.0, -15.0))
	_switch.used.connect(func(_i: int) -> void:
		_left = open_sec
		AudioManager.play_sfx("lever_clunk", -1.0, 0.03))


func is_open() -> bool:
	return _shape.disabled


func _physics_process(delta: float) -> void:
	if _left > 0.0:
		var before: int = ceili(_left)
		_left -= delta
		# The last three seconds tick, so the hero can hear the curtain coming back.
		if ceili(_left) < before and _left < 3.0 and _left > 0.0:
			AudioManager.play_sfx("ui_click", -7.0, 0.02)
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if _left <= 0.0 and p != null and absf(p.global_position.x - global_position.x) < WIDTH:
			_left = 0.05
	var lit: bool = _left > 0.0
	_len = move_toward(_len, 26.0 if lit else height, delta * 520.0)
	_strip.region_rect = Rect2(0.0, height - _len, WIDTH, _len)
	_lamp.frame = 1 if lit and (_left > 2.0 or int(_left * 10.0) % 2 == 0) else 0
	_switch.live = not lit
	_switch.strip.frame = 3 if lit else 2
	if _shape.disabled != (_len < height * 0.6):
		_shape.disabled = _len < height * 0.6

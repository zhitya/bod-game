extends Node2D

## Creative Extra #5: Pitch-dark sub-room / basement illuminated by a dynamic UV flashlight circle
## centered on the Hero (rendered cleanly via a lightweight GL-Compatibility CanvasItem shader).

@export var room_size: Vector2 = Vector2(200.0, 96.0)
@export var light_radius_px: float = 78.0

const SHADER_CODE: String = """
shader_type canvas_item;
uniform vec2 hero_uv = vec2(-2.0, -2.0);
uniform vec2 rect_px = vec2(200.0, 96.0);
uniform float radius_px = 78.0;

void fragment() {
	vec2 px = UV * rect_px;
	float d = distance(px, hero_uv * rect_px);
	float alpha = smoothstep(radius_px * 0.42, radius_px, d) * 0.91;
	COLOR = vec4(0.02, 0.03, 0.05, alpha);
}
"""

var _mat: ShaderMaterial = null


func _ready() -> void:
	z_index = 8
	var sh := Shader.new()
	sh.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("rect_px", room_size)
	_mat.set_shader_parameter("radius_px", light_radius_px)

	var rect := ColorRect.new()
	rect.position = -room_size * 0.5
	rect.size = room_size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _mat
	add_child(rect)


func _process(_delta: float) -> void:
	if _mat == null:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Node2D
	var local_p: Vector2 = to_local(p.global_position + Vector2(0.0, -10.0)) + room_size * 0.5
	var uv := Vector2(local_p.x / max(1.0, room_size.x), local_p.y / max(1.0, room_size.y))
	_mat.set_shader_parameter("hero_uv", uv)

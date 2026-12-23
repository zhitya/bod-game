extends Node2D

## Organic Pitch-Dark Den / Ruined Bunker Sub-Zone:
## 1) Renders a recessed interior cavern/masonry backwall (z_index = -2) so exterior sky/trees
##    do not bleed inside the enclosed lair.
## 2) Renders a foreground darkness shroud (z_index = 8) with rounded, ragged pixel-stepped
##    feathered edges (zero hard rectangular block borders!) and a dynamic UV flashlight beam
##    centered on the Hero.

@export var room_size: Vector2 = Vector2(208.0, 96.0)
@export var light_radius_px: float = 80.0
## 0 = auto-detect from owning Level's level_index, 1 = Forest Cavern, 2 = City Bunker.
@export var biome_style: int = 0

const BACKWALL_SHADER_CODE: String = """
shader_type canvas_item;
uniform vec2 rect_px = vec2(208.0, 96.0);
uniform int is_city = 0;

float edge_shape(vec2 qpx, vec2 sz) {
	vec2 half_sz = sz * 0.5;
	vec2 c = (qpx - half_sz) / max(vec2(1.0), half_sz - vec2(6.0));
	// Superellipse rounded cavern silhouette (no 90-degree box corners)
	float r4 = pow(abs(c.x), 3.4) + pow(abs(c.y), 3.4);
	float base_d = (1.0 - pow(r4, 0.294)) * min(half_sz.x, half_sz.y);
	float jag = sin(qpx.x * 0.19 + qpx.y * 0.07) * 3.5
		+ cos(qpx.y * 0.27 - qpx.x * 0.05) * 3.0
		+ sin((qpx.x + qpx.y) * 0.43) * 1.8;
	return base_d + jag;
}

void fragment() {
	vec2 qpx = floor(UV * rect_px);
	float ed = edge_shape(qpx, rect_px);
	float mask = smoothstep(0.0, 10.0, ed);
	vec3 base_col;
	if (is_city == 1) {
		float mortar = (mod(qpx.y, 6.0) < 1.0 || mod(qpx.x + floor(qpx.y / 6.0) * 5.0, 10.0) < 1.0) ? 1.0 : 0.0;
		base_col = mix(vec3(0.085, 0.082, 0.105), vec3(0.052, 0.052, 0.070), mortar);
	} else {
		float rock = sin(qpx.x * 0.31) * cos(qpx.y * 0.29);
		base_col = (rock > 0.25) ? vec3(0.070, 0.095, 0.080) : vec3(0.048, 0.066, 0.058);
	}
	COLOR = vec4(base_col, mask * 0.94);
}
"""

const SHROUD_SHADER_CODE: String = """
shader_type canvas_item;
uniform vec2 hero_uv = vec2(-2.0, -2.0);
uniform vec2 rect_px = vec2(208.0, 96.0);
uniform float radius_px = 80.0;

float edge_shape(vec2 qpx, vec2 sz) {
	vec2 half_sz = sz * 0.5;
	vec2 c = (qpx - half_sz) / max(vec2(1.0), half_sz - vec2(4.0));
	float r4 = pow(abs(c.x), 3.2) + pow(abs(c.y), 3.2);
	float base_d = (1.0 - pow(r4, 0.3125)) * min(half_sz.x, half_sz.y);
	float jag = sin(qpx.x * 0.19 + qpx.y * 0.07) * 4.2
		+ cos(qpx.y * 0.27 - qpx.x * 0.05) * 3.6
		+ sin((qpx.x - qpx.y) * 0.41) * 2.0;
	return base_d + jag;
}

void fragment() {
	vec2 qpx = floor(UV * rect_px);
	float ed = edge_shape(qpx, rect_px);
	// Soft 20px organic perimeter feather so darkness blends seamlessly into surrounding tiles
	float outer_alpha = smoothstep(-2.0, 20.0, ed);
	float d = distance(qpx, hero_uv * rect_px);
	float flash_cut = smoothstep(radius_px * 0.34, radius_px, d);
	// Subtle UV beam rim tint around flashlight edge
	float rim = smoothstep(radius_px * 0.45, radius_px * 0.72, d) * (1.0 - smoothstep(radius_px * 0.72, radius_px, d));
	vec3 dark_col = mix(vec3(0.016, 0.022, 0.036), vec3(0.05, 0.14, 0.18), rim * 0.35);
	COLOR = vec4(dark_col, outer_alpha * flash_cut * 0.94);
}
"""

var _shroud_mat: ShaderMaterial = null


func _ready() -> void:
	var use_city: int = 1 if _resolve_is_city() else 0

	# 1. Interior recessed cavern / bunker backwall behind platforms & actors
	var back_holder := Node2D.new()
	back_holder.z_index = -2
	add_child(back_holder)

	var back_sh := Shader.new()
	back_sh.code = BACKWALL_SHADER_CODE
	var back_mat := ShaderMaterial.new()
	back_mat.shader = back_sh
	back_mat.set_shader_parameter("rect_px", room_size)
	back_mat.set_shader_parameter("is_city", use_city)

	var back_rect := ColorRect.new()
	back_rect.position = -room_size * 0.5
	back_rect.size = room_size
	back_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_rect.material = back_mat
	back_holder.add_child(back_rect)

	# 2. Foreground organic darkness shroud with UV flashlight cutout
	var fg_holder := Node2D.new()
	fg_holder.z_index = 8
	add_child(fg_holder)

	var fg_sh := Shader.new()
	fg_sh.code = SHROUD_SHADER_CODE
	_shroud_mat = ShaderMaterial.new()
	_shroud_mat.shader = fg_sh
	_shroud_mat.set_shader_parameter("rect_px", room_size)
	_shroud_mat.set_shader_parameter("radius_px", light_radius_px)

	var fg_rect := ColorRect.new()
	fg_rect.position = -room_size * 0.5
	fg_rect.size = room_size
	fg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fg_rect.material = _shroud_mat
	fg_holder.add_child(fg_rect)


func _resolve_is_city() -> bool:
	if biome_style == 2:
		return true
	if biome_style == 1:
		return false
	var cur: Node = self
	while cur != null:
		if "level_index" in cur:
			return int(cur.get("level_index")) >= 11
		cur = cur.get_parent()
	return GameState.current_level_index >= 11


## Widen or shrink the UV cutout. Used when a metro generator lights the room.
func set_light_radius(px: float) -> void:
	light_radius_px = px
	if _shroud_mat != null:
		_shroud_mat.set_shader_parameter("radius_px", light_radius_px)


func _process(_delta: float) -> void:
	if _shroud_mat == null:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Node2D
	var local_p: Vector2 = to_local(p.global_position + Vector2(0.0, -9.0)) + room_size * 0.5
	var uv := Vector2(local_p.x / max(1.0, room_size.x), local_p.y / max(1.0, room_size.y))
	_shroud_mat.set_shader_parameter("hero_uv", uv)

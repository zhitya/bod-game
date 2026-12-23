extends Node2D
class_name GridOverlay

## Debug world grid toggled by the shop code "grid".
## Draws the 16x16 tile lattice in world space (origin 0,0; +X right; +Y down)
## and pixel labels every 64 px so a 640x360 screenshot stays readable.

const TILE_PX: int = 16
const LABEL_STEP_PX: int = 64
const LABEL_FONT_SIZE: int = 8
const HUD_TOP_PAD_PX: float = 54.0
const HUD_LEFT_PAD_PX: float = 4.0

const COLOR_MINOR: Color = Color(0.92, 0.90, 0.55, 0.22)
const COLOR_MAJOR: Color = Color(1.0, 0.86, 0.28, 0.55)
const COLOR_AXIS: Color = Color(1.0, 0.42, 0.32, 0.80)
const COLOR_LABEL: Color = Color(1.0, 0.96, 0.62, 0.96)
const COLOR_LABEL_SHADOW: Color = Color(0.04, 0.05, 0.08, 0.92)

var level_bounds: Rect2 = Rect2(0.0, 0.0, 1600.0, 360.0)


static func attach_to(host: Node, bounds: Rect2) -> void:
	if host == null:
		return
	var existing := host.get_node_or_null("GridOverlay") as Node2D
	if existing != null:
		if existing.has_method("setup"):
			existing.setup(bounds)
		return
	var overlay := Node2D.new()
	overlay.name = "GridOverlay"
	overlay.set_script(load("res://scripts/world/grid_overlay.gd"))
	host.add_child(overlay)
	overlay.setup(bounds)


func setup(bounds: Rect2) -> void:
	level_bounds = bounds
	queue_redraw()


func _ready() -> void:
	# Stay above terrain, dark-zone shrouds (z=8), and most world props.
	z_index = 30
	z_as_relative = false
	queue_redraw()


func _process(_delta: float) -> void:
	var should_show: bool = GameState.grid_overlay_active
	if visible != should_show:
		visible = should_show
	if should_show:
		queue_redraw()


func _draw() -> void:
	if not GameState.grid_overlay_active:
		return

	var vis: Rect2 = _visible_world_rect().grow(float(TILE_PX))
	var x_min: float = maxf(level_bounds.position.x, vis.position.x)
	var y_min: float = maxf(level_bounds.position.y, vis.position.y)
	var x_max: float = minf(level_bounds.end.x, vis.end.x)
	var y_max: float = minf(level_bounds.end.y, vis.end.y)
	if x_max <= x_min or y_max <= y_min:
		return

	var x: float = floorf(x_min / float(TILE_PX)) * float(TILE_PX)
	while x <= x_max:
		_draw_vertical_line(x, y_min, y_max)
		x += float(TILE_PX)

	var y: float = floorf(y_min / float(TILE_PX)) * float(TILE_PX)
	while y <= y_max:
		_draw_horizontal_line(y, x_min, x_max)
		y += float(TILE_PX)

	_draw_labels(vis)


func _draw_vertical_line(x: float, y_min: float, y_max: float) -> void:
	var color: Color = COLOR_AXIS if is_equal_approx(x, 0.0) else (
		COLOR_MAJOR if int(round(x)) % LABEL_STEP_PX == 0 else COLOR_MINOR
	)
	draw_line(Vector2(x, y_min), Vector2(x, y_max), color, 1.0)


func _draw_horizontal_line(y: float, x_min: float, x_max: float) -> void:
	var color: Color = COLOR_AXIS if is_equal_approx(y, 0.0) else (
		COLOR_MAJOR if int(round(y)) % LABEL_STEP_PX == 0 else COLOR_MINOR
	)
	draw_line(Vector2(x_min, y), Vector2(x_max, y), color, 1.0)


func _draw_labels(vis: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	# Keep labels inside the current camera so a screenshot always shows nearby numbers.
	var label_top: float = vis.position.y + HUD_TOP_PAD_PX
	var label_left: float = vis.position.x + HUD_LEFT_PAD_PX
	var x: float = ceilf(vis.position.x / float(LABEL_STEP_PX)) * float(LABEL_STEP_PX)
	while x <= vis.end.x:
		if x >= level_bounds.position.x and x <= level_bounds.end.x:
			_draw_label(font, Vector2(x + 2.0, label_top), str(int(round(x))))
		x += float(LABEL_STEP_PX)

	var y: float = ceilf((vis.position.y + HUD_TOP_PAD_PX) / float(LABEL_STEP_PX)) * float(LABEL_STEP_PX)
	while y <= vis.end.y:
		if y >= level_bounds.position.y and y <= level_bounds.end.y:
			_draw_label(font, Vector2(label_left, y - 2.0), str(int(round(y))))
		y += float(LABEL_STEP_PX)


func _draw_label(font: Font, pos: Vector2, text: String) -> void:
	# Dark backing keeps 8px digits readable over HUD, tiles, and metro lighting.
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE)
	var bg := Rect2(pos.x - 1.0, pos.y - float(LABEL_FONT_SIZE), text_size.x + 2.0, float(LABEL_FONT_SIZE) + 2.0)
	draw_rect(bg, COLOR_LABEL_SHADOW, true)
	draw_string(font, pos + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, COLOR_LABEL_SHADOW)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, COLOR_LABEL)


func _visible_world_rect() -> Rect2:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return Rect2(Vector2.ZERO, viewport_size)
	var zoom: Vector2 = cam.zoom
	if is_zero_approx(zoom.x) or is_zero_approx(zoom.y):
		zoom = Vector2.ONE
	var world_size: Vector2 = Vector2(viewport_size.x / zoom.x, viewport_size.y / zoom.y)
	var center: Vector2 = cam.get_screen_center_position()
	return Rect2(center - world_size * 0.5, world_size)

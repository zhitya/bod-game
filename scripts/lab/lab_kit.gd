class_name LabKit
extends RefCounted

## Small builders shared by the lab levels: solid blocks, soft lights and the hero's lamp.

const BLOCK_PATH: String = "res://assets/sprites/lab/%s.png"

static var _light_tex: GradientTexture2D = null


## Static block. skin is a 32 px tile from assets/sprites/lab; an empty skin leaves the block invisible.
static func solid(host: Node, rect: Rect2, skin: String = "", one_way: bool = false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	cs.shape = shape
	cs.one_way_collision = one_way
	body.add_child(cs)
	if not skin.is_empty():
		var s := Sprite2D.new()
		s.texture = load(BLOCK_PATH % skin)
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(Vector2.ZERO, rect.size)
		body.add_child(s)
	host.add_child(body)
	return body


static func light_texture() -> GradientTexture2D:
	if _light_tex == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		_light_tex = GradientTexture2D.new()
		_light_tex.gradient = grad
		_light_tex.width = 128
		_light_tex.height = 128
		_light_tex.fill = GradientTexture2D.FILL_RADIAL
		_light_tex.fill_from = Vector2(0.5, 0.5)
		_light_tex.fill_to = Vector2(0.5, 0.0)
	return _light_tex


static func light(host: Node, at: Vector2, color: Color, energy: float = 0.55, scale: float = 1.4) -> PointLight2D:
	var l := PointLight2D.new()
	l.position = at
	l.energy = energy
	l.texture = light_texture()
	l.texture_scale = scale
	l.color = color
	host.add_child(l)
	return l


static func hero_light(player: Node2D) -> void:
	var l := light(player, Vector2(0.0, -8.0), Color(0.78, 0.86, 0.92), 1.15, 1.8)
	l.name = "HeroLight"


static func strip(host: Node, prop: String, frames: int, frame: int, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(BLOCK_PATH % prop)
	s.hframes = frames
	s.frame = frame
	s.position = at
	host.add_child(s)
	return s

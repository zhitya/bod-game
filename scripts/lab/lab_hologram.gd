class_name LabHologram
extends Node2D

## A false enemy made of light. It walks and aims but cannot hurt, and bullets fly through it.
## Shooting the projector on the floor switches it off.

const COLOR := Color(0.45, 0.95, 1.0, 0.62)

var span: float = 60.0
var _man: Sprite2D = null
var _beam: Polygon2D = null
var _t: float = 0.0
var _live: bool = true


func setup(skin: String, p_span: float) -> void:
	span = p_span
	_t = randf() * TAU
	_man = Sprite2D.new()
	_man.texture = load("res://assets/sprites/foes/%s_0.png" % skin)
	_man.hframes = 18
	_man.position.y = -float(_man.texture.get_height()) * 0.5 + 1.0
	_man.modulate = COLOR
	add_child(_man)
	_beam = Polygon2D.new()
	_beam.color = Color(0.45, 0.95, 1.0, 0.10)
	add_child(_beam)
	var n := ShootNode.new()
	n.collision_layer = 4
	n.collision_mask = 0
	n.strip = LabKit.strip(n, "prop_projector", 2, 0, Vector2(0.0, -10.0))
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22.0, 18.0)
	cs.shape = r
	cs.position.y = -9.0
	n.add_child(cs)
	add_child(n)
	n.shot.connect(func(_n: ShootNode, _from: Vector2) -> void:
		if not _live:
			return
		_live = false
		n.mute()
		n.strip.frame = 1
		_man.visible = false
		_beam.visible = false
		PuzzlePiece.burst(self, _man.global_position, COLOR, 20)
		AudioManager.play_sfx("glass_break", -10.0, 0.08))


func _process(delta: float) -> void:
	if not _live:
		return
	_t += delta * GameState.enemy_time_scale
	_man.position.x = sin(_t * 0.6) * span
	_man.flip_h = cos(_t * 0.6) < 0.0
	_man.frame = int(_t * 9.0) % 6
	# Scan errors give the trick away to a careful eye.
	_man.modulate.a = 0.18 if fmod(_t, 1.9) < 0.07 else COLOR.a
	_beam.polygon = PackedVector2Array([Vector2(0.0, -14.0), Vector2(_man.position.x - 12.0, -34.0), Vector2(_man.position.x + 12.0, -4.0)])

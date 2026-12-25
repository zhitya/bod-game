class_name PuzzlePiece
extends Node2D

## Base of every sector puzzle built by PuzzleDirector. A piece emits solved once and failed on each wrong answer.
## style: 0 = nature, 1 = city, 2 = metro, 3 = lab. It selects the prop frames.

signal solved
signal failed
signal lifted

const DIR: String = "res://assets/sprites/puzzle/%s.png"

var style: int = 0
var done: bool = false


func setup(_def: Dictionary) -> void:
	pass


func finish() -> void:
	if done:
		return
	done = true
	solved.emit()


func hero() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player") as CharacterBody2D


static func tex(prop: String) -> Texture2D:
	return load(DIR % prop)


static func add_strip(host: Node, prop: String, frames: int, frame: int, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(prop)
	s.hframes = frames
	s.frame = frame
	s.position = at
	host.add_child(s)
	return s


static func make_label(host: Node, at: Vector2, width: float, color: Color) -> Label:
	var l := Label.new()
	l.size = Vector2(width, 12.0)
	l.position = at - Vector2(width * 0.5, 0.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 1.0))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 10
	host.add_child(l)
	return l


static func burst(host: Node, at: Vector2, color: Color, amount: int = 12) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 90.0
	p.gravity = Vector2(0.0, 150.0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	host.add_child(p)
	p.global_position = at
	host.get_tree().create_timer(0.6).timeout.connect(p.queue_free)

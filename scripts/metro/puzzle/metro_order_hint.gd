extends Node2D

## Wall diagram that shows the breaker order as three symbols joined by arrows.

@export var order: Array[int] = [2, 0, 1]

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_order_hint.png")
const COLORS: Array[Color] = [Color(0.80, 0.52, 0.10), Color(0.18, 0.46, 0.68), Color(0.72, 0.20, 0.15)]


func _ready() -> void:
	z_index = -1


func _draw() -> void:
	draw_texture(TEX, Vector2(-34.0, -40.0))
	for i in range(3):
		var c := Vector2(-20.0 + float(i) * 20.0, -20.0)
		var col: Color = COLORS[order[i]]
		match order[i]:
			0:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 5), c + Vector2(-6, 5)]), col)
			1:
				draw_circle(c, 5.5, col)
			2:
				draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), col)
		if i < 2:
			draw_line(c + Vector2(8, 0), c + Vector2(12, 0), Color(0.2, 0.18, 0.16), 1.0)
			draw_line(c + Vector2(10, -2), c + Vector2(12, 0), Color(0.2, 0.18, 0.16), 1.0)
			draw_line(c + Vector2(10, 2), c + Vector2(12, 0), Color(0.2, 0.18, 0.16), 1.0)

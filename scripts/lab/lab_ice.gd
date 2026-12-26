class_name LabIce
extends Area2D

## Frozen floor. The hero keeps his momentum on it and needs time to turn around.


func setup(width: float) -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 10.0)
	cs.shape = r
	cs.position.y = -5.0
	add_child(cs)
	var s := Sprite2D.new()
	s.texture = load(LabKit.BLOCK_PATH % "ice")
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0.0, 0.0, width, 8.0)
	s.position.y = 3.0
	s.z_index = 1
	add_child(s)
	body_entered.connect(func(b: Node) -> void: _count(b, 1))
	body_exited.connect(func(b: Node) -> void: _count(b, -1))


func _count(body: Node, by: int) -> void:
	if body.is_in_group("player"):
		body.set("ice_overlap_count", maxi(0, int(body.get("ice_overlap_count")) + by))

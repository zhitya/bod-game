class_name FlyerOneWay
extends RefCounted

## Flying bodies can rise through one-way bridges and tram roofs, then land on top.
## While they move downward, ignore that one-way collider so they can leave again.
## Thin solid platforms are not one-way and stay blocked from below.


static func sync(body: CharacterBody2D, want_down: bool) -> void:
	if body == null or not is_instance_valid(body):
		return
	var held: Array = body.get_meta("flyer_ow", [])
	if not want_down:
		for other in held:
			if other is CollisionObject2D and is_instance_valid(other):
				body.remove_collision_exception_with(other)
		body.set_meta("flyer_ow", [])
		return

	var found: Array = []
	for other in held:
		if other is CollisionObject2D and is_instance_valid(other):
			found.append(other)
	for i in range(body.get_slide_collision_count()):
		var col := body.get_slide_collision(i)
		if col.get_normal().y > -0.45:
			continue
		var collider := col.get_collider()
		if collider is CollisionObject2D and _is_one_way(collider) and not (collider in found):
			found.append(collider)
	var space := body.get_world_2d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters2D.create(body.global_position, body.global_position + Vector2(0.0, 14.0), 1)
		query.exclude = [body.get_rid()]
		query.collide_with_areas = false
		query.collide_with_bodies = true
		query.hit_from_inside = true
		var hit: Dictionary = space.intersect_ray(query)
		var ray_collider: Variant = hit.get("collider", null)
		if ray_collider is CollisionObject2D and _is_one_way(ray_collider) and not (ray_collider in found):
			found.append(ray_collider)
	for other in found:
		body.add_collision_exception_with(other)
	body.set_meta("flyer_ow", found)


static func _is_one_way(collider: Object) -> bool:
	for child in collider.get_children():
		if child is CollisionShape2D and (child as CollisionShape2D).one_way_collision:
			return true
		if child is CollisionPolygon2D and (child as CollisionPolygon2D).one_way_collision:
			return true
	return false

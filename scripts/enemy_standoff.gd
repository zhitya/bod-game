class_name EnemyStandoff
extends RefCounted

## Keep ground enemies from walking flush into World platforms and walls.
## A short horizontal ray 10 px ahead stops lateral motion before contact.

const STANDOFF_PX: float = 10.0
const BODY_PROBE_Y: float = -8.0


static func hold_before_world(body: CharacterBody2D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if absf(body.velocity.x) < 1.0:
		return
	var space := body.get_world_2d().direct_space_state
	if space == null:
		return
	var dir: float = signf(body.velocity.x)
	var from: Vector2 = body.global_position + Vector2(0.0, BODY_PROBE_Y)
	var to: Vector2 = from + Vector2(dir * (STANDOFF_PX + 4.0), 0.0)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.exclude = [body.get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return
	var hit_pos: Vector2 = hit.get("position", to)
	if absf(hit_pos.x - from.x) <= STANDOFF_PX + 0.5:
		body.velocity.x = 0.0

class_name SurfaceCrawler
extends RefCounted

## Ray-based walker that keeps a body glued to World surfaces: floors, walls, ceilings,
## hanging pillars, thin platforms, and wagon roofs. The owner's origin marks its feet.
## normal points away from the surface; dir is +1/-1 along the surface tangent.

const PROBE: float = 7.0
const FLOOR_LIMIT_Y: float = 322.0  # Never wrap into pits below the main floor line.

var body: Node2D = null
var normal: Vector2 = Vector2.UP
var dir: float = 1.0
var blocked: bool = false
var reach: float = 9.0


func _init(p_body: Node2D, p_reach: float = 9.0) -> void:
	body = p_body
	reach = p_reach


func tangent() -> Vector2:
	return Vector2(-normal.y, normal.x)


func ray(from: Vector2, to: Vector2) -> Dictionary:
	var space := body.get_world_2d().direct_space_state
	if space == null:
		return {}
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	var skip: Array[RID] = []
	for n in body.get_tree().get_nodes_in_group("crawl_ignore"):
		if n is CollisionObject2D:
			skip.append((n as CollisionObject2D).get_rid())
	if body is CollisionObject2D:
		skip.append((body as CollisionObject2D).get_rid())
	query.exclude = skip
	return space.intersect_ray(query)


## Snap to the closest surface along -up_dir. Returns false when nothing is in range.
func attach(up_dir: Vector2, max_dist: float) -> bool:
	var hit: Dictionary = ray(body.global_position + up_dir * 4.0, body.global_position - up_dir * max_dist)
	if hit.is_empty():
		return false
	_set_surface(hit)
	return true


func _set_surface(hit: Dictionary) -> void:
	body.global_position = hit["position"]
	var n: Vector2 = hit["normal"]
	# World geometry is axis aligned, so snap to the cardinal normal.
	normal = Vector2(signf(n.x), 0.0) if absf(n.x) > absf(n.y) else Vector2(0.0, signf(n.y))


## Advance along the surface, turning inner and outer corners. Sets blocked at dead ends.
func advance(dist: float) -> void:
	blocked = false
	var t: Vector2 = tangent() * dir
	var pos: Vector2 = body.global_position
	var ahead: Dictionary = ray(pos + normal * 5.0, pos + normal * 5.0 + t * (reach + dist))
	if not ahead.is_empty() and (ahead["normal"] as Vector2).dot(t) < -0.5:
		_turn(ahead)
		return
	var next: Vector2 = pos + t * dist
	var ground: Dictionary = ray(next + normal * 4.0, next - normal * PROBE)
	if not ground.is_empty() and (ground["normal"] as Vector2).dot(normal) > 0.5:
		body.global_position = ground["position"]
		return
	# Outer corner: look back under the edge.
	var under: Vector2 = next + t * 2.0 - normal * PROBE
	var side: Dictionary = ray(under, under - t * 14.0)
	if not side.is_empty() and (side["normal"] as Vector2).dot(t) > 0.5 and (side["position"] as Vector2).y < FLOOR_LIMIT_Y:
		_turn(side)
		return
	blocked = true


## Change surface while keeping the same walking sense around the shape.
func _turn(hit: Dictionary) -> void:
	_set_surface(hit)


func rotation() -> float:
	return tangent().angle()

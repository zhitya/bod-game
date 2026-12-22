class_name BossAim
extends RefCounted

## Light predictive aim so bosses stop firing only at the hero's current feet.
## Lead uses a fraction of flight time so telegraphs stay readable.

const DEFAULT_LEAD: float = 0.45


static func lead_point(from: Vector2, player: Node2D, projectile_speed: float, lead: float = DEFAULT_LEAD) -> Vector2:
	if player == null or not is_instance_valid(player):
		return from + Vector2(40.0, 0.0)
	var target: Vector2 = player.global_position + Vector2(0.0, -8.0)
	var speed: float = maxf(40.0, projectile_speed)
	var flight: float = from.distance_to(target) / speed
	var vel: Vector2 = Vector2.ZERO
	if player is CharacterBody2D:
		vel = (player as CharacterBody2D).velocity
	elif "velocity" in player:
		vel = player.get("velocity")
	return target + vel * flight * clampf(lead, 0.0, 0.7)

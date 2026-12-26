class_name FoeBrain
extends RefCounted

## Shared look, animation and movement sense of Biome 1-2 enemies and the Biome 4 staff.
## Look: picks one of three sheets (18 frames: move 0-5, windup 6-7, attack 8-10, recover 11, hurt 12, death 13-15, crouch 16, air 17).
## Sense: hops gaps and low walls, climbs ladders, drops through one-way decks, sidesteps aimed fire and leads shots.
## Every trait scales with the enemy's strength through KINDS.skill (1 = rat, 5 = SBU).

enum Mode { NONE, PREP, AIR, WALK_TO_LADDER, CLIMB }

const SHEET_PATH: String = "res://assets/sprites/foes/%s_%d.png"
const FX_TEX: Texture2D = preload("res://assets/sprites/foes/foe_fx.png")
const FRAMES: int = 18
const LOOKS: int = 3
const GRAVITY: float = 680.0
## Pit basins start below this line; nobody hops into them on purpose.
const PIT_Y: float = 336.0
const DODGE_CHANCE: Array[float] = [0.0, 0.0, 0.16, 0.28, 0.36, 0.0]
const LEAD_SHARE: Array[float] = [0.0, 0.0, 0.35, 0.55, 0.75, 0.85]
const KINDS: Dictionary = {
	"virus": {"skill": 1, "axis": 0.47, "fly": true},
	"virus2": {"skill": 2, "axis": 0.47, "fly": true},
	"proto_rat": {"skill": 1, "axis": 0.46, "jump": 215.0, "climb": false},
	"wulf_infected": {"skill": 3, "axis": 0.46, "jump": 395.0, "climb": false},
	"infected_man1": {"skill": 2, "axis": 0.44, "jump": 235.0, "climb": true},
	"infected_man2": {"skill": 2, "axis": 0.44, "jump": 220.0, "climb": true},
	"infected_man3": {"skill": 3, "axis": 0.44, "jump": 245.0, "climb": true},
	"infected_soldier": {"skill": 4, "axis": 0.44, "jump": 255.0, "climb": true},
	"infected_sbu": {"skill": 5, "axis": 0.44, "jump": 205.0, "climb": true},
}

var body: CharacterBody2D
var sprite: Sprite2D
var skill: int = 1
var facing: float = -1.0
var mode: Mode = Mode.NONE
var vel: Vector2 = Vector2.ZERO
## Called once when a leap started by leap_at() touches the ground.
var on_land: Callable = Callable()

var _axis: float = 0.44
var _jump: float = 0.0
var _climbs: bool = false
var _dressed: bool = false
var _timer: float = 0.0
var _think: float = 0.0
var _route_cd: float = 0.0
var _dodge_cd: float = 0.0
var _alert: float = 0.0
var _anim: float = 0.0
var _was_flashing: bool = false
var _ladder: Node2D = null
var _climb_dir: float = 1.0
var _mask: int = 1


func _init(p_body: CharacterBody2D, p_sprite: Sprite2D, kind: String) -> void:
	body = p_body
	sprite = p_sprite
	var k: Dictionary = KINDS[kind]
	skill = int(k["skill"])
	_axis = float(k["axis"])
	_jump = float(k.get("jump", 0.0))
	_climbs = bool(k.get("climb", false))
	_think = randf() * 0.2
	if GameState.sguvno_mode:
		return
	# The look follows the spawn position, so a sector keeps its cast between retries.
	var look: int = absi(int(body.global_position.x / 24.0) + int(body.global_position.y / 40.0)) % LOOKS
	# Biome 4 dresses the same bodies as laboratory staff through the "skin" meta.
	sprite.texture = load(SHEET_PATH % [body.get_meta("skin", kind), look])
	sprite.hframes = FRAMES
	sprite.frame = 0
	if not bool(k.get("fly", false)):
		sprite.position.y = -float(sprite.texture.get_height()) * 0.5 + 1.0
	_dressed = true


#region look
func face(dir: float) -> void:
	facing = dir
	sprite.flip_h = dir < 0.0
	if _dressed:
		var w: float = float(sprite.texture.get_width()) / float(FRAMES)
		sprite.offset.x = roundf((0.5 - _axis) * w) * (1.0 if dir >= 0.0 else -1.0)


func pose_move(dt: float, step: float = 0.1) -> void:
	_anim += dt / maxf(0.01, step)
	if _dressed:
		sprite.frame = int(_anim) % 6


func pose_windup(k: float) -> void:
	_pose(6 if k < 0.5 else 7)


func pose_attack(k: float) -> void:
	_pose(8 + clampi(int(k * 3.0), 0, 2))


func pose_recover() -> void:
	_pose(11)


func pose_hurt() -> void:
	_pose(12)


func pose_crouch() -> void:
	_pose(16)


func pose_air() -> void:
	_pose(17)


func play_death(duration: float) -> void:
	if not _dressed:
		return
	body.collision_mask = _mask if mode == Mode.CLIMB else body.collision_mask
	sprite.frame = 13
	var tw := sprite.create_tween()
	tw.tween_interval(duration * 0.3)
	tw.tween_callback(func() -> void: sprite.frame = 14)
	tw.tween_interval(duration * 0.3)
	tw.tween_callback(func() -> void: sprite.frame = 15)


func _pose(f: int) -> void:
	if _dressed:
		sprite.frame = f


## One-shot strip from foe_fx.png: "tell", "dust", "claw" or "shock".
func fx(kind: String, at: Vector2, dir: float = 1.0) -> void:
	var host := body.get_parent()
	if host == null:
		return
	# Effects live beside the enemy container, which must hold enemies only.
	if host.get_parent() is Node2D:
		host = host.get_parent()
	var first: int = {"tell": 0, "dust": 1, "claw": 5, "shock": 9}[kind]
	var s := Sprite2D.new()
	s.texture = FX_TEX
	s.hframes = 13
	s.frame = first
	s.flip_h = dir < 0.0
	s.z_index = 3
	host.add_child(s)
	s.global_position = at.round()
	var tw := s.create_tween()
	if kind == "tell":
		tw.tween_property(s, "position:y", s.position.y - 3.0, 0.08)
		tw.tween_interval(0.24)
	else:
		for i in range(1, 4):
			tw.tween_interval(0.055)
			tw.tween_callback(func() -> void: s.frame = first + i)
		tw.tween_interval(0.055)
	tw.tween_callback(s.queue_free)


func tell() -> void:
	fx("tell", body.global_position + Vector2(0.0, -float(sprite.texture.get_height()) * (0.5 if _jump <= 0.0 else 1.0) - 6.0))
#endregion


#region senses
## A wounded enemy looks for the shooter beyond its normal range and warns its neighbours.
func on_hit() -> void:
	_alert = 5.0
	if skill >= 2:
		call_pack(70.0 + 30.0 * skill)


func call_pack(radius: float) -> void:
	var host := body.get_parent()
	if host == null:
		return
	for other in host.get_children():
		if other != body and other is CharacterBody2D and "brain" in other and other.get("brain") != null:
			if (other as Node2D).global_position.distance_to(body.global_position) <= radius:
				(other.get("brain") as FoeBrain).alert(3.5)


func alert(seconds: float) -> void:
	_alert = maxf(_alert, seconds)


func alerted() -> bool:
	return _alert > 0.0


## Multiplier for detect_radius.
func sight() -> float:
	return 1.8 if _alert > 0.0 else 1.0


func tick(dt: float) -> void:
	_alert = maxf(0.0, _alert - dt)
	_dodge_cd = maxf(0.0, _dodge_cd - dt)
	_route_cd = maxf(0.0, _route_cd - dt)


## Aim direction that partly compensates for the hero's current run or jetpack climb.
func lead(from: Vector2, target_pos: Vector2, target: Node2D, speed: float) -> Vector2:
	var v: Vector2 = target.get("velocity") if target != null and "velocity" in target else Vector2.ZERO
	var t: float = from.distance_to(target_pos) / maxf(60.0, speed)
	var shift: Vector2 = (v * t * LEAD_SHARE[skill]).limit_length(44.0)
	return (target_pos + shift - from).normalized()


## True once when the hero has just fired along a line that crosses this enemy.
func _shot_at(target: Node2D) -> bool:
	var flashing: bool = "flash_timer" in target and float(target.get("flash_timer")) > 0.0
	var fresh: bool = flashing and not _was_flashing
	_was_flashing = flashing
	if not fresh or not ("aim_direction" in target):
		return false
	var d: Vector2 = body.global_position + Vector2(0.0, -10.0) - (target.global_position + Vector2(0.0, -7.0))
	if d.length() > 230.0 or d.length() < 40.0:
		return false
	return absf(d.angle_to(target.get("aim_direction"))) < 0.2


## Push away from fellow flyers so a swarm surrounds the hero instead of stacking.
func spread(radius: float = 26.0) -> Vector2:
	var out := Vector2.ZERO
	var host := body.get_parent()
	if host == null:
		return out
	for other in host.get_children():
		if other != body and other is CharacterBody2D:
			var d: Vector2 = body.global_position - (other as Node2D).global_position
			if d.length() < radius and d.length() > 0.1:
				out += d.normalized() * (1.0 - d.length() / radius)
	return out
#endregion


#region movement
func busy() -> bool:
	return mode != Mode.NONE


## Runs jumps, ladders and drops. Returns true while it owns the body (the caller must then skip its own movement).
## `travel` is false while the enemy wants to stand its ground (aiming, winding up, patrolling).
func drive(dt: float, target: Node2D, travel: bool, speed: float) -> bool:
	tick(dt)
	if mode == Mode.NONE:
		if target == null or not body.is_on_floor() or not travel:
			return false
		if _shot_at(target) and _dodge_cd <= 0.0:
			_dodge_cd = 3.4 - 0.3 * skill
			if randf() < DODGE_CHANCE[skill] and _start_dodge(target):
				return _step(dt, speed)
		_think -= dt
		if _think <= 0.0:
			_think = 0.12
			_plan(target)
		if mode == Mode.NONE:
			return false
	return _step(dt, speed)


## Telegraphed ballistic leap to a point; contact damage and on_land do the rest.
func leap_at(point: Vector2, prep: float, up: float) -> void:
	var t: float = 2.0 * up / GRAVITY
	vel = Vector2(clampf((point.x - body.global_position.x) / t, -210.0, 210.0), -up)
	_begin_jump(prep)


## Jumps over the gap or low wall in front. False when there is no safe landing.
func try_hop(dir: float) -> bool:
	var origin: Vector2 = body.global_position
	var max_rise: float = _jump * _jump / (2.0 * GRAVITY) - 6.0
	var d: float = 24.0
	while d <= 112.0:
		var land: Variant = _floor_at(origin.x + dir * d, origin.y - max_rise, origin.y + 100.0)
		var beyond: Variant = _floor_at(origin.x + dir * (d + 9.0), origin.y - max_rise, origin.y + 100.0)
		if land != null and beyond != null and absf(float(land) - float(beyond)) < 2.0:
			var dy: float = float(land) - origin.y
			var up: float = clampf(sqrt(2.0 * GRAVITY * maxf(18.0, -dy + 14.0)), 130.0, _jump)
			var disc: float = up * up + 2.0 * GRAVITY * dy
			if disc > 0.0:
				var t: float = (up + sqrt(disc)) / GRAVITY
				if d / t > 170.0:
					# Needs a longer flight than the lowest arc gives.
					up = _jump
					t = (up + sqrt(maxf(0.0, up * up + 2.0 * GRAVITY * dy))) / GRAVITY
				if d / t <= 190.0:
					vel = Vector2(dir * d / t, -up)
					_begin_jump(0.16)
					return true
		d += 8.0
	return false


func _plan(target: Node2D) -> void:
	var to: Vector2 = target.global_position - body.global_position
	var dir: float = signf(to.x) if absf(to.x) > 4.0 else facing
	var settled: bool = not target.has_method("is_on_floor") or target.is_on_floor() or absf(to.y) > 70.0
	if _route_cd <= 0.0 and settled:
		if to.y < -44.0 and (_leap_up(to) or _seek_ladder(1.0)):
			return
		if to.y > 44.0 and absf(to.x) < 200.0 and (_drop_down() or _seek_ladder(-1.0)):
			return
	var here: Vector2 = body.global_position
	var gap: bool = _floor_at(here.x + dir * 13.0, here.y - 4.0, here.y + 12.0) == null
	var wall: bool = body.test_move(body.global_transform, Vector2(dir * 10.0, 0.0))
	if (gap or wall) and absf(to.x) > 18.0 and _route_cd <= 0.0:
		facing = dir
		if not try_hop(dir):
			_route_cd = 0.6


func _leap_up(to: Vector2) -> bool:
	var rise: float = _jump * _jump / (2.0 * GRAVITY)
	var here: Vector2 = body.global_position
	var x: float = here.x + clampf(to.x, -46.0, 46.0)
	var top: Variant = _floor_at(x, here.y - rise + 6.0, here.y - 20.0)
	if top == null or body.test_move(body.global_transform, Vector2(0.0, float(top) - here.y - 8.0)):
		return false
	var up: float = sqrt(2.0 * GRAVITY * (here.y - float(top) + 10.0))
	vel = Vector2((x - here.x) / (up / GRAVITY + 0.17), -up)
	_begin_jump(0.30)
	_route_cd = 1.6
	return true


func _drop_down() -> bool:
	# Thin decks leave free air 11 px below the feet; solid ground does not.
	if body.test_move(body.global_transform.translated(Vector2(0.0, 11.0)), Vector2(0.0, 2.0)):
		return false
	var here: Vector2 = body.global_position
	if _floor_at(here.x, here.y + 14.0, here.y + 130.0) == null:
		return false
	body.global_position.y += 4.0
	vel = Vector2(0.0, 60.0)
	mode = Mode.AIR
	_timer = 0.0
	_route_cd = 1.2
	return true


func _seek_ladder(dir: float) -> bool:
	if not _climbs:
		return false
	var best: Node2D = null
	var best_d: float = 190.0
	for node in body.get_tree().get_nodes_in_group("ladders"):
		var l := node as Node2D
		var end_y: float = l.global_position.y if dir > 0.0 else _ladder_top(l)
		var d: float = absf(l.global_position.x - body.global_position.x)
		if absf(end_y - body.global_position.y) < 10.0 and d < best_d:
			best = l
			best_d = d
	if best == null:
		_route_cd = 0.8
		return false
	_ladder = best
	_climb_dir = dir
	mode = Mode.WALK_TO_LADDER
	_timer = 3.2
	return true


func _ladder_top(l: Node2D) -> float:
	return l.global_position.y - float(maxi(2, int(l.get("height_tiles")))) * 16.0


func _start_dodge(target: Node2D) -> bool:
	var away: float = signf(body.global_position.x - target.global_position.x)
	var here: Vector2 = body.global_position
	for dir: float in [away, -away, 0.0]:
		if _floor_at(here.x + dir * 48.0, here.y - 10.0, here.y + 12.0) != null:
			vel = Vector2(dir * 88.0, -185.0)
			_begin_jump(0.0)
			return true
	return false


func _begin_jump(prep: float) -> void:
	mode = Mode.PREP
	_timer = prep
	if absf(vel.x) > 1.0:
		facing = signf(vel.x)


func _step(dt: float, speed: float) -> bool:
	var scale: float = GameState.enemy_time_scale
	match mode:
		Mode.PREP:
			pose_crouch()
			body.velocity = Vector2(0.0, 30.0) * scale
			body.move_and_slide()
			_timer -= dt
			if _timer <= 0.0:
				mode = Mode.AIR
				_timer = 0.0
				fx("dust", body.global_position + Vector2(0.0, -11.0))
		Mode.AIR:
			pose_air()
			_timer += dt
			vel.y = minf(vel.y + GRAVITY * dt, 420.0)
			body.velocity = vel * scale
			body.move_and_slide()
			if body.is_on_ceiling():
				vel.y = maxf(0.0, vel.y)
			if (body.is_on_floor() and vel.y > 0.0) or _timer > 2.6:
				_finish()
				fx("dust", body.global_position + Vector2(0.0, -11.0))
				if on_land.is_valid():
					var hook := on_land
					on_land = Callable()
					hook.call()
		Mode.WALK_TO_LADDER:
			_timer -= dt
			if _ladder == null or not is_instance_valid(_ladder) or _timer <= 0.0:
				_finish()
				return false
			var dx: float = _ladder.global_position.x - body.global_position.x
			if absf(dx) < 3.0:
				body.global_position.x = _ladder.global_position.x
				_mask = body.collision_mask
				body.collision_mask = 0
				mode = Mode.CLIMB
				_timer = 4.0
			else:
				facing = signf(dx)
				pose_move(dt)
				var here: Vector2 = body.global_position
				if _floor_at(here.x + facing * 11.0, here.y - 4.0, here.y + 12.0) == null and absf(dx) > 12.0:
					if not try_hop(facing):
						_finish()
						_route_cd = 1.2
						return false
				else:
					body.velocity = Vector2(facing * speed, 40.0) * scale
					body.move_and_slide()
		Mode.CLIMB:
			_timer -= dt
			pose_move(dt, 0.12)
			var gone: bool = _ladder == null or not is_instance_valid(_ladder)
			body.velocity = Vector2(0.0, -_climb_dir * 74.0) * scale
			body.move_and_slide()
			var y: float = body.global_position.y
			if gone or _timer <= 0.0 or (_climb_dir > 0.0 and y <= _ladder_top(_ladder) - 2.0) or (_climb_dir < 0.0 and y >= _ladder.global_position.y - 2.0):
				body.collision_mask = _mask
				_finish()
				_route_cd = 1.0
	face(facing)
	if body.global_position.y > 410.0:
		body.call("take_damage", 9999)
	return true


func _finish() -> void:
	if mode == Mode.CLIMB:
		body.collision_mask = _mask
	mode = Mode.NONE
	vel = Vector2.ZERO
	body.velocity = Vector2.ZERO


## Height of the first floor below (x, from_y), or null. Pit basins and ceilings do not count.
func _floor_at(x: float, from_y: float, to_y: float) -> Variant:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, from_y), Vector2(x, to_y), 1)
	q.exclude = [body.get_rid()]
	var hit: Dictionary = body.get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit["normal"] as Vector2).y > -0.6:
		return null
	var y: float = (hit["position"] as Vector2).y
	return null if y > PIT_Y else y
#endregion

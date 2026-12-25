extends CharacterBody2D

## Biome 3 boss: Broodmother. She walks the whole arena outline: floor, walls, and ceiling.
## Floor kit: web volley and a telegraphed lunging bite. Ceiling kit: web rain and a drop slam.
## The front plate takes armor_damage_mult; the egg sac takes full damage, more while stunned.
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal died(boss: Node2D)
signal projectile_fired(proj: Node2D)
signal minion_spawn_requested(pos: Vector2)
signal boss_warning(text: String)

enum State { CRAWL, SPIT, BITE_TELL, BITE, DROP_TELL, DROP, RECOVER, STUNNED, DEAD }

@export var max_hp: int = 280
@export var coin_reward: int = 550
@export var contact_damage: int = 1
@export var bite_damage: int = 2
@export var slam_damage: int = 1
@export var web_damage: int = 1
@export var armor_damage_mult: float = 0.50
@export var stunned_bonus_mult: float = 1.25
@export var gravity: float = 820.0
## Inner walkable outline of the arena in level space.
@export var arena: Rect2 = Rect2(16.0, 128.0, 768.0, 192.0)
@export var corner_radius: float = 52.0
@export var festive_hat_offset: Vector2 = Vector2(0.0, -50.0)
@export var festive_hat_scale: Vector2 = Vector2(2.2, 2.2)

const WEB_SCENE: PackedScene = preload("res://scenes/metro/spider_web_shot.tscn")
const CRAWL_SPEED: Array[float] = [92.0, 122.0, 152.0]
const FRAME_TELL: int = 8
const FRAME_SPIT: int = 10
const FRAME_BITE: int = 11
const FRAME_HURT: int = 14
const FRAME_DEATH: int = 15
const BITE_RANGE: float = 150.0
const LUNGE_SPEED: float = 300.0
const BODY_HALF: float = 48.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var armor_box: Area2D = $ArmorHurtbox
@onready var weak_box: Area2D = $AbdomenHurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var bite_hitbox: Area2D = $BiteHitbox

var boss_name: String = "BROODMOTHER"
var scaled_max_hp: float = 280.0
var hp: float = 280.0
var state: State = State.CRAWL
## +1 walks the outline clockwise: floor leftwards is -1, floor rightwards is +1.
var facing: float = -1.0
var path_s: float = 0.0
var goal_s: float = 0.0
var state_timer: float = 0.0
var action_timer: float = 1.2
var floor_attacks: int = 0
var volleys_left: int = 0
var minion_timer: float = 6.0
var drop_speed: float = 0.0
var _drop_center: Vector2 = Vector2.ZERO
var hit_flash_timer: float = 0.0
var hurt_timer: float = 0.0
var anim_timer: float = 0.0
var step_timer: float = 0.0
var _shake: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	scaled_max_hp = float(max_hp) * GameState.get_enemy_hp_mult()
	hp = scaled_max_hp
	boss_name = Loc.t("boss3_name")
	Loc.language_changed.connect(_on_language_changed)
	armor_box.set_meta("damage_multiplier", armor_damage_mult)
	armor_box.set_meta("is_armor", true)
	weak_box.set_meta("damage_multiplier", 1.0)
	weak_box.set_meta("is_armor", false)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	bite_hitbox.set_meta("contact_damage", bite_damage)
	_set_bite_active(false)
	GameState.apply_sguvno_if_active(sprite, Vector2(3.2, 3.2))
	path_s = _floor_s(clampf(global_position.x, arena.position.x + 90.0, arena.end.x - 90.0))
	goal_s = path_s
	_apply_path_pose()
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	boss_name = Loc.t("boss3_name")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	take_zone_damage(amount, source_position, 1.0, false)


func take_zone_damage(amount: int, _source_position: Vector2, mult: float, is_armor: bool) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var bonus: float = stunned_bonus_mult if state == State.STUNNED and not is_armor else 1.0
	var eff: float = float(amount) * mult * bonus * GameState.get_player_shot_damage_mult()
	hp = maxf(0.0, hp - eff)
	hit_flash_timer = 0.07
	if not is_armor and state == State.STUNNED:
		hurt_timer = 0.10
	sprite.modulate = Color(1.35, 1.35, 1.45, 1.0) if is_armor else Color(2.1, 2.0, 2.1, 1.0)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		_die()


func _phase() -> int:
	var ratio: float = hp / maxf(1.0, scaled_max_hp)
	return 3 if ratio < 0.30 else (2 if ratio < 0.65 else 1)


# --- Arena outline -----------------------------------------------------------
# path_s runs along the floor (left to right), right wall, ceiling, and left wall.

func _perimeter() -> float:
	return 2.0 * (arena.size.x + arena.size.y)


func _floor_s(x: float) -> float:
	return clampf(x - arena.position.x, 0.0, arena.size.x)


func _ceiling_s(x: float) -> float:
	return arena.size.x + arena.size.y + clampf(arena.end.x - x, 0.0, arena.size.x)


## Position and outward normal for a path distance, with rounded corners.
func _path_point(s: float) -> Array:
	s = fposmod(s, _perimeter())
	var w: float = arena.size.x
	var h: float = arena.size.y
	var sides: Array = [
		[Vector2(arena.position.x, arena.end.y), Vector2.RIGHT, w, Vector2.UP],
		[arena.end, Vector2.UP, h, Vector2.LEFT],
		[Vector2(arena.end.x, arena.position.y), Vector2.LEFT, w, Vector2.DOWN],
		[arena.position, Vector2.DOWN, h, Vector2.RIGHT],
	]
	for i in range(4):
		var side: Array = sides[i]
		if s <= float(side[2]):
			var point: Vector2 = side[0] + side[1] * s
			var n: Vector2 = side[3]
			var r: float = corner_radius
			var turn: float = 0.0
			var other: Vector2 = n
			if s < r:
				other = sides[(i + 3) % 4][3]
				turn = 0.5 * (1.0 - s / r)
			elif s > float(side[2]) - r:
				other = sides[(i + 1) % 4][3]
				turn = 0.5 * (1.0 - (float(side[2]) - s) / r)
			if turn > 0.0:
				var angle: float = n.angle_to(other) * turn
				var normal: Vector2 = n.rotated(angle)
				# Cut the corner so the long legs stay out of the masonry.
				return [point + (n + other) * r * 0.30 * turn * 2.0, normal]
			return [point, n]
		s -= float(side[2])
	return [sides[0][0], Vector2.UP]


func _on_ceiling() -> bool:
	var s: float = fposmod(path_s, _perimeter())
	return s > arena.size.x + arena.size.y + corner_radius and s < 2.0 * arena.size.x + arena.size.y - corner_radius


func _on_floor_side() -> bool:
	var s: float = fposmod(path_s, _perimeter())
	return s > corner_radius and s < arena.size.x - corner_radius


func _apply_path_pose() -> void:
	var p: Array = _path_point(path_s)
	global_position = p[0]
	rotation = (p[1] as Vector2).angle() + PI * 0.5
	_update_facing_zones()


func _update_facing_zones() -> void:
	# Local +X always follows increasing path_s, so facing mirrors the body in place.
	sprite.flip_h = facing < 0.0
	armor_box.position.x = absf(armor_box.position.x) * facing
	weak_box.position.x = -absf(weak_box.position.x) * facing
	bite_hitbox.position.x = absf(bite_hitbox.position.x) * facing
	var hat := get_node_or_null("FestiveHat") as Node2D
	if hat != null:
		hat.position = Vector2(29.0 * facing, -47.0)


# --- Behaviour ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_update_shake(delta)
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale
	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
	hurt_timer = maxf(0.0, hurt_timer - dt)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player == null:
		return
	var phase: int = _phase()
	minion_timer -= dt
	if minion_timer <= 0.0 and phase >= 2 and state == State.CRAWL:
		minion_timer = 7.0 if phase == 2 else 5.5
		minion_spawn_requested.emit(global_position + Vector2.UP.rotated(rotation) * 24.0)

	state_timer -= dt
	match state:
		State.CRAWL:
			_crawl(dt, phase)
		State.SPIT:
			_face_hero()
			if state_timer <= 0.0:
				_spit_webs(phase)
				volleys_left -= 1
				if volleys_left > 0:
					state_timer = 0.62
				else:
					_enter(State.RECOVER, 1.0)
		State.BITE_TELL:
			if state_timer <= 0.0:
				_set_bite_active(true)
				AudioManager.play_sfx("wulf_leap", -2.0, 0.05, 100, true)
				_enter(State.BITE, 0.42)
		State.BITE:
			path_s = clampf(path_s + facing * LUNGE_SPEED * dt, 60.0, arena.size.x - 60.0)
			if state_timer <= 0.0:
				_set_bite_active(false)
				_enter(State.RECOVER, 1.7)
		State.DROP_TELL:
			if state_timer <= 0.0:
				drop_speed = 40.0
				_drop_center = global_position + Vector2.UP.rotated(rotation) * BODY_HALF
				_enter(State.DROP, 9.0)
		State.DROP:
			_drop(dt)
		State.RECOVER, State.STUNNED:
			if state_timer <= 0.0:
				action_timer = 0.35
				goal_s = path_s
				_enter(State.CRAWL, 0.0)
	if state != State.DROP:
		_apply_path_pose()
	_update_sprite(dt, phase)
	queue_redraw()


func _enter(next: State, duration: float) -> void:
	state = next
	state_timer = duration


func _crawl(dt: float, phase: int) -> void:
	action_timer -= dt
	var peri: float = _perimeter()
	var gap: float = wrapf(goal_s - path_s, -peri * 0.5, peri * 0.5)
	if absf(gap) > 5.0:
		facing = signf(gap)
		path_s = fposmod(path_s + facing * minf(absf(gap), CRAWL_SPEED[phase - 1] * dt), peri)
		step_timer -= dt
		if step_timer <= 0.0:
			step_timer = 0.20
			AudioManager.play_sfx("step_city", -7.0, 0.12, 90, true)
		# Keep stalking: refresh the target while walking the floor or the ceiling.
		if _on_floor_side() and floor_attacks < 2 and absf(_hero_dx()) < BITE_RANGE and action_timer <= 0.0 and _hero_low():
			_choose_action(phase)
		return
	if action_timer <= 0.0:
		_choose_action(phase)


func _hero_dx() -> float:
	return _player.global_position.x - global_position.x


func _hero_low() -> bool:
	return _player.global_position.y > arena.end.y - 74.0


func _choose_action(phase: int) -> void:
	if _on_ceiling():
		if absf(_hero_dx()) < 46.0:
			boss_warning.emit(Loc.t("boss3_warn_drop"))
			AudioManager.play_sfx("spider_web", -2.0, 0.04, 90, true)
			_enter(State.DROP_TELL, 0.95 if phase < 3 else 0.80)
		elif floor_attacks >= 2:
			# Finish the ceiling pass with one web rain, then stalk the hero for the drop.
			floor_attacks = 0
			_start_spit(1 if phase == 1 else 2)
		else:
			goal_s = _ceiling_s(clampf(_player.global_position.x, arena.position.x + 110.0, arena.end.x - 110.0))
			action_timer = 0.05
			if absf(wrapf(goal_s - path_s, -_perimeter() * 0.5, _perimeter() * 0.5)) < 6.0:
				_start_spit(1)
		return
	if not _on_floor_side():
		goal_s = _floor_s(arena.position.x + arena.size.x * 0.5)
		return
	if floor_attacks >= 2:
		goal_s = _ceiling_s(clampf(_player.global_position.x, arena.position.x + 110.0, arena.end.x - 110.0))
		boss_warning.emit(Loc.t("boss3_warn_climb"))
		return
	floor_attacks += 1
	facing = signf(_hero_dx()) if absf(_hero_dx()) > 2.0 else facing
	if absf(_hero_dx()) < BITE_RANGE and _hero_low():
		boss_warning.emit(Loc.t("boss3_warn_bite"))
		AudioManager.play_sfx("wulf_growl", -3.0, 0.05, 200, true)
		_enter(State.BITE_TELL, 0.72 if phase < 3 else 0.60)
	elif randf() < 0.5:
		_start_spit(1 if phase == 1 else 2)
	else:
		floor_attacks -= 1
		goal_s = _floor_s(clampf(_player.global_position.x - facing * 95.0, 90.0, 710.0))
		action_timer = 0.25


func _start_spit(volleys: int) -> void:
	volleys_left = volleys
	boss_warning.emit(Loc.t("boss3_warn_web"))
	_enter(State.SPIT, 0.62)


func _face_hero() -> void:
	var local_dir: float = Vector2.RIGHT.rotated(rotation).dot(_player.global_position - global_position)
	if absf(local_dir) > 8.0:
		facing = signf(local_dir)


func _drop(dt: float) -> void:
	drop_speed = minf(drop_speed + gravity * dt, 520.0)
	# Roll upright around the body centre while falling.
	_drop_center.y += drop_speed * dt
	rotation = move_toward(wrapf(rotation, -PI, PI), 0.0, 9.5 * dt)
	global_position = _drop_center - Vector2.UP.rotated(rotation) * BODY_HALF
	if _drop_center.y + BODY_HALF < arena.end.y:
		return
	global_position = Vector2(clampf(_drop_center.x, arena.position.x + 80.0, arena.end.x - 80.0), arena.end.y)
	rotation = 0.0
	path_s = _floor_s(global_position.x)
	facing = -facing
	_shake = 0.35
	AudioManager.play_sfx("horseman_stomp", -1.0, 0.05, 100, true)
	_spawn_slam_dust()
	if absf(_hero_dx()) < 96.0 and _player.global_position.y > arena.end.y - 12.0 and _player.has_method("take_damage"):
		_player.take_damage(float(slam_damage), global_position)
	floor_attacks = 0
	_enter(State.STUNNED, 3.2 if _phase() < 3 else 2.6)


func _spit_webs(phase: int) -> void:
	var mouth: Vector2 = to_global(Vector2(66.0 * facing, -26.0))
	var base: Vector2 = (_player.global_position + Vector2(0.0, -7.0) - mouth).normalized()
	var count: int = 2 + phase
	for i in range(count):
		var spread: float = (float(i) - float(count - 1) * 0.5) * 0.20
		var shot := WEB_SCENE.instantiate()
		shot.global_position = mouth
		if shot.has_method("setup"):
			shot.setup(base.rotated(spread), 145.0 + float(phase) * 10.0, float(web_damage))
		projectile_fired.emit(shot)
	AudioManager.play_sfx("spider_web", -2.0, 0.06, 70, true)


func _set_bite_active(on: bool) -> void:
	bite_hitbox.set_deferred("collision_layer", 16 if on else 0)


# --- Presentation -------------------------------------------------------------

func _update_sprite(dt: float, phase: int) -> void:
	anim_timer += dt
	if GameState.sguvno_mode:
		sprite.frame = int(anim_timer / 0.2) % 2
		return
	if hurt_timer > 0.0:
		sprite.frame = FRAME_HURT
		return
	match state:
		State.CRAWL:
			if absf(wrapf(goal_s - path_s, -_perimeter() * 0.5, _perimeter() * 0.5)) > 5.0:
				sprite.frame = int(anim_timer / (0.095 if phase == 1 else 0.075)) % 8
			else:
				sprite.frame = 0 if int(anim_timer / 0.4) % 2 == 0 else 7
		State.SPIT:
			sprite.frame = FRAME_TELL if state_timer > 0.18 else FRAME_SPIT
		State.BITE_TELL:
			sprite.frame = FRAME_TELL + (1 if state_timer < 0.40 else 0)
		State.BITE:
			sprite.frame = FRAME_BITE + clampi(int((0.42 - state_timer) / 0.14), 0, 2)
		State.DROP_TELL:
			sprite.position.x = 1.0 if int(state_timer * 40.0) % 2 == 0 else -1.0
			sprite.frame = FRAME_TELL
		State.DROP:
			sprite.position.x = 0.0
			sprite.frame = FRAME_TELL + 1
		State.STUNNED:
			sprite.frame = FRAME_HURT if int(anim_timer / 0.22) % 2 == 0 else 0
		State.RECOVER:
			sprite.frame = 0


func _draw() -> void:
	if state == State.DROP_TELL or state == State.DROP:
		# Silk line above and a landing marker below, so the slam can always be read.
		var top := Vector2(global_position.x, arena.position.y)
		draw_line(to_local(top), to_local(global_position), Color(0.92, 0.88, 0.80, 0.8), 2.0)
		var pulse: float = 0.45 + 0.35 * sin(anim_timer * 22.0)
		var y: float = arena.end.y - 1.0
		draw_line(to_local(Vector2(global_position.x - 92.0, y)), to_local(Vector2(global_position.x + 92.0, y)), Color(1.0, 0.42, 0.22, pulse), 3.0)


func _update_shake(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or _player.get("camera") == null:
		return
	var cam: Camera2D = _player.get("camera")
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		cam.offset = Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)) * (_shake / 0.35)
		if _shake <= 0.0:
			cam.offset = Vector2.ZERO


func _spawn_slam_dust() -> void:
	var holder := get_parent()
	if holder == null:
		return
	for side in [-1.0, 1.0]:
		var dust := CPUParticles2D.new()
		dust.position = global_position + Vector2(side * 50.0, -3.0)
		dust.one_shot = true
		dust.amount = 26
		dust.lifetime = 0.6
		dust.explosiveness = 0.95
		dust.direction = Vector2(side, -0.45)
		dust.spread = 24.0
		dust.gravity = Vector2(0.0, 160.0)
		dust.initial_velocity_min = 60.0
		dust.initial_velocity_max = 150.0
		dust.scale_amount_min = 1.0
		dust.scale_amount_max = 3.0
		dust.color = Color(0.62, 0.50, 0.44, 0.9)
		dust.finished.connect(dust.queue_free)
		holder.add_child(dust)
		dust.emitting = true


func _die() -> void:
	state = State.DEAD
	queue_redraw()
	for area in [armor_box, weak_box, contact_hitbox, bite_hitbox]:
		(area as Area2D).set_deferred("monitorable", false)
		(area as Area2D).set_deferred("monitoring", false)
	sprite.modulate = Color.WHITE
	sprite.position.x = 0.0
	died.emit(self)
	AudioManager.play_sfx("boss1_death", -2.0, 0.05)
	var tw := create_tween()
	var fall: float = arena.end.y - global_position.y
	if fall > 4.0:
		tw.tween_property(self, "global_position:y", arena.end.y, sqrt(2.0 * fall / gravity)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(self, "rotation", 0.0, 0.3)
	if not GameState.sguvno_mode:
		for i in range(3):
			tw.tween_callback(func() -> void: sprite.frame = FRAME_DEATH + i)
			tw.tween_interval(0.22)
	tw.tween_callback(_spawn_slam_dust)
	tw.tween_interval(0.5)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)

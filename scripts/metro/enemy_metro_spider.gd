extends CharacterBody2D

## Metro combat spider: crawls on floors, walls, ceilings, pillars, and wagon roofs, never flies.
## Climbs up on a silk thread, stalks the hero overhead, drops on him, and shoots webs.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

enum State { CRAWL, TELEGRAPH, SILK, FALL, BITE, DEAD }
enum Surface { FLOOR, CEILING }

@export var max_hp: int = 16
@export var contact_damage: int = 1
@export var coin_reward: int = 28
@export var gravity: float = 680.0
@export var patrol_speed: float = 36.0
@export var chase_speed: float = 66.0
@export var detect_radius: float = 230.0
@export var shoot_cooldown: float = 2.15
@export var telegraph_duration: float = 0.42
@export var web_speed: float = 150.0
@export var start_surface: Surface = Surface.FLOOR

const WEB_SCENE: PackedScene = preload("res://scenes/metro/spider_web_shot.tscn")
const SILK_SPEED: float = 190.0
const SILK_RANGE: float = 290.0
const FRAME_TELEGRAPH: int = 8
const FRAME_SPIT: int = 10
const FRAME_BITE: int = 11
const FRAME_HURT: int = 14
const FRAME_DEATH: int = 15

@onready var sprite: Sprite2D = $Sprite2D
@onready var contact_hitbox: Area2D = $ContactHitbox

var hp: float = 16.0
var state: State = State.CRAWL
var crawler: SurfaceCrawler = null
var shoot_timer: float = 1.1
var silk_timer: float = 2.0
var state_timer: float = 0.0
var pause_timer: float = 0.0
var spit_timer: float = 0.0
var hurt_timer: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var fall_speed: float = 0.0
var _knocked_off: bool = false
var _silk_target: Vector2 = Vector2.ZERO
var _silk_normal: Vector2 = Vector2.DOWN
var _silk_anchor: Vector2 = Vector2.ZERO
var _attached: bool = false
var _player: Node2D = null
var _aim_dir: Vector2 = Vector2.LEFT


func _ready() -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	contact_hitbox.set_meta("contact_damage", contact_damage)
	GameState.apply_sguvno_if_active(sprite, Vector2(1.05, 1.05))
	crawler = SurfaceCrawler.new(self)
	crawler.dir = -1.0
	silk_timer = randf_range(1.6, 3.4)


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	hp -= eff
	hit_flash_timer = 0.08
	hurt_timer = 0.12
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	if hp <= 0.0:
		_die()
		return
	# A half-dead spider loses its grip once and drops within reach.
	if not _knocked_off and crawler.normal.y > -0.5 and hp < float(max_hp) * GameState.get_enemy_hp_mult() * 0.5:
		_knocked_off = true
		_start_fall()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale
	if not _attached:
		_first_attach()
	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
	hurt_timer = maxf(0.0, hurt_timer - dt)
	spit_timer = maxf(0.0, spit_timer - dt)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var alive: bool = _player != null and not bool(_player.get("is_dead"))
	var sees: bool = alive and global_position.distance_to(_player.global_position) <= detect_radius
	shoot_timer = maxf(0.0, shoot_timer - dt)
	silk_timer = maxf(0.0, silk_timer - dt)

	match state:
		State.CRAWL:
			_crawl(dt, sees)
		State.TELEGRAPH:
			state_timer -= dt
			if state_timer <= 0.0:
				_fire_web()
				shoot_timer = shoot_cooldown
				spit_timer = 0.18
				state = State.CRAWL
		State.BITE:
			state_timer -= dt
			if state_timer <= 0.0:
				pause_timer = 0.35
				state = State.CRAWL
		State.SILK:
			global_position = global_position.move_toward(_silk_target, SILK_SPEED * dt)
			if global_position.distance_to(_silk_target) < 1.0:
				crawler.normal = _silk_normal
				silk_timer = randf_range(3.0, 5.0)
				state = State.CRAWL
		State.FALL:
			_fall(dt)
	rotation = lerp_angle(rotation, crawler.rotation(), minf(1.0, 16.0 * dt))
	_update_sprite(dt)
	queue_redraw()
	if global_position.y > 380.0:
		take_damage(9999)


func _first_attach() -> void:
	_attached = true
	var up: Vector2 = Vector2.UP if start_surface == Surface.FLOOR else Vector2.DOWN
	if not crawler.attach(up, 320.0):
		_start_fall()


func _crawl(dt: float, sees: bool) -> void:
	pause_timer = maxf(0.0, pause_timer - dt)
	var speed: float = patrol_speed
	if sees:
		var to_hero: Vector2 = _player.global_position + Vector2(0.0, -7.0) - global_position
		var along: float = crawler.tangent().dot(to_hero)
		if absf(along) > 7.0 and pause_timer <= 0.0:
			crawler.dir = signf(along)
		speed = chase_speed if absf(along) > 7.0 else 0.0
		if to_hero.length() < 27.0 and pause_timer <= 0.0:
			state = State.BITE
			state_timer = 0.36
			return
		var overhead: bool = crawler.normal.y > 0.5
		if overhead and absf(to_hero.x) < 20.0 and to_hero.y > 40.0 and silk_timer < 2.4 and _floor_below():
			_start_fall()
			return
		if shoot_timer <= 0.0 and to_hero.length() > 40.0:
			_aim_dir = to_hero.normalized()
			state = State.TELEGRAPH
			state_timer = telegraph_duration
			return
		if silk_timer <= 0.0 and not overhead and _try_silk():
			return
	if speed > 0.0 and pause_timer <= 0.0:
		crawler.advance(speed * dt)
		if crawler.blocked:
			crawler.dir = -crawler.dir
			pause_timer = 0.5 if sees else 0.0
			# Cornered at an edge while hunting: take the thread route sooner.
			silk_timer = minf(silk_timer, 0.4) if sees else silk_timer


## Shoot a thread straight up and ride it to the ceiling, a platform, or a wagon roof.
func _try_silk() -> bool:
	silk_timer = 1.2
	if crawler.normal.y > -0.5:
		return false
	var from: Vector2 = global_position + Vector2(0.0, -18.0)
	var hit: Dictionary = crawler.ray(from, from + Vector2(0.0, -SILK_RANGE))
	if hit.is_empty():
		return false
	_silk_target = hit["position"]
	_silk_anchor = hit["position"]
	_silk_normal = Vector2.DOWN
	var other: Object = hit["collider"]
	if other is Node and (other as Node).is_in_group("crawl_roof"):
		# Thin one-way roof: climb through and perch on top.
		_silk_target.y -= 5.0
		_silk_normal = Vector2.UP
	if absf(_silk_target.y - global_position.y) < 24.0:
		return false
	state = State.SILK
	AudioManager.play_sfx("spider_web", -9.0, 0.1, 120, true)
	return true


func _floor_below() -> bool:
	var hit: Dictionary = crawler.ray(global_position + Vector2(0.0, 6.0), global_position + Vector2(0.0, 330.0))
	return not hit.is_empty() and (hit["position"] as Vector2).y < SurfaceCrawler.FLOOR_LIMIT_Y


func _start_fall() -> void:
	state = State.FALL
	fall_speed = 0.0
	crawler.normal = Vector2.UP
	global_position.y += 6.0


func _fall(dt: float) -> void:
	fall_speed = minf(fall_speed + gravity * dt, 420.0)
	var step: float = fall_speed * dt
	var hit: Dictionary = crawler.ray(global_position + Vector2(0.0, -4.0), global_position + Vector2(0.0, step + 1.0))
	if hit.is_empty():
		global_position.y += step
		return
	global_position = hit["position"]
	crawler.normal = Vector2.UP
	pause_timer = 0.45
	silk_timer = randf_range(2.6, 4.2)
	state = State.CRAWL


func _update_sprite(dt: float) -> void:
	sprite.flip_h = crawler.dir < 0.0
	anim_timer += dt
	if GameState.sguvno_mode:
		sprite.frame = int(anim_timer / 0.14) % 2
		return
	if hurt_timer > 0.0:
		sprite.frame = FRAME_HURT
	elif state == State.TELEGRAPH:
		sprite.frame = FRAME_TELEGRAPH + (1 if state_timer < telegraph_duration * 0.55 else 0)
	elif state == State.BITE:
		sprite.frame = FRAME_BITE + clampi(int((0.36 - state_timer) / 0.12), 0, 2)
	elif spit_timer > 0.0:
		sprite.frame = FRAME_SPIT
	elif state == State.CRAWL and pause_timer <= 0.0:
		sprite.frame = int(anim_timer / 0.075) % 8


func _draw() -> void:
	if state == State.SILK:
		draw_line(Vector2(0.0, -8.0), to_local(_silk_anchor), Color(0.88, 0.86, 0.80, 0.75), 1.0)


func _fire_web() -> void:
	var shot := WEB_SCENE.instantiate()
	shot.global_position = global_position + crawler.normal * 11.0 + _aim_dir * 8.0
	if shot.has_method("setup"):
		shot.setup(_aim_dir, web_speed, 1.0)
	projectile_fired.emit(shot)
	AudioManager.play_sfx("spider_web", -4.0, 0.08, 90, true)


func _die() -> void:
	state = State.DEAD
	collision_layer = 0
	for area in [$Hurtbox, contact_hitbox]:
		(area as Area2D).set_deferred("monitorable", false)
		(area as Area2D).set_deferred("monitoring", false)
	died.emit(self)
	AudioManager.play_sfx("sguvno_splat" if GameState.sguvno_mode else "insect_die", -4.5, 0.1, 40, true)
	queue_redraw()
	if GameState.sguvno_mode:
		queue_free()
		return
	# Legs curl up while the carcass drops from walls and ceilings.
	sprite.modulate = Color.WHITE
	rotation = 0.0
	var drop: float = 0.0
	var hit: Dictionary = crawler.ray(global_position + Vector2(0.0, 5.0), global_position + Vector2(0.0, 330.0))
	if crawler.normal != Vector2.UP and not hit.is_empty():
		drop = (hit["position"] as Vector2).y - global_position.y
	var tw := create_tween()
	if drop > 2.0:
		tw.tween_property(self, "global_position:y", global_position.y + drop, sqrt(2.0 * drop / gravity)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in range(3):
		tw.tween_callback(func() -> void: sprite.frame = FRAME_DEATH + i)
		tw.tween_interval(0.10)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)

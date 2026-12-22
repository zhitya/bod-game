extends CharacterBody2D

## Hell Level 3 Boss — HELL LORD (Demon Overlord wielding a flaming greatsword).
## Uses a fixed flat 420 HP pool (never inflated by Veteran 2x HP or 0.75x shot nerf).
## Phase 1 (100-65%): Flaming greatsword cleave waves + 3-orb sulfur fans.
## Phase 2 (65-30%): Adds aerial hover-sweep magma rain + summons up to 2 Knife Imps.
## Phase 3 (<30%): Enraged slam spawning 4 telegraphed Lava Geysers + 5-orb fans + 1.75s recovery window.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal minion_spawn_requested(pos: Vector2)
signal boss_warning(text: String)

enum State { MARCH, TELEGRAPH_CLEAVE, HOVER_RAIN, TELEGRAPH_GEYSER, RECOVER, DEAD }

@export var boss_name: String = "HELL LORD"
@export var fixed_max_hp: int = 500
@export var contact_damage: int = 2
@export var coin_reward: int = 600
@export var march_speed: float = 68.0
@export var arena_left_x: float = 110.0
@export var arena_right_x: float = 690.0
@export var floor_y: float = 318.0
@export var festive_hat_offset: Vector2 = Vector2(0.0, -84.0)
@export var festive_hat_scale: Vector2 = Vector2(2.0, 2.0)

const FIRE_ORB_SCENE: PackedScene = preload("res://scenes/hell_fire_orb.tscn")
const SWORD_WAVE_SCENE: PackedScene = preload("res://scenes/hell_sword_wave.tscn")
const LAVA_GEYSER_SCENE: PackedScene = preload("res://scenes/hell_lava_geyser.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox

var scaled_max_hp: float = 420.0
var hp: float = 420.0
var state: State = State.MARCH
var facing: float = -1.0
var attack_cd: float = 1.6
var hover_cd: float = 6.5
var geyser_cd: float = 7.0
var minion_cd: float = 7.5
var state_timer: float = 0.0
var hover_target_x: float = 200.0
var hover_rain_shots: int = 0
var hover_rain_step: float = 0.0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null
var _attack_cycle: int = 0


func _ready() -> void:
	# Fixed flat HP pool per approved balance (never double-inflated by Veteran multipliers)
	scaled_max_hp = float(fixed_max_hp)
	hp = scaled_max_hp
	boss_name = Loc.t("boss_hell_name")
	Loc.language_changed.connect(_on_language_changed)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	GameState.apply_sguvno_if_active(sprite, Vector2(2.6, 2.6))
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	boss_name = Loc.t("boss_hell_name")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func get_phase() -> int:
	var ratio: float = hp / max(1.0, scaled_max_hp)
	if ratio > 0.65:
		return 1
	if ratio > 0.30:
		return 2
	return 3


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var eff: float = float(amount)
	hp = max(0.0, hp - eff)
	hit_flash_timer = 0.07
	sprite.modulate = Color(2.4, 2.1, 1.9, 1.0)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale

	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color(1.25, 0.9, 0.85, 1.0) if state == State.RECOVER else Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var player_alive: bool = _player != null and not _player.get("is_dead")
	var player_pos: Vector2 = (_player.global_position + Vector2(0.0, -8.0)) if player_alive else Vector2(240.0, 290.0)
	var ph: int = get_phase()
	var tempo: float = 1.0 if ph == 1 else (1.16 if ph == 2 else 1.30)

	# Phase 2-3 periodic Imp minion summons (capped <= 2 active in level.gd)
	if ph >= 2 and state == State.MARCH and player_alive:
		minion_cd -= dt
		if minion_cd <= 0.0:
			minion_cd = 8.5 if ph == 2 else 7.0
			minion_spawn_requested.emit(Vector2(clampf(global_position.x + 42.0 * facing, arena_left_x, arena_right_x), floor_y - 4.0))

	if state == State.MARCH:
		hover_cd = max(0.0, hover_cd - dt)
		geyser_cd = max(0.0, geyser_cd - dt)

	match state:
		State.MARCH:
			if not is_on_floor():
				velocity.y += 680.0 * dt
			if player_alive:
				var dx: float = player_pos.x - global_position.x
				if abs(dx) > 16.0:
					facing = sign(dx)
				if abs(dx) > 155.0:
					velocity.x = facing * march_speed * tempo * GameState.enemy_time_scale
				else:
					velocity.x = move_toward(velocity.x, 0.0, 220.0 * dt)
			else:
				velocity.x = 0.0

			attack_cd -= dt * tempo
			if player_alive and attack_cd <= 0.0:
				if ph >= 3 and geyser_cd <= 0.0:
					_start_geyser_slam()
				elif ph >= 2 and hover_cd <= 0.0:
					_start_hover_rain()
				else:
					_start_cleave_telegraph()

		State.TELEGRAPH_CLEAVE:
			velocity.x = 0.0
			if not is_on_floor():
				velocity.y += 680.0 * dt
			sprite.modulate = Color(1.9, 1.1, 0.65, 1.0)
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				_execute_cleave_and_fan(player_pos, ph)
				attack_cd = 2.05 if ph == 1 else (1.75 if ph == 2 else 1.45)
				state = State.MARCH

		State.HOVER_RAIN:
			# Rise to y=170 and sweep toward opposite side raining 3 aimed sulfur orbs
			var to_dest := Vector2(hover_target_x - global_position.x, 178.0 - global_position.y)
			velocity = to_dest.normalized() * (135.0 * tempo) * GameState.enemy_time_scale
			if player_alive:
				facing = sign(player_pos.x - global_position.x) if abs(player_pos.x - global_position.x) > 10.0 else facing
			hover_rain_step -= dt
			if hover_rain_step <= 0.0 and hover_rain_shots > 0 and player_alive:
				hover_rain_shots -= 1
				hover_rain_step = 0.45
				_fire_sulfur_fan(player_pos, 3, 28.0, 235.0)
			state_timer -= dt
			if state_timer <= 0.0:
				hover_cd = 7.5 if ph == 2 else 6.2
				attack_cd = 1.35
				state = State.MARCH

		State.TELEGRAPH_GEYSER:
			velocity.x = 0.0
			if not is_on_floor():
				velocity.y += 680.0 * dt
			sprite.modulate = Color(2.2, 0.85, 0.45, 1.0)
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				_spawn_lava_geysers(player_pos)
				_fire_sulfur_fan(player_pos, 5, 62.0, 225.0)
				geyser_cd = 7.8
				state = State.RECOVER
				state_timer = 1.75
				sprite.modulate = Color(1.25, 0.9, 0.85, 1.0)

		State.RECOVER:
			velocity.x = 0.0
			if not is_on_floor():
				velocity.y += 680.0 * dt
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				attack_cd = 1.15
				state = State.MARCH

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x, arena_right_x)
	_update_anim(dt)


func _start_cleave_telegraph() -> void:
	state = State.TELEGRAPH_CLEAVE
	state_timer = 0.46
	AudioManager.play_sfx("hell_lord_roar", -3.0, 0.08, 300, true)
	if _attack_cycle % 2 == 0:
		boss_warning.emit(Loc.t("hell_warn_cleave"))


func _execute_cleave_and_fan(player_pos: Vector2, ph: int) -> void:
	AudioManager.play_sfx("hell_lord_cleave", -1.5, 0.06, 80, true)
	# Unleash blazing horizontal greatsword wave
	var wave: Area2D = SWORD_WAVE_SCENE.instantiate() as Area2D
	wave.global_position = global_position + Vector2(36.0 * facing, -26.0)
	wave.setup(facing, 225.0 + float(ph - 1) * 20.0, 2)
	projectile_fired.emit(wave)
	# Alternate with a sulfur fireball fan for anti-air pressure
	_attack_cycle += 1
	if _attack_cycle % 2 == 0 or ph >= 2:
		var count: int = 3 if ph < 3 else 5
		_fire_sulfur_fan(player_pos, count, 42.0 if count == 3 else 58.0, 225.0)


func _start_hover_rain() -> void:
	state = State.HOVER_RAIN
	state_timer = 1.95
	hover_rain_shots = 3
	hover_rain_step = 0.35
	hover_target_x = arena_left_x + 40.0 if global_position.x > (arena_left_x + arena_right_x) * 0.5 else arena_right_x - 40.0
	AudioManager.play_sfx("demon_wing", -1.5, 0.06, 150, true)
	boss_warning.emit(Loc.t("hell_warn_hover"))


func _start_geyser_slam() -> void:
	state = State.TELEGRAPH_GEYSER
	state_timer = 0.62
	AudioManager.play_sfx("hell_lord_roar", -1.0, 0.04, 250, true)
	boss_warning.emit(Loc.t("hell_warn_geysers"))


func _spawn_lava_geysers(player_pos: Vector2) -> void:
	# Spawn 4 lava geysers: 1 at player's current X + 3 spaced across the floor so gaps stay dodgeable
	var positions: Array[float] = [
		clampf(player_pos.x, 84.0, 716.0),
		clampf(player_pos.x - 135.0, 84.0, 716.0),
		clampf(player_pos.x + 135.0, 84.0, 716.0),
		clampf(player_pos.x + (260.0 if player_pos.x < 400.0 else -260.0), 84.0, 716.0),
	]
	for gx in positions:
		var g: Area2D = LAVA_GEYSER_SCENE.instantiate() as Area2D
		g.global_position = Vector2(gx, floor_y)
		projectile_fired.emit(g)


func _fire_sulfur_fan(player_pos: Vector2, count: int, spread_deg: float, speed_val: float) -> void:
	AudioManager.play_sfx("demon_fireball", -2.5, 0.07, 60, true)
	var origin: Vector2 = global_position + Vector2(22.0 * facing, -48.0)
	var lead_pos: Vector2 = BossAim.lead_point(origin, _player, speed_val)
	var base_dir: Vector2 = (lead_pos - origin).normalized()
	for i in range(count):
		var t: float = float(i) / float(max(1, count - 1)) - 0.5
		var orb: Area2D = FIRE_ORB_SCENE.instantiate() as Area2D
		orb.global_position = origin
		orb.setup(base_dir.rotated(deg_to_rad(t * spread_deg)), speed_val, 1)
		projectile_fired.emit(orb)


func _update_anim(dt: float) -> void:
	sprite.flip_h = facing < 0.0
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.22:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	match state:
		State.TELEGRAPH_CLEAVE, State.TELEGRAPH_GEYSER:
			sprite.frame = 2
		State.HOVER_RAIN:
			sprite.frame = 4
		State.RECOVER:
			sprite.frame = 3
		State.MARCH:
			if abs(velocity.x) > 8.0:
				anim_timer += dt
				if anim_timer >= 0.20:
					anim_timer = 0.0
					sprite.frame = 1 if sprite.frame == 0 else 0
			else:
				sprite.frame = 0


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	AudioManager.play_sfx("hell_lord_roar", -0.5, 0.02)
	AudioManager.play_sfx("boss2_explode", -1.5, 0.04)
	died.emit(self)
	_spawn_death_explosion()
	if not GameState.sguvno_mode:
		sprite.frame = 5
	await get_tree().create_timer(0.95).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_death_explosion() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	for col in [Color(1.0, 0.34, 0.14, 1.0), Color(1.0, 0.88, 0.32, 1.0), Color(0.92, 0.16, 0.24, 1.0)]:
		var burst := CPUParticles2D.new()
		burst.global_position = global_position + Vector2(randf_range(-24.0, 24.0), -42.0)
		burst.one_shot = true
		burst.emitting = true
		burst.amount = 28
		burst.lifetime = 0.75
		burst.explosiveness = 0.92
		burst.spread = 180.0
		burst.initial_velocity_min = 50.0
		burst.initial_velocity_max = 165.0
		burst.gravity = Vector2(0.0, 110.0)
		burst.color = col
		burst.scale_amount_min = 2.0
		burst.scale_amount_max = 4.2
		parent_node.add_child(burst)
		get_tree().create_timer(0.85).timeout.connect(burst.queue_free)

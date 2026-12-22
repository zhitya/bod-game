extends CharacterBody2D

## Boss 2 (Sector 20) — Infected Military Armored Vehicle (ARMORED APC).
## Power 1: Rotary Minigun fires 50 VERY FAST bullets (340 px/s) every 12.0 seconds (with 1.25s spin-up + smooth sweep + 2.2s overheat).
## Power 2: Opens rear infected troop hatch to deploy waves of Infected Soldiers (AK-47) continuously!
## Power 3: Infrequent Parabolic Grenade Launcher lobs grenades over concrete cover (NEVER during Minigun spinup/fire).
## Zonal Damage: Armored Hull = 0.35x (grey sparks), Top Minigun Turret = 1.0x (1.25x during overheat/hatch open!).
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal minion_spawn_requested(pos: Vector2)
signal boss_warning(text: String)

enum State { IDLE_DRIVE, SPINUP, MINIGUN_FIRE, OVERHEAT, SPAWN_TROOPS, REPOSITION, DEAD }

@export var boss_name: String = "ARMORED APC (BIOME 2)"
@export var base_max_hp: int = 250
@export var contact_damage: int = 2
@export var coin_reward: int = 500
@export var minigun_interval: float = 12.0
@export var minigun_bullet_count: int = 50
@export var minigun_fire_step: float = 0.05
@export var minigun_bullet_speed: float = 310.0
@export var turret_turn_rate_rad: float = 0.78
@export var grenade_damage: int = 2
@export var drive_speed: float = 78.0
@export var arena_left_x: float = 136.0
@export var arena_right_x: float = 664.0
@export var festive_hat_offset: Vector2 = Vector2(0.0, -64.0)
@export var festive_hat_scale: Vector2 = Vector2(2.4, 2.4)

const MINIGUN_BULLET_SCENE: PackedScene = preload("res://scenes/boss2_minigun_bullet.tscn")
const GRENADE_SCENE: PackedScene = preload("res://scenes/boss2_grenade.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hull_hurtbox: Area2D = $ArmorHullHurtbox
@onready var turret_hurtbox: Area2D = $TurretWeakspotHurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var turret_muzzle: Marker2D = $TurretMuzzle
@onready var troop_hatch: Marker2D = $TroopHatch
@onready var warn_line: Line2D = $WarnLine

var scaled_max_hp: float = 270.0
var hp: float = 270.0
var state: State = State.IDLE_DRIVE
var facing: float = -1.0
var minigun_cd: float = 3.2  # First barrage early so player learns the rhythm, then strictly every 12.0s
var spawn_cd: float = 1.6
var grenade_cd: float = 4.5  # Infrequent mortar grenades (6.5s / 5.5s / 4.5s by phase); never during minigun
var state_timer: float = 0.0
var minigun_shots_left: int = 0
var minigun_step_timer: float = 0.0
var troops_left_in_wave: int = 0
var troop_step_timer: float = 0.0
var target_x: float = 640.0
var turret_angle: float = PI
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	scaled_max_hp = float(base_max_hp) * GameState.get_enemy_hp_mult()
	hp = scaled_max_hp
	boss_name = Loc.t("boss2_name")
	Loc.language_changed.connect(_on_language_changed)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	hull_hurtbox.set_meta("damage_multiplier", 0.35)
	hull_hurtbox.set_meta("is_armor", true)
	turret_hurtbox.set_meta("damage_multiplier", 1.0)
	turret_hurtbox.set_meta("is_armor", false)
	warn_line.visible = false
	_sync_facing_nodes()
	GameState.apply_sguvno_if_active(sprite, Vector2(2.8, 2.8))
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	boss_name = Loc.t("boss2_name")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _get_phase() -> int:
	var ratio: float = hp / max(1.0, scaled_max_hp)
	if ratio > 0.65:
		return 1
	if ratio > 0.30:
		return 2
	return 3


func _is_vulnerable_window() -> bool:
	return state == State.OVERHEAT or state == State.SPAWN_TROOPS


func take_zone_damage(amount: int, _source_position: Vector2, mult: float, is_armor: bool) -> void:
	if state == State.DEAD or amount <= 0:
		return
	var bonus_mult: float = 1.25 if (not is_armor and _is_vulnerable_window()) else 1.0
	var eff: float = float(amount) * mult * bonus_mult * GameState.get_player_shot_damage_mult()
	hp = max(0.0, hp - eff)
	hit_flash_timer = 0.07
	sprite.modulate = Color(1.35, 1.4, 1.45, 1.0) if is_armor else Color(2.3, 2.3, 2.3, 1.0)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		_die()


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or amount <= 0:
		return
	if amount >= 999:
		hp = 0.0
		boss_health_changed.emit(hp, scaled_max_hp, boss_name)
		_die()
		return
	# Fallback for AoE / Slipper (ignores armor when high dmg like Mama's 25-dmg Slipper!)
	var mult: float = 1.0 if amount >= 20 else 0.7
	take_zone_damage(amount, source_position, mult, false)


func _sync_facing_nodes() -> void:
	sprite.flip_h = facing < 0.0
	turret_muzzle.position = Vector2(44.0 * facing, -48.0)
	troop_hatch.position = Vector2(-56.0 * facing, -12.0)
	turret_hurtbox.position = Vector2(2.0 * facing, -48.0)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale

	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color(1.15, 0.92, 0.85, 1.0) if state == State.OVERHEAT else Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D

	var player_alive: bool = _player != null and not _player.get("is_dead")
	var target_pos: Vector2 = BossAim.lead_point(turret_muzzle.global_position if turret_muzzle != null else global_position, _player, minigun_bullet_speed) if player_alive else Vector2(180.0, 290.0)

	# Track strict 12-second Minigun cycle and grenade cooldown outside active minigun barrage
	if state != State.SPINUP and state != State.MINIGUN_FIRE:
		minigun_cd = max(0.0, minigun_cd - dt)
		grenade_cd = max(0.0, grenade_cd - dt)
	spawn_cd = max(0.0, spawn_cd - dt)

	match state:
		State.IDLE_DRIVE:
			velocity.x = 0.0
			if player_alive and abs(target_pos.x - global_position.x) > 30.0:
				facing = sign(target_pos.x - global_position.x)
			if minigun_cd <= 0.0:
				_start_minigun_spinup(target_pos)
			elif grenade_cd <= 0.0 and player_alive and minigun_cd > 1.4:
				# Lob parabolic grenade(s) over cover blocks — strictly skipped when minigun is imminent
				_launch_grenade_volley(target_pos)
			elif spawn_cd <= 0.0:
				_start_troop_spawn()
			elif _get_phase() >= 2 and randf() < 0.006:
				target_x = arena_left_x if global_position.x > (arena_left_x + arena_right_x) * 0.5 else arena_right_x
				state = State.REPOSITION
				state_timer = 0.65
				boss_warning.emit(Loc.t("boss2_warn_move"))
		State.SPINUP:
			velocity.x = 0.0
			if player_alive:
				facing = sign(target_pos.x - global_position.x) if abs(target_pos.x - global_position.x) > 10.0 else facing
				turret_angle = (target_pos - turret_muzzle.global_position).angle()
			_update_warn_line()
			state_timer -= dt
			if state_timer <= 0.0:
				warn_line.visible = false
				state = State.MINIGUN_FIRE
				minigun_shots_left = minigun_bullet_count
				minigun_step_timer = 0.0
		State.MINIGUN_FIRE:
			velocity.x = 0.0
			# Smooth angular sweep so player can jump, hide behind cover, dash, or fly over!
			if player_alive:
				var desired_angle: float = (target_pos - turret_muzzle.global_position).angle()
				var diff: float = wrapf(desired_angle - turret_angle, -PI, PI)
				turret_angle += clampf(diff, -turret_turn_rate_rad * dt, turret_turn_rate_rad * dt)
			minigun_step_timer -= dt
			while minigun_step_timer <= 0.0 and minigun_shots_left > 0:
				_fire_minigun_round()
				minigun_shots_left -= 1
				minigun_step_timer += minigun_fire_step
			if minigun_shots_left <= 0:
				minigun_cd = minigun_interval
				state = State.OVERHEAT
				state_timer = 2.2
				AudioManager.play_sfx("boss2_overheat", -2.5, 0.04, 200, true)
				sprite.modulate = Color(1.15, 0.92, 0.85, 1.0)
		State.OVERHEAT:
			velocity.x = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				state = State.IDLE_DRIVE
		State.SPAWN_TROOPS:
			velocity.x = 0.0
			troop_step_timer -= dt
			if troop_step_timer <= 0.0 and troops_left_in_wave > 0:
				minion_spawn_requested.emit(troop_hatch.global_position)
				troops_left_in_wave -= 1
				troop_step_timer = 0.42
			if troops_left_in_wave <= 0:
				state_timer -= dt
				if state_timer <= 0.0:
					var ph: int = _get_phase()
					spawn_cd = 7.2 if ph == 1 else (6.0 if ph == 2 else 5.0)
					state = State.IDLE_DRIVE
		State.REPOSITION:
			if state_timer > 0.0:
				velocity.x = 0.0
				state_timer -= dt
			else:
				var dx: float = target_x - global_position.x
				if abs(dx) <= 10.0:
					velocity.x = 0.0
					state = State.IDLE_DRIVE
				else:
					facing = sign(dx)
					velocity.x = facing * drive_speed * GameState.enemy_time_scale

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x, arena_right_x)
	_sync_facing_nodes()
	_update_anim(dt)


func _start_minigun_spinup(target_pos: Vector2) -> void:
	state = State.SPINUP
	state_timer = 1.25
	turret_angle = (target_pos - turret_muzzle.global_position).angle()
	warn_line.visible = true
	_update_warn_line()
	AudioManager.play_sfx("boss2_minigun_spinup", -1.5, 0.03, 400, true)
	boss_warning.emit(Loc.t("boss2_warn_minigun"))


## Fire 1 parabolic grenade (Phases 1-2) or 2 offset grenades (Phase 3) from the top mortar tube.
func _launch_grenade_volley(target_pos: Vector2) -> void:
	var ph: int = _get_phase()
	grenade_cd = 6.5 if ph == 1 else (5.5 if ph == 2 else 4.5)
	var offsets: Array[float] = [0.0]
	if ph >= 3:
		offsets = [-28.0, 28.0]
	var origin: Vector2 = turret_muzzle.global_position + Vector2(-8.0 * facing, -4.0)
	for i in range(offsets.size()):
		var g: Area2D = GRENADE_SCENE.instantiate() as Area2D
		g.global_position = origin
		var aim_x: float = clampf(target_pos.x + offsets[i], 48.0, 740.0)
		var aim_pos := Vector2(aim_x, max(target_pos.y + 8.0, 298.0))
		var dist_x: float = abs(aim_pos.x - origin.x)
		var flight_t: float = clampf(dist_x / 250.0, 0.92, 1.15) + (0.14 * float(i))
		g.setup_parabolic(aim_pos, flight_t, grenade_damage)
		projectile_fired.emit(g)
	AudioManager.play_sfx("boss2_grenade_launch", -1.8, 0.06, 80, true)
	boss_warning.emit(Loc.t("boss2_warn_grenade"))


func _start_troop_spawn() -> void:
	state = State.SPAWN_TROOPS
	var ph: int = _get_phase()
	troops_left_in_wave = 1 if ph == 1 else 2
	troop_step_timer = 0.25
	state_timer = 0.55
	AudioManager.play_sfx("boss2_hatch_open", -2.0, 0.05, 250, true)


func _update_warn_line() -> void:
	var start_local: Vector2 = turret_muzzle.position
	var end_local: Vector2 = start_local + Vector2.RIGHT.rotated(turret_angle) * 260.0
	warn_line.points = PackedVector2Array([start_local, end_local])


func _fire_minigun_round() -> void:
	var spread: float = deg_to_rad(2.5)
	var dir: Vector2 = Vector2.RIGHT.rotated(turret_angle + randf_range(-spread, spread))
	var b := MINIGUN_BULLET_SCENE.instantiate()
	b.global_position = turret_muzzle.global_position
	b.setup(dir, minigun_bullet_speed, 1)
	projectile_fired.emit(b)
	AudioManager.play_sfx("boss2_minigun_shot", -4.5, 0.09, 45, true)


func _update_anim(dt: float) -> void:
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.22:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	match state:
		State.SPINUP, State.MINIGUN_FIRE:
			anim_timer += dt
			if anim_timer >= 0.06:
				anim_timer = 0.0
				sprite.frame = 2 if sprite.frame != 2 else 0
		State.SPAWN_TROOPS:
			sprite.frame = 3
		State.OVERHEAT:
			sprite.frame = 2
		State.IDLE_DRIVE, State.REPOSITION:
			anim_timer += dt
			var rate: float = 0.12 if abs(velocity.x) > 5.0 else 0.28
			if anim_timer >= rate:
				anim_timer = 0.0
				sprite.frame = 1 if sprite.frame == 0 else 0


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	warn_line.visible = false
	sprite.modulate = Color.WHITE
	body_collider.set_deferred("disabled", true)
	hull_hurtbox.set_deferred("monitoring", false)
	hull_hurtbox.set_deferred("monitorable", false)
	turret_hurtbox.set_deferred("monitoring", false)
	turret_hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	died.emit(self)
	AudioManager.play_sfx("boss2_explode", -1.0, 0.02)

	_spawn_explosion_particles()
	if not GameState.sguvno_mode:
		sprite.frame = 4
	await get_tree().create_timer(0.9).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_explosion_particles() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	for col in [Color(1.0, 0.45, 0.16, 1.0), Color(1.0, 0.88, 0.35, 1.0), Color(0.82, 0.36, 1.0, 1.0)]:
		var burst := CPUParticles2D.new()
		burst.global_position = global_position + Vector2(randf_range(-28.0, 28.0), -28.0)
		burst.one_shot = true
		burst.emitting = true
		burst.amount = 24
		burst.lifetime = 0.65
		burst.explosiveness = 0.92
		burst.spread = 180.0
		burst.initial_velocity_min = 45.0
		burst.initial_velocity_max = 155.0
		burst.gravity = Vector2(0.0, 120.0)
		burst.color = col
		burst.scale_amount_min = 2.0
		burst.scale_amount_max = 4.0
		parent_node.add_child(burst)
		get_tree().create_timer(0.75).timeout.connect(burst.queue_free)

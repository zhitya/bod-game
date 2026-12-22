extends CharacterBody2D

## Secret Endgame Boss — GRAND GOBLIN LORD (Goblin Lair).
## Uses a fixed flat 600 HP pool (never inflated by Veteran 2x HP or 0.75x shot nerf).
## Intro: delivers his challenge line ("If you want yours back, you have to go through me!") before combat.
## Phase 1 (100-65%): Agile goblin hops + 0.75s laser telegraph -> 12-round stolen Minigun burst -> 1.5s reload window.
## Phase 2 (65-30%): Adds 2 parabolic goblin bombs (never during minigun) + 18-round sweep + arena vaults.
## Phase 3 (<30%): 24-round overclocked burst + 3 staggered bombs + fast leaps -> 1.85s reload punish window.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal boss_warning(text: String)

enum State { INTRO, AGILE_MOVE, SPINUP, MINIGUN_BURST, RELOAD, LEAP, DEAD }

@export var boss_name: String = "GRAND GOBLIN LORD"
@export var fixed_max_hp: int = 720
@export var contact_damage: int = 2
@export var coin_reward: int = 750
@export var move_speed: float = 112.0
@export var gravity: float = 680.0
@export var arena_left_x: float = 96.0
@export var arena_right_x: float = 704.0
@export var festive_hat_offset: Vector2 = Vector2(0.0, -56.0)
@export var festive_hat_scale: Vector2 = Vector2(1.6, 1.6)

const MINIGUN_BULLET_SCENE: PackedScene = preload("res://scenes/boss2_minigun_bullet.tscn")
const GOBLIN_BOMB_SCENE: PackedScene = preload("res://scenes/boss2_grenade.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var muzzle: Marker2D = $Muzzle
@onready var warn_line: Line2D = $WarnLine
@onready var speech_bubble: Label = $SpeechBubble

var scaled_max_hp: float = 600.0
var hp: float = 600.0
var state: State = State.INTRO
var facing: float = -1.0
var state_timer: float = 2.2
var burst_cd: float = 2.4
var bomb_cd: float = 5.0
var leap_cd: float = 4.2
var burst_shots_left: int = 0
var burst_step_timer: float = 0.0
var aim_angle: float = PI
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	# Fixed flat 600 HP pool per approved balance (never inflated by Veteran multipliers)
	scaled_max_hp = float(fixed_max_hp)
	hp = scaled_max_hp
	boss_name = Loc.t("boss_goblin_name")
	Loc.language_changed.connect(_on_language_changed)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	warn_line.visible = false
	speech_bubble.text = Loc.t("goblin_intro_line")
	speech_bubble.visible = true
	AudioManager.play_sfx("goblin_laugh", -1.5, 0.05)
	_sync_facing_nodes()
	GameState.apply_sguvno_if_active(sprite, Vector2(2.0, 2.0))
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	boss_name = Loc.t("boss_goblin_name")
	speech_bubble.text = Loc.t("goblin_intro_line")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func get_phase() -> int:
	var ratio: float = hp / max(1.0, scaled_max_hp)
	if ratio > 0.65:
		return 1
	if ratio > 0.30:
		return 2
	return 3


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or state == State.INTRO or amount <= 0:
		return
	var eff: float = float(amount)
	hp = max(0.0, hp - eff)
	hit_flash_timer = 0.07
	sprite.modulate = Color(2.4, 2.3, 1.8, 1.0)
	AudioManager.play_sfx("goblin_hurt", -4.0, 0.12, 120, true)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		_die()


func _sync_facing_nodes() -> void:
	sprite.flip_h = facing < 0.0
	muzzle.position = Vector2(28.0 * facing, -26.0)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale

	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color(1.2, 0.95, 0.85, 1.0) if state == State.RELOAD else Color.WHITE

	if not is_on_floor():
		velocity.y += gravity * dt

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var player_alive: bool = _player != null and not _player.get("is_dead")
	var player_pos: Vector2 = BossAim.lead_point(muzzle.global_position if muzzle != null else global_position, _player, 320.0) if player_alive else Vector2(180.0, 290.0)
	var ph: int = get_phase()

	if state == State.AGILE_MOVE:
		burst_cd = max(0.0, burst_cd - dt)
		bomb_cd = max(0.0, bomb_cd - dt)
		leap_cd = max(0.0, leap_cd - dt)

	match state:
		State.INTRO:
			velocity.x = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				speech_bubble.visible = false
				state = State.AGILE_MOVE
				burst_cd = 1.4

		State.AGILE_MOVE:
			if player_alive:
				var dx: float = player_pos.x - global_position.x
				if abs(dx) > 14.0:
					facing = sign(dx)
				if abs(dx) > 220.0:
					velocity.x = facing * move_speed * GameState.enemy_time_scale
				elif abs(dx) < 110.0:
					velocity.x = -facing * move_speed * 0.85 * GameState.enemy_time_scale
				else:
					velocity.x = move_toward(velocity.x, 0.0, 240.0 * dt)
			else:
				velocity.x = 0.0

			if player_alive and burst_cd <= 0.0:
				_start_minigun_spinup(player_pos)
			elif player_alive and ph >= 2 and bomb_cd <= 0.0 and burst_cd > 1.2:
				_throw_goblin_bombs(player_pos, ph)
			elif player_alive and is_on_floor() and leap_cd <= 0.0:
				_start_vault_leap(player_pos)

		State.SPINUP:
			velocity.x = 0.0
			if player_alive:
				facing = sign(player_pos.x - global_position.x) if abs(player_pos.x - global_position.x) > 10.0 else facing
				aim_angle = (player_pos - muzzle.global_position).angle()
			_update_warn_line()
			state_timer -= dt
			if state_timer <= 0.0:
				warn_line.visible = false
				state = State.MINIGUN_BURST
				burst_shots_left = 12 if ph == 1 else (18 if ph == 2 else 24)
				burst_step_timer = 0.0

		State.MINIGUN_BURST:
			velocity.x = 0.0
			if player_alive:
				var desired: float = (player_pos - muzzle.global_position).angle()
				var diff: float = wrapf(desired - aim_angle, -PI, PI)
				aim_angle += clampf(diff, -0.75 * dt, 0.75 * dt)
			burst_step_timer -= dt
			while burst_step_timer <= 0.0 and burst_shots_left > 0:
				_fire_minigun_round(ph)
				burst_shots_left -= 1
				burst_step_timer += (0.065 if ph < 3 else 0.055)
			if burst_shots_left <= 0:
				state = State.RELOAD
				state_timer = 1.50 if ph < 3 else 1.85
				burst_cd = 3.8 if ph == 1 else (3.3 if ph == 2 else 2.8)
				AudioManager.play_sfx("minigun_reload_start", -2.5, 0.06, 150, true)
				sprite.modulate = Color(1.2, 0.95, 0.85, 1.0)

		State.RELOAD:
			velocity.x = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				AudioManager.play_sfx("minigun_reload_done", -3.0, 0.05, 150, true)
				state = State.AGILE_MOVE

		State.LEAP:
			if is_on_floor() and state_timer <= 0.0:
				velocity.x = 0.0
				leap_cd = 4.6 if ph == 1 else (3.8 if ph == 2 else 3.0)
				state = State.AGILE_MOVE
			else:
				state_timer -= dt

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x, arena_right_x)
	_sync_facing_nodes()
	_update_anim(dt)


func _start_minigun_spinup(player_pos: Vector2) -> void:
	state = State.SPINUP
	state_timer = 0.75
	aim_angle = (player_pos - muzzle.global_position).angle()
	warn_line.visible = true
	_update_warn_line()
	AudioManager.play_sfx("boss2_minigun_spinup", -2.0, 0.08, 300, true)
	boss_warning.emit(Loc.t("goblin_warn_burst"))


func _fire_minigun_round(ph: int) -> void:
	var spread: float = deg_to_rad(3.2)
	var dir: Vector2 = Vector2.RIGHT.rotated(aim_angle + randf_range(-spread, spread))
	var b: Area2D = MINIGUN_BULLET_SCENE.instantiate() as Area2D
	b.global_position = muzzle.global_position
	b.setup(dir, 310.0 if ph < 3 else 340.0, 1)
	projectile_fired.emit(b)
	AudioManager.play_sfx("minigun_player_shot", -4.5, 0.09, 45, true)


func _throw_goblin_bombs(player_pos: Vector2, ph: int) -> void:
	bomb_cd = 5.4 if ph == 2 else 4.4
	var offsets: Array[float] = [-30.0, 30.0]
	if ph >= 3:
		offsets = [-52.0, 0.0, 52.0]
	for i in range(offsets.size()):
		var g: Area2D = GOBLIN_BOMB_SCENE.instantiate() as Area2D
		g.global_position = global_position + Vector2(12.0 * facing, -36.0)
		var target_x: float = clampf(player_pos.x + offsets[i], 64.0, 736.0)
		g.setup_parabolic(Vector2(target_x, 304.0), 0.90 + float(i) * 0.14, 2)
		projectile_fired.emit(g)
	AudioManager.play_sfx("boss2_grenade_launch", -2.0, 0.08, 80, true)
	boss_warning.emit(Loc.t("goblin_warn_bombs"))


func _start_vault_leap(player_pos: Vector2) -> void:
	state = State.LEAP
	state_timer = 0.25
	var jump_dir: float = sign(player_pos.x - global_position.x)
	if jump_dir == 0.0:
		jump_dir = facing
	facing = jump_dir
	velocity.x = jump_dir * 185.0 * GameState.enemy_time_scale
	velocity.y = -280.0
	AudioManager.play_sfx("goblin_laugh", -3.0, 0.10, 200, true)


func _update_warn_line() -> void:
	var s_loc: Vector2 = muzzle.position
	var e_loc: Vector2 = s_loc + Vector2.RIGHT.rotated(aim_angle) * 240.0
	warn_line.points = PackedVector2Array([s_loc, e_loc])


func _update_anim(dt: float) -> void:
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.22:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	match state:
		State.INTRO:
			sprite.frame = 0
		State.SPINUP:
			sprite.frame = 2
		State.MINIGUN_BURST:
			anim_timer += dt
			if anim_timer >= 0.06:
				anim_timer = 0.0
				sprite.frame = 3 if sprite.frame != 3 else 2
		State.RELOAD:
			sprite.frame = 4
		State.LEAP:
			sprite.frame = 1
		State.AGILE_MOVE:
			if abs(velocity.x) > 8.0:
				anim_timer += dt
				if anim_timer >= 0.14:
					anim_timer = 0.0
					sprite.frame = 1 if sprite.frame == 0 else 0
			else:
				sprite.frame = 0


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	warn_line.visible = false
	speech_bubble.visible = false
	sprite.modulate = Color.WHITE
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	AudioManager.play_sfx("goblin_die", -1.0, 0.04)
	died.emit(self)
	_spawn_treasure_explosion()
	if not GameState.sguvno_mode:
		sprite.frame = 5
	await get_tree().create_timer(0.9).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_treasure_explosion() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	for col in [Color(1.0, 0.86, 0.28, 1.0), Color(0.42, 0.96, 0.48, 1.0), Color(1.0, 0.56, 0.18, 1.0)]:
		var burst := CPUParticles2D.new()
		burst.global_position = global_position + Vector2(randf_range(-18.0, 18.0), -26.0)
		burst.one_shot = true
		burst.emitting = true
		burst.amount = 24
		burst.lifetime = 0.7
		burst.explosiveness = 0.92
		burst.spread = 180.0
		burst.initial_velocity_min = 45.0
		burst.initial_velocity_max = 155.0
		burst.gravity = Vector2(0.0, 140.0)
		burst.color = col
		burst.scale_amount_min = 2.0
		burst.scale_amount_max = 3.8
		parent_node.add_child(burst)
		get_tree().create_timer(0.8).timeout.connect(burst.queue_free)

extends CharacterBody2D

## Ultimate Secret Super-Boss — HEADLESS HORSEMAN (Halloween Hall, unlocked on Minigun Mk.III).
## Uses a fixed flat 1200 HP pool (never inflated by Veteran 2x HP or 0.75x shot nerf).
## Signature mechanic: Thunderous stallion JUMPS across/onto the player that unleash twin fiery
## hoof shockwaves on landing, chained with spectral sabre charges and blazing pumpkin bombs.
## Phase 1 (100-66%): Single Thunder Leap + Gallop Sabre Charge + Spectral Crescent -> 1.7s stagger.
## Phase 2 (66-33%): Double Thunder Leap + 2 Parabolic Pumpkin Bombs + Charge -> 1.6s stagger.
## Phase 3 (<33%): Crimson rage! Triple Slam Leap + 3 Pumpkin Bombs + Twin Crescents -> 2.0s stagger.
signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal boss_warning(text: String)

enum State { INTRO, STALK, TELEGRAPH_LEAP, JUMP_LEAP, TELEGRAPH_CHARGE, GALLOP_CHARGE, PUMPKIN_BARRAGE, EXHAUSTED, DEAD }

@export var boss_name: String = "HEADLESS HORSEMAN"
@export var fixed_max_hp: int = 960
@export var contact_damage: int = 2
@export var coin_reward: int = 0
@export var gravity: float = 740.0
@export var stalk_speed: float = 105.0
@export var arena_left_x: float = 88.0
@export var arena_right_x: float = 712.0
@export var festive_hat_offset: Vector2 = Vector2(0.0, -82.0)
@export var festive_hat_scale: Vector2 = Vector2(1.8, 1.8)

const HOOF_WAVE_SCENE: PackedScene = preload("res://scenes/horseman_hoof_wave.tscn")
const PUMPKIN_BOMB_SCENE: PackedScene = preload("res://scenes/horseman_pumpkin_bomb.tscn")
const SABRE_WAVE_SCENE: PackedScene = preload("res://scenes/hell_sword_wave.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collider: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var speech_bubble: Label = $SpeechBubble

var scaled_max_hp: float = 800.0
var hp: float = 800.0
var state: State = State.INTRO
var facing: float = -1.0
var state_timer: float = 2.0
var attack_cd: float = 1.2
var leaps_remaining: int = 0
var leap_air_grace: float = 0.0
var charge_target_x: float = 120.0
var pattern_index: int = 0
var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	# Fixed flat 1200 HP pool tuned specifically for Minigun Mk.III (no Veteran 2x inflation)
	scaled_max_hp = float(fixed_max_hp)
	hp = scaled_max_hp
	boss_name = Loc.t("boss_horseman_name")
	Loc.language_changed.connect(_on_language_changed)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	speech_bubble.text = Loc.t("horseman_intro_line")
	speech_bubble.visible = true
	AudioManager.play_sfx("horseman_neigh", -1.5, 0.04)
	GameState.apply_sguvno_if_active(sprite, Vector2(2.4, 2.4))
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	boss_name = Loc.t("boss_horseman_name")
	speech_bubble.text = Loc.t("horseman_intro_line")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func get_phase() -> int:
	var ratio: float = hp / max(1.0, scaled_max_hp)
	if ratio > 0.66:
		return 1
	if ratio > 0.33:
		return 2
	return 3


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD or state == State.INTRO or amount <= 0:
		return
	hp = max(0.0, hp - float(amount))
	hit_flash_timer = 0.06
	sprite.modulate = Color(2.4, 1.9, 1.5, 1.0)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		_die()


func _base_tint() -> Color:
	if state == State.EXHAUSTED:
		return Color(1.25, 0.92, 0.86, 1.0)
	if get_phase() == 3:
		return Color(1.25, 0.82, 0.82, 1.0)
	return Color.WHITE


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale

	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = _base_tint()

	if not is_on_floor():
		velocity.y += gravity * dt

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var player_alive: bool = _player != null and not _player.get("is_dead")
	var player_pos: Vector2 = BossAim.lead_point(global_position, _player, 260.0) if player_alive else Vector2(200.0, 290.0)
	var ph: int = get_phase()

	match state:
		State.INTRO:
			velocity.x = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				speech_bubble.visible = false
				state = State.STALK
				attack_cd = 0.85

		State.STALK:
			if player_alive:
				var dx: float = player_pos.x - global_position.x
				if abs(dx) > 16.0:
					facing = sign(dx)
				if abs(dx) > 210.0:
					velocity.x = facing * stalk_speed * GameState.enemy_time_scale
				else:
					velocity.x = move_toward(velocity.x, 0.0, 260.0 * dt)
			else:
				velocity.x = 0.0
			attack_cd -= dt
			if player_alive and attack_cd <= 0.0 and is_on_floor():
				_pick_next_attack(player_pos, ph)

		State.TELEGRAPH_LEAP:
			velocity.x = 0.0
			if player_alive and abs(player_pos.x - global_position.x) > 12.0:
				facing = sign(player_pos.x - global_position.x)
			sprite.modulate = Color(2.0, 1.15, 0.55, 1.0)
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = _base_tint()
				_launch_stallion_jump(player_pos, ph)

		State.JUMP_LEAP:
			leap_air_grace -= dt
			if is_on_floor() and leap_air_grace <= 0.0:
				# Thunderous landing slam unleashes twin fiery hoof shockwaves!
				velocity.x = 0.0
				_on_stallion_land(ph)
				leaps_remaining -= 1
				if leaps_remaining > 0 and player_alive:
					state = State.TELEGRAPH_LEAP
					state_timer = 0.34 if ph == 3 else 0.42
					AudioManager.play_sfx("horseman_neigh", -2.5, 0.08, 180, true)
				else:
					_enter_exhausted_window(ph)

		State.TELEGRAPH_CHARGE:
			velocity.x = 0.0
			if player_alive and abs(player_pos.x - global_position.x) > 12.0:
				facing = sign(player_pos.x - global_position.x)
			sprite.modulate = Color(2.1, 0.72, 0.68, 1.0)
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = _base_tint()
				charge_target_x = arena_right_x - 24.0 if facing > 0.0 else arena_left_x + 24.0
				state = State.GALLOP_CHARGE
				state_timer = 1.45
				_fire_sabre_wave(ph)

		State.GALLOP_CHARGE:
			var charge_spd: float = 245.0 if ph == 1 else (270.0 if ph == 2 else 295.0)
			velocity.x = facing * charge_spd * GameState.enemy_time_scale
			state_timer -= dt
			if abs(global_position.x - charge_target_x) < 18.0 or state_timer <= 0.0:
				velocity.x = 0.0
				if ph >= 3:
					_fire_sabre_wave(ph)
				_enter_exhausted_window(ph)

		State.PUMPKIN_BARRAGE:
			velocity.x = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				_throw_pumpkin_barrage(player_pos, ph)
				attack_cd = 0.95 if ph == 2 else 0.75
				state = State.STALK

		State.EXHAUSTED:
			velocity.x = 0.0
			state_timer -= dt
			if state_timer <= 0.0:
				sprite.modulate = _base_tint()
				attack_cd = 0.55 if ph == 3 else 0.80
				state = State.STALK

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x, arena_right_x)
	_update_anim(dt)


func _pick_next_attack(player_pos: Vector2, ph: int) -> void:
	pattern_index = (pattern_index + 1) % 3
	if pattern_index == 1:
		# Signature Stallion Thunder Leap (1x P1, 2x P2, 3x P3!)
		leaps_remaining = ph
		state = State.TELEGRAPH_LEAP
		state_timer = 0.56 if ph == 1 else (0.48 if ph == 2 else 0.40)
		AudioManager.play_sfx("horseman_neigh", -1.5, 0.06, 200, true)
		boss_warning.emit(Loc.t("horseman_warn_leap"))
	elif pattern_index == 2 and ph >= 2:
		# Parabolic Blazing Jack-o'-Lantern Barrage
		state = State.PUMPKIN_BARRAGE
		state_timer = 0.36
		if abs(player_pos.x - global_position.x) > 10.0:
			facing = sign(player_pos.x - global_position.x)
		boss_warning.emit(Loc.t("horseman_warn_pumpkins"))
	else:
		# High-speed Spectral Sabre Charge
		state = State.TELEGRAPH_CHARGE
		state_timer = 0.48 if ph < 3 else 0.38
		AudioManager.play_sfx("horseman_neigh", -2.0, 0.07, 200, true)
		boss_warning.emit(Loc.t("horseman_warn_charge"))


func _launch_stallion_jump(player_pos: Vector2, ph: int) -> void:
	state = State.JUMP_LEAP
	leap_air_grace = 0.18
	var jump_vy: float = -385.0 if ph == 1 else (-405.0 if ph == 2 else -425.0)
	var air_time: float = (2.0 * abs(jump_vy)) / gravity
	var target_x: float = clampf(player_pos.x, arena_left_x + 12.0, arena_right_x - 12.0)
	var vx: float = clampf((target_x - global_position.x) / max(0.35, air_time), -280.0, 280.0)
	if abs(vx) > 8.0:
		facing = sign(vx)
	velocity = Vector2(vx * GameState.enemy_time_scale, jump_vy)
	AudioManager.play_sfx("horseman_stomp", -3.0, 0.12, 100, true)


func _on_stallion_land(ph: int) -> void:
	AudioManager.play_sfx("horseman_stomp", -1.0, 0.05, 80, true)
	var wave_speed: float = 225.0 if ph == 1 else (250.0 if ph == 2 else 280.0)
	# Twin fiery hoof shockwaves ripple left and right across the floor
	for dir_x in [-1.0, 1.0]:
		var w: Area2D = HOOF_WAVE_SCENE.instantiate() as Area2D
		w.global_position = Vector2(global_position.x + dir_x * 26.0, global_position.y)
		w.setup(dir_x, wave_speed, 2)
		projectile_fired.emit(w)
	_spawn_hoof_sparks()


func _fire_sabre_wave(ph: int) -> void:
	AudioManager.play_sfx("horseman_slash", -1.5, 0.06, 80, true)
	var sw: Area2D = SABRE_WAVE_SCENE.instantiate() as Area2D
	sw.global_position = global_position + Vector2(36.0 * facing, -30.0)
	sw.setup(facing, 250.0 + float(ph - 1) * 25.0, 2)
	sw.modulate = Color(1.0, 0.65, 0.25, 1.0)
	projectile_fired.emit(sw)


func _throw_pumpkin_barrage(player_pos: Vector2, ph: int) -> void:
	AudioManager.play_sfx("horseman_pumpkin", -1.5, 0.08, 80, true)
	var offsets: Array[float] = [-38.0, 38.0]
	if ph >= 3:
		offsets = [-62.0, 0.0, 62.0]
	for i in range(offsets.size()):
		var p: Area2D = PUMPKIN_BOMB_SCENE.instantiate() as Area2D
		p.global_position = global_position + Vector2(18.0 * facing, -58.0)
		var tx: float = clampf(player_pos.x + offsets[i], 56.0, 744.0)
		p.setup_parabolic(Vector2(tx, 304.0), 0.88 + float(i) * 0.14, 2)
		projectile_fired.emit(p)


func _enter_exhausted_window(ph: int) -> void:
	state = State.EXHAUSTED
	state_timer = 1.70 if ph == 1 else (1.60 if ph == 2 else 2.00)
	sprite.modulate = _base_tint()


func _update_anim(dt: float) -> void:
	sprite.flip_h = facing < 0.0
	if GameState.sguvno_mode:
		anim_timer += dt
		if anim_timer >= 0.22:
			anim_timer = 0.0
			sprite.frame = 1 if sprite.frame == 0 else 0
		return
	match state:
		State.INTRO, State.TELEGRAPH_LEAP, State.TELEGRAPH_CHARGE:
			sprite.frame = 2
		State.JUMP_LEAP:
			sprite.frame = 3
		State.PUMPKIN_BARRAGE:
			sprite.frame = 4
		State.EXHAUSTED:
			sprite.frame = 5
		State.STALK, State.GALLOP_CHARGE:
			anim_timer += dt
			var rate: float = 0.09 if state == State.GALLOP_CHARGE else 0.17
			if anim_timer >= rate:
				anim_timer = 0.0
				sprite.frame = 1 if sprite.frame == 0 else 0


func _spawn_hoof_sparks() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position + Vector2(0.0, -4.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 18
	burst.lifetime = 0.35
	burst.explosiveness = 0.94
	burst.direction = Vector2(0.0, -1.0)
	burst.spread = 80.0
	burst.initial_velocity_min = 45.0
	burst.initial_velocity_max = 130.0
	burst.gravity = Vector2(0.0, 220.0)
	burst.color = Color(1.0, 0.56, 0.16, 1.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.0
	parent_node.add_child(burst)
	get_tree().create_timer(0.45).timeout.connect(burst.queue_free)


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	speech_bubble.visible = false
	sprite.modulate = Color.WHITE
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	AudioManager.play_sfx("horseman_die", -0.5, 0.02)
	died.emit(self)
	_spawn_banish_explosion()
	if not GameState.sguvno_mode:
		sprite.frame = 5
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_banish_explosion() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	for col in [Color(1.0, 0.48, 0.14, 1.0), Color(1.0, 0.90, 0.34, 1.0), Color(0.68, 0.28, 0.96, 1.0)]:
		var burst := CPUParticles2D.new()
		burst.global_position = global_position + Vector2(randf_range(-24.0, 24.0), -38.0)
		burst.one_shot = true
		burst.emitting = true
		burst.amount = 30
		burst.lifetime = 0.8
		burst.explosiveness = 0.92
		burst.spread = 180.0
		burst.initial_velocity_min = 50.0
		burst.initial_velocity_max = 175.0
		burst.gravity = Vector2(0.0, 100.0)
		burst.color = col
		burst.scale_amount_min = 2.0
		burst.scale_amount_max = 4.2
		parent_node.add_child(burst)
		get_tree().create_timer(0.9).timeout.connect(burst.queue_free)

extends CharacterBody2D

## Boss 1 (Sector 10): INTER VIRUS
## - 2-tier hit zones: 2 glowing magenta cores inside maw = 100% damage; spiky armor carapace = 35% damage.
## - Attack 1 (weaker ranged, 1 base dmg): Boss1Bullet purple spore-orb volleys.
## - Attack 2 (stronger close-range, 2 base dmg): Boss1TentacleSlash neon whip sweep.
## - Phase 2 & 3 periodically spawn 1-2x Virus 1 (hard cap: max 2 active minions on arena).
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal died(boss: Node2D)
signal projectile_fired(proj: Node2D)
signal minion_spawn_requested(pos: Vector2)

enum BossState { HOVER, TELEGRAPH_RANGED, TELEGRAPH_SLASH, REPOSITION, DEAD }

@export var boss_name: String = "INTER VIRUS"
@export var max_hp: int = 145
@export var coin_reward: int = 300
@export var contact_damage: int = 1
@export var ranged_damage: int = 1
@export var slash_damage: int = 2
@export var armor_damage_mult: float = 0.35
@export var arena_left_x: float = 140.0
@export var arena_right_x: float = 620.0
@export var hover_y: float = 190.0

const BOSS_BULLET_SCENE: PackedScene = preload("res://scenes/boss1_bullet.tscn")
const SLASH_SCENE: PackedScene = preload("res://scenes/boss1_tentacle_slash.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var upper_core: Area2D = $UpperCoreHurtbox
@onready var lower_core: Area2D = $LowerCoreHurtbox
@onready var armor_box: Area2D = $ArmorHurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox
@onready var body_collider: CollisionShape2D = $CollisionShape2D

var scaled_max_hp: float = 120.0
var hp: float = 120.0
var state: BossState = BossState.HOVER
var facing: float = -1.0  # Starts on right side facing LEFT toward player
var on_right_side: bool = true
var bob_time: float = 0.0
var anim_timer: float = 0.0
var anim_frame: int = 0
var attack_timer: float = 1.4
var telegraph_timer: float = 0.0
var minion_timer: float = 6.0
var reposition_timer: float = 9.0
var hit_flash_timer: float = 0.0
var _player: Node2D = null
var _target_x: float = 600.0


func _ready() -> void:
	scaled_max_hp = float(max_hp) * GameState.get_enemy_hp_mult()
	hp = scaled_max_hp
	_target_x = arena_right_x
	boss_name = Loc.t("boss1_name")
	Loc.language_changed.connect(_on_language_changed)

	# Configure 2-tier hurtboxes (Option 1A)
	upper_core.set_meta("damage_multiplier", 1.0)
	upper_core.set_meta("is_armor", false)
	lower_core.set_meta("damage_multiplier", 1.0)
	lower_core.set_meta("is_armor", false)
	armor_box.set_meta("damage_multiplier", armor_damage_mult)
	armor_box.set_meta("is_armor", true)
	contact_hitbox.set_meta("contact_damage", contact_damage)

	_update_facing_zones()
	GameState.apply_sguvno_if_active(sprite, Vector2(2.6, 2.6))
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	boss_name = Loc.t("boss1_name")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func get_phase() -> int:
	var ratio: float = hp / max(1.0, scaled_max_hp)
	if ratio > 0.65:
		return 1
	elif ratio > 0.30:
		return 2
	return 3


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	take_zone_damage(amount, source_position, 1.0, false)


func take_zone_damage(amount: int, _source_position: Vector2, zone_mult: float, is_armor: bool) -> void:
	if state == BossState.DEAD or amount <= 0:
		return
	var eff: float = float(amount) if amount >= 999 else float(amount) * zone_mult * GameState.get_player_shot_damage_mult()
	hp = max(0.0, hp - eff)
	hit_flash_timer = 0.07
	sprite.modulate = Color(1.35, 1.35, 1.45, 1.0) if is_armor else Color(2.5, 2.2, 2.5, 1.0)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if state == BossState.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale

	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var player_alive: bool = _player != null and not _player.get("is_dead")
	var player_pos: Vector2 = _player.global_position + Vector2(0.0, -8.0) if player_alive else Vector2(320.0, 260.0)
	var dist: float = global_position.distance_to(player_pos)

	var phase: int = get_phase()
	var speed_mult: float = 1.0 if phase == 1 else (1.15 if phase == 2 else 1.32)
	bob_time += dt * 2.2 * speed_mult

	# Face player when hovering
	if state == BossState.HOVER and player_alive:
		var dx: float = player_pos.x - global_position.x
		if abs(dx) > 12.0:
			facing = sign(dx)
			_update_facing_zones()

	# Phase 2 & 3 periodic minion spawns (level.gd enforces strict cap <= 2 minions!)
	if phase >= 2 and state == BossState.HOVER and player_alive:
		minion_timer -= dt
		if minion_timer <= 0.0:
			minion_timer = 7.5 if phase == 2 else 6.0
			var spawn_offset := Vector2(18.0 * facing, -12.0)
			minion_spawn_requested.emit(global_position + spawn_offset)

	match state:
		BossState.HOVER:
			var target_y: float = hover_y + sin(bob_time) * 28.0
			var desired := Vector2((_target_x - global_position.x) * 2.0, (target_y - global_position.y) * 2.5)
			velocity = desired.limit_length(90.0 * speed_mult) * GameState.enemy_time_scale

			attack_timer -= dt * speed_mult
			if phase >= 2:
				reposition_timer -= dt
				if reposition_timer <= 0.0:
					reposition_timer = 8.5 if phase == 2 else 6.5
					on_right_side = not on_right_side
					_target_x = arena_right_x if on_right_side else arena_left_x
					state = BossState.REPOSITION
					return

			if player_alive and attack_timer <= 0.0:
				if dist <= 220.0:
					state = BossState.TELEGRAPH_SLASH
					telegraph_timer = 0.48 / speed_mult
				else:
					state = BossState.TELEGRAPH_RANGED
					telegraph_timer = 0.42 / speed_mult

		BossState.TELEGRAPH_RANGED:
			velocity = Vector2(0.0, sin(bob_time * 4.0) * 14.0) * GameState.enemy_time_scale
			sprite.modulate = Color(1.5, 1.0, 1.7, 1.0)
			telegraph_timer -= dt
			if telegraph_timer <= 0.0:
				sprite.modulate = Color.WHITE
				_fire_ranged_volley(player_pos, phase)
				attack_timer = 2.0 if phase == 1 else (1.65 if phase == 2 else 1.35)
				state = BossState.HOVER

		BossState.TELEGRAPH_SLASH:
			# Close in slightly and flash magenta before stronger tentacle slash!
			var approach := (player_pos - global_position).normalized() * 65.0
			velocity = approach * GameState.enemy_time_scale
			sprite.modulate = Color(2.0, 0.7, 1.9, 1.0)
			telegraph_timer -= dt
			if telegraph_timer <= 0.0:
				sprite.modulate = Color.WHITE
				_perform_tentacle_slash()
				attack_timer = 1.85 if phase < 3 else 1.3
				state = BossState.HOVER

		BossState.REPOSITION:
			var arc_y: float = 115.0 + sin(bob_time) * 14.0
			var to_dest := Vector2(_target_x - global_position.x, arc_y - global_position.y)
			velocity = to_dest.normalized() * (145.0 * speed_mult) * GameState.enemy_time_scale
			if abs(_target_x - global_position.x) < 16.0:
				state = BossState.HOVER

	move_and_slide()

	anim_timer += dt * speed_mult
	if anim_timer >= 0.22:
		anim_timer = 0.0
		anim_frame = (anim_frame + 1) % (2 if GameState.sguvno_mode else 3)
		sprite.frame = anim_frame


func _update_facing_zones() -> void:
	# Sprite drawn with maw facing RIGHT (+1); flip_h when facing LEFT (-1)
	sprite.flip_h = facing < 0.0
	var s: float = facing
	upper_core.position = Vector2(10.0 * s, -14.0)
	lower_core.position = Vector2(10.0 * s, 14.0)
	armor_box.position = Vector2(-18.0 * s, 0.0)


func _fire_ranged_volley(player_pos: Vector2, phase: int) -> void:
	AudioManager.play_sfx("boss1_spit", -2.5, 0.07, 80, true)
	var lead_pos: Vector2 = BossAim.lead_point(global_position, _player, 195.0)
	var base_dir: Vector2 = (lead_pos - global_position).normalized()
	var count: int = 3 if phase == 1 else (5 if phase == 2 else 6)
	var spread_deg: float = 34.0 if phase == 1 else (54.0 if phase == 2 else 68.0)
	var b_speed: float = 175.0 if phase == 1 else (195.0 if phase == 2 else 215.0)
	for i in range(count):
		var t: float = float(i) / float(max(1, count - 1)) - 0.5
		var dir: Vector2 = base_dir.rotated(deg_to_rad(t * spread_deg))
		var b := BOSS_BULLET_SCENE.instantiate()
		b.global_position = global_position + Vector2(18.0 * facing, 0.0)
		b.setup(dir, b_speed, ranged_damage)
		projectile_fired.emit(b)


func _perform_tentacle_slash() -> void:
	AudioManager.play_sfx("boss1_slash", -1.5, 0.06, 120, true)
	var slash := SLASH_SCENE.instantiate()
	slash.global_position = global_position + Vector2(54.0 * facing, 6.0)
	slash.setup(facing, slash_damage)
	projectile_fired.emit(slash)


func _die() -> void:
	state = BossState.DEAD
	velocity = Vector2.ZERO
	sprite.modulate = Color.WHITE
	body_collider.set_deferred("disabled", true)
	upper_core.set_deferred("monitoring", false)
	upper_core.set_deferred("monitorable", false)
	lower_core.set_deferred("monitoring", false)
	lower_core.set_deferred("monitorable", false)
	armor_box.set_deferred("monitoring", false)
	armor_box.set_deferred("monitorable", false)
	contact_hitbox.set_deferred("monitoring", false)
	contact_hitbox.set_deferred("monitorable", false)
	died.emit(self)
	AudioManager.play_sfx("boss1_death", -1.0, 0.03)

	_spawn_death_explosion()
	if not GameState.sguvno_mode:
		sprite.frame = 3
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(self):
		queue_free()


func _spawn_death_explosion() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 42
	burst.lifetime = 0.75
	burst.explosiveness = 0.92
	burst.spread = 180.0
	burst.initial_velocity_min = 45.0
	burst.initial_velocity_max = 155.0
	burst.gravity = Vector2(0.0, 90.0)
	burst.color = Color(0.95, 0.35, 0.92, 1.0)
	burst.scale_amount_min = 2.0
	burst.scale_amount_max = 4.0
	parent_node.add_child(burst)
	get_tree().create_timer(0.9).timeout.connect(burst.queue_free)

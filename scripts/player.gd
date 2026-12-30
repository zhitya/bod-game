extends CharacterBody2D

## Player Survivor controller: 2D platforming with coyote time & double jump,
## 360-degree mouse aiming, WeaponData-driven shooting, Energy Shield, Jetpack Mk.I/II,
## Bullet-Time ([Q]), Time-Stop ([E] when nothing to interact), and Tactical Dash ([C]).
signal health_changed(current_hp: float, max_hp: int)
signal shield_changed(shield_ready: bool, regen_ratio: float, shield_level: int)
signal armor_changed(charges: int)
signal bullet_time_changed(active: bool, ratio: float, level: int)
signal time_stop_changed(active: bool, ratio: float, unlocked: bool)
signal dash_changed(ready: bool, ratio: float, level: int)
signal regen_changed(ratio: float)
signal weapon_changed(weapon_name: String)
signal weapon_ammo_changed(weapon_name: String, ammo: int, mag_size: int, reloading: bool, reload_left: float)
signal died
signal shot_fired(bullet: Node2D)

# Movement and physics (synced with docs/GDD.md)
@export var move_speed: float = 95.0
@export var jump_velocity: float = -235.0
@export var gravity: float = 680.0
@export var max_jumps: int = 2
@export var coyote_duration: float = 0.10

# Jetpack (purchased in Shop for 350 coins; Mk.II: 10s fuel, 1.1s recharge, -138 lift)
@export var jetpack_max_fuel: float = 6.5
@export var jetpack_recharge_duration: float = 2.0
@export var jetpack_fly_speed: float = -115.0

# Tactical Dash (Biome 2: [C] / [Ctrl])
@export var dash_speed: float = 260.0
@export var dash_duration: float = 0.32
const OUT_OF_COMBAT_REGEN_SEC: float = 40.0

# Combat parameters
@export var max_hp: int = 5
@export var invulnerability_duration: float = 0.80
@export var hurt_knockback: Vector2 = Vector2(120.0, -140.0)
@export var weapon: WeaponData

const DEFAULT_BULLET_SCENE: PackedScene = preload("res://scenes/bullet.tscn")
const SANTA_SKIN_TEX: Texture2D = preload("res://assets/sprites/player_santa.png")
const MUZZLE_ORIGIN: Vector2 = Vector2(0.0, -7.0)
const MUZZLE_RADIUS: float = 9.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var jetpack_sprite: Sprite2D = $JetpackSprite
@onready var shield_sprite: Sprite2D = $ShieldSprite
@onready var muzzle: Marker2D = $Muzzle
@onready var muzzle_flash: ColorRect = $Muzzle/Flash
@onready var camera: Camera2D = $Camera2D
@onready var hurtbox: Area2D = $Hurtbox

var current_hp: float = 5.0
var owned_weapons: Array[WeaponData] = []
var weapon_index: int = 0
## Peaceful scenes (the metro settlement) hold every weapon in its holster.
var weapons_locked: bool = false
## Endless-only weapon ladder. Campaign tiers stay untouched.
var endless_carbine_tier: int = 1
var endless_shotgun: bool = false
var endless_rail_tier: int = 0
var carried_cargo: Node2D = null

# Magazine & rooted reload state (used by Minigun: 20-shot mag, 5.0s rooted reload)
var weapon_mag_ammo: Dictionary = {}
var is_reloading: bool = false
var reload_timer: float = 0.0
var is_rooted_by_weapon: bool = false
var force_shoot_held: bool = false

# Energy Shield (Lv.1 = 14s regen, Lv.2 = 10s regen) & sector-scoped Tactical Armor plates
var shield_ready: bool = false
var shield_regen_timer: float = 0.0
var tactical_armor_charges: int = 0

# Jetpack runtime state
var has_jetpack: bool = false
var has_jetpack_mk2: bool = false
var jetpack_fuel: float = 6.5
var jetpack_exhausted: bool = false
var jetpack_flying: bool = false

# Biome 2 active abilities: Bullet-Time ([Q]/[F]) and Tactical Dash ([C]/[Ctrl])
var bullet_time_active: bool = false
var bullet_time_timer: float = 0.0
var bullet_time_cd: float = 0.0
var time_stop_timer: float = 0.0
var time_stop_cd: float = 0.0
var regen_idle_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cd: float = 0.0
var dash_dir: float = 1.0
var _base_move_speed: float = 95.0

var facing: float = 1.0
var aim_direction: Vector2 = Vector2.RIGHT
var jumps_left: int = 2
var coyote_timer: float = 0.0
var shoot_timer: float = 0.0
var flash_timer: float = 0.0
var invuln_timer: float = 0.0
var hurt_anim_timer: float = 0.0
var anim_timer: float = 0.0
var is_dead: bool = false
var _was_on_floor: bool = true
var level_bounds: Rect2 = Rect2(0.0, 0.0, 1600.0, 360.0)
var last_safe_position: Vector2 = Vector2(64.0, 312.0)

# M6.2 Traversal & Hazard state: Ladders, Slime/Slow debuff, Unsafe ground guard
@export var climb_speed: float = 78.0
var overlapping_ladders: Array[Area2D] = []
var is_climbing: bool = false
var ladder_jump_lockout: float = 0.0
var slime_overlap_count: int = 0
var water_overlap_count: int = 0
var ice_overlap_count: int = 0
var unsafe_ground_count: int = 0
var slow_debuff_timer: float = 0.0
var _space_jump_just_pressed: bool = false

# Endless Mode run-only roguelike upgrade modifiers (reset cleanly on every new scene)
var run_damage_mult: float = 1.0
var run_fire_rate_mult: float = 1.0
var run_range_mult: float = 1.0
var run_reload_mult: float = 1.0
var run_speed_mult: float = 1.0
var run_extra_pellets: int = 0
var run_extra_pierce: int = 0
var run_explosive_radius: float = 0.0
var run_vampiric_step: int = 0
var _vampiric_kill_counter: int = 0
var run_shield_regen_override: float = 0.0


func _ready() -> void:
	add_to_group("player")
	var endless_fresh: bool = GameState.is_endless_run()
	if endless_fresh:
		# Endless always starts on UV Carbine Mk.I with no campaign upgrades.
		var mk1 := load("res://resources/weapons/uv_carbine_lv1.tres") as WeaponData
		owned_weapons.clear()
		if mk1 != null:
			owned_weapons.append(mk1)
	else:
		owned_weapons = GameState.get_owned_weapons()
	if owned_weapons.is_empty():
		if weapon == null:
			weapon = WeaponData.new()
			weapon.bullet_scene = DEFAULT_BULLET_SCENE
		owned_weapons.append(weapon)
	weapon_index = 0 if endless_fresh else clampi(GameState.equipped_weapon_index, 0, owned_weapons.size() - 1)
	weapon = owned_weapons[weapon_index]
	for w in owned_weapons:
		if w.mag_size > 0:
			weapon_mag_ammo[w.weapon_id] = w.mag_size

	if not endless_fresh:
		max_hp += GameState.bonus_max_hp + GameState.metro_settlement_hp + (2 if GameState.horseman_defeated else 0)
	current_hp = float(max_hp)

	# Initialize Energy Shield
	shield_ready = (not endless_fresh) and GameState.shield_level > 0
	shield_regen_timer = 0.0
	shield_sprite.visible = shield_ready
	shield_changed.emit(shield_ready, 1.0 if shield_ready else 0.0, 0 if endless_fresh else GameState.shield_level)

	# Festive Santa skin (after buying Kolomoychyk) — Sguvno NEVER replaces the hero sprite
	if (not endless_fresh) and GameState.kolomoychyk_bought:
		sprite.texture = SANTA_SKIN_TEX

	# Initialize Jetpack (Mk.I = 6.5s, Mk.II = 10.0s with faster lift and recharge)
	has_jetpack = (not endless_fresh) and GameState.jetpack_unlocked
	has_jetpack_mk2 = has_jetpack and GameState.jetpack_mk2_unlocked
	if has_jetpack_mk2:
		jetpack_max_fuel = 10.0
		jetpack_recharge_duration = 1.1
		jetpack_fly_speed = -138.0
	jetpack_fuel = jetpack_max_fuel
	jetpack_exhausted = false
	jetpack_sprite.visible = has_jetpack

	# Initialize Biome 2 Sprint, Dash, and Bullet-Time state
	_base_move_speed = move_speed
	move_speed = _base_move_speed * (1.0 if endless_fresh else GameState.get_sprint_speed_mult())
	bullet_time_active = false
	bullet_time_timer = 0.0
	bullet_time_cd = 0.0
	time_stop_timer = 0.0
	time_stop_cd = 0.0
	regen_idle_timer = 0.0
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	dash_timer = 0.0
	dash_cd = 0.0
	bullet_time_changed.emit(false, 1.0, 0 if endless_fresh else GameState.slowmo_level)
	time_stop_changed.emit(false, 1.0, (not endless_fresh) and GameState.time_stop_unlocked)
	dash_changed.emit(true, 1.0, 0 if endless_fresh else GameState.dash_level)
	regen_changed.emit(0.0)

	last_safe_position = global_position
	muzzle_flash.color = weapon.muzzle_flash_color
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	health_changed.emit(current_hp, max_hp)
	armor_changed.emit(tactical_armor_charges)
	weapon_changed.emit(weapon.weapon_name)
	_emit_weapon_ammo()


func _exit_tree() -> void:
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_1:
			_equip_weapon(0)
		elif event.physical_keycode == KEY_2:
			_equip_weapon(1)
		elif event.physical_keycode == KEY_3:
			_equip_weapon(2)
		elif event.physical_keycode == KEY_4:
			_equip_weapon(3)
		elif event.physical_keycode == KEY_5:
			_equip_weapon(4)
		elif event.physical_keycode == KEY_Q or event.physical_keycode == KEY_F:
			activate_bullet_time()
		elif event.physical_keycode == KEY_C or event.physical_keycode == KEY_CTRL:
			trigger_dash()
		elif event.physical_keycode == KEY_SPACE:
			_space_jump_just_pressed = true
		elif event.physical_keycode == KEY_E:
			if _try_interact_nearby():
				return
			if carried_cargo != null and is_instance_valid(carried_cargo) and carried_cargo.has_method("drop_to_ground"):
				carried_cargo.drop_to_ground()
				return
			activate_time_stop()
		elif event.physical_keycode in [KEY_S, KEY_DOWN]:
			_try_drop_through_one_way()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle_weapon(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle_weapon(-1)


func cycle_weapon(step: int) -> void:
	if owned_weapons.size() > 1:
		_equip_weapon(posmod(weapon_index + step, owned_weapons.size()))


func activate_bullet_time() -> bool:
	if is_dead or GameState.is_endless_run() or GameState.slowmo_level <= 0 or bullet_time_active or bullet_time_cd > 0.0:
		return false
	if GameState.time_stop_active:
		return false
	bullet_time_active = true
	bullet_time_timer = GameState.get_slowmo_duration()
	GameState.enemy_time_scale = 0.35
	AudioManager.set_bullet_time_fx(true)
	bullet_time_changed.emit(true, 1.0, GameState.slowmo_level)
	return true


func activate_time_stop() -> bool:
	if is_dead or GameState.is_endless_run() or not GameState.time_stop_unlocked:
		return false
	if GameState.time_stop_active or time_stop_cd > 0.0:
		return false
	# Sector 16 uses E/Q for the ally choice; keep Time-Stop out of that beat.
	if GameState.current_level_index == 16 and GameState.current_secret_stage.is_empty():
		return false
	if not GameState.current_secret_stage.is_empty():
		return false
	GameState.time_stop_active = true
	time_stop_timer = GameState.TIME_STOP_DURATION
	GameState.enemy_time_scale = 0.0
	AudioManager.set_bullet_time_fx(true)
	time_stop_changed.emit(true, 1.0, true)
	return true


## Drop cleanly through thin one-way platforms (never into thick solid ground).
func _try_drop_through_platform() -> bool:
	if is_dead or is_climbing or not is_on_floor():
		return false
	# Verify empty air exists 11px below feet so we only drop through thin 10px one-way platforms.
	if test_move(global_transform.translated(Vector2(0.0, 11.0)), Vector2(0.0, 2.0)):
		return false
	global_position.y += 3.0
	velocity.y = max(velocity.y, 45.0)
	coyote_timer = 0.0
	return true


func _try_drop_through_one_way() -> void:
	if is_dead or is_climbing or not is_on_floor():
		return
	if not _standing_on_one_way():
		return
	# Nudge below the one-way roof/bridge so the hero can drop back down.
	global_position.y += 6.0
	velocity.y = 80.0


func _standing_on_one_way() -> bool:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col.get_normal().y > -0.65:
			continue
		var collider := col.get_collider()
		if collider == null:
			continue
		for child in collider.get_children():
			if child is CollisionShape2D and (child as CollisionShape2D).one_way_collision:
				return true
			if child is CollisionPolygon2D and (child as CollisionPolygon2D).one_way_collision:
				return true
	return false


func trigger_dash() -> bool:
	if carried_cargo is HeavyCargo:
		return false
	if is_dead or is_rooted_by_weapon or slime_overlap_count > 0 or GameState.is_endless_run() or GameState.dash_level <= 0 or dash_timer > 0.0 or dash_cd > 0.0:
		return false
	is_climbing = false
	var input_dir: float = Input.get_axis("move_left", "move_right")
	dash_dir = sign(input_dir) if abs(input_dir) > 0.05 else facing
	facing = dash_dir
	dash_timer = dash_duration
	dash_cd = GameState.get_dash_cooldown()
	invuln_timer = max(invuln_timer, dash_duration + 0.08)
	velocity.x = dash_dir * dash_speed
	velocity.y = 0.0
	AudioManager.play_sfx("dash_whoosh", -3.0, 0.06)
	_spawn_dash_particles()
	dash_changed.emit(false, 0.0, GameState.dash_level)
	return true


func grant_endless_carbine(tier: int) -> void:
	endless_carbine_tier = clampi(tier, 1, 3)
	_rebuild_endless_weapons(true)


func grant_endless_shotgun() -> void:
	endless_shotgun = true
	_rebuild_endless_weapons(true)


func grant_endless_rail(tier: int) -> void:
	endless_rail_tier = clampi(tier, 1, 3)
	_rebuild_endless_weapons(true)


func _rebuild_endless_weapons(equip_newest: bool) -> void:
	var rebuilt: Array[WeaponData] = []
	var carbine := load("res://resources/weapons/uv_carbine_lv%d.tres" % endless_carbine_tier) as WeaponData
	if carbine != null:
		rebuilt.append(carbine)
	if endless_shotgun:
		var shotgun := load("res://resources/weapons/bio_shotgun_lv1.tres") as WeaponData
		if shotgun != null:
			rebuilt.append(shotgun)
	if endless_rail_tier > 0:
		var rail := load("res://resources/weapons/rail_rifle_lv%d.tres" % endless_rail_tier) as WeaponData
		if rail != null:
			rebuilt.append(rail)
	if rebuilt.is_empty():
		return
	owned_weapons = rebuilt
	for w in owned_weapons:
		if w.mag_size > 0 and not weapon_mag_ammo.has(w.weapon_id):
			weapon_mag_ammo[w.weapon_id] = w.mag_size
	var next_index: int = owned_weapons.size() - 1 if equip_newest else clampi(weapon_index, 0, owned_weapons.size() - 1)
	weapon_index = next_index
	weapon = owned_weapons[weapon_index]
	muzzle_flash.color = weapon.muzzle_flash_color
	weapon_changed.emit(weapon.weapon_name)
	_emit_weapon_ammo()


## The weapon list is read once at spawn. Call this when a campaign weapon arrives in the middle of a level.
func reload_campaign_weapons(equip_id: String) -> void:
	if GameState.is_endless_run():
		return
	owned_weapons = GameState.get_owned_weapons()
	for i in owned_weapons.size():
		if owned_weapons[i].weapon_id == equip_id:
			# Forces the switch even when the new weapon takes the old slot.
			weapon_index = -1
			_equip_weapon(i)
			return


func _equip_weapon(idx: int) -> void:
	if idx < 0 or idx >= owned_weapons.size() or idx == weapon_index:
		return
	# Switching away during reload cancels the timer while keeping empty mag (0/20) so reload cannot be skipped
	if is_reloading:
		is_reloading = false
		reload_timer = 0.0
	weapon_index = idx
	if not GameState.is_endless_run():
		GameState.set_equipped_weapon_index(idx)
	weapon = owned_weapons[idx]
	muzzle_flash.color = weapon.muzzle_flash_color
	AudioManager.play_sfx("weapon_switch", -5.0, 0.05)
	if weapon.mag_size > 0:
		if not weapon_mag_ammo.has(weapon.weapon_id):
			weapon_mag_ammo[weapon.weapon_id] = weapon.mag_size
		if int(weapon_mag_ammo[weapon.weapon_id]) <= 0:
			_start_weapon_reload()
	weapon_changed.emit(weapon.weapon_name)
	_emit_weapon_ammo()


func _start_weapon_reload() -> void:
	if weapon == null or weapon.mag_size <= 0 or is_reloading:
		return
	is_reloading = true
	var dur: float = weapon.reload_duration
	# Spectral Loader Champion reward: beating Headless Horseman speeds Minigun reload to 2.2s
	if weapon.weapon_id == "minigun" and GameState.horseman_defeated:
		dur = min(dur, 2.2)
	dur *= run_reload_mult
	reload_timer = max(0.2, dur)
	AudioManager.play_sfx("minigun_reload_start", -2.0, 0.03)
	_emit_weapon_ammo()


func _emit_weapon_ammo() -> void:
	if weapon == null:
		return
	var cur_ammo: int = int(weapon_mag_ammo.get(weapon.weapon_id, weapon.mag_size)) if weapon.mag_size > 0 else -1
	weapon_ammo_changed.emit(weapon.weapon_name, cur_ammo, weapon.mag_size, is_reloading, reload_timer)


func set_carried_cargo(cargo: Node2D) -> void:
	carried_cargo = cargo


func set_level_bounds(bounds: Rect2) -> void:
	level_bounds = bounds
	if camera != null:
		camera.limit_left = int(bounds.position.x)
		camera.limit_top = int(bounds.position.y)
		camera.limit_right = int(bounds.position.x + bounds.size.x)
		camera.limit_bottom = int(bounds.position.y + bounds.size.y)


func respawn_at(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	is_climbing = false
	jumps_left = max_jumps
	invuln_timer = max(invuln_timer, 0.6)


## Revive the player at an activated mid-level Checkpoint Beacon with full HP and brief i-frames.
func revive_at_checkpoint(pos: Vector2) -> void:
	is_dead = false
	is_climbing = false
	is_reloading = false
	reload_timer = 0.0
	current_hp = float(max_hp)
	global_position = pos
	velocity = Vector2.ZERO
	jumps_left = max_jumps
	invuln_timer = 1.4
	hurt_anim_timer = 0.0
	sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	sprite.frame = 0
	last_safe_position = pos
	health_changed.emit(current_hp, max_hp)
	_emit_weapon_ammo()


## Heal the player by up to amount HP (used on Normal difficulty checkpoint activation).
func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var next_hp: float = snappedf(minf(float(max_hp), current_hp + amount), 0.01)
	if not is_equal_approx(next_hp, current_hp):
		current_hp = next_hp
		health_changed.emit(current_hp, max_hp)


## Apply Dark Zone Bio-Heart reward: restores +2 HP, converting excess into +1 sector Overheal Max HP.
func apply_dark_heart_bonus() -> void:
	if is_dead:
		return
	var missing: float = float(max_hp) - current_hp
	if missing >= 2.0 - 0.01:
		heal(2.0)
	else:
		max_hp += 1
		current_hp = float(max_hp)
		health_changed.emit(current_hp, max_hp)


## Grant sector-scoped Tactical Nano-Armor charges (absorbs direct hits when Energy Shield is down).
func grant_tactical_armor(charges: int = 2) -> void:
	if is_dead or charges <= 0:
		return
	tactical_armor_charges = min(4, tactical_armor_charges + charges)
	armor_changed.emit(tactical_armor_charges)


## Grant run-only Max HP bonus and optional full heal (used in Endless Mode upgrades & boss rewards).
func add_run_max_hp(delta_hp: int, heal_full: bool = true) -> void:
	if is_dead:
		return
	max_hp += max(0, delta_hp)
	if heal_full:
		current_hp = float(max_hp)
	else:
		current_hp = snappedf(minf(float(max_hp), current_hp + float(max(0, delta_hp))), 0.01)
	health_changed.emit(current_hp, max_hp)


## Grant or upgrade Energy Shield during an Endless run and immediately recharge it.
func grant_run_shield(regen_sec: float = 10.0) -> void:
	if run_shield_regen_override <= 0.0:
		run_shield_regen_override = regen_sec
	else:
		run_shield_regen_override = min(run_shield_regen_override, regen_sec)
	shield_ready = true
	shield_regen_timer = 0.0
	shield_sprite.visible = true
	shield_changed.emit(true, 1.0, max(1, GameState.shield_level))


## Notify player of an enemy kill for Endless Vampiric Rounds healing.
func notify_enemy_kill() -> void:
	if run_vampiric_step <= 0 or is_dead:
		return
	_vampiric_kill_counter += 1
	if _vampiric_kill_counter >= run_vampiric_step:
		_vampiric_kill_counter = 0
		heal(1)


func register_ladder(ladder_area: Area2D) -> void:
	if ladder_area != null and not (ladder_area in overlapping_ladders):
		overlapping_ladders.append(ladder_area)


func unregister_ladder(ladder_area: Area2D) -> void:
	overlapping_ladders.erase(ladder_area)
	if overlapping_ladders.is_empty():
		is_climbing = false


func enter_slime() -> void:
	slime_overlap_count += 1
	if slime_overlap_count == 1:
		AudioManager.play_sfx("slime_step", -6.0, 0.10, 180)


func exit_slime() -> void:
	slime_overlap_count = max(0, slime_overlap_count - 1)


func enter_water() -> void:
	water_overlap_count += 1


func exit_water() -> void:
	water_overlap_count = max(0, water_overlap_count - 1)


func enter_unsafe_ground() -> void:
	unsafe_ground_count += 1


func exit_unsafe_ground() -> void:
	unsafe_ground_count = max(0, unsafe_ground_count - 1)


func apply_slow_debuff(duration: float) -> void:
	slow_debuff_timer = max(slow_debuff_timer, duration)


func _try_interact_nearby() -> bool:
	var best: Node2D = null
	var best_d2: float = 28.0 * 28.0
	for n in get_tree().get_nodes_in_group("interactable"):
		if not (n is Node2D) or not is_instance_valid(n):
			continue
		if n.has_method("can_interact") and not n.can_interact(self):
			continue
		var d2: float = (n as Node2D).global_position.distance_squared_to(global_position)
		if d2 <= best_d2:
			best_d2 = d2
			best = n as Node2D
	if best != null and best.has_method("interact"):
		best.interact(self)
		return true
	return false


func take_damage(amount: float, source_position: Vector2 = Vector2.ZERO, apply_difficulty_scale: bool = true) -> void:
	if is_dead or invuln_timer > 0.0 or amount <= 0.0:
		return

	var final_damage: float = GameState.scale_damage_to_player(amount) if apply_difficulty_scale else amount

	# Energy Shield completely absorbs 1 incoming hit (including heavy boss attacks)
	var camp_shield: int = 0 if GameState.is_endless_run() else GameState.shield_level
	var eff_shield_lvl: int = max(camp_shield, 1 if run_shield_regen_override > 0.0 else 0)
	var eff_shield_regen: float = run_shield_regen_override if run_shield_regen_override > 0.0 else GameState.get_shield_regen_seconds()
	if shield_ready:
		shield_ready = false
		shield_sprite.visible = false
		shield_regen_timer = eff_shield_regen
		invuln_timer = 0.65
		regen_idle_timer = 0.0
		regen_changed.emit(0.0)
		AudioManager.play_sfx("shield_block", -2.0, 0.05)
		_spawn_shield_break_particles()
		shield_changed.emit(false, 0.0, eff_shield_lvl)
		return

	# Tactical Nano-Armor Plate from Dark Zones blocks 1 incoming hit per charge
	if tactical_armor_charges > 0:
		tactical_armor_charges -= 1
		invuln_timer = 0.65
		regen_idle_timer = 0.0
		regen_changed.emit(0.0)
		AudioManager.play_sfx("shield_block", -2.5, 0.08)
		_spawn_shield_break_particles()
		armor_changed.emit(tactical_armor_charges)
		return

	# Reset shield regeneration timer whenever taking direct damage
	if eff_shield_lvl > 0:
		shield_regen_timer = eff_shield_regen
		shield_changed.emit(false, 0.0, eff_shield_lvl)

	current_hp = snappedf(maxf(0.0, current_hp - final_damage), 0.01)
	if current_hp < 0.04:
		current_hp = 0.0
	regen_idle_timer = 0.0
	regen_changed.emit(0.0)
	health_changed.emit(current_hp, max_hp)

	# If carrying fragile delivery cargo, damage the container by 1 HP when hit
	if carried_cargo != null and is_instance_valid(carried_cargo) and carried_cargo.has_method("take_damage"):
		carried_cargo.take_damage(1, source_position)

	if current_hp <= 0.0:
		is_dead = true
		jetpack_flying = false
		bullet_time_active = false
		GameState.enemy_time_scale = 1.0
		AudioManager.set_jetpack_active(false)
		AudioManager.set_bullet_time_fx(false)
		AudioManager.play_sfx("player_death", -1.0, 0.03)
		bullet_time_changed.emit(false, 0.0, GameState.slowmo_level)
		velocity = Vector2.ZERO
		sprite.frame = 5
		sprite.modulate = Color(1.0, 0.55, 0.55, 0.85)
		queue_redraw()
		died.emit()
		return

	AudioManager.play_sfx("player_hurt", -2.0, 0.08)

	invuln_timer = invulnerability_duration
	hurt_anim_timer = 0.20
	var push_dir: float = -facing
	if source_position != Vector2.ZERO:
		var dx: float = global_position.x - source_position.x
		if abs(dx) > 0.5:
			push_dir = sign(dx)
	velocity.x = push_dir * hurt_knockback.x
	velocity.y = hurt_knockback.y


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	# Clean any freed ladder references and advance slow / lockout timers
	overlapping_ladders = overlapping_ladders.filter(func(a: Area2D) -> bool: return is_instance_valid(a))
	if overlapping_ladders.is_empty():
		is_climbing = false
	if ladder_jump_lockout > 0.0:
		ladder_jump_lockout = max(0.0, ladder_jump_lockout - delta)
	if slow_debuff_timer > 0.0:
		slow_debuff_timer = max(0.0, slow_debuff_timer - delta)

	var is_slowed: bool = slime_overlap_count > 0 or water_overlap_count > 0 or slow_debuff_timer > 0.0
	var move_scale: float = 1.0
	if slime_overlap_count > 0:
		move_scale = 0.48
	elif water_overlap_count > 0:
		move_scale = 0.72
	elif slow_debuff_timer > 0.0:
		move_scale = 0.62
	var heavy_load: bool = carried_cargo is HeavyCargo
	if heavy_load:
		move_scale *= HeavyCargo.MOVE_SCALE
	var eff_move_speed: float = move_speed * run_speed_mult * move_scale
	var jump_scale: float = 0.74 if slime_overlap_count > 0 else (0.88 if water_overlap_count > 0 else 1.0)
	var eff_jump_vel: float = jump_velocity * jump_scale * (HeavyCargo.JUMP_SCALE if heavy_load else 1.0)
	var climb_axis: float = Input.get_axis("climb_up", "climb_down")
	var space_pressed_now: bool = _space_jump_just_pressed
	_space_jump_just_pressed = false

	# Out-of-combat regen: +1 HP after 40s without taking damage, never above max HP.
	if current_hp < float(max_hp):
		regen_idle_timer += delta
		regen_changed.emit(clampf(regen_idle_timer / OUT_OF_COMBAT_REGEN_SEC, 0.0, 1.0))
		if regen_idle_timer >= OUT_OF_COMBAT_REGEN_SEC:
			regen_idle_timer = 0.0
			heal(1)
			regen_changed.emit(0.0)
	else:
		regen_idle_timer = 0.0

	# 0. Energy Shield regeneration (supports Campaign levels + Endless Mode run shield override)
	var camp_shield: int = 0 if GameState.is_endless_run() else GameState.shield_level
	var eff_shield_lvl: int = max(camp_shield, 1 if run_shield_regen_override > 0.0 else 0)
	if eff_shield_lvl > 0 and not shield_ready:
		var total_regen: float = run_shield_regen_override if run_shield_regen_override > 0.0 else GameState.get_shield_regen_seconds()
		shield_regen_timer = max(0.0, shield_regen_timer - delta)
		var ratio: float = 1.0 - (shield_regen_timer / max(0.01, total_regen))
		if shield_regen_timer <= 0.0:
			shield_ready = true
			shield_sprite.visible = true
			AudioManager.play_sfx("shield_ready", -4.0, 0.04)
			shield_changed.emit(true, 1.0, eff_shield_lvl)
		else:
			shield_changed.emit(false, ratio, eff_shield_lvl)

	# 0.5. Time-Stop, Bullet-Time, and Tactical Dash cooldown timers
	if GameState.time_stop_active:
		time_stop_timer = max(0.0, time_stop_timer - delta)
		if time_stop_timer <= 0.0:
			GameState.time_stop_active = false
			time_stop_cd = GameState.TIME_STOP_COOLDOWN
			if bullet_time_active:
				GameState.enemy_time_scale = 0.35
			else:
				GameState.enemy_time_scale = 1.0
				AudioManager.set_bullet_time_fx(false)
			time_stop_changed.emit(false, 0.0, GameState.time_stop_unlocked)
		else:
			time_stop_changed.emit(true, time_stop_timer / GameState.TIME_STOP_DURATION, true)
	elif time_stop_cd > 0.0:
		time_stop_cd = max(0.0, time_stop_cd - delta)
		time_stop_changed.emit(false, 1.0 - (time_stop_cd / GameState.TIME_STOP_COOLDOWN), GameState.time_stop_unlocked)

	if (not GameState.is_endless_run()) and GameState.slowmo_level > 0:
		if bullet_time_active:
			bullet_time_timer = max(0.0, bullet_time_timer - delta)
			var dur: float = max(0.01, GameState.get_slowmo_duration())
			if bullet_time_timer <= 0.0:
				bullet_time_active = false
				if not GameState.time_stop_active:
					GameState.enemy_time_scale = 1.0
					AudioManager.set_bullet_time_fx(false)
				bullet_time_cd = GameState.get_slowmo_cooldown()
				bullet_time_changed.emit(false, 0.0, GameState.slowmo_level)
			else:
				bullet_time_changed.emit(true, bullet_time_timer / dur, GameState.slowmo_level)
		elif bullet_time_cd > 0.0:
			bullet_time_cd = max(0.0, bullet_time_cd - delta)
			var cd_max: float = max(0.01, GameState.get_slowmo_cooldown())
			bullet_time_changed.emit(false, 1.0 - (bullet_time_cd / cd_max), GameState.slowmo_level)

	if (not GameState.is_endless_run()) and GameState.dash_level > 0 and dash_cd > 0.0:
		dash_cd = max(0.0, dash_cd - delta)
		var d_max: float = max(0.01, GameState.get_dash_cooldown())
		dash_changed.emit(dash_cd <= 0.0, 1.0 - (dash_cd / d_max), GameState.dash_level)

	var is_dashing: bool = dash_timer > 0.0
	# A touch also counts as a left click in Godot, so on phones only the overlay decides about fire.
	var touch_play: bool = TouchControls.is_playing()
	var trigger_held: bool = TouchControls.fire_held if touch_play else Input.is_action_pressed("shoot")
	var wants_shoot: bool = (trigger_held or force_shoot_held) and not weapons_locked

	# 0.75. Magazine reload countdown and weapon movement-root check (Minigun)
	if weapon != null and weapon.mag_size > 0:
		var cur_ammo: int = int(weapon_mag_ammo.get(weapon.weapon_id, weapon.mag_size))
		if is_reloading:
			reload_timer = max(0.0, reload_timer - delta)
			if reload_timer <= 0.0:
				is_reloading = false
				weapon_mag_ammo[weapon.weapon_id] = weapon.mag_size
				AudioManager.play_sfx("minigun_reload_done", -2.0, 0.03)
			_emit_weapon_ammo()
		elif cur_ammo <= 0:
			_start_weapon_reload()
		var live_ammo: int = int(weapon_mag_ammo.get(weapon.weapon_id, weapon.mag_size))
		is_rooted_by_weapon = (is_reloading and weapon.root_while_reloading) or (wants_shoot and weapon.root_while_firing and not is_reloading and live_ammo > 0)
	else:
		is_reloading = false
		is_rooted_by_weapon = false

	if is_dashing and not is_rooted_by_weapon:
		dash_timer = max(0.0, dash_timer - delta)
		velocity.x = dash_dir * dash_speed
		velocity.y = 0.0
		jetpack_flying = false
		is_climbing = false
	else:
		if is_rooted_by_weapon:
			dash_timer = 0.0
			is_climbing = false
		# 1. Jetpack thrust (hold Shift or RMB: 6.5s / 10.0s flight, falls at 0, recharges on floor)
		var wants_fly: bool = has_jetpack and not heavy_load and not is_rooted_by_weapon and (Input.is_key_pressed(KEY_SHIFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
		jetpack_flying = false
		if wants_fly and not jetpack_exhausted and jetpack_fuel > 0.0:
			is_climbing = false
			jetpack_flying = true
			jetpack_fuel = max(0.0, jetpack_fuel - delta)
			velocity.y = move_toward(velocity.y, jetpack_fly_speed, 760.0 * delta)
			coyote_timer = 0.0
			if jetpack_fuel <= 0.0:
				jetpack_exhausted = true
				jetpack_flying = false
				AudioManager.play_sfx("jetpack_empty", -3.0, 0.05)
		else:
			# 1.5. Ladder engagement & climbing state (W/Up or S/Down, including descending through one-way platforms)
			var active_ladder: Area2D = overlapping_ladders[0] if not overlapping_ladders.is_empty() else null
			var ladder_extends_below: bool = active_ladder != null and global_position.y < active_ladder.global_position.y - 10.0
			if active_ladder != null and ladder_jump_lockout <= 0.0 and not is_rooted_by_weapon:
				if not is_climbing and abs(climb_axis) > 0.1:
					if climb_axis < 0.0 or not is_on_floor() or ladder_extends_below:
						is_climbing = true
						jumps_left = max_jumps
						velocity.y = 0.0
						if climb_axis > 0.1 and is_on_floor() and ladder_extends_below:
							global_position.x = move_toward(global_position.x, active_ladder.global_position.x, 6.0)
							global_position.y += 2.5
			if is_climbing:
				jumps_left = max_jumps
				coyote_timer = coyote_duration
				velocity.y = climb_axis * climb_speed
				if active_ladder != null and climb_axis <= 0.0:
					var h_tiles: int = max(2, int(active_ladder.get("height_tiles"))) if "height_tiles" in active_ladder else 5
					var ladder_top_y: float = active_ladder.global_position.y - float(h_tiles) * 16.0
					if global_position.y <= ladder_top_y:
						global_position.y = ladder_top_y
						velocity.y = 0.0
						is_climbing = false
				if is_climbing and is_on_floor() and climb_axis > 0.1:
					if ladder_extends_below:
						global_position.y += 2.5
					else:
						is_climbing = false
			else:
				# Standard gravity, coyote time, and ground jetpack recharge
				if is_on_floor():
					jumps_left = max_jumps
					coyote_timer = coyote_duration
					if unsafe_ground_count <= 0 and slime_overlap_count <= 0:
						last_safe_position = global_position
					if has_jetpack and jetpack_fuel < jetpack_max_fuel:
						var rate: float = jetpack_max_fuel / max(0.1, jetpack_recharge_duration)
						jetpack_fuel = min(jetpack_max_fuel, jetpack_fuel + rate * delta)
						if jetpack_fuel >= jetpack_max_fuel:
							jetpack_exhausted = false
				else:
					velocity.y += gravity * delta
					coyote_timer = max(0.0, coyote_timer - delta)

	# 2. Invulnerability blink and overlap re-check
	if invuln_timer > 0.0:
		invuln_timer = max(0.0, invuln_timer - delta)
		sprite.modulate.a = 0.35 if int(invuln_timer * 18.0) % 2 == 0 else 1.0
		if invuln_timer <= 0.0:
			sprite.modulate.a = 1.0
			_check_overlapping_hazards()
	if hurt_anim_timer > 0.0:
		hurt_anim_timer = max(0.0, hurt_anim_timer - delta)
	# Subtle slime/slow tint feedback on hero sprite when not dead
	if invuln_timer <= 0.0 and not is_dead:
		sprite.modulate = Color(0.76, 1.0, 0.78, 1.0) if is_slowed else Color(1.0, 1.0, 1.0, 1.0)

	# 3. Horizontal movement (blocked while rooted by Minigun firing/reloading, dashing, or hurt)
	var input_dir: float = Input.get_axis("move_left", "move_right")
	if is_rooted_by_weapon:
		velocity.x = 0.0
	elif is_climbing:
		if abs(input_dir) > 0.05:
			velocity.x = input_dir * (eff_move_speed * 0.65)
			facing = sign(input_dir)
		else:
			velocity.x = 0.0
			if not overlapping_ladders.is_empty():
				global_position.x = move_toward(global_position.x, overlapping_ladders[0].global_position.x, 90.0 * delta)
	elif not is_dashing and hurt_anim_timer <= 0.08:
		if input_dir != 0.0:
			# Ice: full speed takes time to build up and to lose.
			var on_ice: bool = ice_overlap_count > 0 and is_on_floor()
			velocity.x = move_toward(velocity.x, input_dir * eff_move_speed * 1.15, eff_move_speed * 2.6 * delta) if on_ice else input_dir * eff_move_speed
			facing = sign(input_dir)
		else:
			velocity.x = move_toward(velocity.x, 0.0, eff_move_speed * (0.9 if ice_overlap_count > 0 and is_on_floor() else 14.0) * delta)

	# 4. Jump and double jump (S+Space drops through one-way platforms; W/Up suppressed on ladder)
	if space_pressed_now and Input.is_action_pressed("climb_down") and not is_climbing and _try_drop_through_platform():
		space_pressed_now = false
	var ladder_suppresses_jump: bool = (is_climbing or (not overlapping_ladders.is_empty() and Input.is_action_pressed("climb_up"))) and not space_pressed_now
	var wants_jump: bool = (space_pressed_now if is_climbing else ((Input.is_action_just_pressed("jump") or space_pressed_now) and not ladder_suppresses_jump))
	if wants_jump and not jetpack_flying and not is_dashing and not is_rooted_by_weapon:
		if is_climbing:
			is_climbing = false
			ladder_jump_lockout = 0.22
			velocity.y = eff_jump_vel * 0.92
			jumps_left = max_jumps - 1
			coyote_timer = 0.0
			AudioManager.play_sfx("jump", -5.0, 0.08)
		elif coyote_timer > 0.0:
			velocity.y = eff_jump_vel
			jumps_left = max_jumps - 1
			coyote_timer = 0.0
			AudioManager.play_sfx("jump", -5.0, 0.08)
		elif jumps_left > 0:
			velocity.y = eff_jump_vel * 0.9
			jumps_left -= 1
			AudioManager.play_sfx("double_jump", -4.0, 0.08)

	if Input.is_action_just_released("jump") and not is_climbing and not jetpack_flying and not is_dashing and velocity.y < -80.0:
		velocity.y *= 0.55

	# 5. Aiming (LMB = 360-degree mouse aim, keyboard = horizontal facing)
	var mouse_shooting: bool = not touch_play and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var origin_global: Vector2 = global_position + MUZZLE_ORIGIN
	var touch_aim: Vector2 = TouchControls.aim_for(self, origin_global) if touch_play else Vector2.ZERO
	if touch_aim != Vector2.ZERO:
		aim_direction = touch_aim
		if abs(aim_direction.x) > 0.05:
			facing = sign(aim_direction.x)
	elif mouse_shooting:
		var to_mouse: Vector2 = get_global_mouse_position() - origin_global
		if to_mouse.length_squared() > 1.0:
			aim_direction = to_mouse.normalized()
			if abs(aim_direction.x) > 0.05:
				facing = sign(aim_direction.x)
	else:
		aim_direction = Vector2(facing, 0.0)

	sprite.flip_h = facing < 0.0
	jetpack_sprite.flip_h = facing < 0.0
	jetpack_sprite.visible = has_jetpack
	jetpack_sprite.frame = 1 if jetpack_flying else 0
	muzzle.position = MUZZLE_ORIGIN + aim_direction * MUZZLE_RADIUS

	# 6. Firing (WeaponData-driven multi-pellet, spread, and magazine consumption)
	shoot_timer = max(0.0, shoot_timer - delta)
	if wants_shoot and shoot_timer <= 0.0 and not is_reloading:
		var can_fire: bool = true
		if weapon != null and weapon.mag_size > 0:
			var rem: int = int(weapon_mag_ammo.get(weapon.weapon_id, weapon.mag_size))
			if rem <= 0:
				can_fire = false
				_start_weapon_reload()
		if can_fire:
			_shoot()
			shoot_timer = max(0.03, weapon.fire_cooldown / max(0.1, run_fire_rate_mult))
			if weapon != null and weapon.mag_size > 0:
				var after_rem: int = max(0, int(weapon_mag_ammo.get(weapon.weapon_id, weapon.mag_size)) - 1)
				weapon_mag_ammo[weapon.weapon_id] = after_rem
				if after_rem <= 0:
					_start_weapon_reload()
				else:
					_emit_weapon_ammo()

	if flash_timer > 0.0:
		flash_timer -= delta
		muzzle_flash.visible = flash_timer > 0.0

	# 7. Physics step and clamping inside level bounds (including upper jetpack ceiling)
	move_and_slide()
	if not _was_on_floor and is_on_floor():
		AudioManager.play_sfx("land", -8.0, 0.10, 80)
	_was_on_floor = is_on_floor()
	AudioManager.set_jetpack_active(jetpack_flying and not is_dead, has_jetpack_mk2)
	var min_x: float = level_bounds.position.x + 6.0
	var max_x: float = level_bounds.position.x + level_bounds.size.x - 6.0
	global_position.x = clamp(global_position.x, min_x, max_x)
	if global_position.y < level_bounds.position.y + 18.0:
		global_position.y = level_bounds.position.y + 18.0
		velocity.y = max(0.0, velocity.y)

	# 8. Sprite animation, jetpack fuel bar, and Minigun reload gauge redraw
	_update_animation(delta, 0.0 if is_rooted_by_weapon else input_dir)
	if has_jetpack or is_reloading or (weapon != null and weapon.mag_size > 0):
		queue_redraw()


func _draw() -> void:
	if is_dead:
		return
	# Over-hero flashing reload progress bar during mandatory Minigun 5.0s reload
	if is_reloading and weapon != null and weapon.reload_duration > 0.0:
		var w_bar: float = 24.0
		var prog: float = 1.0 - clampf(reload_timer / weapon.reload_duration, 0.0, 1.0)
		var bx: float = -w_bar * 0.5
		var by: float = -24.0
		draw_rect(Rect2(bx - 1.0, by - 1.0, w_bar + 2.0, 5.0), Color(0.08, 0.04, 0.10, 0.92))
		var pulse_col: Color = Color(1.0, 0.36, 0.20, 1.0) if int(reload_timer * 6.0) % 2 == 0 else Color(1.0, 0.82, 0.25, 1.0)
		draw_rect(Rect2(bx, by, w_bar * prog, 3.0), pulse_col)

	# Vertical red/gold jetpack fuel bar beside the hero (shown while flying or recharging)
	if not has_jetpack:
		return
	if not jetpack_flying and jetpack_fuel >= jetpack_max_fuel - 0.01:
		return
	var bar_x: float = -12.0 if facing >= 0.0 else 10.0
	var bar_bottom: float = -1.0
	var bar_height: float = 16.0
	var ratio: float = clampf(jetpack_fuel / max(0.01, jetpack_max_fuel), 0.0, 1.0)
	var fill_h: float = bar_height * ratio
	# Dark backing frame + bright vertical fuel gauge line
	draw_rect(Rect2(bar_x - 1.0, bar_bottom - bar_height - 1.0, 4.0, bar_height + 2.0), Color(0.08, 0.05, 0.11, 0.85))
	if fill_h > 0.5:
		var line_col: Color
		if has_jetpack_mk2:
			line_col = Color(1.0, 0.68, 0.16, 1.0) if not jetpack_exhausted else Color(0.85, 0.45, 0.22, 0.9)
		else:
			line_col = Color(0.95, 0.2, 0.24, 1.0) if not jetpack_exhausted else Color(0.85, 0.45, 0.22, 0.9)
		draw_rect(Rect2(bar_x, bar_bottom - fill_h, 2.0, fill_h), line_col)


func _shoot() -> void:
	var scene_to_spawn: PackedScene = weapon.bullet_scene if weapon.bullet_scene != null else DEFAULT_BULLET_SCENE
	var count: int = max(1, weapon.pellets + run_extra_pellets)
	var spread_rad: float = deg_to_rad(max(weapon.spread_deg, 9.0 if run_extra_pellets > 0 else weapon.spread_deg))
	for i in range(count):
		var angle_offset: float = 0.0
		if count == 1:
			angle_offset = randf_range(-spread_rad * 0.5, spread_rad * 0.5)
		else:
			var t: float = float(i) / float(count - 1) - 0.5
			angle_offset = t * spread_rad + randf_range(-0.025, 0.025)
		var shot_dir: Vector2 = aim_direction.rotated(angle_offset)
		var bullet := scene_to_spawn.instantiate()
		bullet.global_position = muzzle.global_position
		if bullet.has_method("setup"):
			bullet.setup(shot_dir, weapon)
		if bullet.has_method("apply_run_modifiers"):
			bullet.apply_run_modifiers(run_damage_mult, run_range_mult, run_extra_pierce, run_explosive_radius)
		shot_fired.emit(bullet)

	flash_timer = 0.05
	muzzle_flash.color = weapon.muzzle_flash_color
	muzzle_flash.visible = true
	_play_weapon_sfx()


func _play_weapon_sfx() -> void:
	var wid: String = weapon.weapon_id if weapon != null else ""
	if wid.begins_with("bio_shotgun"):
		AudioManager.play_sfx("bio_shotgun", -3.0, 0.07)
	elif wid.begins_with("rail_rifle"):
		AudioManager.play_sfx("rail_pulse_fire", -3.0, 0.06)
	elif wid.begins_with("festive_rpg"):
		AudioManager.play_sfx("xmas_rpg_fire", -2.5, 0.05)
	elif wid == "minigun":
		AudioManager.play_sfx("minigun_player_shot", -3.5, 0.08, 40)
	elif weapon != null and weapon.tier >= 2:
		AudioManager.play_sfx("uv_carbine_3", -5.0, 0.08)
	else:
		AudioManager.play_sfx("uv_carbine_1", -5.5, 0.09)


func _update_animation(delta: float, input_dir: float) -> void:
	if hurt_anim_timer > 0.0:
		sprite.frame = 5
		return
	if jetpack_flying:
		sprite.frame = 3
		return
	if is_climbing:
		if abs(velocity.y) > 4.0:
			anim_timer += delta
			if anim_timer >= 0.16:
				anim_timer = 0.0
				sprite.frame = 2 if sprite.frame == 1 else 1
				AudioManager.play_sfx("step_nature", -13.0, 0.15, 180)
		else:
			sprite.frame = 1
		return
	if not is_on_floor():
		sprite.frame = 3 if velocity.y < 0.0 else 4
	elif abs(input_dir) > 0.01:
		anim_timer += delta
		if anim_timer >= 0.12:
			anim_timer = 0.0
			sprite.frame = 2 if sprite.frame == 1 else 1
			if sprite.frame == 1:
				var step_id: String = "step_city" if GameState.current_level_index >= 11 else "step_nature"
				AudioManager.play_sfx(step_id, -11.0, 0.12, 160)
	else:
		sprite.frame = 0
		anim_timer = 0.0


func _spawn_dash_particles() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position + Vector2(0.0, -8.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 10
	burst.lifetime = 0.22
	burst.explosiveness = 0.92
	burst.direction = Vector2(-dash_dir, 0.0)
	burst.spread = 32.0
	burst.initial_velocity_min = 35.0
	burst.initial_velocity_max = 85.0
	burst.gravity = Vector2.ZERO
	burst.color = Color(0.56, 0.96, 1.0, 0.9)
	parent_node.add_child(burst)
	get_tree().create_timer(0.3).timeout.connect(burst.queue_free)


func _spawn_shield_break_particles() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position + Vector2(0.0, -8.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 14
	burst.lifetime = 0.3
	burst.explosiveness = 0.95
	burst.spread = 180.0
	burst.initial_velocity_min = 35.0
	burst.initial_velocity_max = 95.0
	burst.gravity = Vector2.ZERO
	burst.color = Color(0.42, 0.96, 1.0, 1.0)
	parent_node.add_child(burst)
	get_tree().create_timer(0.4).timeout.connect(burst.queue_free)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	_apply_hazard_from_area(area)


func _check_overlapping_hazards() -> void:
	for area in hurtbox.get_overlapping_areas():
		_apply_hazard_from_area(area)
		if invuln_timer > 0.0 or is_dead:
			return


func _apply_hazard_from_area(area: Area2D) -> void:
	if area == null or is_dead or invuln_timer > 0.0:
		return
	var dmg: int = 0
	if area.has_meta("contact_damage"):
		dmg = int(area.get_meta("contact_damage"))
	elif area.get_parent() != null and "contact_damage" in area.get_parent():
		dmg = int(area.get_parent().contact_damage)
	if dmg > 0:
		take_damage(dmg, area.global_position, true)

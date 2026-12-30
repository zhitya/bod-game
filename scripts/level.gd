extends Node2D

## Extensible objective architecture: REACH_EXIT, ELIMINATE_ALL, DELIVERY (2nd chance), BOSS_FIGHT.
enum ObjectiveType { REACH_EXIT, ELIMINATE_ALL, DELIVERY, BOSS_FIGHT }

@export var level_index: int = 1
@export var level_title: String = "Sector 1"
@export var secret_stage_id: String = ""
@export var objective_type: ObjectiveType = ObjectiveType.REACH_EXIT
@export var level_bounds: Rect2 = Rect2(0.0, 0.0, 1600.0, 360.0)
@export var pit_damage: int = 1
@export var completion_coin_bonus: int = 50
@export var max_delivery_respawns: int = 1
@export var boss_objective_text: String = ""
@export var boss_victory_text: String = ""
@export var boss_minion_scene: PackedScene
@export var max_boss_minions: int = 2
@export var max_boss_minion_coin_drops: int = 10
@export var bgm_track_id: String = ""
@export var ambience_id: String = ""
@export var mood: LevelMoodData

const COIN_SCENE: PackedScene = preload("res://scenes/coin.tscn")
const DELIVERY_SCENE: PackedScene = preload("res://scenes/delivery_item.tscn")
const MINION_VIRUS_SCENE: PackedScene = preload("res://scenes/enemy_virus.tscn")
const MAMA_COMPANION_SCENE: PackedScene = preload("res://scenes/companion_mama.tscn")
const ALLY_COMPANION_SCENE: PackedScene = preload("res://scenes/companion_ally.tscn")

## Seconds between the death of a boss and the score screen.
const BOSS_FALL_SEC: Dictionary = {10: 1.5, 20: 1.8, 30: 2.4}

@onready var player: CharacterBody2D = $Entities/Player
@onready var enemies_container: Node2D = $Entities/Enemies
@onready var projectiles_container: Node2D = $Projectiles
@onready var pickups_container: Node2D = $Pickups
@onready var spawn_point: Marker2D = $World/SpawnPoint
@onready var kill_zone: Area2D = $World/KillZone
@onready var exit_zone: Area2D = $World/ExitZone
@onready var hud: CanvasLayer = $HUD

var total_enemies: int = 0
var killed_enemies: int = 0
var active_boss_minions: int = 0
var boss_minions_rewarded: int = 0
var level_finished: bool = false

# Delivery state
var active_cargo: Node2D = null
var delivery_spawns: Array[Marker2D] = []
var last_delivery_spawn_idx: int = -1
var delivery_respawns_left: int = 1

# Mid-level Checkpoint state (Option 1A: 1-2 beacons in long multi-floor sectors)
var has_checkpoint: bool = false
var active_checkpoint_pos: Vector2 = Vector2.ZERO
var checkpoint_respawns_left: int = 2
var _foe_compass_timer: float = 0.0


func _ready() -> void:
	if not secret_stage_id.is_empty():
		GameState.current_secret_stage = secret_stage_id
		GameState.pending_hell_teleport = false
		GameState.difficulty = GameState.Difficulty.VETERAN
		GameState.start_level_run(-1)
	else:
		GameState.current_secret_stage = ""
		GameState.start_level_run(level_index)
	GameState.coins_changed.connect(_on_coins_changed)
	Loc.language_changed.connect(_on_language_changed)
	_start_level_audio()

	_apply_mood()
	_align_tall_parallax()
	if GameState.is_new_year_season() and secret_stage_id.is_empty():
		_apply_new_year_season()

	player.global_position = spawn_point.global_position
	player.set_level_bounds(level_bounds)
	player.health_changed.connect(_on_player_health_changed)
	player.shield_changed.connect(_on_player_shield_changed)
	if player.has_signal("armor_changed"):
		player.armor_changed.connect(_on_player_armor_changed)
	player.bullet_time_changed.connect(_on_player_bullet_time_changed)
	player.time_stop_changed.connect(_on_player_time_stop_changed)
	player.regen_changed.connect(_on_player_regen_changed)
	player.dash_changed.connect(_on_player_dash_changed)
	player.weapon_changed.connect(_on_player_weapon_changed)
	player.weapon_ammo_changed.connect(_on_player_weapon_ammo_changed)
	player.died.connect(_on_player_died)
	player.shot_fired.connect(_on_player_shot_fired)

	kill_zone.collision_mask |= 4
	kill_zone.body_entered.connect(_on_kill_zone_entered)
	if exit_zone != null:
		exit_zone.reached.connect(_on_exit_reached)
	hud.restart_requested.connect(_on_restart_requested)
	hud.shop_requested.connect(_on_shop_requested)
	hud.next_level_requested.connect(_on_next_level_requested)
	hud.main_menu_requested.connect(_on_main_menu_requested)

	for child in enemies_container.get_children():
		_connect_enemy(child, false)

	if secret_stage_id.is_empty():
		PuzzleDirector.install(self)
		LabSector.install(self)

	# Secret code "grid": optional world-space tile overlay for screenshots / orientation.
	GridOverlay.attach_to(self, level_bounds)

	# Secret code "mamamimi": spawn Mama companion in every level!
	if GameState.mama_companion_active:
		var mama := MAMA_COMPANION_SCENE.instantiate()
		mama.global_position = spawn_point.global_position + Vector2(-22.0, 0.0)
		mama.setup(player, enemies_container)
		mama.slipper_thrown.connect(_on_player_shot_fired)
		$Entities.add_child(mama)

	# Story Ally Companion (recruited via [E] in Sector 16 Safehouse cutscene!)
	if GameState.ally_companion_recruited:
		var ally := ALLY_COMPANION_SCENE.instantiate()
		var ally_off: float = 38.0 if GameState.mama_companion_active else 24.0
		ally.global_position = spawn_point.global_position + Vector2(-ally_off, 0.0)
		ally.setup(player, enemies_container, ally_off)
		ally.shot_fired.connect(_on_player_shot_fired)
		$Entities.add_child(ally)

	# He stands at the start: the last kill of this sector ends it at once.
	if level_index == 29 and secret_stage_id.is_empty() and not GameState.metro_weapon_removed_label.is_empty():
		var guard := GateGuard.new()
		guard.position = Vector2(120.0, 320.0)
		$Entities.add_child(guard)

	hud.update_health(player.current_hp, player.max_hp)
	if hud.has_method("update_armor") and "tactical_armor_charges" in player:
		hud.update_armor(player.tactical_armor_charges)
	hud.update_shield(player.shield_ready, 1.0 if player.shield_ready else 0.0, GameState.shield_level)
	hud.update_bullet_time(player.bullet_time_active, 1.0, GameState.slowmo_level)
	hud.update_time_stop(false, 1.0, GameState.time_stop_unlocked)
	hud.update_regen(0.0)
	hud.update_dash(true, 1.0, GameState.dash_level)
	hud.update_weapon(player.weapon.weapon_name)
	hud.update_enemy_counter(killed_enemies, total_enemies)
	hud.update_coins(GameState.banked_coins, GameState.run_coins)

	if GameState.is_new_year_season() and secret_stage_id.is_empty():
		_apply_new_year_actors()

	if objective_type == ObjectiveType.DELIVERY:
		_init_delivery_objective()
	else:
		hud.set_delivery_visible(false)

	_refresh_localized_texts()
	LevelOpening.play(self)


## Register a runtime-spawned foe (ambush hole, web-gate spiderling) so kills and shots count.
func register_spawned_enemy(enemy: Node) -> void:
	if enemy == null:
		return
	if enemy.get_parent() != enemies_container:
		if enemy.get_parent() != null:
			enemy.reparent(enemies_container)
		else:
			enemies_container.add_child(enemy)
	_connect_enemy(enemy, false)
	if hud != null:
		hud.update_enemy_counter(killed_enemies, total_enemies)


## Refresh sector title, objective banner, and bottom control hint for the active language.
func _refresh_localized_texts() -> void:
	var show_snow: bool = GameState.is_new_year_season() and secret_stage_id.is_empty()
	var sec_title: String = Loc.get_secret_title(secret_stage_id) if not secret_stage_id.is_empty() else Loc.get_sector_title(level_index, level_title)
	hud.update_sector_title("%s [%s]" % [sec_title, GameState.get_difficulty_name()], show_snow)
	hud.update_controls_hint(Loc.get_secret_hint(secret_stage_id) if not secret_stage_id.is_empty() else Loc.get_level_hint(level_index, int(objective_type)))
	match objective_type:
		ObjectiveType.REACH_EXIT:
			hud.update_objective(Loc.t("obj_reach_exit"))
		ObjectiveType.ELIMINATE_ALL:
			hud.update_objective(Loc.t("obj_eliminate"))
		ObjectiveType.DELIVERY:
			hud.update_objective(Loc.t("obj_delivery"))
		ObjectiveType.BOSS_FIGHT:
			var obj_key: String = "obj_horseman_boss" if secret_stage_id == "horseman_arena" else ("obj_goblin_boss" if secret_stage_id == "goblin_lair" else ("obj_hell_boss" if secret_stage_id == "hell_3" else ("obj_boss4" if level_index >= 40 else "obj_boss3" if level_index >= 30 else ("obj_boss2" if level_index >= 11 else "obj_boss1"))))
			hud.update_objective(Loc.t(obj_key))


func _on_language_changed(_new_lang: String) -> void:
	_refresh_localized_texts()


func _connect_enemy(enemy: Node, is_minion: bool) -> void:
	if enemy.has_signal("died"):
		var is_optional: bool = not is_minion and enemy.has_meta("optional_ambush") and bool(enemy.get_meta("optional_ambush"))
		if not is_minion and not is_optional:
			total_enemies += 1
		enemy.died.connect(_on_minion_died if is_minion else (_on_optional_enemy_died if is_optional else _on_enemy_died))
	if enemy.has_signal("projectile_fired"):
		enemy.projectile_fired.connect(_on_enemy_projectile_fired)
	if enemy.has_signal("boss_health_changed"):
		enemy.boss_health_changed.connect(_on_boss_health_changed)
		hud.update_boss_bar(enemy.hp, enemy.scaled_max_hp, enemy.boss_name)
	if enemy.has_signal("minion_spawn_requested"):
		enemy.minion_spawn_requested.connect(_on_boss_minion_requested)
	if enemy.has_signal("boss_warning"):
		enemy.boss_warning.connect(_on_boss_warning)
	if GameState.is_new_year_season() and enemy is Node2D:
		_attach_hat_for_enemy(enemy as Node2D)


func _start_level_audio() -> void:
	var track: String = bgm_track_id
	var amb: String = ambience_id
	var pitch: float = 1.0
	if track.is_empty():
		if secret_stage_id == "horseman_arena":
			track = "bgm_boss_horseman"
		elif secret_stage_id == "goblin_lair":
			track = "bgm_boss_goblin"
		elif secret_stage_id == "hell_3":
			track = "bgm_boss_hell_lord"
		elif secret_stage_id.begins_with("hell_"):
			track = "bgm_hell"
		elif objective_type == ObjectiveType.BOSS_FIGHT:
			if level_index >= 30:
				track = "bgm_boss3_broodmother"
			elif level_index >= 11:
				track = "bgm_boss2_apc"
			else:
				track = "bgm_boss1_intervirus"
		elif level_index >= 21:
			track = "bgm_biome3_metro"
		elif level_index >= 11:
			track = "bgm_biome2_city"
			if level_index >= 17:
				pitch = 1.03
		else:
			track = "bgm_biome1_nature"
			if level_index >= 7:
				pitch = 1.04
	if amb.is_empty() and objective_type != ObjectiveType.BOSS_FIGHT and secret_stage_id.is_empty():
		if level_index >= 31:
			amb = "amb_lab"
		elif level_index >= 21:
			amb = "amb_metro"
		else:
			amb = "amb_city" if level_index >= 11 else "amb_nature"
	AudioManager.play_music(track, pitch)
	AudioManager.play_ambience(amb)


func _exit_tree() -> void:
	if GameState.coins_changed.is_connected(_on_coins_changed):
		GameState.coins_changed.disconnect(_on_coins_changed)
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _process(delta: float) -> void:
	if level_finished:
		return
	if objective_type == ObjectiveType.DELIVERY:
		if active_cargo != null and is_instance_valid(active_cargo):
			var carried: bool = (player.carried_cargo == active_cargo)
			var target_pos: Vector2 = exit_zone.global_position if carried else active_cargo.global_position
			var delta_v: Vector2 = target_pos - player.global_position
			var dir_arrow: String = _format_2d_arrow(delta_v)
			var dist_tiles: int = int(delta_v.length() / 16.0)
			var chances: int = delivery_respawns_left + 1
			if carried:
				hud.update_delivery_status(
					Loc.tf("deliv_carried", [
						active_cargo.current_hp, active_cargo.max_hp, chances, dir_arrow, dist_tiles
					])
				)
			else:
				hud.update_delivery_status(
					Loc.tf("deliv_ground", [
						active_cargo.current_hp, active_cargo.max_hp, chances, dir_arrow, dist_tiles
					])
				)
	elif objective_type == ObjectiveType.ELIMINATE_ALL:
		var rem: int = total_enemies - killed_enemies
		if rem > 0 and rem <= 3 and total_enemies >= 5:
			_foe_compass_timer -= delta
			if _foe_compass_timer <= 0.0:
				_foe_compass_timer = 0.15
				var nearest: Node2D = _find_nearest_alive_enemy()
				if nearest != null:
					var dv: Vector2 = nearest.global_position - player.global_position
					hud.update_delivery_status(Loc.tf("hud_next_foe", [_format_2d_arrow(dv), int(dv.length() / 16.0)]))
		else:
			hud.set_delivery_visible(false)


## Format a crisp ASCII 2D compass arrow so multi-floor targets show both horizontal and vertical direction.
func _format_2d_arrow(dv: Vector2) -> String:
	var h: String = "->" if dv.x > 24.0 else ("<-" if dv.x < -24.0 else "")
	var v: String = "^" if dv.y < -40.0 else ("v" if dv.y > 40.0 else "")
	if not v.is_empty() and not h.is_empty():
		return v + " " + h
	if not v.is_empty():
		return v
	return "->" if dv.x >= 0.0 else "<-"


func _find_nearest_alive_enemy() -> Node2D:
	var best: Node2D = null
	var best_d2: float = 1e12
	for c in enemies_container.get_children():
		if c is Node2D and is_instance_valid(c):
			if "is_dead" in c and bool(c.get("is_dead")):
				continue
			if c.has_meta("optional_ambush") and bool(c.get_meta("optional_ambush")):
				continue
			var d2: float = (c as Node2D).global_position.distance_squared_to(player.global_position)
			if d2 < best_d2:
				best_d2 = d2
				best = c as Node2D
	return best


## Register an activated Checkpoint Beacon so the player respawns here on death with opened gates preserved.
func activate_checkpoint(pos: Vector2) -> void:
	has_checkpoint = true
	active_checkpoint_pos = pos
	checkpoint_respawns_left = max(checkpoint_respawns_left, 2)
	if GameState.difficulty == GameState.Difficulty.NORMAL and player != null and player.has_method("heal"):
		player.heal(1)
	hud.show_toast(Loc.t("toast_checkpoint"), Color(0.42, 0.96, 1.0, 1.0), 2.2)


func _apply_mood() -> void:
	if mood == null:
		return
	var sky := get_node_or_null("ParallaxBackground/SkyLayer/Sprite2D") as CanvasItem
	var far := get_node_or_null("ParallaxBackground/FarLayer/Sprite2D") as CanvasItem
	var mid := get_node_or_null("ParallaxBackground/MidLayer/Sprite2D") as CanvasItem
	var world := get_node_or_null("World") as CanvasItem
	var spores := get_node_or_null("AmbientSpores") as CPUParticles2D
	if sky != null:
		sky.modulate = mood.sky_tint
	if far != null:
		far.modulate = mood.far_tint
	if mid != null:
		mid.modulate = mood.mid_tint
	if world != null:
		world.modulate = mood.world_tint
	if spores != null:
		spores.amount = max(4, mood.spore_amount)
		spores.color = mood.spore_color


## Ensure tall 540px Far/Mid parallax sprites and 1:1 native pixel Sky backdrop cover multi-tier levels cleanly.
func _align_tall_parallax() -> void:
	var pb := get_node_or_null("ParallaxBackground")
	if pb == null:
		return
	var need_repeats: int = max(4, int(ceil((level_bounds.size.x + 640.0) / 640.0)) + 1)
	var sky_layer := pb.get_node_or_null("SkyLayer") as Parallax2D
	if sky_layer != null:
		sky_layer.repeat_times = need_repeats
		var sky_sp := sky_layer.get_node_or_null("Sprite2D") as Sprite2D
		if sky_sp != null:
			# With scroll_scale.y == 0, Parallax2D already stays pinned to the 640x360 viewport at 1:1 native pixel crispness.
			sky_layer.scroll_scale.y = 0.0
			sky_sp.position.y = 0.0
			sky_sp.scale = Vector2.ONE
	for lname in ["FarLayer", "MidLayer"]:
		var layer := pb.get_node_or_null(lname) as Parallax2D
		if layer == null:
			continue
		layer.repeat_times = need_repeats
		var sp := layer.get_node_or_null("Sprite2D") as Sprite2D
		if sp != null and sp.texture != null:
			var th: int = sp.texture.get_height()
			if th > 360:
				sp.position.y = float(360 - th)
				if level_bounds.position.y < -16.0:
					layer.scroll_scale.y = 0.22 if lname == "FarLayer" else 0.44


## Campaign metro sectors sit under a tunnel roof, so sky weather never reaches them.
func _is_underground() -> bool:
	return level_index >= 21 and secret_stage_id.is_empty()


func _apply_new_year_season() -> void:
	# 1. Frosty wintry blend on backgrounds & terrain (never dims active entities/bullets!)
	var sky := get_node_or_null("ParallaxBackground/SkyLayer/Sprite2D") as CanvasItem
	var far := get_node_or_null("ParallaxBackground/FarLayer/Sprite2D") as CanvasItem
	var mid := get_node_or_null("ParallaxBackground/MidLayer/Sprite2D") as CanvasItem
	var world := get_node_or_null("World") as CanvasItem
	if sky != null:
		sky.modulate = sky.modulate.lerp(Color(0.54, 0.72, 0.98, 1.0), 0.55)
	if far != null:
		far.modulate = far.modulate.lerp(Color(0.70, 0.85, 1.05, 1.0), 0.50)
	if mid != null:
		mid.modulate = mid.modulate.lerp(Color(0.75, 0.88, 1.06, 1.0), 0.45)
	if world != null:
		world.modulate = world.modulate.lerp(Color(0.84, 0.94, 1.10, 1.0), 0.45)

	# 2. Gentle snowfall across open-air levels only: the metro and the lab (Sectors 21+) are underground.
	if not _is_underground():
		var snow := CPUParticles2D.new()
		snow.name = "NewYearSnow"
		snow.z_index = 6
		snow.position = Vector2(level_bounds.position.x + level_bounds.size.x * 0.5, level_bounds.position.y - 8.0)
		snow.amount = clampi(int(level_bounds.size.x / 18.0), 45, 130)
		snow.lifetime = 7.5
		snow.preprocess = 5.0
		snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		snow.emission_rect_extents = Vector2(level_bounds.size.x * 0.52, 8.0)
		snow.direction = Vector2(-0.18, 1.0)
		snow.spread = 16.0
		snow.gravity = Vector2(0.0, 12.0)
		snow.initial_velocity_min = 18.0
		snow.initial_velocity_max = 42.0
		snow.color = Color(0.94, 0.98, 1.0, 0.86)
		snow.scale_amount_min = 1.0
		snow.scale_amount_max = 2.0
		add_child(snow)

	# 3. Decorated mini Christmas trees near start & exit beacon!
	var props_bg := get_node_or_null("World/PropsBG")
	if props_bg != null:
		var tree_positions: Array[Vector2] = [
			spawn_point.position + Vector2(34.0, -10.0),
		]
		if exit_zone != null and exit_zone.visible:
			tree_positions.append(exit_zone.position + Vector2(-28.0, -2.0))
		else:
			tree_positions.append(Vector2(level_bounds.size.x - 72.0, 302.0))
		for pos in tree_positions:
			var t := Sprite2D.new()
			t.texture = GameState.MINI_XMAS_TREE_TEX
			t.position = pos
			props_bg.add_child(t)


func _apply_new_year_actors() -> void:
	# Cute Santa hat on Survivor (unless already wearing the full Santa skin!)
	if not GameState.kolomoychyk_bought:
		GameState.attach_festive_hat(player, Vector2(0.0, -17.0), Vector2.ONE)

	# Twinkling holiday garland across the top edge of HUD
	var garland_bar := Node2D.new()
	garland_bar.name = "FestiveGarlandBar"
	garland_bar.z_index = 2
	for gx in range(0, 640, 64):
		var g := Sprite2D.new()
		g.texture = GameState.GARLAND_TEX
		g.hframes = 2
		g.centered = false
		g.position = Vector2(gx, 0.0)
		g.modulate = Color(1.0, 1.0, 1.0, 0.85)
		garland_bar.add_child(g)
	hud.add_child(garland_bar)
	var tw := create_tween().set_loops()
	tw.tween_callback(func() -> void:
		for c in garland_bar.get_children():
			if c is Sprite2D:
				c.frame = 1 if c.frame == 0 else 0
	).set_delay(0.55)


func _attach_hat_for_enemy(enemy: Node2D) -> void:
	if "festive_hat_offset" in enemy:
		var off: Vector2 = enemy.get("festive_hat_offset")
		var sc: Vector2 = enemy.get("festive_hat_scale") if "festive_hat_scale" in enemy else Vector2.ONE
		GameState.attach_festive_hat(enemy, off, sc)
	elif enemy.has_signal("boss_health_changed"):
		GameState.attach_festive_hat(enemy, Vector2(0.0, -44.0), Vector2(2.2, 2.2))
	elif enemy.name.begins_with("ProtoRat") or enemy.name.begins_with("Wulf"):
		GameState.attach_festive_hat(enemy, Vector2(4.0, -22.0), Vector2(1.1, 1.1))
	else:
		GameState.attach_festive_hat(enemy, Vector2(0.0, -11.0), Vector2(0.95, 0.95))


func _init_delivery_objective() -> void:
	delivery_respawns_left = max_delivery_respawns
	delivery_spawns.clear()
	var spawns_node := get_node_or_null("World/DeliverySpawns")
	if spawns_node != null:
		for child in spawns_node.get_children():
			if child is Marker2D:
				delivery_spawns.append(child)
	hud.set_delivery_visible(true)
	_spawn_delivery_cargo(0)


func _spawn_delivery_cargo(spawn_idx: int) -> void:
	var spawn_pos: Vector2 = spawn_point.global_position + Vector2(180.0, 0.0)
	if not delivery_spawns.is_empty():
		var idx: int = spawn_idx % delivery_spawns.size()
		last_delivery_spawn_idx = idx
		spawn_pos = delivery_spawns[idx].global_position
	var cargo := DELIVERY_SCENE.instantiate()
	cargo.global_position = spawn_pos
	cargo.spawn_index = last_delivery_spawn_idx
	cargo.kill_y = level_bounds.end.y + 40.0
	cargo.destroyed.connect(_on_delivery_cargo_destroyed)
	pickups_container.call_deferred("add_child", cargo)
	active_cargo = cargo


func _on_delivery_cargo_destroyed(_item: Node2D) -> void:
	if level_finished:
		return
	active_cargo = null
	if delivery_respawns_left > 0:
		delivery_respawns_left -= 1
		var next_idx: int = (last_delivery_spawn_idx + 1) % max(1, delivery_spawns.size())
		_spawn_delivery_cargo(next_idx)
		AudioManager.play_sfx("cargo_respawn", -2.5, 0.04)
		hud.show_toast(Loc.t("toast_cargo_respawn"), Color(1.0, 0.78, 0.25, 1.0))
	else:
		level_finished = true
		player.set_physics_process(false)
		AudioManager.play_sfx("gameover_sting", -2.0, 0.0)
		var lost_coins: int = GameState.run_coins
		GameState.discard_run_coins()
		hud.show_game_over(killed_enemies, total_enemies, lost_coins, Loc.t("gameover_delivery"))


func _on_boss_health_changed(current_hp: float, max_hp_val: float, b_name: String) -> void:
	hud.update_boss_bar(current_hp, max_hp_val, b_name)


func _on_boss_warning(text: String) -> void:
	hud.show_toast(text, Color(1.0, 0.56, 0.18, 1.0), 2.1)


func _on_boss_minion_requested(pos: Vector2) -> void:
	if level_finished or active_boss_minions >= max_boss_minions:
		return
	var scene_to_spawn: PackedScene = boss_minion_scene if boss_minion_scene != null else MINION_VIRUS_SCENE
	var m := scene_to_spawn.instantiate()
	if "is_boss_minion" in m:
		m.set("is_boss_minion", true)
	m.global_position = pos
	active_boss_minions += 1
	enemies_container.call_deferred("add_child", m)
	_connect_enemy(m, true)


func _on_minion_died(enemy: Node2D) -> void:
	active_boss_minions = max(0, active_boss_minions - 1)
	GameState.record_enemy_kill()
	if boss_minions_rewarded < max_boss_minion_coin_drops:
		boss_minions_rewarded += 1
		_grant_enemy_coins(enemy)


func _on_optional_enemy_died(enemy: Node2D) -> void:
	GameState.record_enemy_kill()
	_grant_enemy_coins(enemy)


func _on_coins_changed(banked: int, run_collected: int) -> void:
	hud.update_coins(banked, run_collected)


func _on_player_health_changed(current_hp: float, max_hp: int) -> void:
	hud.update_health(current_hp, max_hp)


func _on_player_shield_changed(ready: bool, ratio: float, lvl: int) -> void:
	hud.update_shield(ready, ratio, lvl)


func _on_player_armor_changed(charges: int) -> void:
	if hud.has_method("update_armor"):
		hud.update_armor(charges)


func _on_player_bullet_time_changed(active: bool, ratio: float, lvl: int) -> void:
	hud.update_bullet_time(active, ratio, lvl)


func _on_player_time_stop_changed(active: bool, ratio: float, unlocked: bool) -> void:
	hud.update_time_stop(active, ratio, unlocked)


func _on_player_regen_changed(ratio: float) -> void:
	hud.update_regen(ratio)


func _on_player_dash_changed(ready: bool, ratio: float, lvl: int) -> void:
	hud.update_dash(ready, ratio, lvl)


func _on_player_weapon_changed(weapon_name: String) -> void:
	hud.update_weapon(weapon_name)


func _on_player_weapon_ammo_changed(weapon_name: String, ammo: int, mag_size: int, reloading: bool, reload_left: float) -> void:
	hud.update_weapon_ammo(weapon_name, ammo, mag_size, reloading, reload_left)


func _on_player_shot_fired(bullet: Node2D) -> void:
	projectiles_container.add_child(bullet)


func _on_enemy_projectile_fired(projectile: Node2D) -> void:
	projectiles_container.add_child(projectile)


func _grant_enemy_coins(enemy: Node2D) -> void:
	var base_reward: int = int(enemy.get("coin_reward")) if "coin_reward" in enemy else 5
	var scaled_reward: int = GameState.scale_coin_reward(base_reward)
	if scaled_reward <= 0:
		return
	if enemy.global_position.y > level_bounds.end.y - 8.0 or (objective_type == ObjectiveType.BOSS_FIGHT and base_reward >= 200):
		GameState.add_run_coins(scaled_reward)
	else:
		_spawn_coins(enemy.global_position, scaled_reward)


func _on_enemy_died(enemy: Node2D) -> void:
	killed_enemies += 1
	GameState.record_enemy_kill()
	hud.update_enemy_counter(killed_enemies, total_enemies)
	_grant_enemy_coins(enemy)

	if not level_finished and objective_type == ObjectiveType.ELIMINATE_ALL and killed_enemies >= total_enemies:
		_win_level()
	elif not level_finished and objective_type == ObjectiveType.BOSS_FIGHT and enemy.has_signal("boss_health_changed"):
		hud.hide_boss_bar()
		var win_key: String = "win_horseman_boss" if secret_stage_id == "horseman_arena" else ("win_goblin_boss" if secret_stage_id == "goblin_lair" else ("win_hell_boss" if secret_stage_id == "hell_3" else ("win_boss4" if level_index >= 40 else "win_boss3" if level_index >= 30 else ("win_boss2" if level_index >= 11 else "win_boss1"))))
		_win_level(Loc.t(win_key))


func _spawn_coins(pos: Vector2, total_value: int) -> void:
	var coin_count: int = clampi(int(ceil(float(total_value) / 10.0)), 1, 5)
	var base_val: int = total_value / coin_count
	var remainder: int = total_value % coin_count
	for i in range(coin_count):
		var coin := COIN_SCENE.instantiate()
		coin.global_position = pos + Vector2(randf_range(-6.0, 6.0), -6.0)
		coin.value = base_val + (1 if i < remainder else 0)
		pickups_container.call_deferred("add_child", coin)


func _on_exit_reached() -> void:
	if level_finished:
		return
	if objective_type == ObjectiveType.REACH_EXIT:
		if level_index == 16 and secret_stage_id.is_empty():
			# End of Sector 16: Hero enters the safehouse -> interactive companion cutscene
			level_finished = true
			player.set_physics_process(false)
			var bonus: int = GameState.scale_coin_reward(completion_coin_bonus)
			GameState.commit_run_coins(bonus)
			if GameState.pending_hell_teleport:
				_trigger_hell_teleport()
				return
			GameState.go_to_sector16_cutscene()
			return
		_win_level()
	elif objective_type == ObjectiveType.DELIVERY:
		if player.carried_cargo != null and is_instance_valid(player.carried_cargo) and player.carried_cargo == active_cargo:
			player.carried_cargo.mark_delivered()
			active_cargo = null
			_win_level()
		else:
			hud.show_toast(Loc.t("toast_need_cargo"), Color(0.95, 0.45, 0.45, 1.0))
			if exit_zone != null and exit_zone.has_method("reset_trigger"):
				exit_zone.reset_trigger()


func _on_kill_zone_entered(body: Node2D) -> void:
	if level_finished or body == null:
		return
	if body == player:
		if player.is_dead:
			return
		# Secret code "platonluchuyfr": jumping into the open 1st pit on Sector 9 (Biome 1, X: 440..540) teleports to Secret Level!
		if level_index == 9 and GameState.platon_code_active and not GameState.secret_friend_helped:
			if player.global_position.x >= 440.0 and player.global_position.x <= 540.0:
				level_finished = true
				# Defer the scene change so the kill-zone physics callback can finish cleanly.
				GameState.call_deferred("go_to_secret_level")
				return
		trigger_pit_fall(body, level_index < 11)
	elif body.has_method("take_damage"):
		body.take_damage(9999)


## Handle contact with a closed-bottom Biome 1 Acid Pit or Biome 2 Trash & Rebar Pit (or fallback KillZone).
## Damages the player by pit_damage and immediately returns them to the last safe ledge so they never softlock inside a pit.
func trigger_pit_fall(body: Node2D, is_acid: bool = true) -> void:
	if level_finished or body == null:
		return
	if body == player:
		if player.is_dead:
			return
		AudioManager.play_sfx("slime_step" if is_acid else "hit_armor_ricochet", -2.5, 0.08)
		player.take_damage(float(pit_damage), Vector2.ZERO, false)
		if not player.is_dead:
			var safe_pos: Vector2 = player.last_safe_position
			if safe_pos.y > level_bounds.end.y - 20.0:
				safe_pos = active_checkpoint_pos if has_checkpoint else spawn_point.global_position
			player.respawn_at(safe_pos)
	elif body.has_method("take_damage"):
		body.take_damage(9999)


func _on_player_died() -> void:
	if level_finished:
		return
	# Mid-level Checkpoint Respawn: revive at last activated beacon with opened gates & progress preserved!
	if has_checkpoint and checkpoint_respawns_left > 0 and player != null and player.has_method("revive_at_checkpoint"):
		checkpoint_respawns_left -= 1
		player.revive_at_checkpoint(active_checkpoint_pos)
		AudioManager.play_sfx("checkpoint_chime", -2.5, 0.04)
		hud.show_toast(Loc.tf("toast_checkpoint_respawn", [checkpoint_respawns_left]), Color(0.45, 0.96, 1.0, 1.0), 2.5)
		return
	level_finished = true
	AudioManager.play_sfx("gameover_sting", -2.0, 0.0)
	var lost_coins: int = GameState.run_coins
	GameState.discard_run_coins()
	hud.show_game_over(killed_enemies, total_enemies, lost_coins)


func _win_level(custom_title: String = "") -> void:
	level_finished = true
	player.set_physics_process(false)
	AudioManager.set_jetpack_active(false)
	if level_index != 27 or not secret_stage_id.is_empty():
		AudioManager.play_sfx("victory_jingle", -2.0, 0.0)
	var bonus: int = GameState.scale_coin_reward(completion_coin_bonus)
	var banked_now: int = GameState.commit_run_coins(bonus)

	# Secret code 'kirieshki': completing all 20 Veteran sectors teleports straight to HELL!
	if secret_stage_id.is_empty() and GameState.pending_hell_teleport:
		_trigger_hell_teleport()
		return

	# Sector 27 is an unavoidable cocoon beat after any successful clear.
	if secret_stage_id.is_empty() and level_index == 27:
		GameState.begin_metro_cocoon_story()
		return

	# Sector 40 has no score screen: the story goes on straight away.
	if secret_stage_id.is_empty() and level_index == GameState.LEVEL_SCENES.size():
		hud.show_toast(custom_title, Color(1.0, 0.82, 0.36, 1.0), 2.4)
		get_tree().create_timer(2.6).timeout.connect(func() -> void:
			if is_instance_valid(self):
				GameState.go_to_finale())
		return

	# Secret Hell & Goblin Lair progression
	var has_next: bool = GameState.has_next_level()
	if secret_stage_id == "hell_1":
		GameState.mark_hell_stage_cleared(1)
		has_next = true
	elif secret_stage_id == "hell_2":
		GameState.mark_hell_stage_cleared(2)
		has_next = true
	elif secret_stage_id == "hell_3":
		# Defeating Hell Lord automatically teleports hero into the Halloween Trophy Room!
		GameState.mark_hell_stage_cleared(3)
		AudioManager.play_sfx("hell_portal", -1.5, 0.02)
		hud.show_toast(Loc.t("win_hell_boss"), Color(1.0, 0.68, 0.22, 1.0), 2.2)
		get_tree().create_timer(1.6).timeout.connect(func() -> void:
			if is_instance_valid(self):
				GameState.go_to_halloween_room()
		)
		return
	elif secret_stage_id == "goblin_lair":
		GameState.unlock_minigun_reward()
		has_next = false
	elif secret_stage_id == "horseman_arena":
		GameState.mark_horseman_defeated()
		has_next = false

	if secret_stage_id.is_empty() and BOSS_FALL_SEC.has(level_index):
		banked_now += await _watch_boss_fall()
		if not is_inside_tree():
			return

	var title_str: String = custom_title if not custom_title.is_empty() else Loc.t("win_sector")
	hud.show_victory(killed_enemies, total_enemies, banked_now, GameState.banked_coins, has_next, title_str)


## The score waits until the boss has collapsed. The win is already saved, so closing the game here loses nothing.
func _watch_boss_fall() -> int:
	for e in enemies_container.get_children():
		if not e.has_signal("boss_health_changed"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
	for p in projectiles_container.get_children():
		p.queue_free()
	player.set("invuln_timer", 99.0)
	player.set("weapons_locked", true)
	player.set_physics_process(true)
	await get_tree().create_timer(BOSS_FALL_SEC[level_index], false).timeout
	if not is_inside_tree():
		return 0
	player.set_physics_process(false)
	AudioManager.set_jetpack_active(false)
	# Coins picked up during the wait belong to the player too.
	return GameState.commit_run_coins() if GameState.run_coins > 0 else 0


## Called by the scripted spider attack just before the Sector 27 beacon.
func finish_sector27_by_ambush() -> void:
	if not level_finished:
		_win_level()


func _trigger_hell_teleport() -> void:
	AudioManager.play_sfx("hell_portal", -1.5, 0.02)
	hud.show_toast(Loc.t("toast_hell_unlocked"), Color(1.0, 0.36, 0.18, 1.0), 2.0)
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if is_instance_valid(self):
			GameState.go_to_hell_level(1)
	)


func _on_restart_requested() -> void:
	get_tree().reload_current_scene()


func _on_shop_requested() -> void:
	GameState.go_to_shop()


func _on_main_menu_requested() -> void:
	GameState.go_to_main_menu()


func _on_next_level_requested() -> void:
	if secret_stage_id == "hell_1":
		GameState.go_to_hell_level(2)
		return
	elif secret_stage_id == "hell_2":
		GameState.go_to_hell_level(3)
		return
	elif secret_stage_id == "hell_3":
		GameState.go_to_halloween_room()
		return
	elif secret_stage_id == "goblin_lair" or secret_stage_id == "horseman_arena":
		GameState.go_to_shop()
		return
	if GameState.current_level_index == 20 and not GameState.metro_comic_seen:
		GameState.go_to_metro_transition()
		return
	if GameState.has_next_level():
		var next_idx: int = GameState.current_level_index + 1
		if GameState.current_level_index == 10 and not GameState.biome2_comic_seen:
			GameState.go_to_biome2_transition()
		else:
			GameState.go_to_level(next_idx)
	else:
		GameState.go_to_shop()

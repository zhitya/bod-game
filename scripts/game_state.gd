extends Node

## Global campaign manager (Sectors 1..20 + Secret Level), 3 Difficulty modes (always NORMAL on launch),
## anti-farm coin economy, shop upgrades (HP, Carbine, Shotgun, Rail-Pulse, Shield, Jetpack, Kolomoychyk),
## secret codes (Sguvno, platonluchuyfr, mamamimi, grid), JSON auto-save persistence, and bullet-time scale.
signal coins_changed(banked: int, run_collected: int)
signal upgrades_changed
signal difficulty_changed(new_difficulty: int)
signal progress_saved(timestamp: String)

enum Difficulty { NORMAL, HARD, VETERAN }
enum KirieshkiStage { LOCKED, ACTIVE, HELL_UNLOCKED, HALLOWEEN_UNLOCKED, GOBLIN_UNLOCKED, MINIGUN_OWNED, HORSEMAN_UNLOCKED, HORSEMAN_DEFEATED }

const VETERAN_TARGET_SECTORS: int = 2
const VETERAN_BOSS_SECTORS: Array[int] = [10, 20]
const VALID_SECRET_CODES: Array[String] = ["sguvno", "platonluchuyfr", "mamamimi", "kirieshki", "kirieshka", "grid"]
const HELL_SCENES: Array[String] = [
	"res://scenes/levels/hell_01.tscn",
	"res://scenes/levels/hell_02.tscn",
	"res://scenes/levels/hell_03_boss.tscn",
]

const SAVE_VERSION: int = 2
const SAVE_PATH: String = "user://save_bod.json"
## Volume and language belong to the device, not to a playthrough: "New game" keeps them.
const SETTINGS_PATH: String = "user://settings_bod.json"
const SAVE_BACKUP_PATH: String = "user://save_bod.json.bak"
const SAVE_TEMP_PATH: String = "user://save_bod.json.tmp"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/main_menu.tscn"
const INTRO_SCENE_PATH: String = "res://scenes/cutscene_intro.tscn"
const CITY_ROAD_SCENE_PATH: String = "res://scenes/cutscene_city_road.tscn"
const METRO_COMIC_SCENE_PATH: String = "res://scenes/cutscene_metro_descent.tscn"
const LAB_ARRIVAL_SCENE_PATH: String = "res://scenes/cutscene_lab_arrival.tscn"
const FINALE_SCENE_PATH: String = "res://scenes/cutscene_finale.tscn"
const ENDLESS_MENU_SCENE_PATH: String = "res://scenes/endless_menu.tscn"
const ENDLESS_ARENA_SCENE_PATH: String = "res://scenes/endless_arena.tscn"
const SHOP_SCENE_PATH: String = "res://scenes/shop_screen.tscn"
const SECRET_LEVEL_PATH: String = "res://scenes/levels/secret_new_year.tscn"
const CUTSCENE_S16_PATH: String = "res://scenes/cutscene_sector16_house.tscn"
const CUTSCENE_METRO_COCOON_PATH: String = "res://scenes/cutscene_metro_cocoon.tscn"
const METRO_SETTLEMENT_PATH: String = "res://scenes/metro_settlement.tscn"
const METRO_STORY_NONE: int = 0
const METRO_STORY_COCOON: int = 1
const METRO_STORY_SETTLEMENT: int = 2
const METRO_STORY_DONE: int = 3
## Survivors grant this permanent Max HP after the Sector 27 sting.
const METRO_SETTLEMENT_HP: int = 2
## Sector 29 buy-back of the weapon the settlement kept: Loc label -> [coins, weapon_id]. About half of the shop price.
const METRO_BUY_BACK: Dictionary = {
	"settle_wpn_minigun": [500, "minigun"],
	"settle_wpn_rpg": [150, "festive_rpg"],
	"settle_wpn_rail3": [475, "rail_rifle_lv3"],
	"settle_wpn_rail2": [350, "rail_rifle_lv2"],
	"settle_wpn_rail1": [275, "rail_rifle_lv1"],
	"settle_wpn_shotgun": [175, "bio_shotgun_lv1"],
	"settle_wpn_carbine3": [200, "uv_carbine_lv3"],
	"settle_wpn_carbine2": [110, "uv_carbine_lv2"],
}
const HALLOWEEN_ROOM_PATH: String = "res://scenes/secret_halloween_room.tscn"
const GOBLIN_LAIR_PATH: String = "res://scenes/levels/secret_goblin_lair.tscn"
const HORSEMAN_ARENA_PATH: String = "res://scenes/levels/secret_horseman_arena.tscn"
const MINIGUN_COST: int = 1000
const MINIGUN_UPGRADE_COSTS: Array[int] = [900, 1500]
const SGUVNO_TEX: Texture2D = preload("res://assets/sprites/enemy_sguvno.png")
const FESTIVE_HAT_TEX: Texture2D = preload("res://assets/sprites/festive_hat_small.png")
const MINI_XMAS_TREE_TEX: Texture2D = preload("res://assets/sprites/prop_mini_xmas_tree.png")
const GARLAND_TEX: Texture2D = preload("res://assets/sprites/festive_garland.png")

## Seasonal override for tests: 0 = automatic system date, 1 = force ON, -1 = force OFF
var force_new_year_override: int = 0

const LEVEL_SCENES: Array[String] = [
	"res://scenes/main.tscn",
	"res://scenes/levels/level_02.tscn",
	"res://scenes/levels/level_03.tscn",
	"res://scenes/levels/level_04.tscn",
	"res://scenes/levels/level_05.tscn",
	"res://scenes/levels/level_06.tscn",
	"res://scenes/levels/level_07.tscn",
	"res://scenes/levels/level_08.tscn",
	"res://scenes/levels/level_09.tscn",
	"res://scenes/levels/level_10_boss.tscn",
	"res://scenes/levels/level_11.tscn",
	"res://scenes/levels/level_12.tscn",
	"res://scenes/levels/level_13.tscn",
	"res://scenes/levels/level_14.tscn",
	"res://scenes/levels/level_15.tscn",
	"res://scenes/levels/level_16.tscn",
	"res://scenes/levels/level_17.tscn",
	"res://scenes/levels/level_18.tscn",
	"res://scenes/levels/level_19.tscn",
	"res://scenes/levels/level_20_boss.tscn",
	"res://scenes/levels/level_21.tscn",
	"res://scenes/levels/level_22.tscn",
	"res://scenes/levels/level_23.tscn",
	"res://scenes/levels/level_24.tscn",
	"res://scenes/levels/level_25.tscn",
	"res://scenes/levels/level_26.tscn",
	"res://scenes/levels/level_27.tscn",
	"res://scenes/levels/level_28.tscn",
	"res://scenes/levels/level_29.tscn",
	"res://scenes/levels/level_30_boss.tscn",
	"res://scenes/levels/level_31.tscn",
	"res://scenes/levels/level_32.tscn",
	"res://scenes/levels/level_33.tscn",
	"res://scenes/levels/level_34.tscn",
	"res://scenes/levels/level_35.tscn",
	"res://scenes/levels/level_36.tscn",
	"res://scenes/levels/level_37.tscn",
	"res://scenes/levels/level_38.tscn",
	"res://scenes/levels/level_39.tscn",
	"res://scenes/levels/level_40_boss.tscn",
]

const HP_UPGRADE_COSTS: Array[int] = [150, 300, 500]
const CARBINE_UPGRADE_COSTS: Array[int] = [220, 400]
const SHIELD_UPGRADE_COSTS: Array[int] = [300, 600]
const SHOTGUN_COST: int = 350
const JETPACK_COST: int = 350
const KOLOMOYCHYK_COST: int = 67

# Biome 2 (Infected City) new weapon and unique upgrades
const RAIL_RIFLE_COSTS: Array[int] = [550, 700, 950]
const SLOWMO_UPGRADE_COSTS: Array[int] = [450, 750]
const DASH_UPGRADE_COSTS: Array[int] = [400, 700]
const JETPACK_MK2_COST: int = 600
const MAGNET_UPGRADE_COSTS: Array[int] = [350, 650]
const TIME_STOP_COST: int = 500
const TIME_STOP_DURATION: float = 3.0
const TIME_STOP_COOLDOWN: float = 14.0

var banked_coins: int = 0
var run_coins: int = 0
var enemy_time_scale: float = 1.0
## Full combat freeze from the shop Time-Stop. Hero movement stays real-time.
var time_stop_active: bool = false
var time_stop_unlocked: bool = false
## Snapshot at campaign run start so replay 10% still applies after commit marks the sector complete.
var campaign_run_is_replay: bool = false
## Separate Endless wallet. Campaign banked_coins are never paid by Endless deaths.
var endless_banked_coins: int = 0
var endless_run_coins: int = 0
var biome2_comic_seen: bool = false
## One-time city-to-metro cutscene after Sector 20.
var metro_comic_seen: bool = false
## One-time lab arrival cutscene after Sector 30.
var lab_comic_seen: bool = false
## The last decision about the formula: "", "destroyed" or "offered". Beating Sector 40 again allows another one.
var lab_ending: String = ""

## Always defaults to NORMAL automatically at game launch!
var difficulty: Difficulty = Difficulty.NORMAL

var current_level_index: int = 1
var highest_unlocked_level: int = 1
var completed_levels: Array[int] = []
var total_kills: int = 0
var last_saved_at: String = ""

var bonus_max_hp: int = 0
var carbine_tier: int = 1
var shotgun_unlocked: bool = false
var shield_level: int = 0
var jetpack_unlocked: bool = false
var equipped_weapon_index: int = 0
var slowmo_level: int = 0

## Biome 2 upgrades & Story Ally Companion
var rail_rifle_tier: int = 0
var dash_level: int = 0
var jetpack_mk2_unlocked: bool = false
var magnet_level: int = 0
var ally_companion_recruited: bool = false
## Metro Sector 27 story: 0 none, 1 cocoon cutscene, 2 settlement, 3 finished.
var metro_story_stage: int = 0
var metro_settlement_hp: int = 0
var metro_help_applied: bool = false
var metro_settlement_room: int = -1
var metro_weapon_removed_label: String = ""
var metro_weapon_returned: bool = false

## Secret codes & Easter-egg progression
var sguvno_mode: bool = false
var platon_code_active: bool = false
var secret_friend_helped: bool = false
var kolomoychyk_unlocked: bool = false
var kolomoychyk_bought: bool = false
## Festive RPG ownership. Kept separate from the Santa skin so the settlement can take the gun only.
var festive_rpg_unlocked: bool = false
var mama_companion_active: bool = false
## Shop code "grid": world-space 16px tile overlay with 64px coordinate labels.
var grid_overlay_active: bool = false

## Kirieshki secret endgame questline (20/20 Veteran -> Hell 1-3 -> Halloween -> Goblin -> Minigun)
var kirieshki_code_active: bool = false
var kirieshki_stage: int = KirieshkiStage.LOCKED
var veteran_completed_levels: Array[int] = []
var hell_highest_unlocked: int = 1
var minigun_unlocked: bool = false
var minigun_tier: int = 1
var horseman_defeated: bool = false
var current_secret_stage: String = ""
var pending_hell_teleport: bool = false

## Persistent Audio Volume settings (0.0..1.0) & UI language ("en" default, "de", "uk")
var vol_master: float = 0.85
var vol_music: float = 0.65
var vol_sfx: float = 0.85
var vol_ambience: float = 0.60
var language: String = "en"
var intro_seen: bool = false

## Endless Mode persistent records (5 biomes: hell, jungle, lab, dungeon, factory)
var selected_endless_biome: String = "hell"
var endless_best_wave_overall: int = 0
var endless_best_biome_overall: String = ""
var endless_total_kills: int = 0
var endless_total_bosses: int = 0
var endless_biome_records: Dictionary = {
	"hell": {"best_wave": 0, "best_kills": 0, "bosses": 0},
	"jungle": {"best_wave": 0, "best_kills": 0, "bosses": 0},
	"lab": {"best_wave": 0, "best_kills": 0, "bosses": 0},
	"dungeon": {"best_wave": 0, "best_kills": 0, "bosses": 0},
	"factory": {"best_wave": 0, "best_kills": 0, "bosses": 0},
}


func _ready() -> void:
	difficulty = Difficulty.NORMAL
	load_progress()
	difficulty = Difficulty.NORMAL


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if has_save_data():
			save_progress()
		get_tree().quit()


func has_save_data() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_BACKUP_PATH) or not completed_levels.is_empty() or banked_coins > 0 or highest_unlocked_level > 1


func is_level_completed(level_idx: int) -> bool:
	return level_idx in completed_levels


func is_level_veteran_completed(level_idx: int) -> bool:
	return level_idx in veteran_completed_levels


func get_veteran_completed_count() -> int:
	return get_veteran_boss_count()


## Count how many required Biome Bosses (Sector 10 & Sector 20) have been cleared on Veteran (0..2).
func get_veteran_boss_count() -> int:
	var c: int = 0
	for b_sec in VETERAN_BOSS_SECTORS:
		if b_sec in veteran_completed_levels:
			c += 1
	return c


func is_veteran_master() -> bool:
	return get_veteran_boss_count() >= VETERAN_BOSS_SECTORS.size()


func is_valid_secret_code(raw_code: String) -> bool:
	return raw_code.strip_edges().to_lower() in VALID_SECRET_CODES


func record_enemy_kill() -> void:
	total_kills += 1


func set_equipped_weapon_index(idx: int) -> void:
	if equipped_weapon_index == idx:
		return
	equipped_weapon_index = max(0, idx)
	save_progress()


func get_resume_level() -> int:
	return clampi(highest_unlocked_level, 1, LEVEL_SCENES.size())


func get_campaign_max_hp() -> int:
	return 5 + bonus_max_hp + metro_settlement_hp + (2 if horseman_defeated else 0)


func get_hero_stats_dict() -> Dictionary:
	var weapons: Array[String] = []
	for w in get_owned_weapons():
		weapons.append(w.weapon_name)
	return {
		"max_hp": get_campaign_max_hp(),
		"move_speed_mult": get_sprint_speed_mult(),
		"shield_level": shield_level,
		"shield_regen_sec": get_shield_regen_seconds(),
		"jetpack_unlocked": jetpack_unlocked,
		"jetpack_mk2_unlocked": jetpack_mk2_unlocked,
		"jetpack_max_fuel_sec": 10.0 if (jetpack_unlocked and jetpack_mk2_unlocked) else (6.5 if jetpack_unlocked else 0.0),
		"slowmo_level": slowmo_level,
		"slowmo_duration_sec": get_slowmo_duration(),
		"time_stop_unlocked": time_stop_unlocked,
		"dash_level": dash_level,
		"dash_cooldown_sec": get_dash_cooldown(),
		"magnet_level": magnet_level,
		"magnet_radius_px": get_magnet_radius(),
		"magnet_coin_mult": get_magnet_coin_mult(),
		"ally_companion_recruited": ally_companion_recruited,
		"owned_weapons": weapons,
	}


func get_hero_summary_text() -> String:
	var parts: Array[String] = []
	parts.append("HP: %d" % get_campaign_max_hp())
	if horseman_defeated:
		parts.append(Loc.t("tag_champion"))
	parts.append("Carbine Mk.%d" % carbine_tier)
	if shotgun_unlocked:
		parts.append("Shotgun")
	if rail_rifle_tier > 0:
		parts.append("Rail Mk.%d" % rail_rifle_tier)
	if festive_rpg_unlocked:
		parts.append(Loc.t("tag_xmas_rpg"))
	if minigun_unlocked:
		parts.append(Loc.t("tag_minigun"))
	if shield_level > 0:
		parts.append(Loc.tf("tag_shield", [shield_level]))
	if jetpack_unlocked:
		parts.append(Loc.t("tag_jetpack_mk2" if jetpack_mk2_unlocked else "tag_jetpack"))
	if slowmo_level > 0:
		parts.append(Loc.tf("tag_slowmo", [slowmo_level]))
	if time_stop_unlocked:
		parts.append(Loc.t("tag_timestop"))
	if dash_level > 0:
		parts.append(Loc.tf("tag_dash", [dash_level]))
	if magnet_level > 0:
		parts.append(Loc.tf("tag_magnet", [magnet_level]))
	if ally_companion_recruited:
		parts.append(Loc.t("tag_ally"))
	return " | ".join(parts)


func is_new_year_date(month: int, day: int) -> bool:
	return (month == 12 and day >= 10) or (month == 1 and day <= 5)


func is_new_year_season() -> bool:
	if force_new_year_override > 0:
		return true
	if force_new_year_override < 0:
		return false
	var dt: Dictionary = Time.get_date_dict_from_system()
	return is_new_year_date(int(dt.get("month", 1)), int(dt.get("day", 1)))


func attach_festive_hat(target: Node2D, offset: Vector2, hat_scale: Vector2 = Vector2.ONE) -> void:
	if target == null or target.get_node_or_null("FestiveHat") != null:
		return
	var hat := Sprite2D.new()
	hat.name = "FestiveHat"
	hat.texture = FESTIVE_HAT_TEX
	hat.position = offset
	hat.scale = hat_scale
	hat.z_index = 4
	target.add_child(hat)


func apply_sguvno_if_active(enemy_sprite: Sprite2D, target_scale: Vector2 = Vector2.ONE) -> bool:
	if not sguvno_mode or enemy_sprite == null:
		return false
	enemy_sprite.texture = SGUVNO_TEX
	enemy_sprite.hframes = 2
	enemy_sprite.vframes = 1
	enemy_sprite.frame = 0
	enemy_sprite.scale = target_scale
	return true


func redeem_code(raw_code: String) -> String:
	var code: String = raw_code.strip_edges().to_lower()
	match code:
		"sguvno":
			sguvno_mode = not sguvno_mode
			save_progress()
			return Loc.t("code_sguvno_on" if sguvno_mode else "code_sguvno_off")
		"platonluchuyfr":
			# Re-entering the code cancels the secret pit teleport. Earned rewards stay.
			platon_code_active = not platon_code_active
			save_progress()
			return Loc.t("code_platon" if platon_code_active else "code_platon_off")
		"mamamimi":
			mama_companion_active = not mama_companion_active
			save_progress()
			return Loc.t("code_mama_on" if mama_companion_active else "code_mama_off")
		"grid":
			grid_overlay_active = not grid_overlay_active
			save_progress()
			return Loc.t("code_grid_on" if grid_overlay_active else "code_grid_off")
		"kirieshki", "kirieshka":
			# Re-entering either alias hides the questline UI. Stage, veteran stars, and the minigun stay saved.
			if kirieshki_code_active:
				kirieshki_code_active = false
				pending_hell_teleport = false
				save_progress()
				return Loc.t("code_kirieshki_off")
			kirieshki_code_active = true
			if kirieshki_stage < KirieshkiStage.ACTIVE:
				kirieshki_stage = KirieshkiStage.ACTIVE
			if is_veteran_master() and kirieshki_stage < KirieshkiStage.HELL_UNLOCKED:
				kirieshki_stage = KirieshkiStage.HELL_UNLOCKED
			save_progress()
			return Loc.t("code_kirieshki")
		_:
			return Loc.tf("code_unknown", [raw_code])


func try_spend_total_coins(cost: int) -> bool:
	if cost <= 0:
		return true
	if banked_coins + run_coins < cost:
		return false
	var from_run: int = min(run_coins, cost)
	run_coins -= from_run
	var rem: int = cost - from_run
	banked_coins -= rem
	save_progress()
	coins_changed.emit(banked_coins, run_coins)
	return true


func mark_secret_friend_helped() -> void:
	secret_friend_helped = true
	save_progress()


func buy_kolomoychyk() -> bool:
	if not kolomoychyk_unlocked or kolomoychyk_bought or not spend_coins(KOLOMOYCHYK_COST):
		return false
	kolomoychyk_bought = true
	festive_rpg_unlocked = true
	save_progress()
	upgrades_changed.emit()
	return true


func set_difficulty(diff: Difficulty) -> void:
	difficulty = diff
	difficulty_changed.emit(int(difficulty))


func get_difficulty_name() -> String:
	match difficulty:
		Difficulty.HARD: return Loc.t("diff_hard")
		Difficulty.VETERAN: return Loc.t("diff_veteran")
		_: return Loc.t("diff_normal")


func get_enemy_hp_mult() -> float:
	match difficulty:
		Difficulty.HARD: return 1.5
		Difficulty.VETERAN: return 2.0
		_: return 1.0


func get_player_shot_damage_mult() -> float:
	return 0.75 if difficulty == Difficulty.VETERAN else 1.0


func get_coin_mult() -> float:
	# Normal and Hard now pay half; Veteran stays at its existing 0.5 rate.
	return 0.5


func is_endless_run() -> bool:
	return current_secret_stage.begins_with("endless_")


func scale_damage_to_player(base_damage: float) -> float:
	if base_damage <= 0.0:
		return 0.0
	match difficulty:
		Difficulty.NORMAL:
			return base_damage
		Difficulty.HARD:
			# Keep fractional SBU rounds (1.3) intact: 1.3 -> 2.6, while 1 -> 2 and 2 -> 3.
			return base_damage * 2.0 if base_damage < 1.8 else (3.0 if is_equal_approx(base_damage, 2.0) else base_damage * 1.5)
		Difficulty.VETERAN:
			return base_damage * 2.0
	return base_damage


func scale_coin_reward(base_coins: int) -> int:
	if base_coins <= 0:
		return 0
	var mult: float = get_coin_mult() * get_magnet_coin_mult()
	if campaign_run_is_replay and current_secret_stage.is_empty():
		mult *= 0.10
	return max(1, int(round(float(base_coins) * mult)))


func start_level_run(level_idx: int = -1) -> void:
	if level_idx >= 1:
		current_level_index = level_idx
	run_coins = 0
	enemy_time_scale = 1.0
	time_stop_active = false
	if is_endless_run():
		endless_run_coins = 0
		campaign_run_is_replay = false
		coins_changed.emit(endless_banked_coins, endless_run_coins)
	else:
		campaign_run_is_replay = level_idx >= 1 and is_level_completed(level_idx) and current_secret_stage.is_empty()
		coins_changed.emit(banked_coins, run_coins)


func add_run_coins(amount: int) -> void:
	if amount <= 0:
		return
	if is_endless_run():
		endless_run_coins += amount
		coins_changed.emit(endless_banked_coins, endless_run_coins)
		return
	run_coins += amount
	coins_changed.emit(banked_coins, run_coins)


func spend_endless_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	if endless_run_coins < amount:
		return false
	endless_run_coins -= amount
	coins_changed.emit(endless_banked_coins, endless_run_coins)
	return true


func commit_run_coins(level_bonus: int = 0) -> int:
	var earned: int = run_coins + max(0, level_bonus)
	banked_coins += earned
	run_coins = 0
	if current_secret_stage.is_empty():
		if not (current_level_index in completed_levels):
			completed_levels.append(current_level_index)
			completed_levels.sort()
		if current_level_index >= highest_unlocked_level and current_level_index < LEVEL_SCENES.size():
			highest_unlocked_level = current_level_index + 1
		# Track Veteran completion across Sectors 1..20; beating Boss 1 (S10) + Boss 2 (S20) unlocks Hell!
		if difficulty == Difficulty.VETERAN and current_level_index >= 1 and current_level_index <= LEVEL_SCENES.size():
			if not (current_level_index in veteran_completed_levels):
				veteran_completed_levels.append(current_level_index)
				veteran_completed_levels.sort()
			if kirieshki_code_active and is_veteran_master() and kirieshki_stage < KirieshkiStage.HELL_UNLOCKED:
				kirieshki_stage = KirieshkiStage.HELL_UNLOCKED
				hell_highest_unlocked = max(hell_highest_unlocked, 1)
				pending_hell_teleport = true
	# Unlock Kolomoychyk in Shop once the player helped the friend and completed the level
	if secret_friend_helped and not kolomoychyk_unlocked:
		kolomoychyk_unlocked = true
	save_progress()
	coins_changed.emit(banked_coins, run_coins)
	return earned


## Coins for a watched reward video. They are saved at once, so a closed game cannot lose them.
func add_ad_reward(amount: int) -> void:
	banked_coins += maxi(0, amount)
	save_progress()
	coins_changed.emit(banked_coins, run_coins)


func discard_run_coins() -> void:
	run_coins = 0
	coins_changed.emit(banked_coins, run_coins)


func spend_coins(cost: int) -> bool:
	if cost <= 0 or banked_coins < cost:
		return false
	banked_coins -= cost
	coins_changed.emit(banked_coins, run_coins)
	return true


func get_next_hp_cost() -> int:
	return -1 if bonus_max_hp >= HP_UPGRADE_COSTS.size() else HP_UPGRADE_COSTS[bonus_max_hp]


func buy_max_hp_upgrade() -> bool:
	var cost: int = get_next_hp_cost()
	if cost < 0 or not spend_coins(cost):
		return false
	bonus_max_hp += 1
	save_progress()
	upgrades_changed.emit()
	return true


func get_next_carbine_cost() -> int:
	var idx: int = carbine_tier - 1
	return -1 if (idx < 0 or idx >= CARBINE_UPGRADE_COSTS.size()) else CARBINE_UPGRADE_COSTS[idx]


func buy_carbine_upgrade() -> bool:
	var cost: int = get_next_carbine_cost()
	if cost < 0 or not spend_coins(cost):
		return false
	carbine_tier += 1
	save_progress()
	upgrades_changed.emit()
	return true


func buy_shotgun() -> bool:
	if shotgun_unlocked or not spend_coins(SHOTGUN_COST):
		return false
	shotgun_unlocked = true
	save_progress()
	upgrades_changed.emit()
	return true


func get_next_shield_cost() -> int:
	return -1 if shield_level >= SHIELD_UPGRADE_COSTS.size() else SHIELD_UPGRADE_COSTS[shield_level]


func buy_shield_upgrade() -> bool:
	var cost: int = get_next_shield_cost()
	if cost < 0 or not spend_coins(cost):
		return false
	shield_level += 1
	save_progress()
	upgrades_changed.emit()
	return true


func get_shield_regen_seconds() -> float:
	if shield_level <= 0:
		return 0.0
	return 14.0 if shield_level == 1 else 10.0


func buy_jetpack() -> bool:
	if jetpack_unlocked or not spend_coins(JETPACK_COST):
		return false
	jetpack_unlocked = true
	save_progress()
	upgrades_changed.emit()
	return true


# --- Biome 2 Weapon & Unique Upgrades ---
func get_next_rail_cost() -> int:
	return -1 if rail_rifle_tier >= RAIL_RIFLE_COSTS.size() else RAIL_RIFLE_COSTS[rail_rifle_tier]


func buy_rail_rifle_upgrade() -> bool:
	var cost: int = get_next_rail_cost()
	if cost < 0 or not spend_coins(cost):
		return false
	rail_rifle_tier += 1
	save_progress()
	upgrades_changed.emit()
	return true


func get_next_slowmo_cost() -> int:
	return -1 if slowmo_level >= SLOWMO_UPGRADE_COSTS.size() else SLOWMO_UPGRADE_COSTS[slowmo_level]


func buy_slowmo_upgrade() -> bool:
	var cost: int = get_next_slowmo_cost()
	if cost < 0 or not spend_coins(cost):
		return false
	slowmo_level += 1
	save_progress()
	upgrades_changed.emit()
	return true


func get_slowmo_duration() -> float:
	if slowmo_level <= 0:
		return 0.0
	return 3.5 if slowmo_level == 1 else 5.0


func get_slowmo_cooldown() -> float:
	if slowmo_level <= 0:
		return 0.0
	return 14.0 if slowmo_level == 1 else 10.0


func buy_time_stop() -> bool:
	if time_stop_unlocked or not spend_coins(TIME_STOP_COST):
		return false
	time_stop_unlocked = true
	save_progress()
	upgrades_changed.emit()
	return true


func get_next_dash_cost() -> int:
	return -1 if dash_level >= DASH_UPGRADE_COSTS.size() else DASH_UPGRADE_COSTS[dash_level]


func buy_dash_upgrade() -> bool:
	var cost: int = get_next_dash_cost()
	if cost < 0 or not spend_coins(cost):
		return false
	dash_level += 1
	save_progress()
	upgrades_changed.emit()
	return true


func get_sprint_speed_mult() -> float:
	if dash_level == 1:
		return 1.18
	if dash_level >= 2:
		return 1.30
	return 1.0


func get_dash_cooldown() -> float:
	if dash_level <= 0:
		return 0.0
	return 2.2 if dash_level == 1 else 1.4


func buy_jetpack_mk2() -> bool:
	if not jetpack_unlocked or jetpack_mk2_unlocked or not spend_coins(JETPACK_MK2_COST):
		return false
	jetpack_mk2_unlocked = true
	save_progress()
	upgrades_changed.emit()
	return true


func get_next_magnet_cost() -> int:
	return -1 if magnet_level >= MAGNET_UPGRADE_COSTS.size() else MAGNET_UPGRADE_COSTS[magnet_level]


func buy_magnet_upgrade() -> bool:
	var cost: int = get_next_magnet_cost()
	if cost < 0 or not spend_coins(cost):
		return false
	magnet_level += 1
	save_progress()
	upgrades_changed.emit()
	return true


func get_magnet_radius() -> float:
	if magnet_level == 1:
		return 160.0
	if magnet_level >= 2:
		return 240.0
	return 72.0


func get_magnet_coin_mult() -> float:
	if magnet_level == 1:
		return 1.25
	if magnet_level >= 2:
		return 1.50
	return 1.0


func get_owned_weapons() -> Array[WeaponData]:
	var list: Array[WeaponData] = []
	var carbine_path: String = "res://resources/weapons/uv_carbine_lv%d.tres" % clampi(carbine_tier, 1, 3)
	var carbine := load(carbine_path) as WeaponData
	if carbine != null:
		list.append(carbine)
	if shotgun_unlocked:
		var sg := load("res://resources/weapons/bio_shotgun_lv1.tres") as WeaponData
		if sg != null:
			list.append(sg)
	if rail_rifle_tier > 0:
		var rail_path: String = "res://resources/weapons/rail_rifle_lv%d.tres" % clampi(rail_rifle_tier, 1, 3)
		var rail := load(rail_path) as WeaponData
		if rail != null:
			list.append(rail)
	if festive_rpg_unlocked:
		var rpg := load("res://resources/weapons/festive_rpg.tres") as WeaponData
		if rpg != null:
			list.append(rpg)
	if minigun_unlocked:
		var mg := load("res://resources/weapons/minigun.tres") as WeaponData
		if mg != null:
			list.append(mg)
	return list


## Single-tier balanced Minigun (v1.6): upgrades removed, always returns -1.
func get_next_minigun_cost() -> int:
	return -1


func buy_minigun_upgrade() -> bool:
	return false


func get_level_path(level_idx: int) -> String:
	var clamped: int = clampi(level_idx, 1, LEVEL_SCENES.size())
	return LEVEL_SCENES[clamped - 1]


func has_next_level() -> bool:
	return current_level_index < LEVEL_SCENES.size()


func go_to_level(level_idx: int) -> void:
	get_tree().paused = false
	current_secret_stage = ""
	current_level_index = clampi(level_idx, 1, LEVEL_SCENES.size())
	time_stop_active = false
	enemy_time_scale = 1.0
	# Resume an interrupted Sector 27 cocoon / settlement beat before any later sector.
	if metro_story_stage == METRO_STORY_COCOON:
		get_tree().change_scene_to_file(CUTSCENE_METRO_COCOON_PATH)
		return
	if metro_story_stage == METRO_STORY_SETTLEMENT:
		get_tree().change_scene_to_file(METRO_SETTLEMENT_PATH)
		return
	# First entry into Biome 2 plays the road-to-the-city cutscene once.
	if current_level_index == 11 and not biome2_comic_seen:
		get_tree().change_scene_to_file(CITY_ROAD_SCENE_PATH)
		return
	# First entry into the metro plays the city-to-metro cutscene once.
	if current_level_index == 21 and not metro_comic_seen:
		get_tree().change_scene_to_file(METRO_COMIC_SCENE_PATH)
		return
	# First entry into the laboratory plays the arrival cutscene once.
	if current_level_index == 31 and not lab_comic_seen:
		get_tree().change_scene_to_file(LAB_ARRIVAL_SCENE_PATH)
		return
	get_tree().change_scene_to_file(get_level_path(current_level_index))


## Launch the city-to-metro cutscene after Sector 20.
func go_to_metro_transition() -> void:
	get_tree().paused = false
	current_secret_stage = ""
	get_tree().change_scene_to_file(METRO_COMIC_SCENE_PATH)


## Finale with the choice after the Head Caretaker.
func go_to_finale() -> void:
	get_tree().paused = false
	current_secret_stage = ""
	get_tree().change_scene_to_file(FINALE_SCENE_PATH)


## Launch the Biome 1 -> Biome 2 cutscene before Sector 11.
func go_to_biome2_transition() -> void:
	get_tree().paused = false
	current_secret_stage = ""
	get_tree().change_scene_to_file(CITY_ROAD_SCENE_PATH)


## Launch one of the 3 secret Hell levels (1..3) under Veteran combat rules.
func go_to_hell_level(hell_idx: int) -> void:
	get_tree().paused = false
	var idx: int = clampi(hell_idx, 1, HELL_SCENES.size())
	current_secret_stage = "hell_%d" % idx
	pending_hell_teleport = false
	difficulty = Difficulty.VETERAN
	difficulty_changed.emit(int(difficulty))
	get_tree().change_scene_to_file(HELL_SCENES[idx - 1])


## Advance Hell questline progression after clearing Hell stage 1, 2, or 3.
func mark_hell_stage_cleared(hell_idx: int) -> void:
	if hell_idx < HELL_SCENES.size():
		hell_highest_unlocked = max(hell_highest_unlocked, hell_idx + 1)
	else:
		hell_highest_unlocked = HELL_SCENES.size()
		if kirieshki_stage < KirieshkiStage.HALLOWEEN_UNLOCKED:
			kirieshki_stage = KirieshkiStage.HALLOWEEN_UNLOCKED
	save_progress()


## Enter the spooky Halloween Trophy Room where the framed Minigun awaits.
func go_to_halloween_room() -> void:
	get_tree().paused = false
	current_secret_stage = "halloween_room"
	get_tree().change_scene_to_file(HALLOWEEN_ROOM_PATH)


## Record that the Goblin stole the purchased Minigun and unlock the Goblin Lair.
func mark_minigun_stolen() -> void:
	if kirieshki_stage < KirieshkiStage.GOBLIN_UNLOCKED:
		kirieshki_stage = KirieshkiStage.GOBLIN_UNLOCKED
	save_progress()


## Enter the Goblin Lair boss arena to confront the Grand Goblin Lord.
func go_to_goblin_lair() -> void:
	get_tree().paused = false
	current_secret_stage = "goblin_lair"
	difficulty = Difficulty.VETERAN
	difficulty_changed.emit(int(difficulty))
	get_tree().change_scene_to_file(GOBLIN_LAIR_PATH)


## Permanently grant the balanced single-tier Minigun AND unlock the Headless Horseman arena!
func unlock_minigun_reward() -> void:
	minigun_unlocked = true
	minigun_tier = 1
	if kirieshki_stage < KirieshkiStage.HORSEMAN_UNLOCKED:
		kirieshki_stage = KirieshkiStage.HORSEMAN_UNLOCKED
	save_progress()
	upgrades_changed.emit()


## Enter the moonlit Halloween Hall boss arena to battle the Headless Horseman.
func go_to_horseman_arena() -> void:
	get_tree().paused = false
	current_secret_stage = "horseman_arena"
	difficulty = Difficulty.VETERAN
	difficulty_changed.emit(int(difficulty))
	get_tree().change_scene_to_file(HORSEMAN_ARENA_PATH)


## Grant permanent Champion rewards after defeating the Headless Horseman (+2 Max HP, 2.2s Minigun reload, +2000 coins).
func mark_horseman_defeated() -> void:
	var first_clear: bool = not horseman_defeated
	horseman_defeated = true
	kirieshki_stage = KirieshkiStage.HORSEMAN_DEFEATED
	if first_clear:
		banked_coins += 2000
	save_progress()
	coins_changed.emit(banked_coins, run_coins)
	upgrades_changed.emit()


## The line as it reads with the companion around, where such a version (<key>_ally) exists.
func story_key(key: String) -> String:
	var own: String = key + "_ally"
	return own if ally_companion_recruited and Loc.STRINGS.has(own) else key


func set_ally_recruited(val: bool) -> void:
	ally_companion_recruited = val
	save_progress()


func go_to_sector16_cutscene() -> void:
	get_tree().change_scene_to_file(CUTSCENE_S16_PATH)


func mark_metro_story_stage(stage: int) -> void:
	metro_story_stage = clampi(stage, METRO_STORY_NONE, METRO_STORY_DONE)
	save_progress()


func begin_metro_cocoon_story() -> void:
	metro_story_stage = METRO_STORY_COCOON
	current_level_index = 27
	save_progress()
	get_tree().change_scene_to_file(CUTSCENE_METRO_COCOON_PATH)


func go_to_metro_settlement() -> void:
	metro_story_stage = METRO_STORY_SETTLEMENT
	save_progress()
	get_tree().change_scene_to_file(METRO_SETTLEMENT_PATH)


func pick_metro_settlement_room() -> int:
	if metro_settlement_room < 0:
		metro_settlement_room = randi() % 4
		save_progress()
	return clampi(metro_settlement_room, 0, 3)


## Strip the single strongest owned weapon. UV Carbine Mk.I always stays so the hero can still shoot.
## Strength order: Minigun, Festive RPG, Rail-Pulse Mk.III..I, Bio-Shotgun, UV Carbine Mk.III..II.
## Santa skin and Horseman/Champion progress stay; only the gun itself is removed.
## Returns a Loc key so the settlement can name the removed weapon in EN/DE/UK.
func strip_strongest_campaign_weapon() -> String:
	if minigun_unlocked:
		minigun_unlocked = false
		return "settle_wpn_minigun"
	if festive_rpg_unlocked:
		festive_rpg_unlocked = false
		return "settle_wpn_rpg"
	if rail_rifle_tier >= 3:
		rail_rifle_tier = 2
		return "settle_wpn_rail3"
	if rail_rifle_tier == 2:
		rail_rifle_tier = 1
		return "settle_wpn_rail2"
	if rail_rifle_tier == 1:
		rail_rifle_tier = 0
		return "settle_wpn_rail1"
	if shotgun_unlocked:
		shotgun_unlocked = false
		return "settle_wpn_shotgun"
	if carbine_tier >= 3:
		carbine_tier = 2
		return "settle_wpn_carbine3"
	if carbine_tier == 2:
		carbine_tier = 1
		return "settle_wpn_carbine2"
	carbine_tier = 1
	return ""


func apply_metro_settlement_help() -> void:
	if metro_help_applied:
		return
	metro_weapon_removed_label = strip_strongest_campaign_weapon()
	metro_settlement_hp = METRO_SETTLEMENT_HP
	metro_help_applied = true
	equipped_weapon_index = 0
	save_progress()
	upgrades_changed.emit()


func get_buy_back_cost() -> int:
	return int(METRO_BUY_BACK.get(metro_weapon_removed_label, [0, ""])[0])


func get_buy_back_weapon_id() -> String:
	return str(METRO_BUY_BACK.get(metro_weapon_removed_label, [0, ""])[1])


## False once it is returned, and also when the shop has already sold the same or a better tier.
func can_buy_back() -> bool:
	if metro_weapon_returned or not METRO_BUY_BACK.has(metro_weapon_removed_label):
		return false
	match metro_weapon_removed_label:
		"settle_wpn_minigun": return not minigun_unlocked
		"settle_wpn_rpg": return not festive_rpg_unlocked
		"settle_wpn_shotgun": return not shotgun_unlocked
	var tier: int = int(metro_weapon_removed_label.right(1))
	return tier > (rail_rifle_tier if metro_weapon_removed_label.begins_with("settle_wpn_rail") else carbine_tier)


## The label stays: the commander names the weapon again when Sector 27 is replayed.
func buy_back_metro_weapon() -> bool:
	if not can_buy_back() or not spend_coins(get_buy_back_cost()):
		return false
	match metro_weapon_removed_label:
		"settle_wpn_minigun": minigun_unlocked = true
		"settle_wpn_rpg": festive_rpg_unlocked = true
		"settle_wpn_shotgun": shotgun_unlocked = true
		_:
			var tier: int = int(metro_weapon_removed_label.right(1))
			if metro_weapon_removed_label.begins_with("settle_wpn_rail"):
				rail_rifle_tier = tier
			else:
				carbine_tier = tier
	metro_weapon_returned = true
	save_progress()
	upgrades_changed.emit()
	return true


func finish_metro_settlement() -> void:
	metro_story_stage = METRO_STORY_DONE
	save_progress()
	go_to_level(28)


func go_to_secret_level() -> void:
	get_tree().change_scene_to_file(SECRET_LEVEL_PATH)


func go_to_main_menu() -> void:
	get_tree().paused = false
	current_secret_stage = ""
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)


## Play the animated intro cutscene (optionally returning to Main Menu on finish).
var intro_return_to_menu: bool = false


func go_to_intro(return_to_menu: bool = false) -> void:
	get_tree().paused = false
	current_secret_stage = ""
	intro_return_to_menu = return_to_menu
	get_tree().change_scene_to_file(INTRO_SCENE_PATH)


func go_to_endless_menu() -> void:
	get_tree().paused = false
	current_secret_stage = ""
	get_tree().change_scene_to_file(ENDLESS_MENU_SCENE_PATH)


func go_to_endless_arena(biome_id: String) -> void:
	get_tree().paused = false
	current_secret_stage = "endless_" + biome_id
	selected_endless_biome = biome_id
	get_tree().change_scene_to_file(ENDLESS_ARENA_SCENE_PATH)


## Record an Endless Mode run on defeat, bank 50% run coins + boss bonus, and return {is_new_overall, is_new_biome, banked_now}.
func record_endless_run(biome_id: String, wave_reached: int, kills: int, bosses_slain: int, bonus_coins: int) -> Dictionary:
	var rec: Dictionary = endless_biome_records.get(biome_id, {"best_wave": 0, "best_kills": 0, "bosses": 0})
	var is_new_biome: bool = wave_reached > int(rec.get("best_wave", 0))
	var is_new_overall: bool = wave_reached > endless_best_wave_overall
	if is_new_biome:
		rec["best_wave"] = wave_reached
	if kills > int(rec.get("best_kills", 0)):
		rec["best_kills"] = kills
	rec["bosses"] = int(rec.get("bosses", 0)) + bosses_slain
	endless_biome_records[biome_id] = rec
	if is_new_overall:
		endless_best_wave_overall = wave_reached
		endless_best_biome_overall = biome_id
	endless_total_kills += kills
	endless_total_bosses += bosses_slain
	# Endless deaths bank leftover run coins into the Endless wallet only.
	var banked_now: int = endless_run_coins + max(0, bonus_coins)
	endless_banked_coins += banked_now
	endless_run_coins = 0
	run_coins = 0
	save_progress()
	coins_changed.emit(endless_banked_coins, endless_run_coins)
	return {"is_new_overall": is_new_overall, "is_new_biome": is_new_biome, "banked_now": banked_now}


func go_to_shop() -> void:
	get_tree().paused = false
	current_secret_stage = ""
	get_tree().change_scene_to_file(SHOP_SCENE_PATH)


func save_progress() -> void:
	last_saved_at = Time.get_datetime_string_from_system(false, true)
	var data := {
		"save_version": SAVE_VERSION,
		"saved_at": last_saved_at,
		"banked_coins": banked_coins,
		"highest_unlocked_level": highest_unlocked_level,
		"current_level_index": current_level_index,
		"completed_levels": completed_levels,
		"total_kills": total_kills,
		"bonus_max_hp": bonus_max_hp,
		"carbine_tier": carbine_tier,
		"shotgun_unlocked": shotgun_unlocked,
		"shield_level": shield_level,
		"jetpack_unlocked": jetpack_unlocked,
		"equipped_weapon_index": equipped_weapon_index,
		"slowmo_level": slowmo_level,
		"time_stop_unlocked": time_stop_unlocked,
		"rail_rifle_tier": rail_rifle_tier,
		"dash_level": dash_level,
		"jetpack_mk2_unlocked": jetpack_mk2_unlocked,
		"magnet_level": magnet_level,
		"ally_companion_recruited": ally_companion_recruited,
		"metro_story_stage": metro_story_stage,
		"metro_settlement_hp": metro_settlement_hp,
		"metro_help_applied": metro_help_applied,
		"metro_settlement_room": metro_settlement_room,
		"metro_weapon_removed_label": metro_weapon_removed_label,
		"metro_weapon_returned": metro_weapon_returned,
		"sguvno_mode": sguvno_mode,
		"platon_code_active": platon_code_active,
		"secret_friend_helped": secret_friend_helped,
		"kolomoychyk_unlocked": kolomoychyk_unlocked,
		"kolomoychyk_bought": kolomoychyk_bought,
		"festive_rpg_unlocked": festive_rpg_unlocked,
		"mama_companion_active": mama_companion_active,
		"grid_overlay_active": grid_overlay_active,
		"kirieshki_code_active": kirieshki_code_active,
		"kirieshki_stage": kirieshki_stage,
		"veteran_completed_levels": veteran_completed_levels,
		"hell_highest_unlocked": hell_highest_unlocked,
		"minigun_unlocked": minigun_unlocked,
		"minigun_tier": minigun_tier,
		"horseman_defeated": horseman_defeated,
		"vol_master": vol_master,
		"vol_music": vol_music,
		"vol_sfx": vol_sfx,
		"vol_ambience": vol_ambience,
		"language": language,
		"intro_seen": intro_seen,
		"biome2_comic_seen": biome2_comic_seen,
		"metro_comic_seen": metro_comic_seen,
		"lab_comic_seen": lab_comic_seen,
		"lab_ending": lab_ending,
		"endless_banked_coins": endless_banked_coins,
		"endless_best_wave_overall": endless_best_wave_overall,
		"endless_best_biome_overall": endless_best_biome_overall,
		"endless_total_kills": endless_total_kills,
		"endless_total_bosses": endless_total_bosses,
		"endless_biome_records": endless_biome_records,
		"hero_stats": get_hero_stats_dict(),
	}
	var json_str: String = JSON.stringify(data, "\t")
	if OS.has_feature("web"):
		# Browser IndexedDB virtual FS: direct write + flush is most reliable!
		var wf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if wf != null:
			wf.store_string(json_str)
			wf.flush()
			wf.close()
		progress_saved.emit(last_saved_at)
		return

	# Atomic write on desktop: write .tmp -> backup current save to .bak -> replace main save
	var tf := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if tf == null:
		return
	tf.store_string(json_str)
	tf.flush()
	tf.close()

	var abs_save: String = ProjectSettings.globalize_path(SAVE_PATH)
	var abs_bak: String = ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
	var abs_tmp: String = ProjectSettings.globalize_path(SAVE_TEMP_PATH)

	if FileAccess.file_exists(SAVE_PATH):
		var cur := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if cur != null:
			var cur_txt: String = cur.get_as_text()
			cur.close()
			var jp := JSON.new()
			if jp.parse(cur_txt) == OK and typeof(jp.data) == TYPE_DICTIONARY:
				var bf := FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
				if bf != null:
					bf.store_string(cur_txt)
					bf.close()
		DirAccess.remove_absolute(abs_save)

	var err: int = DirAccess.rename_absolute(abs_tmp, abs_save)
	if err != OK:
		# Fallback direct write if rename fails on locked filesystem
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(json_str)
			f.close()
		if FileAccess.file_exists(SAVE_TEMP_PATH):
			DirAccess.remove_absolute(abs_tmp)
	progress_saved.emit(last_saved_at)


func _read_save_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var jp := JSON.new()
	if jp.parse(txt) != OK:
		return {}
	return jp.data if typeof(jp.data) == TYPE_DICTIONARY else {}


func load_progress() -> void:
	var d: Dictionary = _read_save_dict(SAVE_PATH)
	if d.is_empty():
		# Automatic corruption recovery from .bak!
		d = _read_save_dict(SAVE_BACKUP_PATH)
	if d.is_empty():
		_load_settings()
		return

	last_saved_at = str(d.get("saved_at", ""))
	banked_coins = int(d.get("banked_coins", 0))
	highest_unlocked_level = clampi(int(d.get("highest_unlocked_level", 1)), 1, LEVEL_SCENES.size())
	current_level_index = clampi(int(d.get("current_level_index", 1)), 1, LEVEL_SCENES.size())
	total_kills = max(0, int(d.get("total_kills", 0)))

	completed_levels.clear()
	var raw_comp: Variant = d.get("completed_levels", null)
	if typeof(raw_comp) == TYPE_ARRAY:
		for item in raw_comp:
			var lvl_i: int = int(item)
			if lvl_i >= 1 and lvl_i <= LEVEL_SCENES.size() and not (lvl_i in completed_levels):
				completed_levels.append(lvl_i)
	elif highest_unlocked_level > 1:
		# Seamless v1 -> v2 migration: mark previously passed levels as completed!
		for i in range(1, highest_unlocked_level):
			completed_levels.append(i)
	completed_levels.sort()
	# New sectors open for saves that had already finished the last sector of an older build.
	while highest_unlocked_level < LEVEL_SCENES.size() and highest_unlocked_level in completed_levels:
		highest_unlocked_level += 1

	bonus_max_hp = clampi(int(d.get("bonus_max_hp", 0)), 0, HP_UPGRADE_COSTS.size())
	carbine_tier = clampi(int(d.get("carbine_tier", 1)), 1, 3)
	shotgun_unlocked = bool(d.get("shotgun_unlocked", false))
	shield_level = clampi(int(d.get("shield_level", 0)), 0, SHIELD_UPGRADE_COSTS.size())
	jetpack_unlocked = bool(d.get("jetpack_unlocked", false))
	equipped_weapon_index = max(0, int(d.get("equipped_weapon_index", 0)))
	slowmo_level = clampi(int(d.get("slowmo_level", 0)), 0, SLOWMO_UPGRADE_COSTS.size())
	time_stop_unlocked = bool(d.get("time_stop_unlocked", false))
	rail_rifle_tier = clampi(int(d.get("rail_rifle_tier", 0)), 0, RAIL_RIFLE_COSTS.size())
	dash_level = clampi(int(d.get("dash_level", 0)), 0, DASH_UPGRADE_COSTS.size())
	jetpack_mk2_unlocked = bool(d.get("jetpack_mk2_unlocked", false))
	magnet_level = clampi(int(d.get("magnet_level", 0)), 0, MAGNET_UPGRADE_COSTS.size())
	ally_companion_recruited = bool(d.get("ally_companion_recruited", false))
	metro_story_stage = clampi(int(d.get("metro_story_stage", 0)), 0, METRO_STORY_DONE)
	metro_settlement_hp = clampi(int(d.get("metro_settlement_hp", 0)), 0, METRO_SETTLEMENT_HP)
	metro_help_applied = bool(d.get("metro_help_applied", false))
	metro_settlement_room = int(d.get("metro_settlement_room", -1))
	metro_weapon_removed_label = str(d.get("metro_weapon_removed_label", ""))
	metro_weapon_returned = bool(d.get("metro_weapon_returned", false))
	sguvno_mode = bool(d.get("sguvno_mode", false))
	platon_code_active = bool(d.get("platon_code_active", false))
	secret_friend_helped = bool(d.get("secret_friend_helped", false))
	kolomoychyk_unlocked = bool(d.get("kolomoychyk_unlocked", false))
	kolomoychyk_bought = bool(d.get("kolomoychyk_bought", false))
	# Old saves tied the RPG to the Santa purchase; keep that gun unless a later strip cleared it.
	festive_rpg_unlocked = bool(d.get("festive_rpg_unlocked", kolomoychyk_bought))
	mama_companion_active = bool(d.get("mama_companion_active", false))
	grid_overlay_active = bool(d.get("grid_overlay_active", false))
	kirieshki_code_active = bool(d.get("kirieshki_code_active", false))
	kirieshki_stage = clampi(int(d.get("kirieshki_stage", KirieshkiStage.LOCKED)), 0, KirieshkiStage.HORSEMAN_DEFEATED)
	hell_highest_unlocked = clampi(int(d.get("hell_highest_unlocked", 1)), 1, HELL_SCENES.size())
	minigun_unlocked = bool(d.get("minigun_unlocked", false))
	var saved_mg_tier: int = clampi(int(d.get("minigun_tier", 1)), 1, 3)
	# Refund coins spent on deprecated Minigun Mk.II / Mk.III upgrades during v1.5 -> v1.6 migration
	if saved_mg_tier == 2:
		banked_coins += 900
	elif saved_mg_tier >= 3:
		banked_coins += 2400
	minigun_tier = 1
	horseman_defeated = bool(d.get("horseman_defeated", false))
	# Auto-unlock Headless Horseman arena for any save that already unlocked the Minigun
	if minigun_unlocked and kirieshki_stage < KirieshkiStage.HORSEMAN_UNLOCKED:
		kirieshki_stage = KirieshkiStage.HORSEMAN_UNLOCKED
	veteran_completed_levels.clear()
	var raw_vet: Variant = d.get("veteran_completed_levels", null)
	if typeof(raw_vet) == TYPE_ARRAY:
		for v_item in raw_vet:
			var vl: int = int(v_item)
			if vl >= 1 and vl <= LEVEL_SCENES.size() and not (vl in veteran_completed_levels):
				veteran_completed_levels.append(vl)
	veteran_completed_levels.sort()
	if kirieshki_code_active and is_veteran_master() and kirieshki_stage < KirieshkiStage.HELL_UNLOCKED:
		kirieshki_stage = KirieshkiStage.HELL_UNLOCKED
	endless_best_wave_overall = max(0, int(d.get("endless_best_wave_overall", 0)))
	endless_best_biome_overall = str(d.get("endless_best_biome_overall", ""))
	endless_total_kills = max(0, int(d.get("endless_total_kills", 0)))
	endless_total_bosses = max(0, int(d.get("endless_total_bosses", 0)))
	var raw_er: Variant = d.get("endless_biome_records", null)
	if typeof(raw_er) == TYPE_DICTIONARY:
		for bid in ["hell", "jungle", "lab", "dungeon", "factory"]:
			if raw_er.has(bid) and typeof(raw_er[bid]) == TYPE_DICTIONARY:
				var bd: Dictionary = raw_er[bid]
				endless_biome_records[bid] = {
					"best_wave": max(0, int(bd.get("best_wave", 0))),
					"best_kills": max(0, int(bd.get("best_kills", 0))),
					"bosses": max(0, int(bd.get("bosses", 0))),
				}
	vol_master = clampf(float(d.get("vol_master", 0.85)), 0.0, 1.0)
	vol_music = clampf(float(d.get("vol_music", 0.65)), 0.0, 1.0)
	vol_sfx = clampf(float(d.get("vol_sfx", 0.85)), 0.0, 1.0)
	vol_ambience = clampf(float(d.get("vol_ambience", 0.60)), 0.0, 1.0)
	var loaded_lang: String = str(d.get("language", "en")).to_lower()
	language = loaded_lang if loaded_lang in ["en", "de", "uk"] else "en"
	intro_seen = bool(d.get("intro_seen", false))
	biome2_comic_seen = bool(d.get("biome2_comic_seen", false))
	metro_comic_seen = bool(d.get("metro_comic_seen", false))
	lab_comic_seen = bool(d.get("lab_comic_seen", false))
	lab_ending = str(d.get("lab_ending", ""))
	endless_banked_coins = max(0, int(d.get("endless_banked_coins", 0)))
	_load_settings()


## The campaign save keeps the same keys for older builds. This file wins when it exists.
func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Settings were not saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({
		"vol_master": vol_master, "vol_music": vol_music, "vol_sfx": vol_sfx, "vol_ambience": vol_ambience,
		"language": language,
	}, "\t"))


func _load_settings() -> void:
	var d: Dictionary = _read_save_dict(SETTINGS_PATH)
	for key in ["vol_master", "vol_music", "vol_sfx", "vol_ambience"]:
		if d.get(key) is float:
			set(key, clampf(d[key], 0.0, 1.0))
	if d.get("language") in ["en", "de", "uk"]:
		language = d["language"]
	var loc_node: Node = get_node_or_null("/root/Loc")
	if loc_node != null:
		loc_node.set("current_language", language)


func reset_progress() -> void:
	StoryBeat.forget()
	banked_coins = 0
	run_coins = 0
	difficulty = Difficulty.NORMAL
	current_level_index = 1
	highest_unlocked_level = 1
	completed_levels.clear()
	total_kills = 0
	last_saved_at = ""
	bonus_max_hp = 0
	carbine_tier = 1
	shotgun_unlocked = false
	shield_level = 0
	jetpack_unlocked = false
	equipped_weapon_index = 0
	slowmo_level = 0
	time_stop_unlocked = false
	rail_rifle_tier = 0
	dash_level = 0
	jetpack_mk2_unlocked = false
	magnet_level = 0
	ally_companion_recruited = false
	metro_story_stage = 0
	metro_settlement_hp = 0
	metro_help_applied = false
	metro_settlement_room = -1
	metro_weapon_removed_label = ""
	metro_weapon_returned = false
	sguvno_mode = false
	platon_code_active = false
	secret_friend_helped = false
	kolomoychyk_unlocked = false
	kolomoychyk_bought = false
	festive_rpg_unlocked = false
	mama_companion_active = false
	grid_overlay_active = false
	kirieshki_code_active = false
	kirieshki_stage = KirieshkiStage.LOCKED
	veteran_completed_levels.clear()
	hell_highest_unlocked = 1
	minigun_unlocked = false
	minigun_tier = 1
	horseman_defeated = false
	intro_seen = false
	biome2_comic_seen = false
	metro_comic_seen = false
	lab_comic_seen = false
	lab_ending = ""
	endless_banked_coins = 0
	endless_run_coins = 0
	time_stop_active = false
	campaign_run_is_replay = false
	current_secret_stage = ""
	pending_hell_teleport = false
	save_settings()
	for p in [SAVE_PATH, SAVE_BACKUP_PATH, SAVE_TEMP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	coins_changed.emit(banked_coins, run_coins)
	upgrades_changed.emit()
	difficulty_changed.emit(int(difficulty))

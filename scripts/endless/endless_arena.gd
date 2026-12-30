extends Node2D

## Endless Mode Arena Controller (5 Biomes: Hell, Jungle, Laboratory, Dungeon, Factory).
## Features:
## - Dynamic per-biome TileSet, background, platforms, ladders, props, enemies, and BGM.
## - Fast escalating waves with edge spawn telegraphs and max 8 active enemies (Web-friendly).
## - Fresh runs start on UV Carbine Mk.I. Endless coins buy the weapon ladder and small upgrades; every 10 waves grants a big draft.
## - Ten-wave echelons use at most 3 neighboring monster types, then rotate. After the roster repeats, HP and damage scale with hero growth.
## - Every 20 waves (20, 40, 60...): Biome-Specific Boss Fight with Boss HP Bar & scaling rewards.
## - On Defeat: Persistent Records screen showing overall & 5-biome records saved in GameState.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const LADDER_SCENE: PackedScene = preload("res://scenes/world/world_ladder.tscn")
const COIN_SCENE: PackedScene = preload("res://scenes/coin.tscn")
const MEDKIT_SCENE: PackedScene = preload("res://scenes/endless/endless_medkit.tscn")
const EXPLOSIVE_SCENE: PackedScene = preload("res://scenes/world/world_explosive_prop.tscn")
const RETICLE_TEX: Texture2D = preload("res://assets/sprites/reticle.png")

const ARENA_W: float = 800.0
const ARENA_H: float = 360.0
const MAX_CONCURRENT_ENEMIES: int = 8
## Shared endless fight budget. Every biome scales its local types to this threat.
const TARGET_WAVE_THREAT: float = 12.0
const TARGET_WAVE_DAMAGE: float = 1.25
const ENDLESS_BOSS_HP: float = 340.0
const ENDLESS_CARBINE_COSTS: Array[int] = [220, 400]
const ENDLESS_SHOTGUN_COST: int = 350
const ENDLESS_RAIL_COSTS: Array[int] = [550, 700, 950]

# Exact user-requested rarity tiers & drop weights: 35.00%, 15.00%, 7.00%, 1.00%, 0.50%
const RARITY_TIERS: Array[Dictionary] = [
	{"id": "normal", "weight": 35.00, "key": "rar_normal", "color": Color(0.78, 0.82, 0.86, 1.0)},
	{"id": "rare", "weight": 15.00, "key": "rar_rare", "color": Color(0.32, 0.74, 1.0, 1.0)},
	{"id": "epic", "weight": 7.00, "key": "rar_epic", "color": Color(0.78, 0.38, 1.0, 1.0)},
	{"id": "legendary", "weight": 1.00, "key": "rar_legendary", "color": Color(1.0, 0.76, 0.20, 1.0)},
	{"id": "mythic", "weight": 0.50, "key": "rar_mythic", "color": Color(1.0, 0.24, 0.44, 1.0)},
]

const UPGRADE_POOL: Dictionary = {
	"normal": ["eu_n_heal", "eu_n_speed", "eu_n_firerate", "eu_n_range"],
	"rare": ["eu_r_maxhp", "eu_r_dmg", "eu_r_pierce", "eu_r_shield"],
	"epic": ["eu_e_twin", "eu_e_vamp", "eu_e_fury"],
	"legendary": ["eu_l_explosive", "eu_l_titan"],
	"mythic": ["eu_m_godslayer", "eu_m_omega"],
}

var biome_id: String = "hell"
var current_wave: int = 0
var wave_enemies_to_spawn: Array[String] = []
var active_enemies: int = 0
var wave_killed: int = 0
var wave_total: int = 0
var total_run_kills: int = 0
var bosses_slain: int = 0
var boss_bonus_coins: int = 0
var run_ended: bool = false
var _between_waves: bool = false
var _wave_countdown: float = 0.0
var _spawn_timer: float = 0.0
var _draft_active: bool = false
var _draft_grace: float = 0.0
var _draft_choices: Array[Dictionary] = []
var _pause_active: bool = false
var _shop_active: bool = false
var _shop_panel: PanelContainer = null
var _start_hero_power: float = 1.0

var _player: CharacterBody2D = null
var _world: Node2D = null
var _enemies_container: Node2D = null
var _projectiles_container: Node2D = null
var _pickups_container: Node2D = null
var _hud: CanvasLayer = null

# HUD widgets
var _hp_label: Label = null
var _hp_bar: HBoxContainer = null
var _shield_label: Label = null
var _weapon_label: Label = null
var _coin_label: Label = null
var _wave_label: Label = null
var _foes_label: Label = null
var _banner_label: Label = null
var _boss_box: VBoxContainer = null
var _boss_name_lbl: Label = null
var _boss_hp_bar: ProgressBar = null
var _reticle: Sprite2D = null
var _draft_panel: PanelContainer = null
var _draft_title_lbl: Label = null
var _draft_cards_row: HBoxContainer = null
var _records_overlay: ColorRect = null
var _pause_overlay: ColorRect = null


func _ready() -> void:
	biome_id = GameState.selected_endless_biome if not GameState.selected_endless_biome.is_empty() else "hell"
	if not (biome_id in ["hell", "jungle", "lab", "dungeon", "factory"]):
		biome_id = "hell"

	# Use fixed NORMAL base combat multipliers so Endless Mode Records are fair across all runs!
	GameState.difficulty = GameState.Difficulty.NORMAL
	GameState.start_level_run(-1)
	GameState.enemy_time_scale = 1.0
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	_build_arena()
	_spawn_player()
	add_to_group("touch_modal")
	_build_hud()
	GridOverlay.attach_to(self, Rect2(0.0, 0.0, ARENA_W, ARENA_H))
	_play_biome_music(false)

	# Begin Wave 1 after a crisp 1.2s intro beat
	_between_waves = true
	_wave_countdown = 1.2
	_show_banner(Loc.tf("endless_wave_incoming", [1]), Color(0.45, 0.96, 1.0, 1.0))


func _exit_tree() -> void:
	get_tree().paused = false
	GameState.enemy_time_scale = 1.0
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _biome_config() -> Dictionary:
	match biome_id:
		"jungle":
			return {
				"tiles": "res://resources/tiles_infected_nature.tres",
				"bg": "res://assets/sprites/endless/bg_endless_jungle.png",
				"ladder_style": 1,
				"bgm": "bgm_biome1_nature",
				"boss_bgm": "bgm_boss1_intervirus",
				"amb": "amb_nature",
				"boss_scene": "res://scenes/boss_inter_virus.tscn",
				"boss_name": Loc.t("boss1_name"),
				"enemies_early": ["res://scenes/enemy_virus.tscn", "res://scenes/enemy_proto_rat.tscn"],
				"enemies_mid": ["res://scenes/enemy_virus2.tscn", "res://scenes/enemy_wulf_infected.tscn"],
				"plats": [[6, 14, 15], [20, 30, 11], [36, 44, 15]],
				"ladders": [[9, 20, 5], [25, 20, 9], [40, 20, 5]],
			}
		"lab":
			return {
				"tiles": "res://resources/tiles_lab.tres",
				"bg": "res://assets/sprites/endless/bg_endless_lab.png",
				"ladder_style": 2,
				"bgm": "bgm_biome4_lab",
				"boss_bgm": "bgm_boss4_caretaker",
				"amb": "amb_lab",
				"boss_scene": "res://scenes/endless/boss_lab_mutant.tscn",
				"boss_name": Loc.t("boss_lab_name"),
				"enemies_early": ["res://scenes/enemy_virus2.tscn", "res://scenes/endless/enemy_lab_drone.tscn"],
				"enemies_mid": ["res://scenes/enemy_infected_man1.tscn", "res://scenes/enemy_infected_sbu.tscn"],
				"plats": [[5, 16, 14], [19, 31, 10], [34, 45, 14]],
				"ladders": [[11, 20, 6], [39, 20, 6]],
			}
		"dungeon":
			return {
				"tiles": "res://resources/tiles_dungeon.tres",
				"bg": "res://assets/sprites/endless/bg_endless_dungeon.png",
				"ladder_style": 0,
				"bgm": "bgm_halloween",
				"boss_bgm": "bgm_boss_goblin",
				"boss_scene": "res://scenes/endless/boss_bone_warden.tscn",
				"boss_name": Loc.t("boss_dungeon_name"),
				"enemies_early": ["res://scenes/endless/enemy_skeleton.tscn", "res://scenes/enemy_proto_rat.tscn"],
				"enemies_mid": ["res://scenes/enemy_imp.tscn", "res://scenes/enemy_infected_man2.tscn"],
				"plats": [[4, 14, 15], [18, 32, 11], [36, 46, 15]],
				"ladders": [[8, 20, 5], [41, 20, 5]],
			}
		"factory":
			return {
				"tiles": "res://resources/tiles_factory.tres",
				"bg": "res://assets/sprites/endless/bg_endless_factory.png",
				"ladder_style": 3,
				"bgm": "bgm_biome2_city",
				"boss_bgm": "bgm_boss2_apc",
				"amb": "amb_city",
				"boss_scene": "res://scenes/boss_military_apc.tscn",
				"boss_name": Loc.t("boss2_name"),
				"enemies_early": ["res://scenes/enemy_infected_man2.tscn", "res://scenes/enemy_infected_man3.tscn"],
				"enemies_mid": ["res://scenes/enemy_infected_soldier.tscn", "res://scenes/enemy_infected_sbu.tscn"],
				"plats": [[4, 16, 14], [34, 46, 14], [19, 31, 11]],
				"ladders": [[9, 20, 6], [40, 20, 6]],
				"drums": true,
			}
		_:
			return {
				"tiles": "res://resources/tiles_hell.tres",
				"bg": "res://assets/sprites/bg_hell_mid.png",
				"sky": "res://assets/sprites/bg_hell_sky.png",
				"ladder_style": 2,
				"bgm": "bgm_hell",
				"boss_bgm": "bgm_boss_hell_lord",
				"boss_scene": "res://scenes/boss_hell_lord.tscn",
				"boss_name": Loc.t("boss_hell_name"),
				"enemies_early": ["res://scenes/enemy_imp.tscn", "res://scenes/endless/enemy_hell_hound.tscn"],
				"enemies_mid": ["res://scenes/enemy_winged_demon.tscn", "res://scenes/endless/enemy_hell_hound.tscn"],
				"plats": [[5, 14, 14], [19, 31, 16], [36, 45, 14]],
				"ladders": [[10, 20, 6], [40, 20, 6]],
			}


func _build_arena() -> void:
	var cfg: Dictionary = _biome_config()
	var pb := Node2D.new()
	pb.z_index = -10
	add_child(pb)

	if cfg.has("sky"):
		var sky_p := Parallax2D.new()
		sky_p.scroll_scale = Vector2(0.1, 0.0)
		sky_p.repeat_size = Vector2(640.0, 0.0)
		sky_p.repeat_times = 3
		var ssp := Sprite2D.new()
		ssp.texture = load(str(cfg["sky"])) as Texture2D
		ssp.centered = false
		sky_p.add_child(ssp)
		pb.add_child(sky_p)

	var bg_p := Parallax2D.new()
	bg_p.scroll_scale = Vector2(0.28, 0.0)
	bg_p.repeat_size = Vector2(640.0, 0.0)
	bg_p.repeat_times = 3
	var bsp := Sprite2D.new()
	bsp.texture = load(str(cfg["bg"])) as Texture2D
	bsp.centered = false
	bg_p.add_child(bsp)
	pb.add_child(bg_p)

	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)

	var tm := TileMapLayer.new()
	tm.tile_set = load(str(cfg["tiles"])) as TileSet
	# Solid arena floor across all 50 tiles (0..49) + left/right walls so no one falls off
	for tx in range(50):
		tm.set_cell(Vector2i(tx, 20), 0, Vector2i(tx % 2, 0))
		tm.set_cell(Vector2i(tx, 21), 0, Vector2i(tx % 2, 1))
		tm.set_cell(Vector2i(tx, 22), 0, Vector2i(tx % 2, 1))
	for ty in range(0, 20):
		tm.set_cell(Vector2i(0, ty), 0, Vector2i(0, 1))
		tm.set_cell(Vector2i(49, ty), 0, Vector2i(0, 1))
	# Elevated biome platforms
	for pl in cfg["plats"]:
		var x1: int = int(pl[0])
		var x2: int = int(pl[1])
		var py: int = int(pl[2])
		for tx in range(x1, x2 + 1):
			var ax: int = 0 if tx == x1 else (2 if tx == x2 else 1)
			tm.set_cell(Vector2i(tx, py), 0, Vector2i(ax, 2))
	# Carve clean 2-tile ladder openings where ladders meet platforms
	for lad in cfg["ladders"]:
		var ltx: int = int(lad[0])
		var ly_bot: int = int(lad[1])
		var lh: int = int(lad[2])
		var l_top: int = ly_bot - lh
		tm.erase_cell(Vector2i(ltx, l_top))
		tm.erase_cell(Vector2i(ltx + 1, l_top))
		var ladder := LADDER_SCENE.instantiate()
		ladder.position = Vector2(float(ltx) * 16.0 + 16.0, float(ly_bot) * 16.0)
		ladder.set("height_tiles", lh)
		ladder.set("style_id", int(cfg["ladder_style"]))
		_world.add_child(ladder)
	_world.add_child(tm)

	if bool(cfg.get("drums", false)):
		for dx in [220.0, 580.0]:
			var drum := EXPLOSIVE_SCENE.instantiate()
			drum.position = Vector2(dx, 320.0)
			drum.set("biome_style", 2)
			_world.add_child(drum)

	var entities := Node2D.new()
	entities.name = "Entities"
	add_child(entities)
	_enemies_container = Node2D.new()
	_enemies_container.name = "Enemies"
	entities.add_child(_enemies_container)

	_projectiles_container = Node2D.new()
	_projectiles_container.name = "Projectiles"
	add_child(_projectiles_container)

	_pickups_container = Node2D.new()
	_pickups_container.name = "Pickups"
	add_child(_pickups_container)


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	_player.position = Vector2(400.0, 312.0)
	$Entities.add_child(_player)
	_player.set_level_bounds(Rect2(0.0, 0.0, ARENA_W, ARENA_H))
	_player.health_changed.connect(_on_player_hp)
	_player.shield_changed.connect(_on_player_shield)
	_player.weapon_changed.connect(_on_player_weapon)
	_player.weapon_ammo_changed.connect(_on_player_weapon_ammo)
	_player.shot_fired.connect(func(b: Node2D) -> void: _projectiles_container.add_child(b))
	_player.died.connect(_on_player_died)
	_start_hero_power = _hero_power()


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)

	# Top bar (left: HP/Shield/Coins/Weapon | right: Biome/Wave/Foes)
	var top := HBoxContainer.new()
	top.offset_left = 10.0
	top.offset_top = 6.0
	top.offset_right = 630.0
	top.offset_bottom = 84.0
	_hud.add_child(top)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 2)
	top.add_child(left_v)

	_hp_label = _make_hud_lbl(10, Color(0.92, 0.98, 1.0, 1.0))
	left_v.add_child(_hp_label)
	_hp_bar = HBoxContainer.new()
	_hp_bar.add_theme_constant_override("separation", 3)
	left_v.add_child(_hp_bar)
	_shield_label = _make_hud_lbl(9, Color(0.42, 0.96, 1.0, 1.0))
	_shield_label.visible = false
	left_v.add_child(_shield_label)
	_coin_label = _make_hud_lbl(9, Color(0.96, 0.78, 0.24, 1.0))
	left_v.add_child(_coin_label)
	_weapon_label = _make_hud_lbl(9, Color(0.65, 0.94, 1.0, 1.0))
	left_v.add_child(_weapon_label)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 2)
	top.add_child(right_v)

	var b_lbl := _make_hud_lbl(10, Color(0.88, 0.92, 0.90, 1.0))
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b_lbl.text = Loc.t("endless_biome_" + biome_id).to_upper()
	right_v.add_child(b_lbl)

	_wave_label = _make_hud_lbl(11, Color(1.0, 0.84, 0.30, 1.0))
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_v.add_child(_wave_label)

	_foes_label = _make_hud_lbl(9, Color(0.82, 0.46, 0.98, 1.0))
	_foes_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_v.add_child(_foes_label)

	# Centered wave / boss announcement banner
	_banner_label = _make_hud_lbl(12, Color(1.0, 0.85, 0.32, 1.0))
	_banner_label.offset_left = 40.0
	_banner_label.offset_top = 86.0
	_banner_label.offset_right = 600.0
	_banner_label.offset_bottom = 112.0
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.visible = false
	_hud.add_child(_banner_label)

	# Boss HP bar (bottom center)
	_boss_box = VBoxContainer.new()
	_boss_box.offset_left = 140.0
	_boss_box.offset_top = 310.0
	_boss_box.offset_right = 500.0
	_boss_box.offset_bottom = 342.0
	_boss_box.visible = false
	_hud.add_child(_boss_box)
	_boss_name_lbl = _make_hud_lbl(10, Color(1.0, 0.44, 0.95, 1.0))
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name_lbl)
	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_boss_hp_bar.show_percentage = false
	_boss_box.add_child(_boss_hp_bar)
	_place_boss_box()
	TouchControls.settings_changed.connect(_place_boss_box)

	# TOP-OF-SCREEN Every-5-Waves 3-Card Rarity Upgrade Draft Panel!
	_draft_panel = PanelContainer.new()
	_draft_panel.offset_left = 26.0
	_draft_panel.offset_top = 10.0
	_draft_panel.offset_right = 614.0
	_draft_panel.offset_bottom = 152.0
	_draft_panel.visible = false
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.05, 0.06, 0.10, 0.95)
	dsb.border_width_left = 2
	dsb.border_width_top = 2
	dsb.border_width_right = 2
	dsb.border_width_bottom = 2
	dsb.border_color = Color(0.42, 0.92, 1.0, 0.95)
	dsb.corner_radius_top_left = 4
	dsb.corner_radius_top_right = 4
	dsb.corner_radius_bottom_left = 4
	dsb.corner_radius_bottom_right = 4
	_draft_panel.add_theme_stylebox_override("panel", dsb)
	_hud.add_child(_draft_panel)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 10)
	dm.add_theme_constant_override("margin_top", 8)
	dm.add_theme_constant_override("margin_right", 10)
	dm.add_theme_constant_override("margin_bottom", 8)
	_draft_panel.add_child(dm)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	dm.add_child(dv)

	_draft_title_lbl = _make_hud_lbl(10, Color(1.0, 0.88, 0.36, 1.0))
	_draft_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(_draft_title_lbl)

	_draft_cards_row = HBoxContainer.new()
	_draft_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_draft_cards_row.add_theme_constant_override("separation", 8)
	dv.add_child(_draft_cards_row)

	# Pause overlay
	_build_pause_overlay()

	# Reticle
	_reticle = Sprite2D.new()
	_reticle.texture = RETICLE_TEX
	_reticle.z_index = 25
	_hud.add_child(_reticle)

	_on_player_hp(_player.current_hp, _player.max_hp)
	_on_player_weapon(_player.weapon.weapon_name)
	_update_coins_hud()
	_update_wave_hud()


## Same rule as in the campaign HUD: on touch the floor strip belongs to the thumbs.
func _place_boss_box() -> void:
	var touch: bool = TouchControls.is_enabled()
	_boss_box.offset_top = 58.0 if touch else 310.0
	_boss_box.offset_bottom = 78.0 if touch else 342.0
	_boss_box.add_theme_constant_override("separation", 0 if touch else 4)
	_boss_name_lbl.add_theme_font_size_override("font_size", 9 if touch else 10)
	_boss_hp_bar.custom_minimum_size.y = 6.0 if touch else 12.0
	# The hidden percent text would keep the bar taller than that.
	if touch:
		_boss_hp_bar.add_theme_font_size_override("font_size", 1)
	else:
		_boss_hp_bar.remove_theme_font_size_override("font_size")


func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.05, 0.04, 0.08, 0.80)
	_pause_overlay.visible = false
	_hud.add_child(_pause_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(cc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(240.0, 0.0)
	vb.add_theme_constant_override("separation", 7)
	cc.add_child(vb)

	var tl := _make_hud_lbl(16, Color(0.42, 0.96, 1.0, 1.0))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.text = Loc.t("pause_title")
	vb.add_child(tl)

	var r_btn := Button.new()
	r_btn.text = Loc.t("pause_resume")
	UiIcons.set_btn_icon(r_btn, UiIcons.PLAY)
	r_btn.pressed.connect(func() -> void: _set_paused(false))
	vb.add_child(r_btn)

	var t_btn := Button.new()
	t_btn.name = "TouchBtn"
	t_btn.text = Loc.t("touch_btn")
	t_btn.visible = TouchControls.is_enabled()
	t_btn.pressed.connect(TouchControls.open_settings)
	TouchControls.settings_changed.connect(_show_touch_btn.bind(t_btn))
	vb.add_child(t_btn)

	var b_btn := Button.new()
	b_btn.text = Loc.t("endless_btn_biomes")
	b_btn.pressed.connect(func() -> void: _set_paused(false); GameState.go_to_endless_menu())
	vb.add_child(b_btn)

	var m_btn := Button.new()
	m_btn.text = Loc.t("pause_menu")
	m_btn.pressed.connect(func() -> void: _set_paused(false); GameState.go_to_main_menu())
	vb.add_child(m_btn)


func _make_hud_lbl(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.09, 1.0))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _play_biome_music(is_boss: bool) -> void:
	var cfg: Dictionary = _biome_config()
	AudioManager.play_music(str(cfg["boss_bgm"] if is_boss else cfg["bgm"]))
	AudioManager.play_ambience(str(cfg.get("amb", "")))


func _process(delta: float) -> void:
	if _reticle != null:
		_reticle.visible = not run_ended and not _draft_active and not _pause_active and not _shop_active
		if _reticle.visible and TouchControls.is_playing():
			_reticle.visible = TouchControls.fire_held
			_reticle.position = TouchControls.reticle_position()
		elif _reticle.visible:
			_reticle.position = get_viewport().get_mouse_position()

	if _draft_active:
		if _draft_grace > 0.0:
			_draft_grace = max(0.0, _draft_grace - delta)
		return

	if _shop_active or run_ended or _pause_active:
		return

	if _between_waves:
		_wave_countdown -= delta
		if _wave_countdown <= 0.0:
			_between_waves = false
			_banner_label.visible = false
			_start_next_wave()
		return

	# Gradually spawn queued enemies up to MAX_CONCURRENT_ENEMIES
	if not wave_enemies_to_spawn.is_empty() and active_enemies < MAX_CONCURRENT_ENEMIES:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = max(0.32, 0.85 - float(current_wave) * 0.015)
			var scene_p: String = wave_enemies_to_spawn.pop_front()
			_spawn_wave_enemy(scene_p)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _shop_active:
			if event.physical_keycode in [KEY_B, KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
				_close_endless_shop()
				get_viewport().set_input_as_handled()
			return
		if _draft_active and _draft_grace <= 0.0:
			if event.physical_keycode == KEY_1:
				_pick_draft_upgrade(0)
				get_viewport().set_input_as_handled()
			elif event.physical_keycode == KEY_2:
				_pick_draft_upgrade(1)
				get_viewport().set_input_as_handled()
			elif event.physical_keycode == KEY_3:
				_pick_draft_upgrade(2)
				get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_ESCAPE and not run_ended:
			_set_paused(not _pause_active)
			get_viewport().set_input_as_handled()


## A method, not a lambda: the connection must end together with the arena.
func _show_touch_btn(b: Button) -> void:
	b.visible = TouchControls.is_enabled()


func is_touch_modal() -> bool:
	return _draft_active or _shop_active or run_ended


func pause_for_background() -> void:
	if not _pause_active and not run_ended:
		_set_paused(true)


func _set_paused(p: bool) -> void:
	_pause_active = p
	get_tree().paused = p
	AudioManager.set_pause_fx(p)
	TouchFit.fit(_pause_overlay, 28.0)
	_pause_overlay.visible = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_HIDDEN


func _start_next_wave() -> void:
	current_wave += 1
	wave_killed = 0
	active_enemies = 0
	wave_enemies_to_spawn.clear()

	var cfg: Dictionary = _biome_config()
	var is_boss_wave: bool = (current_wave % 20 == 0)

	if is_boss_wave:
		wave_total = 1
		_play_biome_music(true)
		_show_banner(Loc.tf("endless_boss_incoming", [current_wave, str(cfg["boss_name"])]), Color(1.0, 0.36, 0.32, 1.0))
		_spawn_biome_boss(cfg)
	else:
		_play_biome_music(false)
		var count: int = clampi(4 + int(float(current_wave) * 0.85), 4, 24)
		wave_total = count
		var pool: Array = _echelon_pool(cfg)
		for _i in range(count):
			wave_enemies_to_spawn.append(str(pool[randi() % pool.size()]))
		_spawn_timer = 0.15

	_update_wave_hud()


func _spawn_wave_enemy(scene_path: String) -> void:
	var ps := load(scene_path) as PackedScene
	if ps == null:
		return
	var e := ps.instantiate() as Node2D
	e.position = _pick_spawn_point()
	var hp_scale: float = _wave_power_scale(scene_path)
	if "max_hp" in e:
		e.set("max_hp", float(e.get("max_hp")) * hp_scale)
	var dmg_scale: float = _wave_damage_scale(scene_path)
	if "contact_damage" in e:
		e.set("contact_damage", max(1, int(round(float(e.get("contact_damage")) * dmg_scale))))
	if "projectile_damage" in e:
		e.set("projectile_damage", max(1, int(round(float(e.get("projectile_damage")) * dmg_scale))))
	_enemies_container.add_child(e)
	active_enemies += 1
	if e.has_signal("died"):
		e.died.connect(_on_enemy_died)
	if e.has_signal("projectile_fired"):
		e.projectile_fired.connect(func(p: Node2D) -> void: _projectiles_container.add_child(p))


func _spawn_biome_boss(cfg: Dictionary) -> void:
	var ps := load(str(cfg["boss_scene"])) as PackedScene
	if ps == null:
		return
	var b := ps.instantiate() as Node2D
	b.position = Vector2(630.0, 316.0)
	var cycle: int = max(1, current_wave / 20)
	var mult: float = 1.0 + float(cycle - 1) * 0.45
	# Shared boss HP so wave 20/40/60 is the same budget on every map. Attacks stay biome-local.
	var shared_boss_hp: float = ENDLESS_BOSS_HP * mult
	_enemies_container.add_child(b)
	# Boss _ready copies its own HP, so apply the shared pool after it enters the tree.
	if "fixed_max_hp" in b:
		b.set("fixed_max_hp", int(round(shared_boss_hp)))
	if "base_max_hp" in b:
		b.set("base_max_hp", int(round(shared_boss_hp)))
	if "max_hp" in b:
		b.set("max_hp", shared_boss_hp)
	if "scaled_max_hp" in b:
		b.set("scaled_max_hp", shared_boss_hp)
	if "hp" in b:
		b.set("hp", shared_boss_hp)
	active_enemies += 1
	if b.has_signal("died"):
		b.died.connect(_on_boss_died)
	if b.has_signal("projectile_fired"):
		b.projectile_fired.connect(func(p: Node2D) -> void: _projectiles_container.add_child(p))
	if b.has_signal("boss_health_changed"):
		b.boss_health_changed.connect(_on_boss_hp)
		_boss_box.visible = true
		_boss_name_lbl.text = "%s (W%d)" % [str(cfg["boss_name"]), current_wave]
		var max_h: float = float(b.get("scaled_max_hp")) if "scaled_max_hp" in b else 350.0
		_boss_hp_bar.max_value = max(1.0, max_h)
		_boss_hp_bar.value = max_h
	if b.has_signal("minion_spawn_requested"):
		b.minion_spawn_requested.connect(_on_boss_minion)


func _on_boss_minion(pos: Vector2) -> void:
	if active_enemies >= MAX_CONCURRENT_ENEMIES:
		return
	var cfg: Dictionary = _biome_config()
	var pool: Array = cfg["enemies_early"]
	var ps := load(str(pool[0])) as PackedScene
	if ps == null:
		return
	var m := ps.instantiate() as Node2D
	m.position = pos
	_enemies_container.add_child(m)
	active_enemies += 1
	if m.has_signal("died"):
		m.died.connect(func(_e: Node2D) -> void:
			active_enemies = max(0, active_enemies - 1)
			total_run_kills += 1
			if _player != null and _player.has_method("notify_enemy_kill"):
				_player.notify_enemy_kill()
		)


func _on_boss_hp(cur: float, mx: float, bname: String) -> void:
	_boss_box.visible = true
	_boss_name_lbl.text = "%s (%d / %d HP)" % [bname, int(ceil(cur)), int(ceil(mx))]
	_boss_hp_bar.max_value = max(1.0, mx)
	_boss_hp_bar.value = clampf(cur, 0.0, mx)


func _on_enemy_died(enemy: Node2D) -> void:
	active_enemies = max(0, active_enemies - 1)
	wave_killed += 1
	total_run_kills += 1
	if _player != null and _player.has_method("notify_enemy_kill"):
		_player.notify_enemy_kill()
	var reward: int = int(enemy.get("coin_reward")) if "coin_reward" in enemy else 6
	_spawn_coins(enemy.global_position, max(2, reward))
	_update_wave_hud()
	if wave_killed >= wave_total and wave_enemies_to_spawn.is_empty():
		_on_wave_cleared()


func _on_boss_died(_boss: Node2D) -> void:
	active_enemies = max(0, active_enemies - 1)
	wave_killed = wave_total
	total_run_kills += 1
	bosses_slain += 1
	boss_bonus_coins += 250
	_boss_box.visible = false
	AudioManager.play_sfx("victory_jingle", -2.0, 0.0)
	if _player != null and _player.has_method("add_run_max_hp"):
		_player.add_run_max_hp(1, true)
	_show_banner(Loc.t("endless_boss_cleared"), Color(0.45, 0.98, 0.65, 1.0))
	_on_wave_cleared()


func _on_wave_cleared() -> void:
	# Every 3 waves drop a Bio-Medkit at arena center for survival pacing
	if current_wave % 3 == 0 and current_wave % 5 != 0:
		var mk := MEDKIT_SCENE.instantiate()
		mk.position = Vector2(400.0, 304.0)
		_pickups_container.call_deferred("add_child", mk)

	# Every 10 waves: big rarity upgrade. Other clears open the Endless coin shop.
	if current_wave % 10 == 0:
		_open_upgrade_draft()
		return
	_open_endless_shop()


func _schedule_next_wave() -> void:
	_between_waves = true
	_wave_countdown = 2.4
	var next_w: int = current_wave + 1
	_show_banner(Loc.tf("endless_wave_incoming", [next_w]), Color(0.45, 0.96, 1.0, 1.0))


## Roll 3 weighted rarity upgrades using exact 35.00% / 15.00% / 7.00% / 1.00% / 0.50% odds and show top bar!
func _open_upgrade_draft() -> void:
	_draft_active = true
	_draft_grace = 0.30
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_draft_panel.visible = true
	_draft_title_lbl.text = Loc.tf("endless_draft_title", [current_wave])

	for c in _draft_cards_row.get_children():
		c.queue_free()
	_draft_choices.clear()

	var used_ids: Array[String] = []
	for slot in range(3):
		var tier: Dictionary = _roll_rarity_tier()
		var tid: String = str(tier["id"])
		var pool: Array = UPGRADE_POOL[tid]
		var upg_key: String = str(pool[randi() % pool.size()])
		# Avoid exact duplicates in the same 3-card draft when possible
		for _retry in range(4):
			if not (upg_key in used_ids):
				break
			upg_key = str(pool[randi() % pool.size()])
		used_ids.append(upg_key)
		var choice := {"tier": tier, "upg_key": upg_key}
		_draft_choices.append(choice)

		var col: Color = tier["color"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 8)
		btn.add_theme_color_override("font_color", col)
		btn.text = "[%d] %s\n%s" % [slot + 1, Loc.t(str(tier["key"])), Loc.t(upg_key)]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.10, 0.14, 0.96)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = col
		sb.corner_radius_top_left = 3
		sb.corner_radius_top_right = 3
		sb.corner_radius_bottom_left = 3
		sb.corner_radius_bottom_right = 3
		btn.add_theme_stylebox_override("normal", sb)
		var idx_copy: int = slot
		btn.pressed.connect(func() -> void: _pick_draft_upgrade(idx_copy))
		_draft_cards_row.add_child(btn)
	TouchFit.fit(_draft_cards_row, 28.0)


func _roll_rarity_tier() -> Dictionary:
	# Exact relative drop weights: Normal 35.00, Rare 15.00, Epic 7.00, Legendary 1.00, Mythic 0.50
	# Subtle late-wave luck boost after Wave 15 so deeper waves feel progressively more rewarding!
	var wave_luck: float = max(0.0, float(current_wave - 10) * 0.04)
	var weights: Array[float] = [
		35.00,
		15.00 + wave_luck * 1.5,
		7.00 + wave_luck * 1.2,
		1.00 + wave_luck * 0.45,
		0.50 + wave_luck * 0.25,
	]
	var total: float = 0.0
	for w in weights:
		total += w
	var roll: float = randf() * total
	var acc: float = 0.0
	for i in range(RARITY_TIERS.size()):
		acc += weights[i]
		if roll <= acc:
			return RARITY_TIERS[i]
	return RARITY_TIERS[0]


func _pick_draft_upgrade(slot: int) -> void:
	if not _draft_active or slot < 0 or slot >= _draft_choices.size():
		return
	var upg_key: String = str(_draft_choices[slot]["upg_key"])
	_apply_endless_upgrade(upg_key)
	AudioManager.play_sfx("shop_buy", -2.5, 0.05)
	_draft_active = false
	_draft_panel.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_schedule_next_wave()


func _apply_endless_upgrade(upg_key: String) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	match upg_key:
		"eu_n_heal":
			_player.heal(2)
		"eu_n_speed":
			_player.run_speed_mult += 0.10
		"eu_n_firerate":
			_player.run_fire_rate_mult += 0.12
		"eu_n_range":
			_player.run_range_mult += 0.18
		"eu_r_maxhp":
			_player.add_run_max_hp(1, true)
		"eu_r_dmg":
			_player.run_damage_mult += 0.22
		"eu_r_pierce":
			_player.run_extra_pierce += 1
		"eu_r_shield":
			_player.grant_run_shield(8.0)
		"eu_e_twin":
			_player.run_extra_pellets += 1
		"eu_e_vamp":
			_player.run_vampiric_step = 8 if _player.run_vampiric_step <= 0 else max(4, _player.run_vampiric_step - 2)
		"eu_e_fury":
			_player.run_damage_mult += 0.35
			_player.run_fire_rate_mult += 0.18
		"eu_l_explosive":
			_player.run_explosive_radius = max(_player.run_explosive_radius, 26.0)
		"eu_l_titan":
			_player.add_run_max_hp(3, true)
			_player.run_damage_mult += 0.45
		"eu_m_godslayer":
			_player.run_damage_mult += 0.80
			_player.run_fire_rate_mult += 0.35
			_player.run_extra_pierce += 2
			_player.heal(_player.max_hp)
		"eu_m_omega":
			_player.run_extra_pellets += 2
			_player.run_explosive_radius = max(_player.run_explosive_radius, 28.0)
			_player.add_run_max_hp(3, true)


func _on_player_died() -> void:
	if run_ended:
		return
	run_ended = true
	_draft_active = false
	_draft_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.play_sfx("gameover_sting", -2.0, 0.0)
	var res: Dictionary = GameState.record_endless_run(biome_id, current_wave, total_run_kills, bosses_slain, boss_bonus_coins)
	_show_records_overlay(res)


func _show_records_overlay(res: Dictionary) -> void:
	_records_overlay = ColorRect.new()
	_records_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_records_overlay.color = Color(0.04, 0.04, 0.08, 0.88)
	_hud.add_child(_records_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_records_overlay.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 0.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.13, 0.96)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(1.0, 0.78, 0.28, 0.95)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	m.add_child(vb)

	var title := _make_hud_lbl(17, Color(0.96, 0.42, 0.48, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = Loc.t("endless_gameover_title")
	vb.add_child(title)

	if bool(res.get("is_new_overall", false)) or bool(res.get("is_new_biome", false)):
		var nr := HBoxContainer.new()
		nr.alignment = BoxContainer.ALIGNMENT_CENTER
		nr.add_theme_constant_override("separation", 5)
		nr.add_child(UiIcons.make_icon_rect(UiIcons.CROWN, "RecCrown"))
		var nrl := _make_hud_lbl(11, Color(1.0, 0.86, 0.30, 1.0))
		nrl.text = Loc.t("endless_new_record")
		nr.add_child(nrl)
		vb.add_child(nr)

	var sum_lbl := _make_hud_lbl(9, Color(0.92, 0.95, 0.94, 1.0))
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sum_lbl.text = Loc.tf("endless_run_summary", [
		Loc.t("endless_biome_" + biome_id), current_wave, total_run_kills, bosses_slain, int(res.get("banked_now", 0))
	])
	vb.add_child(sum_lbl)

	var rec_hdr := _make_hud_lbl(9, Color(0.54, 0.92, 1.0, 1.0))
	rec_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rec_hdr.text = Loc.t("endless_records_hdr")
	vb.add_child(rec_hdr)

	# 5-Biome Persistent Records Grid
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)
	for bid in ["hell", "jungle", "lab", "dungeon", "factory"]:
		var rec: Dictionary = GameState.endless_biome_records.get(bid, {"best_wave": 0, "best_kills": 0, "bosses": 0})
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := _make_hud_lbl(9, Color(1.0, 0.86, 0.38, 1.0) if bid == biome_id else Color(0.84, 0.90, 0.92, 1.0))
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.text = Loc.t("endless_biome_" + bid)
		box.add_child(nl)
		var vl := _make_hud_lbl(8, Color(0.62, 0.96, 0.72, 1.0))
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vl.text = "W%d | %dK" % [int(rec.get("best_wave", 0)), int(rec.get("best_kills", 0))]
		box.add_child(vl)
		row.add_child(box)

	# Action buttons
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 10)
	vb.add_child(btns)

	var retry := Button.new()
	retry.text = Loc.t("btn_retry")
	UiIcons.set_btn_icon(retry, UiIcons.PLAY)
	retry.pressed.connect(func() -> void: GameState.go_to_endless_arena(biome_id))
	btns.add_child(retry)

	var biomes_b := Button.new()
	biomes_b.text = Loc.t("endless_btn_biomes")
	UiIcons.set_btn_icon(biomes_b, UiIcons.DICE)
	biomes_b.pressed.connect(func() -> void: GameState.go_to_endless_menu())
	btns.add_child(biomes_b)

	var shop_b := Button.new()
	shop_b.text = Loc.t("btn_base_shop")
	shop_b.pressed.connect(func() -> void: GameState.go_to_shop())
	btns.add_child(shop_b)

	var menu_b := Button.new()
	menu_b.text = Loc.t("btn_menu")
	menu_b.pressed.connect(func() -> void: GameState.go_to_main_menu())
	btns.add_child(menu_b)
	TouchFit.fit(btns, 32.0)


func _spawn_coins(pos: Vector2, total_val: int) -> void:
	var coin := COIN_SCENE.instantiate()
	coin.position = pos + Vector2(0.0, -6.0)
	coin.value = total_val
	_pickups_container.call_deferred("add_child", coin)
	_update_coins_hud()


func _show_banner(txt: String, col: Color) -> void:
	_banner_label.text = txt
	_banner_label.add_theme_color_override("font_color", col)
	_banner_label.visible = true


func _update_wave_hud() -> void:
	var is_b: bool = (current_wave > 0 and current_wave % 20 == 0)
	_wave_label.text = Loc.tf("endless_boss_wave" if is_b else "endless_wave_hud", [max(1, current_wave)])
	_foes_label.text = Loc.tf("hud_enemies", [wave_killed, wave_total])


func _update_coins_hud() -> void:
	_coin_label.text = Loc.tf("endless_coins", [GameState.endless_banked_coins, GameState.endless_run_coins])


func _on_player_hp(cur: float, mx: int) -> void:
	var rounded_int: int = int(round(cur))
	if absf(cur - float(rounded_int)) < 0.05:
		_hp_label.text = "HP %d/%d" % [rounded_int, mx]
	else:
		_hp_label.text = "HP %.1f/%d" % [cur, mx]
	for c in _hp_bar.get_children():
		c.queue_free()
	var full_pips: int = int(floor(cur + 0.02))
	var frac: float = clampf(cur - float(full_pips), 0.0, 1.0)
	for i in range(mx):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(10.0, 6.0)
		if i < full_pips:
			pip.color = Color(0.33, 0.94, 1.0, 1.0)
		else:
			pip.color = Color(0.18, 0.22, 0.24, 0.85)
			if i == full_pips and frac > 0.04:
				var fill := ColorRect.new()
				fill.position = Vector2.ZERO
				fill.size = Vector2(round(10.0 * frac), 6.0)
				fill.color = Color(0.33, 0.94, 1.0, 1.0)
				pip.add_child(fill)
		_hp_bar.add_child(pip)


func _on_player_shield(ready: bool, ratio: float, lvl: int) -> void:
	_shield_label.visible = lvl > 0
	if lvl > 0:
		_shield_label.text = Loc.tf("hud_shield_ready" if ready else "hud_shield_charge", [lvl, int(ratio * 100.0)] if not ready else [lvl])


func _on_player_weapon(wname: String) -> void:
	_weapon_label.text = Loc.tf("hud_weapon", [wname])


func _on_player_weapon_ammo(wname: String, ammo: int, mag: int, reloading: bool, left: float) -> void:
	if mag <= 0:
		_weapon_label.text = Loc.tf("hud_weapon", [wname])
	elif reloading:
		_weapon_label.text = Loc.tf("hud_weapon_reload", [wname, left])
	else:
		_weapon_label.text = Loc.tf("hud_weapon_ammo", [wname, ammo, mag])


func _roster(cfg: Dictionary) -> Array:
	var roster: Array = []
	for path in cfg.get("enemies_early", []):
		if not (path in roster):
			roster.append(path)
	for path in cfg.get("enemies_mid", []):
		if not (path in roster):
			roster.append(path)
	return roster


func _echelon_pool(cfg: Dictionary) -> Array:
	var roster: Array = _roster(cfg)
	if roster.is_empty():
		return ["res://scenes/enemy_virus.tscn"]
	var echelon: int = int((current_wave - 1) / 10)
	var start: int = (echelon * 3) % roster.size()
	var pool: Array = []
	var take: int = mini(3, roster.size())
	for i in range(take):
		pool.append(roster[(start + i) % roster.size()])
	return pool


func _roster_repeat_active() -> bool:
	var cfg: Dictionary = _biome_config()
	var roster_n: int = max(1, _roster(cfg).size())
	var echelons_to_cover: int = int(ceil(float(roster_n) / 3.0))
	var echelon: int = int((current_wave - 1) / 10)
	return echelon >= echelons_to_cover


func _hero_power() -> float:
	if _player == null or not is_instance_valid(_player):
		return 1.0
	return (float(_player.max_hp) / 5.0) * maxf(1.0, float(_player.run_damage_mult))


func _base_hp(path: String) -> float:
	match path:
		"res://scenes/enemy_virus.tscn":
			return 3.0
		"res://scenes/enemy_virus2.tscn":
			return 6.0
		"res://scenes/endless/enemy_lab_drone.tscn":
			return 5.0
		"res://scenes/enemy_proto_rat.tscn":
			return 14.0
		"res://scenes/enemy_wulf_infected.tscn":
			return 12.0
		"res://scenes/enemy_infected_man1.tscn":
			return 9.0
		"res://scenes/enemy_infected_man2.tscn":
			return 16.0
		"res://scenes/enemy_infected_man3.tscn":
			return 22.0
		"res://scenes/enemy_infected_soldier.tscn":
			return 20.0
		"res://scenes/enemy_infected_sbu.tscn":
			return 24.0
		"res://scenes/endless/enemy_skeleton.tscn":
			return 6.0
		"res://scenes/enemy_imp.tscn":
			return 18.0
		"res://scenes/endless/enemy_hell_hound.tscn":
			return 5.0
		"res://scenes/enemy_winged_demon.tscn":
			return 42.0
		_:
			return 10.0


func _is_ranged(path: String) -> bool:
	return path.ends_with("enemy_virus2.tscn") or path.ends_with("enemy_lab_drone.tscn") or path.ends_with("enemy_infected_man3.tscn") or path.ends_with("enemy_infected_soldier.tscn") or path.ends_with("enemy_infected_sbu.tscn") or path.ends_with("enemy_winged_demon.tscn")


func _enemy_threat(path: String) -> float:
	var threat: float = _base_hp(path)
	if _is_ranged(path):
		threat *= 1.15
	if path.ends_with("enemy_infected_sbu.tscn"):
		threat *= 1.25
	return threat


func _enemy_damage_weight(path: String) -> float:
	var weight: float = 1.0
	if _is_ranged(path):
		weight += 0.45
	if path.ends_with("enemy_infected_sbu.tscn"):
		weight += 0.25
	return weight


func _pool_average(pool: Array, threat: bool) -> float:
	if pool.is_empty():
		return TARGET_WAVE_THREAT if threat else TARGET_WAVE_DAMAGE
	var total: float = 0.0
	for path in pool:
		total += _enemy_threat(str(path)) if threat else _enemy_damage_weight(str(path))
	return total / float(pool.size())


func _wave_curve() -> float:
	return 1.0 + float(current_wave - 1) * 0.035


func _hero_growth() -> float:
	if not _roster_repeat_active():
		return 1.0
	return maxf(1.0, _hero_power() / maxf(0.01, _start_hero_power))


func _wave_power_scale(_scene_path: String) -> float:
	# Scale the whole local pool so expected threat matches every other biome on this wave.
	var pool: Array = _echelon_pool(_biome_config())
	var scale: float = (TARGET_WAVE_THREAT * _wave_curve()) / maxf(0.01, _pool_average(pool, true))
	return scale * _hero_growth()


func _wave_damage_scale(_scene_path: String) -> float:
	var pool: Array = _echelon_pool(_biome_config())
	var scale: float = TARGET_WAVE_DAMAGE / maxf(0.01, _pool_average(pool, false))
	return scale * _hero_growth()


func _pick_spawn_point() -> Vector2:
	var spots: Array[Vector2] = [Vector2(72.0, 316.0), Vector2(728.0, 316.0), Vector2(120.0, 210.0), Vector2(680.0, 210.0)]
	var hero: Vector2 = _player.global_position if _player != null else Vector2(400.0, 312.0)
	var valid: Array[Vector2] = []
	var farthest: Vector2 = spots[0]
	var far_d: float = -1.0
	for spot in spots:
		var dist: float = spot.distance_to(hero)
		if dist > far_d:
			far_d = dist
			farthest = spot
		if dist >= 50.0:
			valid.append(spot)
	if valid.is_empty():
		return farthest
	return valid[randi() % valid.size()]


func _open_endless_shop() -> void:
	_shop_active = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _shop_panel != null and is_instance_valid(_shop_panel):
		_shop_panel.queue_free()
	_shop_panel = PanelContainer.new()
	_shop_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_shop_panel.offset_left = -156.0
	_shop_panel.offset_top = -150.0
	_shop_panel.offset_right = 156.0
	_shop_panel.offset_bottom = 150.0
	var vb := VBoxContainer.new()
	var title := Label.new()
	title.text = Loc.t("endless_shop_title")
	title.add_theme_font_size_override("font_size", 8)
	vb.add_child(title)
	_add_shop_btn(vb, Loc.t("endless_shop_heal"), 25, func() -> void:
		if _player != null:
			_player.heal(1)
	)
	_add_shop_btn(vb, Loc.t("endless_shop_hp"), 80, func() -> void:
		if _player != null:
			_player.add_run_max_hp(1, true)
	)
	_add_shop_btn(vb, Loc.t("endless_shop_dmg"), 60, func() -> void:
		if _player != null:
			_player.run_damage_mult += 0.12
	)
	_add_shop_btn(vb, Loc.t("endless_shop_rate"), 55, func() -> void:
		if _player != null:
			_player.run_fire_rate_mult += 0.10
	)
	_add_weapon_shop_buttons(vb)
	var skip := Button.new()
	skip.text = Loc.t("intro_next")
	skip.add_theme_font_size_override("font_size", 8)
	skip.pressed.connect(_close_endless_shop)
	vb.add_child(skip)
	_shop_panel.add_child(vb)
	_hud.add_child(_shop_panel)


func _add_weapon_shop_buttons(parent: VBoxContainer) -> void:
	if _player == null:
		return
	var carbine_tier: int = int(_player.endless_carbine_tier)
	if carbine_tier < 3:
		var next_tier: int = carbine_tier + 1
		var cost: int = ENDLESS_CARBINE_COSTS[carbine_tier - 1]
		var key: String = "endless_shop_carbine2" if next_tier == 2 else "endless_shop_carbine3"
		_add_shop_btn(parent, Loc.tf(key, [cost]), cost, func() -> void:
			if _player != null:
				_player.grant_endless_carbine(next_tier)
			_open_endless_shop()
		)
	if not bool(_player.endless_shotgun):
		_add_shop_btn(parent, Loc.tf("endless_shop_shotgun", [ENDLESS_SHOTGUN_COST]), ENDLESS_SHOTGUN_COST, func() -> void:
			if _player != null:
				_player.grant_endless_shotgun()
			_open_endless_shop()
		)
	elif int(_player.endless_rail_tier) < 3:
		var rail_next: int = int(_player.endless_rail_tier) + 1
		var rail_cost: int = ENDLESS_RAIL_COSTS[rail_next - 1]
		_add_shop_btn(parent, Loc.tf("endless_shop_rail", [rail_next, rail_cost]), rail_cost, func() -> void:
			if _player != null:
				_player.grant_endless_rail(rail_next)
			_open_endless_shop()
		)


func _add_shop_btn(parent: VBoxContainer, label: String, cost: int, apply: Callable) -> void:
	var btn := Button.new()
	btn.text = label
	btn.add_theme_font_size_override("font_size", 8)
	btn.disabled = GameState.endless_run_coins < cost
	btn.pressed.connect(func() -> void:
		if GameState.spend_endless_coins(cost):
			apply.call()
			AudioManager.play_sfx("shop_buy", -3.0, 0.04)
			_update_wave_hud()
			btn.disabled = GameState.endless_run_coins < cost
	)
	parent.add_child(btn)


func _close_endless_shop() -> void:
	if not _shop_active:
		return
	_shop_active = false
	if _shop_panel != null and is_instance_valid(_shop_panel):
		_shop_panel.queue_free()
		_shop_panel = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_schedule_next_wave()

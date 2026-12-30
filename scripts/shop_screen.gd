extends Control

## Tabbed Upgrade Base & Sector Selector (Biome 1: Wilds 1-10 | Biome 2: Infected City 11-20).
## Supports live trilingual localization (EN / DE / UK), 3 Difficulty modes, secret code input,
## completed-sector checkmarks, and 2-click safe save reset.

@onready var title_label: Label = $Margin/VBox/Header/Title
@onready var coins_label: Label = $Margin/VBox/Header/CoinsLabel
@onready var diff_label: Label = $Margin/VBox/DiffRow/Label
@onready var diff_normal_btn: Button = $Margin/VBox/DiffRow/NormalBtn
@onready var diff_hard_btn: Button = $Margin/VBox/DiffRow/HardBtn
@onready var diff_vet_btn: Button = $Margin/VBox/DiffRow/VeteranBtn
@onready var diff_desc: Label = $Margin/VBox/DiffDescLabel

@onready var biome1_tab_btn: Button = $Margin/VBox/BiomeTabRow/Biome1TabBtn
@onready var biome2_tab_btn: Button = $Margin/VBox/BiomeTabRow/Biome2TabBtn
@onready var shop_grid_b1: HBoxContainer = $Margin/VBox/ShopGrid
@onready var shop_grid_b2: HBoxContainer = $Margin/VBox/ShopGridB2
@onready var sectors_header: Label = $Margin/VBox/SectorsHeader

# Biome 1 upgrade widgets
@onready var hp_name: Label = $Margin/VBox/ShopGrid/HPBox/Name
@onready var hp_btn: Button = $Margin/VBox/ShopGrid/HPBox/BuyHPButton
@onready var hp_info: Label = $Margin/VBox/ShopGrid/HPBox/InfoLabel
@onready var carbine_btn: Button = $Margin/VBox/ShopGrid/CarbineBox/BuyCarbineButton
@onready var carbine_info: Label = $Margin/VBox/ShopGrid/CarbineBox/InfoLabel
@onready var shotgun_btn: Button = $Margin/VBox/ShopGrid/ShotgunBox/BuyShotgunButton
@onready var shotgun_info: Label = $Margin/VBox/ShopGrid/ShotgunBox/InfoLabel
@onready var shield_name: Label = $Margin/VBox/ShopGrid/ShieldBox/Name
@onready var shield_btn: Button = $Margin/VBox/ShopGrid/ShieldBox/BuyShieldButton
@onready var shield_info: Label = $Margin/VBox/ShopGrid/ShieldBox/InfoLabel
@onready var jetpack_name: Label = $Margin/VBox/ShopGrid/JetpackBox/Name
@onready var jetpack_btn: Button = $Margin/VBox/ShopGrid/JetpackBox/BuyJetpackButton
@onready var jetpack_info: Label = $Margin/VBox/ShopGrid/JetpackBox/InfoLabel
@onready var kolomoychyk_box: VBoxContainer = $Margin/VBox/ShopGrid/KolomoychykBox
@onready var kolomoychyk_name: Label = $Margin/VBox/ShopGrid/KolomoychykBox/Name
@onready var kolomoychyk_btn: Button = $Margin/VBox/ShopGrid/KolomoychykBox/BuyKolomoychykButton
@onready var kolomoychyk_info: Label = $Margin/VBox/ShopGrid/KolomoychykBox/InfoLabel

# Biome 2 upgrade widgets (Rail-Pulse Rifle + 4 unique upgrades)
@onready var rail_name: Label = $Margin/VBox/ShopGridB2/RailRifleBox/Name
@onready var rail_btn: Button = $Margin/VBox/ShopGridB2/RailRifleBox/BuyRailButton
@onready var rail_info: Label = $Margin/VBox/ShopGridB2/RailRifleBox/InfoLabel
@onready var slowmo_name: Label = $Margin/VBox/ShopGridB2/SlowmoBox/Name
@onready var slowmo_btn: Button = $Margin/VBox/ShopGridB2/SlowmoBox/BuySlowmoButton
@onready var slowmo_info: Label = $Margin/VBox/ShopGridB2/SlowmoBox/InfoLabel
@onready var dash_name: Label = $Margin/VBox/ShopGridB2/DashBox/Name
@onready var dash_btn: Button = $Margin/VBox/ShopGridB2/DashBox/BuyDashButton
@onready var dash_info: Label = $Margin/VBox/ShopGridB2/DashBox/InfoLabel
@onready var jetpack_mk2_name: Label = $Margin/VBox/ShopGridB2/JetpackMk2Box/Name
@onready var jetpack_mk2_btn: Button = $Margin/VBox/ShopGridB2/JetpackMk2Box/BuyJetpackMk2Button
@onready var jetpack_mk2_info: Label = $Margin/VBox/ShopGridB2/JetpackMk2Box/InfoLabel
@onready var magnet_name: Label = $Margin/VBox/ShopGridB2/MagnetBox/Name
@onready var magnet_btn: Button = $Margin/VBox/ShopGridB2/MagnetBox/BuyMagnetButton
@onready var magnet_info: Label = $Margin/VBox/ShopGridB2/MagnetBox/InfoLabel

@onready var levels_row1: HBoxContainer = $Margin/VBox/LevelsRow1
@onready var levels_row2: HBoxContainer = $Margin/VBox/LevelsRow2
@onready var play_next_btn: Button = $Margin/VBox/Footer/PlayNextButton
@onready var reset_btn: Button = $Margin/VBox/Footer/ResetButton
@onready var code_label: Label = $Margin/VBox/Footer/CodeLabel
@onready var code_input: LineEdit = $Margin/VBox/Footer/CodeInput
@onready var code_feedback: Label = $Margin/VBox/Footer/CodeFeedback

var active_biome_tab: int = 1
var _filtering_code: bool = false
var _confirm_reset: bool = false
var _menu_btn: Button = null
var _vet_counter_box: HBoxContainer = null
var _vet_counter_lbl: Label = null
var _secret_portal_btn: Button = null
var _mg_box: VBoxContainer = null
var _mg_name_lbl: Label = null
var _mg_info_lbl: Label = null
var _mg_btn: Button = null
var _ts_box: VBoxContainer = null
var _ts_name: Label = null
var _ts_info: Label = null
var _ts_btn: Button = null
var _title_snow_icon: TextureRect = null
var _saved_box: HBoxContainer = null
var _saved_tag_lbl: Label = null
var _cards: Dictionary = {}


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	AudioManager.play_ambience("")
	AudioManager.play_music("bgm_menu_newyear" if GameState.is_new_year_season() else "bgm_menu_base")

	if GameState.highest_unlocked_level >= 31 and GameState.current_level_index >= 30:
		active_biome_tab = 4
	elif GameState.highest_unlocked_level >= 21 and GameState.current_level_index >= 20:
		active_biome_tab = 3
	elif GameState.highest_unlocked_level >= 11 and GameState.current_level_index >= 10:
		active_biome_tab = 2
	else:
		active_biome_tab = 1

	diff_normal_btn.pressed.connect(func() -> void: _set_diff(GameState.Difficulty.NORMAL))
	diff_hard_btn.pressed.connect(func() -> void: _set_diff(GameState.Difficulty.HARD))
	diff_vet_btn.pressed.connect(func() -> void: _set_diff(GameState.Difficulty.VETERAN))

	biome1_tab_btn.pressed.connect(func() -> void: set_biome_tab(1))
	biome2_tab_btn.pressed.connect(func() -> void: set_biome_tab(2))
	for tab: int in [3, 4]:
		_ensure_late_tab(tab)

	# Biome 1 purchase signals
	hp_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_max_hp_upgrade()))
	carbine_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_carbine_upgrade()))
	shotgun_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_shotgun()))
	shield_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_shield_upgrade()))
	jetpack_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_jetpack()))
	kolomoychyk_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_kolomoychyk()))

	# Biome 2 purchase signals
	rail_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_rail_rifle_upgrade()))
	slowmo_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_slowmo_upgrade()))
	dash_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_dash_upgrade()))
	jetpack_mk2_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_jetpack_mk2()))
	magnet_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_magnet_upgrade()))
	_ensure_time_stop_card()

	play_next_btn.pressed.connect(_on_play_next)
	reset_btn.pressed.connect(_on_reset)
	code_input.text_changed.connect(_on_code_text_changed)
	code_input.text_submitted.connect(_on_code_submitted)

	# Insert quick Main Menu button at the start of the footer
	var footer := get_node_or_null("Margin/VBox/Footer")
	if footer != null and footer.get_node_or_null("MenuButton") == null:
		_menu_btn = Button.new()
		_menu_btn.name = "MenuButton"
		_menu_btn.add_theme_font_size_override("font_size", 9)
		_menu_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0)
			GameState.save_progress()
			GameState.go_to_main_menu()
		)
		footer.add_child(_menu_btn)
		footer.move_child(_menu_btn, 0)

	# Header pixel icons: optional snowflake after title and floppy disk before "Saved"
	var header := get_node_or_null("Margin/VBox/Header")
	if header != null:
		_title_snow_icon = UiIcons.make_icon_rect(UiIcons.SNOWFLAKE, "TitleSnowIcon")
		_title_snow_icon.visible = false
		header.add_child(_title_snow_icon)
		header.move_child(_title_snow_icon, title_label.get_index() + 1)

		_saved_box = HBoxContainer.new()
		_saved_box.name = "SavedBadgeBox"
		_saved_box.add_theme_constant_override("separation", 4)
		_saved_box.visible = false
		var pipe := Label.new()
		pipe.text = "|"
		pipe.add_theme_font_size_override("font_size", 11)
		pipe.add_theme_color_override("font_color", Color(0.65, 0.72, 0.68, 1.0))
		_saved_box.add_child(pipe)
		_saved_box.add_child(UiIcons.make_icon_rect(UiIcons.SAVE, "SaveDiskIcon"))
		_saved_tag_lbl = Label.new()
		_saved_tag_lbl.add_theme_font_size_override("font_size", 11)
		_saved_tag_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.66, 1.0))
		_saved_box.add_child(_saved_tag_lbl)
		header.add_child(_saved_box)

	UiIcons.set_btn_icon(play_next_btn, UiIcons.PLAY)

	# Veteran 20/20 tracker badge with pixel star icon (visible when secret code 'kirieshki' is active)
	var diff_row := get_node_or_null("Margin/VBox/DiffRow")
	if diff_row != null and diff_row.get_node_or_null("VetCounterBox") == null:
		_vet_counter_box = HBoxContainer.new()
		_vet_counter_box.name = "VetCounterBox"
		_vet_counter_box.add_theme_constant_override("separation", 3)
		_vet_counter_box.visible = false
		_vet_counter_box.add_child(UiIcons.make_icon_rect(UiIcons.STAR, "VetStarIcon"))
		_vet_counter_lbl = Label.new()
		_vet_counter_lbl.name = "VetCounterLabel"
		_vet_counter_lbl.add_theme_font_size_override("font_size", 9)
		_vet_counter_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30, 1.0))
		_vet_counter_box.add_child(_vet_counter_lbl)
		diff_row.add_child(_vet_counter_box)

	# Secret Hell / Halloween / Goblin / Horseman return portal button
	var tab_row := get_node_or_null("Margin/VBox/BiomeTabRow")
	if tab_row != null and tab_row.get_node_or_null("SecretPortalBtn") == null:
		_secret_portal_btn = Button.new()
		_secret_portal_btn.name = "SecretPortalBtn"
		_secret_portal_btn.add_theme_font_size_override("font_size", 9)
		_secret_portal_btn.add_theme_color_override("font_color", Color(1.0, 0.48, 0.32, 1.0))
		_secret_portal_btn.visible = false
		_secret_portal_btn.pressed.connect(_on_secret_portal_pressed)
		tab_row.add_child(_secret_portal_btn)

	# Minigun upgrades removed in v1.6 (single balanced base Minigun; Horseman unlocks after Goblin Lord)

	if not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)

	_build_illustrated_look()
	if GameState.is_new_year_season():
		_apply_new_year_shop_theme()
	_refresh_ui()


## Workshop backdrop, framed buttons, and illustrated upgrade cards.
func _build_illustrated_look() -> void:
	var bg := get_node_or_null("BG") as ColorRect
	var room := TextureRect.new()
	room.name = "WorkshopBackdrop"
	room.texture = load("res://assets/sprites/bg_safehouse_interior.png") as Texture2D
	room.set_anchors_preset(Control.PRESET_FULL_RECT)
	room.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	room.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	room.modulate = Color(0.30, 0.33, 0.42, 1.0)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	move_child(room, 0)
	if bg != null:
		bg.color = Color(0.03, 0.04, 0.08, 0.35)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var look := Theme.new()
	var tones: Dictionary = {
		"normal": [Color(0.12, 0.14, 0.19, 0.95), Color(0.36, 0.42, 0.52, 1.0)],
		"hover": [Color(0.19, 0.23, 0.31, 0.98), Color(0.98, 0.78, 0.36, 1.0)],
		"pressed": [Color(0.08, 0.09, 0.13, 1.0), Color(0.98, 0.78, 0.36, 1.0)],
		"disabled": [Color(0.09, 0.10, 0.14, 0.90), Color(0.22, 0.25, 0.31, 1.0)],
	}
	for state in tones:
		var sb := StyleBoxFlat.new()
		sb.bg_color = tones[state][0]
		sb.border_color = tones[state][1]
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(2)
		sb.content_margin_left = 6.0
		sb.content_margin_right = 6.0
		sb.content_margin_top = 1.0
		sb.content_margin_bottom = 1.0
		look.set_stylebox(state, "Button", sb)
	theme = look

	# The Time-Stop card joins the shared grid so every upgrade sits on one shelf.
	if _ts_box != null:
		var row: Node = _ts_box.get_parent()
		_ts_box.reparent(shop_grid_b2, false)
		row.queue_free()
	for grid in [shop_grid_b1, shop_grid_b2]:
		grid.alignment = BoxContainer.ALIGNMENT_CENTER
		grid.add_theme_constant_override("separation", 6)
	_cards["hp"] = ShopCard.new(hp_btn.get_parent(), "hp", Color(0.94, 0.38, 0.38))
	_cards["carbine"] = ShopCard.new(carbine_btn.get_parent(), "carbine", Color(0.30, 0.84, 0.90))
	_cards["shotgun"] = ShopCard.new(shotgun_btn.get_parent(), "shotgun", Color(0.96, 0.62, 0.24))
	_cards["shield"] = ShopCard.new(shield_btn.get_parent(), "shield", Color(0.36, 0.76, 0.98))
	_cards["jetpack"] = ShopCard.new(jetpack_btn.get_parent(), "jetpack", Color(0.96, 0.42, 0.34))
	_cards["kolomoychyk"] = ShopCard.new(kolomoychyk_box, "kolomoychyk", Color(0.94, 0.36, 0.48))
	_cards["rail"] = ShopCard.new(rail_btn.get_parent(), "rail", Color(0.46, 0.88, 0.98))
	_cards["slowmo"] = ShopCard.new(slowmo_btn.get_parent(), "slowmo", Color(0.46, 0.60, 1.0))
	_cards["dash"] = ShopCard.new(dash_btn.get_parent(), "dash", Color(0.44, 0.90, 0.52))
	_cards["jetpack2"] = ShopCard.new(jetpack_mk2_btn.get_parent(), "jetpack2", Color(0.96, 0.72, 0.30))
	_cards["magnet"] = ShopCard.new(magnet_btn.get_parent(), "magnet", Color(0.96, 0.84, 0.36))
	if _ts_box != null:
		_cards["timestop"] = ShopCard.new(_ts_box, "timestop", Color(0.74, 0.50, 1.0))


func _refresh_cards() -> void:
	var levels: Dictionary = {
		"hp": [GameState.bonus_max_hp, GameState.bonus_max_hp if GameState.get_next_hp_cost() < 0 else maxi(3, GameState.bonus_max_hp + 1)],
		"carbine": [GameState.carbine_tier, 3],
		"shotgun": [int(GameState.shotgun_unlocked), 1],
		"shield": [GameState.shield_level, 2],
		"jetpack": [int(GameState.jetpack_unlocked), 1],
		"kolomoychyk": [int(GameState.kolomoychyk_bought), 1],
		"rail": [GameState.rail_rifle_tier, 3],
		"slowmo": [GameState.slowmo_level, 2],
		"dash": [GameState.dash_level, 2],
		"jetpack2": [int(GameState.jetpack_mk2_unlocked), 1],
		"magnet": [GameState.magnet_level, 2],
		"timestop": [int(GameState.time_stop_unlocked), 1],
	}
	for key in _cards:
		(_cards[key] as ShopCard).set_level(int(levels[key][0]), int(levels[key][1]))


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_refresh_ui()


func _try_buy(ok: bool) -> void:
	if ok:
		AudioManager.play_sfx("shop_buy", -3.0, 0.04)
		_refresh_ui()
	else:
		AudioManager.play_sfx("shop_denied", -4.0, 0.04)


func set_biome_tab(tab: int) -> void:
	var target: int = clampi(tab, 1, 4)
	if GameState.highest_unlocked_level <= (target - 1) * 10:
		return
	active_biome_tab = target
	AudioManager.play_sfx("ui_click", -6.0)
	_refresh_ui()


## The scene holds the tabs of Biomes 1-2; later biomes are added here.
func _ensure_late_tab(tab: int) -> void:
	var row := get_node_or_null("Margin/VBox/BiomeTabRow") as HBoxContainer
	var tab_name: String = "Biome%dTabBtn" % tab
	if row == null or row.get_node_or_null(tab_name) != null:
		return
	var btn := Button.new()
	btn.name = tab_name
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size", 10)
	btn.pressed.connect(func() -> void: set_biome_tab(tab))
	row.add_child(btn)


## Apply winter starry background, snowfall, and twinkling garland during Dec 10 - Jan 5.
func _apply_new_year_shop_theme() -> void:
	var bg := get_node_or_null("BG") as ColorRect
	if bg != null:
		bg.color = Color(0.05, 0.08, 0.16, 0.0)
	title_label.add_theme_color_override("font_color", Color(0.74, 0.95, 1.0, 1.0))

	var snow := CPUParticles2D.new()
	snow.name = "ShopSnow"
	snow.position = Vector2(320.0, -6.0)
	snow.amount = 55
	snow.lifetime = 7.0
	snow.preprocess = 4.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(330.0, 6.0)
	snow.direction = Vector2(-0.15, 1.0)
	snow.spread = 15.0
	snow.gravity = Vector2(0.0, 10.0)
	snow.initial_velocity_min = 14.0
	snow.initial_velocity_max = 32.0
	snow.color = Color(0.92, 0.97, 1.0, 0.72)
	snow.scale_amount_min = 1.0
	snow.scale_amount_max = 2.0
	add_child(snow)

	var garland := Node2D.new()
	garland.name = "ShopGarland"
	garland.z_index = 10
	for gx in range(0, 640, 64):
		var g := Sprite2D.new()
		g.texture = GameState.GARLAND_TEX
		g.hframes = 2
		g.centered = false
		g.position = Vector2(gx, 0.0)
		garland.add_child(g)
	add_child(garland)
	var tw := create_tween().set_loops()
	tw.tween_callback(func() -> void:
		for c in garland.get_children():
			if c is Sprite2D:
				c.frame = 1 if c.frame == 0 else 0
	).set_delay(0.55)


func _set_diff(d: GameState.Difficulty) -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	GameState.set_difficulty(d)
	_refresh_ui()


func _refresh_ui() -> void:
	var ny_now: bool = GameState.is_new_year_season()
	title_label.text = Loc.t("shop_title_ny" if ny_now else "shop_title")
	if _title_snow_icon != null:
		_title_snow_icon.visible = ny_now
	coins_label.text = Loc.tf("shop_bank", [GameState.banked_coins])
	if _saved_box != null and _saved_tag_lbl != null:
		_saved_box.visible = GameState.has_save_data()
		_saved_tag_lbl.text = Loc.t("shop_saved_tag")
	_confirm_reset = false
	reset_btn.text = Loc.t("btn_reset")
	code_label.text = Loc.t("lbl_codes")
	if _menu_btn != null:
		_menu_btn.text = Loc.t("btn_menu")

	# Difficulty bar
	diff_label.text = Loc.t("diff_label")
	diff_normal_btn.text = Loc.t("diff_btn_1")
	diff_hard_btn.text = Loc.t("diff_btn_2")
	diff_vet_btn.text = Loc.t("diff_btn_3")
	diff_normal_btn.disabled = (GameState.difficulty == GameState.Difficulty.NORMAL)
	diff_hard_btn.disabled = (GameState.difficulty == GameState.Difficulty.HARD)
	diff_vet_btn.disabled = (GameState.difficulty == GameState.Difficulty.VETERAN)
	match GameState.difficulty:
		GameState.Difficulty.NORMAL: diff_desc.text = Loc.t("diff_desc_normal")
		GameState.Difficulty.HARD: diff_desc.text = Loc.t("diff_desc_hard")
		GameState.Difficulty.VETERAN: diff_desc.text = Loc.t("diff_desc_veteran")

	# Kirieshki Veteran Bosses counter (X/2: Boss 1 on S10 + Boss 2 on S20) and secret portal
	if _vet_counter_box != null and _vet_counter_lbl != null:
		_vet_counter_box.visible = GameState.kirieshki_code_active
		if _vet_counter_box.visible:
			var vc: int = GameState.get_veteran_boss_count()
			_vet_counter_lbl.text = Loc.tf("vet_progress", [vc])
			_vet_counter_lbl.add_theme_color_override(
				"font_color",
				Color(1.0, 0.42, 0.25, 1.0) if vc >= GameState.VETERAN_BOSS_SECTORS.size() else Color(1.0, 0.84, 0.30, 1.0)
			)
	if _secret_portal_btn != null:
		var stage: int = GameState.kirieshki_stage
		_secret_portal_btn.visible = GameState.kirieshki_code_active and stage >= GameState.KirieshkiStage.HELL_UNLOCKED
		if stage == GameState.KirieshkiStage.HELL_UNLOCKED:
			_secret_portal_btn.text = Loc.tf("btn_portal_hell", [GameState.hell_highest_unlocked])
			UiIcons.set_btn_icon(_secret_portal_btn, UiIcons.FIRE)
		elif stage == GameState.KirieshkiStage.HALLOWEEN_UNLOCKED:
			_secret_portal_btn.text = Loc.t("btn_portal_halloween")
			UiIcons.set_btn_icon(_secret_portal_btn, UiIcons.PUMPKIN)
		elif stage == GameState.KirieshkiStage.GOBLIN_UNLOCKED:
			_secret_portal_btn.text = Loc.t("btn_portal_goblin")
			UiIcons.set_btn_icon(_secret_portal_btn, UiIcons.GOBLIN)
		elif stage == GameState.KirieshkiStage.HORSEMAN_UNLOCKED:
			_secret_portal_btn.text = Loc.t("btn_portal_horseman")
			UiIcons.set_btn_icon(_secret_portal_btn, UiIcons.PUMPKIN)
		elif stage >= GameState.KirieshkiStage.HORSEMAN_DEFEATED:
			_secret_portal_btn.text = Loc.t("btn_portal_horseman_won")
			UiIcons.set_btn_icon(_secret_portal_btn, UiIcons.CROWN)
		elif stage >= GameState.KirieshkiStage.MINIGUN_OWNED:
			_secret_portal_btn.text = Loc.tf("btn_portal_hell", [GameState.hell_highest_unlocked])
			UiIcons.set_btn_icon(_secret_portal_btn, UiIcons.FIRE)

	# Biome tabs state with pixel Play/Lock icons
	var b2_unlocked: bool = GameState.highest_unlocked_level >= 11
	while active_biome_tab > 1 and GameState.highest_unlocked_level <= (active_biome_tab - 1) * 10:
		active_biome_tab -= 1
	biome1_tab_btn.text = Loc.t("tab_b1_active" if active_biome_tab == 1 else "tab_b1")
	biome1_tab_btn.disabled = (active_biome_tab == 1)
	UiIcons.set_btn_icon(biome1_tab_btn, UiIcons.PLAY if active_biome_tab == 1 else null)
	if b2_unlocked:
		biome2_tab_btn.text = Loc.t("tab_b2_active" if active_biome_tab == 2 else "tab_b2")
		biome2_tab_btn.disabled = (active_biome_tab == 2)
		UiIcons.set_btn_icon(biome2_tab_btn, UiIcons.PLAY if active_biome_tab == 2 else null)
	else:
		biome2_tab_btn.text = Loc.t("tab_b2_locked")
		biome2_tab_btn.disabled = true
		UiIcons.set_btn_icon(biome2_tab_btn, UiIcons.LOCK)
	for tab: int in [3, 4]:
		var btn := get_node_or_null("Margin/VBox/BiomeTabRow/Biome%dTabBtn" % tab) as Button
		if btn == null:
			continue
		var open: bool = GameState.highest_unlocked_level > (tab - 1) * 10
		btn.text = Loc.t("tab_b%d" % tab if open else "tab_b%d_locked" % tab)
		btn.disabled = not open or active_biome_tab == tab
		UiIcons.set_btn_icon(btn, (UiIcons.PLAY if active_biome_tab == tab else null) if open else UiIcons.LOCK)
	biome1_tab_btn.clip_text = true
	biome2_tab_btn.clip_text = true

	shop_grid_b1.visible = (active_biome_tab == 1)
	shop_grid_b2.visible = (active_biome_tab != 1)

	# --- BIOME 1 UPGRADES ---
	hp_name.text = Loc.t("upg_hp_name")
	var hp_cost: int = GameState.get_next_hp_cost()
	var total_hp: int = GameState.get_campaign_max_hp()
	hp_info.text = Loc.tf("upg_hp_info", [total_hp, GameState.bonus_max_hp])
	hp_btn.text = Loc.t("btn_max") if hp_cost < 0 else "+1 HP (%d)" % hp_cost
	hp_btn.disabled = (hp_cost < 0 or GameState.banked_coins < hp_cost)

	var c_cost: int = GameState.get_next_carbine_cost()
	carbine_info.text = "UV Carbine Mk.%d/3" % GameState.carbine_tier
	carbine_btn.text = Loc.t("btn_max") if c_cost < 0 else "Mk.%d (%d)" % [GameState.carbine_tier + 1, c_cost]
	carbine_btn.disabled = (c_cost < 0 or GameState.banked_coins < c_cost)

	if GameState.shotgun_unlocked:
		shotgun_info.text = Loc.t("upg_shotgun_1")
		shotgun_btn.text = Loc.t("btn_bought")
		shotgun_btn.disabled = true
	else:
		shotgun_info.text = Loc.t("upg_shotgun_0")
		shotgun_btn.text = Loc.tf("btn_buy_cost", [GameState.SHOTGUN_COST])
		shotgun_btn.disabled = GameState.banked_coins < GameState.SHOTGUN_COST

	shield_name.text = Loc.t("upg_shield_name")
	var s_cost: int = GameState.get_next_shield_cost()
	if GameState.shield_level == 0:
		shield_info.text = Loc.t("upg_shield_0")
	elif GameState.shield_level == 1:
		shield_info.text = Loc.t("upg_shield_1")
	else:
		shield_info.text = Loc.t("upg_shield_2")
	shield_btn.text = Loc.t("btn_max") if s_cost < 0 else "Lv.%d (%d)" % [GameState.shield_level + 1, s_cost]
	shield_btn.disabled = (s_cost < 0 or GameState.banked_coins < s_cost)

	jetpack_name.text = Loc.t("upg_jetpack_name")
	if GameState.jetpack_unlocked:
		jetpack_info.text = Loc.t("upg_jetpack_mk2_owned" if GameState.jetpack_mk2_unlocked else "upg_jetpack_1")
		jetpack_btn.text = Loc.t("btn_bought")
		jetpack_btn.disabled = true
	else:
		jetpack_info.text = Loc.t("upg_jetpack_0")
		jetpack_btn.text = Loc.tf("btn_buy_cost", [GameState.JETPACK_COST])
		jetpack_btn.disabled = GameState.banked_coins < GameState.JETPACK_COST

	kolomoychyk_box.visible = GameState.kolomoychyk_unlocked
	if GameState.kolomoychyk_unlocked:
		kolomoychyk_name.text = Loc.t("upg_kolo_name")
		kolomoychyk_info.text = Loc.t("upg_kolo_info")
		if GameState.kolomoychyk_bought:
			kolomoychyk_btn.text = Loc.t("btn_bought")
			UiIcons.set_btn_icon(kolomoychyk_btn, UiIcons.SANTA)
			kolomoychyk_btn.disabled = true
		else:
			kolomoychyk_btn.text = Loc.tf("btn_buy_cost", [GameState.KOLOMOYCHYK_COST])
			UiIcons.set_btn_icon(kolomoychyk_btn, null)
			kolomoychyk_btn.disabled = GameState.banked_coins < GameState.KOLOMOYCHYK_COST

	# --- BIOME 2 UPGRADES ---
	rail_name.text = Loc.t("upg_rail_name")
	var r_cost: int = GameState.get_next_rail_cost()
	if GameState.rail_rifle_tier == 0:
		rail_info.text = Loc.t("upg_rail_0")
		rail_btn.text = Loc.tf("btn_buy_mk1", [r_cost])
	elif GameState.rail_rifle_tier == 1:
		rail_info.text = Loc.t("upg_rail_1")
		rail_btn.text = "Mk.2 (%d)" % r_cost
	elif GameState.rail_rifle_tier == 2:
		rail_info.text = Loc.t("upg_rail_2")
		rail_btn.text = "Mk.3 (%d)" % r_cost
	else:
		rail_info.text = Loc.t("upg_rail_3")
		rail_btn.text = Loc.t("btn_max")
	rail_btn.disabled = (r_cost < 0 or GameState.banked_coins < r_cost)

	slowmo_name.text = Loc.t("upg_slowmo_name")
	var sm_cost: int = GameState.get_next_slowmo_cost()
	slowmo_info.text = Loc.t("upg_slowmo_%d" % clampi(GameState.slowmo_level, 0, 2))
	slowmo_btn.text = Loc.t("btn_max") if sm_cost < 0 else "Lv.%d (%d)" % [GameState.slowmo_level + 1, sm_cost]
	slowmo_btn.disabled = (sm_cost < 0 or GameState.banked_coins < sm_cost)

	dash_name.text = Loc.t("upg_dash_name")
	var d_cost: int = GameState.get_next_dash_cost()
	dash_info.text = Loc.t("upg_dash_%d" % clampi(GameState.dash_level, 0, 2))
	dash_btn.text = Loc.t("btn_max") if d_cost < 0 else "Lv.%d (%d)" % [GameState.dash_level + 1, d_cost]
	dash_btn.disabled = (d_cost < 0 or GameState.banked_coins < d_cost)

	jetpack_mk2_name.text = Loc.t("upg_jpmk2_name")
	if not GameState.jetpack_unlocked:
		jetpack_mk2_info.text = Loc.t("upg_jpmk2_need")
		jetpack_mk2_btn.text = "(%d)" % GameState.JETPACK_MK2_COST
		UiIcons.set_btn_icon(jetpack_mk2_btn, UiIcons.LOCK)
		jetpack_mk2_btn.disabled = true
	elif GameState.jetpack_mk2_unlocked:
		jetpack_mk2_info.text = Loc.t("upg_jpmk2_1")
		jetpack_mk2_btn.text = Loc.t("btn_bought")
		UiIcons.set_btn_icon(jetpack_mk2_btn, null)
		jetpack_mk2_btn.disabled = true
	else:
		jetpack_mk2_info.text = Loc.t("upg_jpmk2_0")
		jetpack_mk2_btn.text = Loc.tf("btn_buy_cost", [GameState.JETPACK_MK2_COST])
		UiIcons.set_btn_icon(jetpack_mk2_btn, null)
		jetpack_mk2_btn.disabled = GameState.banked_coins < GameState.JETPACK_MK2_COST

	magnet_name.text = Loc.t("upg_mag_name")
	var m_cost: int = GameState.get_next_magnet_cost()
	magnet_info.text = Loc.t("upg_mag_%d" % clampi(GameState.magnet_level, 0, 2))
	magnet_btn.text = Loc.t("btn_max") if m_cost < 0 else "Lv.%d (%d)" % [GameState.magnet_level + 1, m_cost]
	magnet_btn.disabled = (m_cost < 0 or GameState.banked_coins < m_cost)

	if _ts_box != null:
		_ts_box.visible = (active_biome_tab != 1)
		_ts_name.text = Loc.t("upg_timestop_name")
		if GameState.time_stop_unlocked:
			_ts_info.text = Loc.t("upg_timestop_1")
			_ts_btn.text = Loc.t("btn_bought")
			_ts_btn.disabled = true
		else:
			_ts_info.text = Loc.t("upg_timestop_0")
			_ts_btn.text = Loc.tf("btn_buy_cost", [GameState.TIME_STOP_COST])
			_ts_btn.disabled = GameState.banked_coins < GameState.TIME_STOP_COST

	# Secret Minigun Mk.I -> Mk.III upgrade card (shown in Biome 2 tab once Minigun is unlocked)
	if _mg_box != null:
		_mg_box.visible = GameState.minigun_unlocked
		if _mg_box.visible:
			var mg_cost: int = GameState.get_next_minigun_cost()
			_mg_name_lbl.text = Loc.t("upg_mg_name")
			_mg_info_lbl.text = Loc.t("upg_mg_%d" % clampi(GameState.minigun_tier, 1, 3))
			_mg_btn.text = Loc.t("btn_max") if mg_cost < 0 else "Mk.%d (%d)" % [GameState.minigun_tier + 1, mg_cost]
			_mg_btn.disabled = (mg_cost < 0 or GameState.banked_coins < mg_cost)

	_refresh_cards()

	# --- SECTOR BUTTONS FOR ACTIVE BIOME TAB ---
	for row in [levels_row1, levels_row2]:
		for child in row.get_children():
			child.queue_free()

	var base_idx: int = (active_biome_tab - 1) * 10 + 1
	sectors_header.text = Loc.t("sectors_b%d_hdr" % active_biome_tab)
	for offset in mini(10, GameState.LEVEL_SCENES.size() - base_idx + 1):
		var lvl_idx: int = base_idx + offset
		var b := Button.new()
		var unlocked: bool = lvl_idx <= GameState.highest_unlocked_level and lvl_idx <= GameState.LEVEL_SCENES.size()
		var is_vet_boss_target: bool = GameState.kirieshki_code_active and (lvl_idx in GameState.VETERAN_BOSS_SECTORS)
		var vet_done: bool = GameState.kirieshki_code_active and GameState.is_level_veteran_completed(lvl_idx)
		var norm_done: bool = GameState.is_level_completed(lvl_idx)
		b.text = Loc.get_sector_short_name(lvl_idx) if unlocked else ("%d" % lvl_idx)
		if not unlocked:
			UiIcons.set_btn_icon(b, UiIcons.LOCK)
		elif vet_done:
			UiIcons.set_btn_icon(b, UiIcons.STAR)
		elif norm_done:
			UiIcons.set_btn_icon(b, UiIcons.CHECK)
		b.disabled = not unlocked
		if vet_done:
			b.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32, 1.0))
		elif is_vet_boss_target and unlocked:
			b.add_theme_color_override("font_color", Color(1.0, 0.54, 0.32, 1.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 9)
		var target_id: int = lvl_idx
		b.pressed.connect(func() -> void: GameState.go_to_level(target_id))
		if offset < 5:
			levels_row1.add_child(b)
		else:
			levels_row2.add_child(b)

	var target_lvl: int = min(GameState.highest_unlocked_level, GameState.LEVEL_SCENES.size())
	play_next_btn.text = Loc.tf("btn_play_sector", [target_lvl])
	_fit_for_touch()


## Taller buttons need every spare pixel of the margins. The language signal repeats this when touch flips.
func _fit_for_touch() -> void:
	var touch: bool = TouchControls.is_enabled()
	TouchFit.fit($Margin, 24.0)
	for side in ["margin_top", "margin_bottom"]:
		($Margin as MarginContainer).add_theme_constant_override(side, 4 if touch else 8)
	($Margin/VBox as VBoxContainer).add_theme_constant_override("separation", 4 if touch else 5)


func _on_play_next() -> void:
	var target_lvl: int = min(GameState.highest_unlocked_level, GameState.LEVEL_SCENES.size())
	GameState.go_to_level(target_lvl)


func _on_buy_minigun_upgrade() -> void:
	var prev_tier: int = GameState.minigun_tier
	var ok: bool = GameState.buy_minigun_upgrade()
	_try_buy(ok)
	# Upgrading Minigun to its final tier (Mk.III) teleports directly into the Headless Horseman Halloween Arena!
	if ok and prev_tier < 3 and GameState.minigun_tier >= 3:
		AudioManager.play_sfx("hell_portal", -1.5, 0.02)
		GameState.go_to_horseman_arena()


func _on_secret_portal_pressed() -> void:
	# The portal is hidden while the kirieshki code is off; ignore a stale press.
	if not GameState.kirieshki_code_active:
		return
	AudioManager.play_sfx("hell_portal", -2.0, 0.04)
	match GameState.kirieshki_stage:
		GameState.KirieshkiStage.HALLOWEEN_UNLOCKED:
			GameState.go_to_halloween_room()
		GameState.KirieshkiStage.GOBLIN_UNLOCKED:
			GameState.go_to_goblin_lair()
		GameState.KirieshkiStage.HORSEMAN_UNLOCKED, GameState.KirieshkiStage.HORSEMAN_DEFEATED:
			GameState.go_to_horseman_arena()
		_:
			GameState.go_to_hell_level(GameState.hell_highest_unlocked)


func _on_reset() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		reset_btn.text = Loc.t("btn_reset_sure")
		return
	GameState.reset_progress()
	code_feedback.text = ""
	active_biome_tab = 1
	_refresh_ui()


## Restrict code entry field to ASCII English letters only.
func _filter_english_only(raw: String) -> String:
	var out: String = ""
	for i in range(raw.length()):
		var c: int = raw.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			out += raw[i]
	return out


func _on_code_text_changed(new_text: String) -> void:
	if _filtering_code:
		return
	var clean: String = _filter_english_only(new_text)
	if clean != new_text:
		_filtering_code = true
		var old_caret: int = code_input.caret_column
		code_input.text = clean
		code_input.caret_column = clampi(old_caret - (new_text.length() - clean.length()), 0, clean.length())
		_filtering_code = false


func _on_code_submitted(raw_text: String) -> void:
	var code: String = _filter_english_only(raw_text)
	code_input.text = ""
	if code.is_empty():
		return
	var msg: String = GameState.redeem_code(code)
	code_feedback.text = msg
	var is_unknown: bool = not GameState.is_valid_secret_code(code)
	AudioManager.play_sfx("code_bad" if is_unknown else "code_ok", -2.5, 0.03)
	_refresh_ui()


func _ensure_time_stop_card() -> void:
	if shop_grid_b2 == null or shop_grid_b2.get_parent() == null:
		return
	var parent := shop_grid_b2.get_parent()
	if parent.get_node_or_null("TimeStopRow") != null:
		return
	var row := HBoxContainer.new()
	row.name = "TimeStopRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ts_box = VBoxContainer.new()
	_ts_box.name = "TimeStopBox"
	_ts_name = Label.new()
	_ts_name.add_theme_font_size_override("font_size", 8)
	_ts_info = Label.new()
	_ts_info.add_theme_font_size_override("font_size", 8)
	_ts_btn = Button.new()
	_ts_btn.add_theme_font_size_override("font_size", 8)
	_ts_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_time_stop()))
	_ts_box.add_child(_ts_name)
	_ts_box.add_child(_ts_info)
	_ts_box.add_child(_ts_btn)
	row.add_child(_ts_box)
	parent.add_child(row)
	parent.move_child(row, shop_grid_b2.get_index() + 1)

extends Control

## Main Menu / Start Screen with live trilingual switcher (EN | DE | UK),
## Auto-Save Profile summary, Continue CTA, Base/Upgrades shortcut,
## 2-click safe New Game reset, volume sliders, and Seasonal New Year theme.

const SANTA_TEX: Texture2D = preload("res://assets/sprites/player_santa.png")

@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/Panel/Margin/VBox/SubtitleLabel
@onready var save_header: Label = $Center/Panel/Margin/VBox/SaveBox/SaveHeader
@onready var hero_stats_label: Label = $Center/Panel/Margin/VBox/SaveBox/HeroStatsLabel
@onready var save_time_label: Label = $Center/Panel/Margin/VBox/SaveBox/SaveTimeLabel
@onready var continue_btn: Button = $Center/Panel/Margin/VBox/Buttons/ContinueBtn
@onready var shop_btn: Button = $Center/Panel/Margin/VBox/Buttons/ShopBtn
@onready var new_game_btn: Button = $Center/Panel/Margin/VBox/Buttons/BottomRow/NewGameBtn
@onready var quit_btn: Button = $Center/Panel/Margin/VBox/Buttons/BottomRow/QuitBtn
@onready var hero_preview: Sprite2D = $HeroPreview
@onready var ally_preview: Sprite2D = $AllyPreview

var _confirm_reset: bool = false
var _lang_btns: Dictionary = {}
var _music_lbl: Label = null
var _sfx_lbl: Label = null
var _lang_lbl: Label = null
var _intro_btn: Button = null
var _credits_btn: Button = null
var _touch_btn: Button = null
var _endless_btn: Button = null
var _save_icon: TextureRect = null
var _sub_icon_l: TextureRect = null
var _sub_icon_r: TextureRect = null


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	AudioManager.play_ambience("")
	AudioManager.play_music("bgm_menu_newyear" if GameState.is_new_year_season() else "bgm_menu_base")

	continue_btn.pressed.connect(_on_continue)
	shop_btn.pressed.connect(func() -> void: AudioManager.play_sfx("ui_click", -5.0); GameState.go_to_shop())
	new_game_btn.pressed.connect(_on_new_game)
	quit_btn.pressed.connect(_on_quit)
	if OS.has_feature("web"):
		quit_btn.visible = false

	_build_language_bar()
	_build_volume_bar()
	_setup_pixel_icons()
	_build_endless_button()
	_build_intro_button()
	_build_credits_button()
	_build_touch_button()

	if not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)

	if GameState.is_new_year_season():
		_apply_new_year_theme()
	_refresh_ui()


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_refresh_ui()


## Build live EN | DE | UK language toggle buttons at the top of the Main Menu card.
func _build_language_bar() -> void:
	var vbox := get_node_or_null("Center/Panel/Margin/VBox")
	if vbox == null or vbox.get_node_or_null("LangRow") != null:
		return
	var row := HBoxContainer.new()
	row.name = "LangRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)

	_lang_lbl = Label.new()
	_lang_lbl.add_theme_font_size_override("font_size", 8)
	_lang_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.88, 1.0))
	row.add_child(_lang_lbl)

	for pair in [["en", "EN"], ["de", "DE"], ["uk", "UK"]]:
		var code: String = str(pair[0])
		var btn := Button.new()
		btn.name = "LangBtn_" + code
		btn.text = str(pair[1])
		btn.add_theme_font_size_override("font_size", 8)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0)
			Loc.set_language(code, true)
		)
		row.add_child(btn)
		_lang_btns[code] = btn

	vbox.add_child(row)
	vbox.move_child(row, 2)


## Wrap key labels with crisp 10x10 pixel icons so Web exports never show emoji tofu boxes.
func _setup_pixel_icons() -> void:
	UiIcons.set_btn_icon(continue_btn, UiIcons.PLAY)
	var save_box := save_header.get_parent()
	if save_box != null and save_box.get_node_or_null("SaveHeaderRow") == null:
		var idx: int = save_header.get_index()
		var row := HBoxContainer.new()
		row.name = "SaveHeaderRow"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 5)
		save_box.add_child(row)
		save_box.move_child(row, idx)
		_save_icon = UiIcons.make_icon_rect(UiIcons.SAVE, "SaveIcon")
		row.add_child(_save_icon)
		save_header.reparent(row)

	var vbox := subtitle_label.get_parent()
	if vbox != null and vbox.get_node_or_null("SubtitleRow") == null:
		var sidx: int = subtitle_label.get_index()
		var srow := HBoxContainer.new()
		srow.name = "SubtitleRow"
		srow.alignment = BoxContainer.ALIGNMENT_CENTER
		srow.add_theme_constant_override("separation", 5)
		vbox.add_child(srow)
		vbox.move_child(srow, sidx)
		_sub_icon_l = UiIcons.make_icon_rect(UiIcons.SNOWFLAKE, "SubSnowL")
		_sub_icon_r = UiIcons.make_icon_rect(UiIcons.SNOWFLAKE, "SubSnowR")
		srow.add_child(_sub_icon_l)
		subtitle_label.reparent(srow)
		srow.add_child(_sub_icon_r)


## Place Endless Mode button beside ShopBtn inside a horizontal MidRow so Main Menu fits 640x360 cleanly.
func _build_endless_button() -> void:
	var buttons := get_node_or_null("Center/Panel/Margin/VBox/Buttons")
	if buttons == null or buttons.get_node_or_null("MidRow") != null:
		return
	var sidx: int = shop_btn.get_index()
	var mid_row := HBoxContainer.new()
	mid_row.name = "MidRow"
	mid_row.add_theme_constant_override("separation", 8)
	buttons.add_child(mid_row)
	buttons.move_child(mid_row, sidx)
	shop_btn.reparent(mid_row)
	shop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_endless_btn = Button.new()
	_endless_btn.name = "EndlessBtn"
	_endless_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_endless_btn.add_theme_font_size_override("font_size", 10)
	_endless_btn.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36, 1.0))
	UiIcons.set_btn_icon(_endless_btn, UiIcons.INFINITY)
	_endless_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		GameState.go_to_endless_menu()
	)
	mid_row.add_child(_endless_btn)


## Add an Intro Comic replay button to the bottom row so players can re-watch the backstory anytime.
func _build_intro_button() -> void:
	var bottom_row := get_node_or_null("Center/Panel/Margin/VBox/Buttons/BottomRow")
	if bottom_row == null or bottom_row.get_node_or_null("IntroBtn") != null:
		return
	_intro_btn = Button.new()
	_intro_btn.name = "IntroBtn"
	_intro_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_intro_btn.add_theme_font_size_override("font_size", 9)
	UiIcons.set_btn_icon(_intro_btn, UiIcons.BOOK)
	_intro_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		GameState.go_to_intro(true)
	)
	bottom_row.add_child(_intro_btn)
	bottom_row.move_child(_intro_btn, 0)


## Small corner button, so the menu panel keeps its size.
func _build_credits_button() -> void:
	_credits_btn = Button.new()
	_credits_btn.name = "CreditsBtn"
	_credits_btn.add_theme_font_size_override("font_size", 9)
	_credits_btn.position = Vector2(8.0, 332.0)
	_credits_btn.custom_minimum_size = Vector2(70.0, 20.0)
	_credits_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		add_child(CreditsPanel.new())
	)
	add_child(_credits_btn)


## Touch controls can be set up on any device, so a PC with a touch screen can use them too.
func _build_touch_button() -> void:
	_touch_btn = Button.new()
	_touch_btn.name = "TouchBtn"
	_touch_btn.add_theme_font_size_override("font_size", 9)
	_touch_btn.position = Vector2(84.0, 332.0)
	_touch_btn.custom_minimum_size = Vector2(70.0, 20.0)
	_touch_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		TouchControls.open_settings()
	)
	add_child(_touch_btn)


## Build compact Music and SFX volume sliders saved directly into GameState.
func _build_volume_bar() -> void:
	var vbox := get_node_or_null("Center/Panel/Margin/VBox")
	if vbox == null or vbox.get_node_or_null("AudioRow") != null:
		return
	var row := HBoxContainer.new()
	row.name = "AudioRow"
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	for pair in [["Music", "lbl_music"], ["SFX", "lbl_sfx"]]:
		var bus_name: String = str(pair[0])
		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.88, 1.0))
		row.add_child(lbl)
		if bus_name == "Music":
			_music_lbl = lbl
		else:
			_sfx_lbl = lbl

		var sl := HSlider.new()
		sl.name = bus_name + "Slider"
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = AudioManager.get_volume(bus_name)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.value_changed.connect(func(v: float) -> void: AudioManager.set_volume(bus_name, v, false))
		sl.drag_ended.connect(func(_changed: bool) -> void: AudioManager.set_volume(bus_name, sl.value, true))
		row.add_child(sl)


## Spawn seasonal snowfall and holiday garland during Dec 10 - Jan 5.
func _apply_new_year_theme() -> void:
	subtitle_label.add_theme_color_override("font_color", Color(0.74, 0.95, 1.0, 1.0))

	var snow := CPUParticles2D.new()
	snow.name = "MenuSnow"
	snow.position = Vector2(320.0, -6.0)
	snow.amount = 65
	snow.lifetime = 7.0
	snow.preprocess = 4.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(330.0, 6.0)
	snow.direction = Vector2(-0.15, 1.0)
	snow.spread = 15.0
	snow.gravity = Vector2(0.0, 10.0)
	snow.initial_velocity_min = 14.0
	snow.initial_velocity_max = 32.0
	snow.color = Color(0.92, 0.97, 1.0, 0.78)
	snow.scale_amount_min = 1.0
	snow.scale_amount_max = 2.0
	add_child(snow)

	var garland := Node2D.new()
	garland.name = "MenuGarland"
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


func _refresh_ui() -> void:
	if GameState.kolomoychyk_bought:
		hero_preview.texture = SANTA_TEX
	ally_preview.visible = GameState.ally_companion_recruited

	var ny_active: bool = GameState.is_new_year_season()
	subtitle_label.text = Loc.t("menu_subtitle_ny" if ny_active else "menu_subtitle")
	if _sub_icon_l != null:
		_sub_icon_l.visible = ny_active
	if _sub_icon_r != null:
		_sub_icon_r.visible = ny_active
	shop_btn.text = Loc.t("menu_shop")
	quit_btn.text = Loc.t("menu_quit")
	if _touch_btn != null:
		_touch_btn.text = Loc.t("touch_btn")
	if _credits_btn != null:
		_credits_btn.text = Loc.t("credits_btn")
	if _intro_btn != null:
		_intro_btn.text = Loc.t("menu_intro_btn")
	if _endless_btn != null:
		_endless_btn.text = Loc.t("menu_endless_btn")
	if _lang_lbl != null:
		_lang_lbl.text = Loc.t("lbl_lang")
	if _music_lbl != null:
		_music_lbl.text = Loc.t("lbl_music")
	if _sfx_lbl != null:
		_sfx_lbl.text = Loc.t("lbl_sfx")

	for code in _lang_btns.keys():
		var b: Button = _lang_btns[code] as Button
		b.disabled = (code == Loc.current_language)

	var has_save: bool = GameState.has_save_data()
	var resume_lvl: int = GameState.get_resume_level()
	var total_lvls: int = GameState.LEVEL_SCENES.size()

	if has_save:
		continue_btn.text = Loc.tf("menu_continue", [resume_lvl])
		save_header.text = Loc.tf("menu_save_header", [
			GameState.completed_levels.size(), total_lvls, GameState.banked_coins, GameState.total_kills
		])
		hero_stats_label.text = GameState.get_hero_summary_text()
		var ts: String = GameState.last_saved_at if not GameState.last_saved_at.is_empty() else Loc.t("menu_save_auto")
		save_time_label.text = Loc.tf("menu_save_time", [ts])
		new_game_btn.visible = true
	else:
		continue_btn.text = Loc.t("menu_start")
		save_header.text = Loc.t("menu_fresh_header")
		hero_stats_label.text = Loc.t("menu_fresh_desc")
		save_time_label.text = Loc.t("menu_fresh_footer")
		new_game_btn.visible = false

	_confirm_reset = false
	new_game_btn.text = Loc.t("menu_new_game")
	UiIcons.set_btn_icon(new_game_btn, null)
	_fit_for_touch()


## On a phone the controls button is a full row of the panel, on a PC a small corner button.
func _fit_for_touch() -> void:
	if _touch_btn == null:
		return
	var touch: bool = TouchControls.is_enabled()
	var vbox := $Center/Panel/Margin/VBox as VBoxContainer
	var host: Node = vbox if touch else self
	if _touch_btn.get_parent() != host:
		_touch_btn.reparent(host, false)
		_touch_btn.position = Vector2(84.0, 332.0)
		_touch_btn.size = Vector2(70.0, 20.0)
	if touch:
		_touch_btn.text = Loc.t("touch_title")
	vbox.add_theme_constant_override("separation", 6 if touch else 8)
	TouchFit.fit(vbox, 28.0)
	TouchFit.fit(_touch_btn, 28.0)
	TouchFit.fit(_credits_btn, 24.0)


func _on_continue() -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	# Play the intro cutscene automatically on a fresh campaign start before Sector 1.
	if not GameState.intro_seen and GameState.get_resume_level() == 1 and GameState.completed_levels.is_empty():
		GameState.go_to_intro(false)
		return
	GameState.go_to_level(GameState.get_resume_level())


func _on_new_game() -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	if not _confirm_reset:
		_confirm_reset = true
		new_game_btn.text = Loc.t("menu_new_game_confirm")
		UiIcons.set_btn_icon(new_game_btn, UiIcons.WARN)
		return
	GameState.reset_progress()
	_refresh_ui()


func _on_quit() -> void:
	if GameState.has_save_data():
		GameState.save_progress()
	get_tree().quit()

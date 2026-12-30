extends CanvasLayer

## Gameplay HUD overlay: health/shield/weapon/coins/objective counters,
## Boss HP bar, dynamic Bullet-Time vignette & ability status, auto-save badge,
## victory/game-over screens, and universal [ESC] Pause Menu with live EN/DE/UK switcher.

signal restart_requested
signal shop_requested
signal next_level_requested
signal main_menu_requested

@onready var hp_bar: HBoxContainer = $TopBar/HPContainer/HPBar
@onready var hp_label: Label = $TopBar/HPContainer/HPLabel
@onready var shield_label: Label = $TopBar/HPContainer/ShieldLabel
@onready var coin_label: Label = $TopBar/HPContainer/CoinLabel
@onready var weapon_label: Label = $TopBar/HPContainer/WeaponLabel
@onready var sector_label: Label = $TopBar/RightInfo/SectorLabel
@onready var enemy_label: Label = $TopBar/RightInfo/EnemyLabel
@onready var objective_label: Label = $TopBar/RightInfo/ObjectiveLabel
@onready var delivery_label: Label = $DeliveryBanner
@onready var toast_label: Label = $ToastLabel
@onready var boss_bar_container: VBoxContainer = $BossBarContainer
@onready var boss_name_label: Label = $BossBarContainer/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $BossBarContainer/BossHPBar
@onready var state_overlay: ColorRect = $StateOverlay
@onready var state_title: Label = $StateOverlay/Center/VBox/TitleLabel
@onready var state_details: Label = $StateOverlay/Center/VBox/DetailsLabel
@onready var next_button: Button = $StateOverlay/Center/VBox/Buttons/NextButton
@onready var shop_button: Button = $StateOverlay/Center/VBox/Buttons/ShopButton
@onready var restart_button: Button = $StateOverlay/Center/VBox/Buttons/RestartButton
@onready var reticle: Sprite2D = $Reticle

var controls_hint: Label = null
var _overlay_active: bool = false
var _pause_active: bool = false
var _toast_timer: float = 0.0
var _save_badge_timer: float = 0.0
var _ability_label: Label = null
var _slowmo_vignette: ColorRect = null
var _save_badge_box: HBoxContainer = null
var _save_badge: Label = null
var _sector_snow_icon: TextureRect = null
var _pause_overlay: ColorRect = null
var _pause_title: Label = null
var _pause_stats_label: Label = null
var _pause_resume_btn: Button = null
var _pause_shop_btn: Button = null
var _pause_retry_btn: Button = null
var _pause_menu_btn: Button = null
var _pause_touch_btn: Button = null
var _ad_btn: Button = null
var _ad_reward: int = 0
var _pause_lang_lbl: Label = null
var _pause_lang_btns: Dictionary = {}
var _pause_mus_lbl: Label = null
var _pause_sfx_lbl: Label = null
var _slowmo_text: String = ""
var _dash_text: String = ""
var _armor_charges: int = 0
var _cached_cur_hp: float = 5.0
var _cached_max_hp: int = 5
var _stop_text: String = ""
var _regen_text: String = ""

# Cached values so live language switching inside Pause Menu refreshes HUD labels immediately
var _cached_banked: int = 0
var _cached_run: int = 0
var _cached_weapon: String = ""
var _cached_killed: int = 0
var _cached_total: int = 0

# Places of the widgets in the scene file; touch mode and the last arena move some of them.
var _home: Dictionary = {}
var _arena: bool = false
var _sector_title: String = ""
var _hint_tween: Tween = null
## Last values of the ability line: its key hints change with the language and with touch mode.
var _ability_args: Dictionary = {}


func _ready() -> void:
	controls_hint = get_node_or_null("ControlsHint") as Label
	if controls_hint == null:
		controls_hint = get_node_or_null("HintLabel") as Label
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("touch_modal")
	state_overlay.visible = false
	delivery_label.visible = false
	toast_label.visible = false
	boss_bar_container.visible = false
	restart_button.pressed.connect(func() -> void: _unpause_clean(); restart_requested.emit())
	shop_button.pressed.connect(func() -> void: _unpause_clean(); shop_requested.emit())
	next_button.pressed.connect(func() -> void: _unpause_clean(); next_level_requested.emit())
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	if not GameState.progress_saved.is_connected(_on_progress_saved):
		GameState.progress_saved.connect(_on_progress_saved)
	if not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)

	# Dynamic Biome 2 HUD widgets so all 20 level scenes gain them automatically
	var hp_cont := get_node_or_null("TopBar/HPContainer")
	if hp_cont != null:
		_ability_label = Label.new()
		_ability_label.name = "AbilityLabel"
		_ability_label.visible = false
		_ability_label.add_theme_color_override("font_color", Color(0.54, 0.95, 1.0, 1.0))
		_ability_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.11, 1.0))
		_ability_label.add_theme_constant_override("outline_size", 3)
		_ability_label.add_theme_font_size_override("font_size", 8)
		hp_cont.add_child(_ability_label)

	_slowmo_vignette = ColorRect.new()
	_slowmo_vignette.name = "BulletTimeVignette"
	_slowmo_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slowmo_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slowmo_vignette.color = Color(0.16, 0.56, 0.95, 0.16)
	_slowmo_vignette.visible = false
	add_child(_slowmo_vignette)
	move_child(_slowmo_vignette, 0)

	# Auto-save confirmation badge at bottom-right with crisp pixel floppy icon
	_save_badge_box = HBoxContainer.new()
	_save_badge_box.name = "SaveBadgeBox"
	_save_badge_box.visible = false
	_save_badge_box.offset_left = 450.0
	_save_badge_box.offset_top = 324.0
	_save_badge_box.offset_right = 630.0
	_save_badge_box.offset_bottom = 340.0
	_save_badge_box.alignment = BoxContainer.ALIGNMENT_END
	_save_badge_box.add_theme_constant_override("separation", 4)
	_save_badge_box.add_child(UiIcons.make_icon_rect(UiIcons.SAVE, "SaveIcon"))
	_save_badge = Label.new()
	_save_badge.name = "SaveBadge"
	_save_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_save_badge.add_theme_color_override("font_color", Color(0.48, 0.98, 0.62, 1.0))
	_save_badge.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.09, 1.0))
	_save_badge.add_theme_constant_override("outline_size", 3)
	_save_badge.add_theme_font_size_override("font_size", 8)
	_save_badge_box.add_child(_save_badge)
	add_child(_save_badge_box)

	# Wrap SectorLabel so a pixel snowflake icon can appear cleanly during the Winter Holiday season
	var right_info := sector_label.get_parent()
	if right_info != null and right_info.get_node_or_null("SectorRow") == null:
		var sidx: int = sector_label.get_index()
		var srow := HBoxContainer.new()
		srow.name = "SectorRow"
		srow.alignment = BoxContainer.ALIGNMENT_END
		srow.add_theme_constant_override("separation", 4)
		right_info.add_child(srow)
		right_info.move_child(srow, sidx)
		sector_label.reparent(srow)
		_sector_snow_icon = UiIcons.make_icon_rect(UiIcons.SNOWFLAKE, "SectorSnowIcon")
		_sector_snow_icon.visible = false
		srow.add_child(_sector_snow_icon)

	UiIcons.set_btn_icon(next_button, UiIcons.PLAY)

	_build_pause_menu()
	_build_ad_button()
	_refresh_localized_labels()
	TouchControls.charge.clear()
	_apply_touch_layout()
	TouchControls.settings_changed.connect(_apply_touch_layout)


## Dynamically construct the universal [ESC] Pause Menu (volume sliders + EN/DE/UK switcher).
func _build_pause_menu() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.05, 0.04, 0.08, 0.82)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(290.0, 0.0)
	vbox.add_theme_constant_override("separation", 6)
	center.add_child(vbox)

	_pause_title = Label.new()
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
	_pause_title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(_pause_title)

	_pause_stats_label = Label.new()
	_pause_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_stats_label.add_theme_color_override("font_color", Color(0.86, 0.92, 0.90, 1.0))
	_pause_stats_label.add_theme_font_size_override("font_size", 8)
	vbox.add_child(_pause_stats_label)

	# Live EN | DE | UK language selector inside Pause Menu
	var lang_row := HBoxContainer.new()
	lang_row.name = "PauseLangRow"
	lang_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_row.add_theme_constant_override("separation", 5)
	vbox.add_child(lang_row)

	_pause_lang_lbl = Label.new()
	_pause_lang_lbl.add_theme_font_size_override("font_size", 8)
	_pause_lang_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.90, 1.0))
	lang_row.add_child(_pause_lang_lbl)

	for pair in [["en", "EN"], ["de", "DE"], ["uk", "UK"]]:
		var code: String = str(pair[0])
		var lb := Button.new()
		lb.name = "PauseLang_" + code
		lb.text = str(pair[1])
		lb.add_theme_font_size_override("font_size", 8)
		lb.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -5.0)
			Loc.set_language(code, true)
		)
		lang_row.add_child(lb)
		_pause_lang_btns[code] = lb

	_pause_resume_btn = Button.new()
	_pause_resume_btn.add_theme_font_size_override("font_size", 10)
	UiIcons.set_btn_icon(_pause_resume_btn, UiIcons.PLAY)
	_pause_resume_btn.pressed.connect(func() -> void: set_paused(false))
	vbox.add_child(_pause_resume_btn)

	_pause_shop_btn = Button.new()
	_pause_shop_btn.add_theme_font_size_override("font_size", 10)
	_pause_shop_btn.pressed.connect(func() -> void:
		_unpause_clean()
		GameState.save_progress()
		shop_requested.emit()
	)
	vbox.add_child(_pause_shop_btn)

	_pause_retry_btn = Button.new()
	_pause_retry_btn.add_theme_font_size_override("font_size", 10)
	_pause_retry_btn.pressed.connect(func() -> void:
		_unpause_clean()
		restart_requested.emit()
	)
	vbox.add_child(_pause_retry_btn)

	_pause_menu_btn = Button.new()
	_pause_menu_btn.add_theme_font_size_override("font_size", 10)
	_pause_menu_btn.pressed.connect(func() -> void:
		_unpause_clean()
		GameState.save_progress()
		main_menu_requested.emit()
	)
	vbox.add_child(_pause_menu_btn)

	_pause_touch_btn = Button.new()
	_pause_touch_btn.add_theme_font_size_override("font_size", 10)
	_pause_touch_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		TouchControls.open_settings()
	)
	vbox.add_child(_pause_touch_btn)

	# Music & SFX sliders inside Pause Menu
	var vol_row := HBoxContainer.new()
	vol_row.name = "PauseAudioRow"
	vol_row.add_theme_constant_override("separation", 6)
	vbox.add_child(vol_row)
	for pair in [["Music", "lbl_music_short"], ["SFX", "lbl_sfx_short"]]:
		var bname: String = str(pair[0])
		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.90, 1.0))
		vol_row.add_child(lbl)
		if bname == "Music":
			_pause_mus_lbl = lbl
		else:
			_pause_sfx_lbl = lbl
		var sl := HSlider.new()
		sl.name = "Pause" + bname + "Slider"
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = AudioManager.get_volume(bname)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.value_changed.connect(func(v: float) -> void: AudioManager.set_volume(bname, v, false))
		sl.drag_ended.connect(func(_c: bool) -> void: AudioManager.set_volume(bname, sl.value, true))
		vol_row.add_child(sl)


## Optional video on the victory screen. It stays hidden unless an ad is loaded, and it never blocks "Next".
func _build_ad_button() -> void:
	_ad_btn = Button.new()
	_ad_btn.name = "AdButton"
	_ad_btn.visible = false
	_ad_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ad_btn.custom_minimum_size = Vector2(230.0, 28.0)
	_ad_btn.focus_mode = Control.FOCUS_NONE
	_ad_btn.add_theme_font_size_override("font_size", 11)
	_ad_btn.pressed.connect(func() -> void:
		if Ads.show_rewarded():
			_ad_btn.disabled = true
	)
	next_button.get_parent().get_parent().add_child(_ad_btn)
	Ads.availability_changed.connect(_refresh_ad_button)
	Ads.reward_earned.connect(_on_ad_reward)
	Ads.ad_closed.connect(_refresh_ad_button)


func _refresh_ad_button() -> void:
	if _ad_reward <= 0:
		return
	_ad_btn.visible = Ads.is_ready()
	_ad_btn.disabled = false
	_ad_btn.text = Loc.tf("ad_offer", [_ad_reward])


func _on_ad_reward() -> void:
	if _ad_reward <= 0:
		return
	GameState.add_ad_reward(_ad_reward)
	AudioManager.play_sfx("shop_buy", -3.0, 0.03)
	_ad_btn.text = Loc.tf("ad_thanks", [_ad_reward])
	_ad_btn.disabled = true
	_ad_btn.visible = true
	# One video per victory.
	_ad_reward = 0


func _on_language_changed(_lang: String) -> void:
	_refresh_localized_labels()


func _refresh_localized_labels() -> void:
	if _save_badge != null:
		_save_badge.text = Loc.t("hud_saved")
	if _pause_title != null:
		_pause_title.text = Loc.t("pause_title")
		_pause_resume_btn.text = Loc.t("pause_resume")
		_pause_shop_btn.text = Loc.t("pause_shop")
		_pause_retry_btn.text = Loc.t("pause_retry")
		_pause_menu_btn.text = Loc.t("pause_menu")
		if _pause_touch_btn != null:
			_pause_touch_btn.text = Loc.t("touch_title")
			_pause_touch_btn.visible = TouchControls.is_enabled()
		_pause_lang_lbl.text = Loc.t("lbl_lang")
		_pause_mus_lbl.text = Loc.t("lbl_music_short")
		_pause_sfx_lbl.text = Loc.t("lbl_sfx_short")
		for code in _pause_lang_btns.keys():
			(_pause_lang_btns[code] as Button).disabled = (code == Loc.current_language)
	next_button.text = Loc.t("btn_next_sector")
	shop_button.text = Loc.t("btn_base_shop")
	restart_button.text = Loc.t("btn_retry")
	update_coins(_cached_banked, _cached_run)
	if not _cached_weapon.is_empty():
		update_weapon(_cached_weapon)
	update_enemy_counter(_cached_killed, _cached_total)
	for method: String in _ability_args:
		callv(method, _ability_args[method])
	_refresh_ability_label()
	if _pause_active and _pause_stats_label != null:
		_pause_stats_label.text = Loc.tf("pause_stats", [
			GameState.completed_levels.size(), GameState.LEVEL_SCENES.size(),
			GameState.banked_coins, GameState.get_hero_summary_text()
		])
	_fit_pause()


# --- Touch layout -------------------------------------------------------------

## Thumbs cover the bottom of the screen, so on touch these widgets sit in the band under the top bar.
## Follows is_enabled(), not the drawn overlay: otherwise everything would jump at each pause.
func _apply_touch_layout() -> void:
	if _home.is_empty():
		for c: Control in [boss_bar_container, toast_label, _save_badge_box]:
			_home[c] = Rect2(c.offset_left, c.offset_top, c.offset_right - c.offset_left, c.offset_bottom - c.offset_top)
		_home["bar_gap"] = boss_bar_container.get_theme_constant("separation")
		_home["bar_font"] = boss_name_label.get_theme_font_size("font_size")
		_home["bar_min"] = boss_hp_bar.custom_minimum_size
		_home["bar_text"] = boss_hp_bar.get_theme_font_size("font_size")
	var touch: bool = TouchControls.is_enabled()
	var bar: Rect2 = Rect2(170.0, 75.0, 300.0, 20.0) if touch else _home[boss_bar_container]
	var toast: Rect2 = _home[toast_label]
	if touch:
		toast.position.y = 98.0
	elif _arena:
		bar.position.y = 322.0
		toast.position.y = 112.0
	boss_bar_container.add_theme_constant_override("separation", 0 if touch else _home["bar_gap"])
	boss_name_label.add_theme_font_size_override("font_size", 9 if touch else _home["bar_font"])
	# The hidden percent text would keep the bar taller than 6 px.
	boss_hp_bar.add_theme_font_size_override("font_size", 1 if touch else _home["bar_text"])
	boss_hp_bar.custom_minimum_size = Vector2(300.0, 6.0) if touch else _home["bar_min"]
	_place(boss_bar_container, bar)
	_place(toast_label, toast)
	_place(_save_badge_box, Rect2(230.0, 42.0, 180.0, 16.0) if touch else _home[_save_badge_box])
	_save_badge_box.alignment = BoxContainer.ALIGNMENT_CENTER if touch else BoxContainer.ALIGNMENT_END
	if controls_hint != null:
		controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if touch else HORIZONTAL_ALIGNMENT_LEFT
		controls_hint.visible = not _arena and not _overlay_active
	_fit_title()
	_fade_hint()
	_fit_pause()
	TouchFit.fit(state_overlay, 32.0)
	restart_button.get_parent().add_theme_constant_override("separation", 16 if touch else 10)


func _place(c: Control, r: Rect2) -> void:
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


## The last arena keeps its floor strip for the boss bar and shows no hint line.
func set_arena_layout(on: bool) -> void:
	_arena = on
	_apply_touch_layout()


## Lower edge of the lab voice strip.
func voice_bottom() -> float:
	return 106.0 if _arena and not TouchControls.is_enabled() else 358.0


## The longest sector names would run into the pause button; the difficulty is the part to lose.
func _fit_title() -> void:
	sector_label.text = _sector_title
	if TouchControls.is_enabled() and sector_label.get_combined_minimum_size().x > 285.0:
		sector_label.text = _sector_title.get_slice(" [", 0)


## The tactic is read at the start; later the line only disturbs. The pause menu repeats it.
func _fade_hint() -> void:
	if controls_hint == null:
		return
	if _hint_tween != null:
		_hint_tween.kill()
		_hint_tween = null
	controls_hint.modulate.a = 1.0
	if TouchControls.is_enabled():
		_hint_tween = create_tween()
		_hint_tween.tween_interval(8.0)
		_hint_tween.tween_property(controls_hint, "modulate:a", 0.0, 0.6)


func _fit_pause() -> void:
	if _pause_overlay == null:
		return
	if _pause_touch_btn != null:
		# The long name is the title of the dialog.
		_pause_touch_btn.text = Loc.t("touch_btn")
		_pause_touch_btn.get_parent().move_child(_pause_touch_btn, _pause_resume_btn.get_index() + 1)
	TouchFit.fit(_pause_overlay, 28.0)
	if TouchControls.is_enabled() and _pause_active and controls_hint != null and not controls_hint.text.is_empty():
		var hint: String = "\n" + controls_hint.text
		if not _pause_stats_label.text.ends_with(hint):
			_pause_stats_label.text += hint


func _on_progress_saved(_ts: String) -> void:
	if _save_badge != null and _save_badge_box != null and not _overlay_active:
		_save_badge.text = Loc.t("hud_saved")
		_save_badge_box.visible = true
		_save_badge_timer = 1.8


func _unpause_clean() -> void:
	_pause_active = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	AudioManager.set_pause_fx(false)
	get_tree().paused = false


## Touch buttons are hidden under the victory and defeat screens.
func is_touch_modal() -> bool:
	return _overlay_active


func pause_for_background() -> void:
	if not _pause_active:
		set_paused(true)


func set_paused(paused: bool) -> void:
	if _overlay_active:
		return
	_pause_active = paused
	get_tree().paused = paused
	AudioManager.set_pause_fx(paused)
	AudioManager.play_sfx("ui_click", -6.0, 0.03)
	if _pause_overlay != null:
		_pause_overlay.visible = paused
	if paused:
		_refresh_localized_labels()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_HIDDEN


func _exit_tree() -> void:
	if GameState.progress_saved.is_connected(_on_progress_saved):
		GameState.progress_saved.disconnect(_on_progress_saved)
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	reticle.visible = not _overlay_active and not _pause_active
	if reticle.visible and TouchControls.is_playing():
		reticle.visible = TouchControls.fire_held
		reticle.position = TouchControls.reticle_position()
	elif reticle.visible:
		reticle.position = get_viewport().get_mouse_position()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_label.visible = false
	if _save_badge_timer > 0.0:
		_save_badge_timer -= delta
		if _save_badge_timer <= 0.0 and _save_badge_box != null:
			_save_badge_box.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE and not _overlay_active:
			set_paused(not _pause_active)
			get_viewport().set_input_as_handled()
		elif _overlay_active and event.physical_keycode == KEY_R:
			restart_requested.emit()


func update_health(current_hp: float, max_hp: int) -> void:
	_cached_cur_hp = current_hp
	_cached_max_hp = max_hp
	var rounded_int: int = int(round(current_hp))
	if absf(current_hp - float(rounded_int)) < 0.05:
		hp_label.text = "HP %d/%d" % [rounded_int, max_hp]
	else:
		hp_label.text = "HP %.1f/%d" % [current_hp, max_hp]
	for child in hp_bar.get_children():
		child.queue_free()
	var full_pips: int = int(floor(current_hp + 0.02))
	var frac: float = clampf(current_hp - float(full_pips), 0.0, 1.0)
	for i in range(max_hp):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(11, 6)
		if i < full_pips:
			pip.color = Color(0.33, 0.94, 1.0, 1.0)
		else:
			pip.color = Color(0.18, 0.22, 0.24, 0.85)
			if i == full_pips and frac > 0.04:
				var fill := ColorRect.new()
				fill.position = Vector2.ZERO
				fill.size = Vector2(round(11.0 * frac), 6.0)
				fill.color = Color(0.33, 0.94, 1.0, 1.0)
				pip.add_child(fill)
		hp_bar.add_child(pip)
	for a in range(_armor_charges):
		var apip := ColorRect.new()
		apip.custom_minimum_size = Vector2(9, 6)
		apip.color = Color(0.98, 0.82, 0.28, 1.0)
		hp_bar.add_child(apip)


func update_armor(charges: int) -> void:
	_armor_charges = max(0, charges)
	update_health(_cached_cur_hp, _cached_max_hp)
	_refresh_ability_label()


func update_shield(ready: bool, ratio: float, lvl: int) -> void:
	if lvl <= 0:
		shield_label.visible = false
		return
	shield_label.visible = true
	if ready:
		shield_label.text = Loc.tf("hud_shield_ready", [lvl])
		shield_label.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
	else:
		shield_label.text = Loc.tf("hud_shield_charge", [lvl, int(ratio * 100.0)])
		shield_label.add_theme_color_override("font_color", Color(0.58, 0.72, 0.78, 1.0))


func update_bullet_time(active: bool, ratio: float, _lvl: int) -> void:
	TouchControls.set_charge("slow", ratio)
	_ability_args["update_bullet_time"] = [active, ratio, _lvl]
	if _slowmo_vignette != null:
		_slowmo_vignette.visible = active
	if active:
		_slowmo_text = Loc.tf("hud_time_active", [int(ratio * 100.0)])
	elif ratio >= 0.99:
		_slowmo_text = Loc.t("hud_time_ready")
	else:
		_slowmo_text = Loc.tf("hud_time_active", [int(ratio * 100.0)])
	_refresh_ability_label()


func update_time_stop(active: bool, ratio: float, unlocked: bool) -> void:
	_ability_args["update_time_stop"] = [active, ratio, unlocked]
	if _slowmo_vignette != null and active:
		_slowmo_vignette.visible = true
		_slowmo_vignette.color = Color(0.72, 0.78, 0.95, 0.22)
	elif _slowmo_vignette != null and not active:
		_slowmo_vignette.color = Color(0.16, 0.56, 0.95, 0.16)
	if not unlocked:
		_stop_text = ""
	elif active:
		_stop_text = Loc.tf("hud_stop_active", [int(ratio * 100.0)])
	elif ratio >= 0.99:
		_stop_text = Loc.t("hud_stop_ready")
	else:
		_stop_text = Loc.tf("hud_stop_active", [int(ratio * 100.0)])
	_refresh_ability_label()


func update_regen(ratio: float) -> void:
	if ratio <= 0.01:
		_regen_text = ""
	else:
		_regen_text = Loc.tf("hud_regen", [int(ratio * 100.0)])
	_refresh_ability_label()


func update_dash(ready: bool, ratio: float, lvl: int) -> void:
	TouchControls.set_charge("dash", 1.0 if ready else ratio)
	_ability_args["update_dash"] = [ready, ratio, lvl]
	if lvl <= 0:
		_dash_text = ""
	elif ready:
		_dash_text = Loc.t("hud_dash_ready")
	else:
		_dash_text = Loc.tf("hud_dash_cd", [int(ratio * 100.0)])
	_refresh_ability_label()


func _refresh_ability_label() -> void:
	if _ability_label == null:
		return
	var parts: Array[String] = []
	if _armor_charges > 0:
		parts.append(Loc.tf("hud_armor", [_armor_charges]))
	if not _slowmo_text.is_empty():
		parts.append(_slowmo_text)
	if not _stop_text.is_empty():
		parts.append(_stop_text)
	if not _dash_text.is_empty():
		parts.append(_dash_text)
	if not _regen_text.is_empty():
		parts.append(_regen_text)
	_ability_label.visible = not parts.is_empty()
	_ability_label.text = " | ".join(parts)


func update_coins(banked: int, run_collected: int) -> void:
	_cached_banked = banked
	_cached_run = run_collected
	coin_label.text = Loc.tf("hud_coins", [banked, run_collected])


func update_weapon(weapon_name: String) -> void:
	_cached_weapon = weapon_name
	var display_name: String = _localized_weapon_name(weapon_name)
	weapon_label.text = Loc.tf("hud_weapon", [display_name])


func update_weapon_ammo(weapon_name: String, ammo: int, mag_size: int, reloading: bool, reload_left: float) -> void:
	_cached_weapon = weapon_name
	var display_name: String = _localized_weapon_name(weapon_name)
	if mag_size <= 0:
		weapon_label.text = Loc.tf("hud_weapon", [display_name])
		weapon_label.add_theme_color_override("font_color", Color(0.65, 0.94, 1.0, 1.0))
	elif reloading:
		weapon_label.text = Loc.tf("hud_weapon_reload", [display_name, reload_left])
		weapon_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.24, 1.0))
	else:
		weapon_label.text = Loc.tf("hud_weapon_ammo", [display_name, ammo, mag_size])
		weapon_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))


func _localized_weapon_name(weapon_name: String) -> String:
	if weapon_name == "Festive RPG":
		return Loc.t("tag_xmas_rpg")
	if weapon_name.begins_with("Minigun"):
		return weapon_name.replace("Minigun", Loc.t("tag_minigun"))
	return weapon_name


func update_sector_title(title: String, show_snowflake: bool = false) -> void:
	_sector_title = title
	_fit_title()
	if _sector_snow_icon != null:
		_sector_snow_icon.visible = show_snowflake


func update_controls_hint(text: String) -> void:
	if controls_hint != null and controls_hint.text != text:
		controls_hint.text = text
		_fade_hint()


func update_objective(text: String) -> void:
	objective_label.text = text


func update_enemy_counter(killed: int, total: int) -> void:
	_cached_killed = killed
	_cached_total = total
	enemy_label.text = Loc.tf("hud_enemies", [killed, total])


func update_boss_bar(current_hp: float, max_hp: float, b_name: String) -> void:
	boss_bar_container.visible = true
	boss_name_label.text = "%s  (%d / %d HP)" % [b_name, int(ceil(current_hp)), int(ceil(max_hp))]
	boss_hp_bar.max_value = max(1.0, max_hp)
	boss_hp_bar.value = clampf(current_hp, 0.0, max_hp)


func hide_boss_bar() -> void:
	boss_bar_container.visible = false


func set_delivery_visible(vis: bool) -> void:
	delivery_label.visible = vis


func update_delivery_status(text: String) -> void:
	delivery_label.visible = true
	delivery_label.text = text


func show_toast(text: String, color: Color = Color(1.0, 0.86, 0.35, 1.0), duration: float = 3.2) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", color)
	toast_label.visible = true
	_toast_timer = duration


## Behind a result only the result counts.
func _hide_play_info() -> void:
	($TopBar as Control).visible = false
	_save_badge_box.visible = false
	_save_badge_timer = 0.0
	if controls_hint != null:
		controls_hint.visible = false


func show_victory(killed: int, total: int, earned_coins: int, total_banked: int, has_next: bool, custom_title: String = "") -> void:
	_overlay_active = true
	_hide_play_info()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	state_title.text = custom_title if not custom_title.is_empty() else Loc.t("win_sector")
	state_title.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
	state_details.text = Loc.tf("win_details", [killed, total, earned_coins, total_banked])
	next_button.text = Loc.t("btn_next_sector")
	shop_button.text = Loc.t("btn_base_shop")
	restart_button.text = Loc.t("btn_retry")
	next_button.visible = has_next
	shop_button.visible = true
	state_overlay.visible = true
	_ad_reward = Ads.reward_for(earned_coins)
	_refresh_ad_button()


func show_game_over(killed: int, total: int, lost_coins: int, custom_title: String = "") -> void:
	_overlay_active = true
	_hide_play_info()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	state_title.text = custom_title if not custom_title.is_empty() else Loc.t("gameover_title")
	state_title.add_theme_color_override("font_color", Color(0.95, 0.36, 0.45, 1.0))
	state_details.text = Loc.tf("lose_details", [killed, total, lost_coins])
	shop_button.text = Loc.t("btn_base_shop")
	restart_button.text = Loc.t("btn_retry")
	next_button.visible = false
	shop_button.visible = true
	state_overlay.visible = true

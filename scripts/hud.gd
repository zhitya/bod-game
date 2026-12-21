extends CanvasLayer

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

var _overlay_active: bool = false
var _pause_active: bool = false
var _toast_timer: float = 0.0
var _save_badge_timer: float = 0.0
var _ability_label: Label = null
var _slowmo_vignette: ColorRect = null
var _save_badge: Label = null
var _pause_overlay: ColorRect = null
var _pause_stats_label: Label = null
var _slowmo_text: String = ""
var _dash_text: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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

	# Dynamic Biome 2 HUD widgets (auto-works across ALL Biome 1 & Biome 2 levels!)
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

	# Subtle auto-save indicator badge at bottom-right
	_save_badge = Label.new()
	_save_badge.name = "SaveBadge"
	_save_badge.visible = false
	_save_badge.offset_left = 480.0
	_save_badge.offset_top = 324.0
	_save_badge.offset_right = 630.0
	_save_badge.offset_bottom = 340.0
	_save_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_save_badge.add_theme_color_override("font_color", Color(0.48, 0.98, 0.62, 1.0))
	_save_badge.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.09, 1.0))
	_save_badge.add_theme_constant_override("outline_size", 3)
	_save_badge.add_theme_font_size_override("font_size", 8)
	_save_badge.text = "💾 Прогрес збережено"
	add_child(_save_badge)

	_build_pause_menu()


func _build_pause_menu() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.05, 0.04, 0.08, 0.80)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(280.0, 0.0)
	vbox.add_theme_constant_override("separation", 7)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

	_pause_stats_label = Label.new()
	_pause_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_stats_label.add_theme_color_override("font_color", Color(0.86, 0.92, 0.90, 1.0))
	_pause_stats_label.add_theme_font_size_override("font_size", 8)
	vbox.add_child(_pause_stats_label)

	var resume_btn := Button.new()
	resume_btn.text = "▶ Продовжити [ESC]"
	resume_btn.add_theme_font_size_override("font_size", 10)
	resume_btn.pressed.connect(func() -> void: set_paused(false))
	vbox.add_child(resume_btn)

	var base_btn := Button.new()
	base_btn.text = "База / Апгрейди (Зберегти)"
	base_btn.add_theme_font_size_override("font_size", 10)
	base_btn.pressed.connect(func() -> void:
		_unpause_clean()
		GameState.save_progress()
		shop_requested.emit()
	)
	vbox.add_child(base_btn)

	var retry_btn := Button.new()
	retry_btn.text = "Повторити сектор"
	retry_btn.add_theme_font_size_override("font_size", 10)
	retry_btn.pressed.connect(func() -> void:
		_unpause_clean()
		restart_requested.emit()
	)
	vbox.add_child(retry_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Головне меню (Зберегти)"
	menu_btn.add_theme_font_size_override("font_size", 10)
	menu_btn.pressed.connect(func() -> void:
		_unpause_clean()
		GameState.save_progress()
		main_menu_requested.emit()
	)
	vbox.add_child(menu_btn)

	# Volume controls inside Pause Menu!
	var vol_row := HBoxContainer.new()
	vol_row.name = "PauseAudioRow"
	vol_row.add_theme_constant_override("separation", 6)
	vbox.add_child(vol_row)
	for pair in [["Муз:", "Music"], ["SFX:", "SFX"]]:
		var lbl := Label.new()
		lbl.text = str(pair[0])
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.90, 1.0))
		vol_row.add_child(lbl)
		var sl := HSlider.new()
		sl.name = "Pause" + str(pair[1]) + "Slider"
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = AudioManager.get_volume(str(pair[1]))
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bname: String = str(pair[1])
		sl.value_changed.connect(func(v: float) -> void: AudioManager.set_volume(bname, v, false))
		sl.drag_ended.connect(func(_c: bool) -> void: AudioManager.set_volume(bname, sl.value, true))
		vol_row.add_child(sl)


func _on_progress_saved(_ts: String) -> void:
	if _save_badge != null:
		_save_badge.visible = true
		_save_badge_timer = 1.8


func _unpause_clean() -> void:
	_pause_active = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	AudioManager.set_pause_fx(false)
	get_tree().paused = false


func set_paused(paused: bool) -> void:
	if _overlay_active:
		return
	_pause_active = paused
	get_tree().paused = paused
	AudioManager.set_pause_fx(paused)
	AudioManager.play_sfx("ui_click", -6.0, 0.03)
	if _pause_overlay != null:
		_pause_overlay.visible = paused
	if paused and _pause_stats_label != null:
		_pause_stats_label.text = "Пройдено: %d/%d | Банк: %d коїнів\n%s" % [
			GameState.completed_levels.size(), GameState.LEVEL_SCENES.size(),
			GameState.banked_coins, GameState.get_hero_summary_text()
		]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_HIDDEN


func _exit_tree() -> void:
	if GameState.progress_saved.is_connected(_on_progress_saved):
		GameState.progress_saved.disconnect(_on_progress_saved)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	reticle.visible = not _overlay_active and not _pause_active
	if reticle.visible:
		reticle.position = get_viewport().get_mouse_position()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_label.visible = false
	if _save_badge_timer > 0.0:
		_save_badge_timer -= delta
		if _save_badge_timer <= 0.0 and _save_badge != null:
			_save_badge.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE and not _overlay_active:
			set_paused(not _pause_active)
			get_viewport().set_input_as_handled()
		elif _overlay_active and event.physical_keycode == KEY_R:
			restart_requested.emit()


func update_health(current_hp: int, max_hp: int) -> void:
	hp_label.text = "HP %d/%d" % [current_hp, max_hp]
	for child in hp_bar.get_children():
		child.queue_free()
	for i in range(max_hp):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(11, 6)
		pip.color = Color(0.33, 0.94, 1.0, 1.0) if i < current_hp else Color(0.18, 0.22, 0.24, 0.85)
		hp_bar.add_child(pip)


func update_shield(ready: bool, ratio: float, lvl: int) -> void:
	if lvl <= 0:
		shield_label.visible = false
		return
	shield_label.visible = true
	if ready:
		shield_label.text = "ЩИТ Lv.%d: АКТИВНИЙ" % lvl
		shield_label.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
	else:
		shield_label.text = "ЩИТ Lv.%d: ЗАРЯД %d%%" % [lvl, int(ratio * 100.0)]
		shield_label.add_theme_color_override("font_color", Color(0.58, 0.72, 0.78, 1.0))


func update_bullet_time(active: bool, ratio: float, lvl: int) -> void:
	if _slowmo_vignette != null:
		_slowmo_vignette.visible = active
	if lvl <= 0:
		_slowmo_text = ""
	elif active:
		_slowmo_text = "[Q] ЧАС: %d%%" % int(ratio * 100.0)
	elif ratio >= 0.99:
		_slowmo_text = "[Q] ЧАС: ГОТОВО"
	else:
		_slowmo_text = "[Q] ЧАС: %d%%" % int(ratio * 100.0)
	_refresh_ability_label()


func update_dash(ready: bool, ratio: float, lvl: int) -> void:
	if lvl <= 0:
		_dash_text = ""
	elif ready:
		_dash_text = "[C] РИВОК: ГОТОВО"
	else:
		_dash_text = "[C] РИВОК: %d%%" % int(ratio * 100.0)
	_refresh_ability_label()


func _refresh_ability_label() -> void:
	if _ability_label == null:
		return
	var parts: Array[String] = []
	if not _slowmo_text.is_empty():
		parts.append(_slowmo_text)
	if not _dash_text.is_empty():
		parts.append(_dash_text)
	_ability_label.visible = not parts.is_empty()
	_ability_label.text = " | ".join(parts)


func update_coins(banked: int, run_collected: int) -> void:
	coin_label.text = "КОЇНИ: %d (+%d)" % [banked, run_collected]


func update_weapon(weapon_name: String) -> void:
	weapon_label.text = "ЗБРОЯ: %s" % weapon_name


func update_sector_title(title: String) -> void:
	sector_label.text = title


func update_objective(text: String) -> void:
	objective_label.text = text


func update_enemy_counter(killed: int, total: int) -> void:
	enemy_label.text = "ВОРОГИ: %d/%d" % [killed, total]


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


func show_victory(killed: int, total: int, earned_coins: int, total_banked: int, has_next: bool, custom_title: String = "СЕКТОР ПРОЙДЕНО") -> void:
	_overlay_active = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	state_title.text = custom_title
	state_title.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
	state_details.text = "Ворогів: %d/%d | Зараховано: +%d коїнів (Банк: %d)" % [killed, total, earned_coins, total_banked]
	next_button.visible = has_next
	shop_button.visible = true
	state_overlay.visible = true


func show_game_over(killed: int, total: int, lost_coins: int, custom_title: String = "ЗАРАЖЕННЯ ФАТАЛЬНЕ") -> void:
	_overlay_active = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	state_title.text = custom_title
	state_title.add_theme_color_override("font_color", Color(0.95, 0.36, 0.45, 1.0))
	state_details.text = "Ворогів: %d/%d | Втрачено коїнів забігу: %d" % [killed, total, lost_coins]
	next_button.visible = false
	shop_button.visible = true
	state_overlay.visible = true

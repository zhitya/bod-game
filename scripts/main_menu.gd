extends Control

## Main Menu / Start Screen with live Auto-Save Profile summary, Continue CTA,
## Base/Upgrades shortcut, 2-click safe New Game reset, and Seasonal New Year theme.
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
	_build_volume_bar()

	if GameState.is_new_year_season():
		_apply_new_year_theme()
	_refresh_ui()


func _build_volume_bar() -> void:
	var vbox := get_node_or_null("Center/Panel/Margin/VBox")
	if vbox == null or vbox.get_node_or_null("AudioRow") != null:
		return
	var row := HBoxContainer.new()
	row.name = "AudioRow"
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	for pair in [["Музика:", "Music"], ["Ефекти:", "SFX"]]:
		var lbl := Label.new()
		lbl.text = str(pair[0])
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.88, 1.0))
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.name = str(pair[1]) + "Slider"
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = AudioManager.get_volume(str(pair[1]))
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bus_name: String = str(pair[1])
		sl.value_changed.connect(func(v: float) -> void: AudioManager.set_volume(bus_name, v, false))
		sl.drag_ended.connect(func(_changed: bool) -> void: AudioManager.set_volume(bus_name, sl.value, true))
		row.add_child(sl)


func _apply_new_year_theme() -> void:
	subtitle_label.text = "❄ Поствірусний екшн-платформер | НОВОРІЧНИЙ ІВЕНТ (10.12–05.01) ❄"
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

	var has_save: bool = GameState.has_save_data()
	var resume_lvl: int = GameState.get_resume_level()
	var total_lvls: int = GameState.LEVEL_SCENES.size()

	if has_save:
		continue_btn.text = "▶ ПРОДОВЖИТИ: СЕКТОР %d" % resume_lvl
		save_header.text = "💾 ЗБЕРЕЖЕНИЙ ПРОГРЕС: Пройдено %d/%d | Коїни: %d | Знищено: %d" % [
			GameState.completed_levels.size(), total_lvls, GameState.banked_coins, GameState.total_kills
		]
		hero_stats_label.text = GameState.get_hero_summary_text()
		var ts: String = GameState.last_saved_at if not GameState.last_saved_at.is_empty() else "автоматично"
		save_time_label.text = "Автозбереження активне | Останній запис: %s" % ts
		new_game_btn.visible = true
	else:
		continue_btn.text = "▶ ПОЧАТИ ГРУ (СЕКТОР 1)"
		save_header.text = "💾 АВТОЗБЕРЕЖЕННЯ УВІМКНЕНО"
		hero_stats_label.text = "Усі пройдені сектори, зброя, апгрейди та параметри героя зберігаються автоматично."
		save_time_label.text = "Сектори 1–20 (Біом 1: Природа + Біом 2: Заражене місто)"
		new_game_btn.visible = false

	_confirm_reset = false
	new_game_btn.text = "Нова гра (Скинути сейв)"


func _on_continue() -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	GameState.go_to_level(GameState.get_resume_level())


func _on_new_game() -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	if not _confirm_reset:
		_confirm_reset = true
		new_game_btn.text = "⚠ Точно скинути? Натисни ще раз!"
		return
	GameState.reset_progress()
	_refresh_ui()


func _on_quit() -> void:
	if GameState.has_save_data():
		GameState.save_progress()
	get_tree().quit()

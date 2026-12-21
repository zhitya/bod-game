extends Control

@onready var coins_label: Label = $Margin/VBox/Header/CoinsLabel
@onready var diff_normal_btn: Button = $Margin/VBox/DiffRow/NormalBtn
@onready var diff_hard_btn: Button = $Margin/VBox/DiffRow/HardBtn
@onready var diff_vet_btn: Button = $Margin/VBox/DiffRow/VeteranBtn
@onready var diff_desc: Label = $Margin/VBox/DiffDescLabel

@onready var biome1_tab_btn: Button = $Margin/VBox/BiomeTabRow/Biome1TabBtn
@onready var biome2_tab_btn: Button = $Margin/VBox/BiomeTabRow/Biome2TabBtn
@onready var shop_grid_b1: HBoxContainer = $Margin/VBox/ShopGrid
@onready var shop_grid_b2: HBoxContainer = $Margin/VBox/ShopGridB2
@onready var sectors_header: Label = $Margin/VBox/SectorsHeader

# Biome 1 Upgrade Controls
@onready var hp_btn: Button = $Margin/VBox/ShopGrid/HPBox/BuyHPButton
@onready var hp_info: Label = $Margin/VBox/ShopGrid/HPBox/InfoLabel
@onready var carbine_btn: Button = $Margin/VBox/ShopGrid/CarbineBox/BuyCarbineButton
@onready var carbine_info: Label = $Margin/VBox/ShopGrid/CarbineBox/InfoLabel
@onready var shotgun_btn: Button = $Margin/VBox/ShopGrid/ShotgunBox/BuyShotgunButton
@onready var shotgun_info: Label = $Margin/VBox/ShopGrid/ShotgunBox/InfoLabel
@onready var shield_btn: Button = $Margin/VBox/ShopGrid/ShieldBox/BuyShieldButton
@onready var shield_info: Label = $Margin/VBox/ShopGrid/ShieldBox/InfoLabel
@onready var jetpack_btn: Button = $Margin/VBox/ShopGrid/JetpackBox/BuyJetpackButton
@onready var jetpack_info: Label = $Margin/VBox/ShopGrid/JetpackBox/InfoLabel
@onready var kolomoychyk_box: VBoxContainer = $Margin/VBox/ShopGrid/KolomoychykBox
@onready var kolomoychyk_btn: Button = $Margin/VBox/ShopGrid/KolomoychykBox/BuyKolomoychykButton
@onready var kolomoychyk_info: Label = $Margin/VBox/ShopGrid/KolomoychykBox/InfoLabel

# Biome 2 Upgrade Controls (New Weapon + 4 Unique Upgrades)
@onready var rail_btn: Button = $Margin/VBox/ShopGridB2/RailRifleBox/BuyRailButton
@onready var rail_info: Label = $Margin/VBox/ShopGridB2/RailRifleBox/InfoLabel
@onready var slowmo_btn: Button = $Margin/VBox/ShopGridB2/SlowmoBox/BuySlowmoButton
@onready var slowmo_info: Label = $Margin/VBox/ShopGridB2/SlowmoBox/InfoLabel
@onready var dash_btn: Button = $Margin/VBox/ShopGridB2/DashBox/BuyDashButton
@onready var dash_info: Label = $Margin/VBox/ShopGridB2/DashBox/InfoLabel
@onready var jetpack_mk2_btn: Button = $Margin/VBox/ShopGridB2/JetpackMk2Box/BuyJetpackMk2Button
@onready var jetpack_mk2_info: Label = $Margin/VBox/ShopGridB2/JetpackMk2Box/InfoLabel
@onready var magnet_btn: Button = $Margin/VBox/ShopGridB2/MagnetBox/BuyMagnetButton
@onready var magnet_info: Label = $Margin/VBox/ShopGridB2/MagnetBox/InfoLabel

@onready var levels_row1: HBoxContainer = $Margin/VBox/LevelsRow1
@onready var levels_row2: HBoxContainer = $Margin/VBox/LevelsRow2
@onready var play_next_btn: Button = $Margin/VBox/Footer/PlayNextButton
@onready var reset_btn: Button = $Margin/VBox/Footer/ResetButton
@onready var code_input: LineEdit = $Margin/VBox/Footer/CodeInput
@onready var code_feedback: Label = $Margin/VBox/Footer/CodeFeedback

var active_biome_tab: int = 1
var _filtering_code: bool = false
var _confirm_reset: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	AudioManager.play_ambience("")
	AudioManager.play_music("bgm_menu_newyear" if GameState.is_new_year_season() else "bgm_menu_base")
	if GameState.highest_unlocked_level >= 11 and GameState.current_level_index >= 10:
		active_biome_tab = 2
	else:
		active_biome_tab = 1

	diff_normal_btn.pressed.connect(func() -> void: _set_diff(GameState.Difficulty.NORMAL))
	diff_hard_btn.pressed.connect(func() -> void: _set_diff(GameState.Difficulty.HARD))
	diff_vet_btn.pressed.connect(func() -> void: _set_diff(GameState.Difficulty.VETERAN))

	biome1_tab_btn.pressed.connect(func() -> void: set_biome_tab(1))
	biome2_tab_btn.pressed.connect(func() -> void: set_biome_tab(2))

	# Biome 1 buttons
	hp_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_max_hp_upgrade()))
	carbine_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_carbine_upgrade()))
	shotgun_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_shotgun()))
	shield_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_shield_upgrade()))
	jetpack_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_jetpack()))
	kolomoychyk_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_kolomoychyk()))

	# Biome 2 buttons
	rail_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_rail_rifle_upgrade()))
	slowmo_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_slowmo_upgrade()))
	dash_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_dash_upgrade()))
	jetpack_mk2_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_jetpack_mk2()))
	magnet_btn.pressed.connect(func() -> void: _try_buy(GameState.buy_magnet_upgrade()))

	play_next_btn.pressed.connect(_on_play_next)
	reset_btn.pressed.connect(_on_reset)
	code_input.text_changed.connect(_on_code_text_changed)
	code_input.text_submitted.connect(_on_code_submitted)

	# Add quick "Головне меню" button into Footer cleanly
	var footer := get_node_or_null("Margin/VBox/Footer")
	if footer != null and footer.get_node_or_null("MenuButton") == null:
		var m_btn := Button.new()
		m_btn.name = "MenuButton"
		m_btn.text = "Меню"
		m_btn.add_theme_font_size_override("font_size", 9)
		m_btn.pressed.connect(func() -> void:
			GameState.save_progress()
			GameState.go_to_main_menu()
		)
		footer.add_child(m_btn)
		footer.move_child(m_btn, 0)

	if GameState.is_new_year_season():
		_apply_new_year_shop_theme()
	_refresh_ui()


func _try_buy(ok: bool) -> void:
	if ok:
		AudioManager.play_sfx("shop_buy", -3.0, 0.04)
		_refresh_ui()
	else:
		AudioManager.play_sfx("shop_denied", -4.0, 0.04)


func set_biome_tab(tab: int) -> void:
	if tab == 2 and GameState.highest_unlocked_level < 11:
		return
	active_biome_tab = clampi(tab, 1, 2)
	AudioManager.play_sfx("ui_click", -6.0)
	_refresh_ui()


func _apply_new_year_shop_theme() -> void:
	var bg := get_node_or_null("BG") as ColorRect
	if bg != null:
		bg.color = Color(0.06, 0.10, 0.19, 1.0)
	var title := get_node_or_null("Margin/VBox/Header/Title") as Label
	if title != null:
		title.text = "B.O.D. - Меню ❄"
		title.add_theme_color_override("font_color", Color(0.74, 0.95, 1.0, 1.0))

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
	var saved_tag: String = " | 💾 Збережено" if GameState.has_save_data() else ""
	coins_label.text = "БАНК: %d%s" % [GameState.banked_coins, saved_tag]
	_confirm_reset = false
	reset_btn.text = "Скинути"

	# Difficulty bar
	diff_normal_btn.disabled = (GameState.difficulty == GameState.Difficulty.NORMAL)
	diff_hard_btn.disabled = (GameState.difficulty == GameState.Difficulty.HARD)
	diff_vet_btn.disabled = (GameState.difficulty == GameState.Difficulty.VETERAN)
	match GameState.difficulty:
		GameState.Difficulty.NORMAL:
			diff_desc.text = "СКЛАДНІСТЬ: НОРМАЛЬНА — 1.0× HP ворогів | 1/2 урон по герою | 100% коїнів"
		GameState.Difficulty.HARD:
			diff_desc.text = "СКЛАДНІСТЬ: СКЛАДНА — 1.5× HP ворогів | 2/3 урон по герою | 100% коїнів"
		GameState.Difficulty.VETERAN:
			diff_desc.text = "СКЛАДНІСТЬ: ВЕТЕРАН — 2.0× HP ворогів | 0.75× урон куль | 2/4 урон по герою | 0.5× коїнів"

	# Biome tabs state
	var b2_unlocked: bool = GameState.highest_unlocked_level >= 11
	if not b2_unlocked:
		active_biome_tab = 1
	biome1_tab_btn.text = "▶ БІОМ 1: Природа (1–10)" if active_biome_tab == 1 else "БІОМ 1: Природа (1–10)"
	biome1_tab_btn.disabled = (active_biome_tab == 1)
	if b2_unlocked:
		biome2_tab_btn.text = "▶ БІОМ 2: Заражене місто (11–20)" if active_biome_tab == 2 else "БІОМ 2: Заражене місто (11–20)"
		biome2_tab_btn.disabled = (active_biome_tab == 2)
	else:
		biome2_tab_btn.text = "🔒 БІОМ 2: Місто (пройди Боса 1 на Секторі 10)"
		biome2_tab_btn.disabled = true

	shop_grid_b1.visible = (active_biome_tab == 1)
	shop_grid_b2.visible = (active_biome_tab == 2)

	# --- BIOME 1 UPGRADES ---
	var hp_cost: int = GameState.get_next_hp_cost()
	hp_info.text = "Макс. HP: %d (+%d/3)" % [5 + GameState.bonus_max_hp, GameState.bonus_max_hp]
	hp_btn.text = "МАКС." if hp_cost < 0 else "+1 HP (%d)" % hp_cost
	hp_btn.disabled = (hp_cost < 0 or GameState.banked_coins < hp_cost)

	var c_cost: int = GameState.get_next_carbine_cost()
	carbine_info.text = "UV Carbine Mk.%d/3" % GameState.carbine_tier
	carbine_btn.text = "МАКС." if c_cost < 0 else "Mk.%d (%d)" % [GameState.carbine_tier + 1, c_cost]
	carbine_btn.disabled = (c_cost < 0 or GameState.banked_coins < c_cost)

	if GameState.shotgun_unlocked:
		shotgun_info.text = "Відкрито [1-4]"
		shotgun_btn.text = "КУПЛЕНО"
		shotgun_btn.disabled = true
	else:
		shotgun_info.text = "5 дробин (22°)"
		shotgun_btn.text = "Купити (%d)" % GameState.SHOTGUN_COST
		shotgun_btn.disabled = GameState.banked_coins < GameState.SHOTGUN_COST

	var s_cost: int = GameState.get_next_shield_cost()
	if GameState.shield_level == 0:
		shield_info.text = "Блок 1 удару (14с)"
	elif GameState.shield_level == 1:
		shield_info.text = "Lv.1 (14с → 10с)"
	else:
		shield_info.text = "Lv.2 (реген 10с)"
	shield_btn.text = "МАКС." if s_cost < 0 else "Lv.%d (%d)" % [GameState.shield_level + 1, s_cost]
	shield_btn.disabled = (s_cost < 0 or GameState.banked_coins < s_cost)

	if GameState.jetpack_unlocked:
		jetpack_info.text = "10с Mk.II!" if GameState.jetpack_mk2_unlocked else "6.5с [Shift/ПКМ]"
		jetpack_btn.text = "КУПЛЕНО"
		jetpack_btn.disabled = true
	else:
		jetpack_info.text = "Політ 6.5с [Shift/ПКМ]"
		jetpack_btn.text = "Купити (%d)" % GameState.JETPACK_COST
		jetpack_btn.disabled = GameState.banked_coins < GameState.JETPACK_COST

	kolomoychyk_box.visible = GameState.kolomoychyk_unlocked
	if GameState.kolomoychyk_unlocked:
		kolomoychyk_info.text = "допоміг а може ще сюрприз буде?"
		if GameState.kolomoychyk_bought:
			kolomoychyk_btn.text = "КУПЛЕНО! 🎅"
			kolomoychyk_btn.disabled = true
		else:
			kolomoychyk_btn.text = "Купити (%d)" % GameState.KOLOMOYCHYK_COST
			kolomoychyk_btn.disabled = GameState.banked_coins < GameState.KOLOMOYCHYK_COST

	# --- BIOME 2 UPGRADES (New Weapon + 4 Unique Upgrades) ---
	var r_cost: int = GameState.get_next_rail_cost()
	if GameState.rail_rifle_tier == 0:
		rail_info.text = "Нова зброя: 3 урон, пробиття 1"
		rail_btn.text = "Купити Mk.1 (%d)" % r_cost
	elif GameState.rail_rifle_tier == 1:
		rail_info.text = "Mk.1/3 → Mk.2 (4 ур., проб. 2)"
		rail_btn.text = "Mk.2 (%d)" % r_cost
	elif GameState.rail_rifle_tier == 2:
		rail_info.text = "Mk.2/3 → Mk.3 (5 ур., проб. 3)"
		rail_btn.text = "Mk.3 (%d)" % r_cost
	else:
		rail_info.text = "Mk.3/3 МАКС (5 ур., проб. 3)"
		rail_btn.text = "МАКС."
	rail_btn.disabled = (r_cost < 0 or GameState.banked_coins < r_cost)

	var sm_cost: int = GameState.get_next_slowmo_cost()
	if GameState.slowmo_level == 0:
		slowmo_info.text = "0.35× вороги (3.5с, КД 14с)"
	elif GameState.slowmo_level == 1:
		slowmo_info.text = "Lv.1 → Lv.2 (5.0с, КД 10с)"
	else:
		slowmo_info.text = "Lv.2 МАКС (5.0с, КД 10с)"
	slowmo_btn.text = "МАКС." if sm_cost < 0 else "Lv.%d (%d)" % [GameState.slowmo_level + 1, sm_cost]
	slowmo_btn.disabled = (sm_cost < 0 or GameState.banked_coins < sm_cost)

	var d_cost: int = GameState.get_next_dash_cost()
	if GameState.dash_level == 0:
		dash_info.text = "+18% біг + ривок (i-frames)"
	elif GameState.dash_level == 1:
		dash_info.text = "Lv.1 → Lv.2 (+30%, КД 1.4с)"
	else:
		dash_info.text = "Lv.2 МАКС (+30%, КД 1.4с)"
	dash_btn.text = "МАКС." if d_cost < 0 else "Lv.%d (%d)" % [GameState.dash_level + 1, d_cost]
	dash_btn.disabled = (d_cost < 0 or GameState.banked_coins < d_cost)

	if not GameState.jetpack_unlocked:
		jetpack_mk2_info.text = "Спочатку купи Джетпак у Біомі 1"
		jetpack_mk2_btn.text = "🔒 (%d)" % GameState.JETPACK_MK2_COST
		jetpack_mk2_btn.disabled = true
	elif GameState.jetpack_mk2_unlocked:
		jetpack_mk2_info.text = "10с політ / 1.1с заряд / -138"
		jetpack_mk2_btn.text = "КУПЛЕНО"
		jetpack_mk2_btn.disabled = true
	else:
		jetpack_mk2_info.text = "10с політ, 1.1с заряд, швидший"
		jetpack_mk2_btn.text = "Купити (%d)" % GameState.JETPACK_MK2_COST
		jetpack_mk2_btn.disabled = GameState.banked_coins < GameState.JETPACK_MK2_COST

	var m_cost: int = GameState.get_next_magnet_cost()
	if GameState.magnet_level == 0:
		magnet_info.text = "Радіус 160px + 25% коїнів"
	elif GameState.magnet_level == 1:
		magnet_info.text = "Lv.1 → Lv.2 (240px + 50%)"
	else:
		magnet_info.text = "Lv.2 МАКС (240px + 50%)"
	magnet_btn.text = "МАКС." if m_cost < 0 else "Lv.%d (%d)" % [GameState.magnet_level + 1, m_cost]
	magnet_btn.disabled = (m_cost < 0 or GameState.banked_coins < m_cost)

	# --- SECTOR BUTTONS FOR ACTIVE BIOME TAB ---
	for row in [levels_row1, levels_row2]:
		for child in row.get_children():
			child.queue_free()

	if active_biome_tab == 1:
		sectors_header.text = "БІОМ 1 — ЗАРАЖЕНА ПРИРОДА (СЕКТОРИ 1–10 + БОС INTER VIRUS):"
		var b1_names: Array[String] = [
			"1: Вихід", "2: Щур", "3: Ліки", "4: Virus2", "5: Вовк",
			"6: Ліки II", "7: Щур II", "8: Вовк II", "9: Обидва", "10: БОС"
		]
		for i in range(1, 11):
			var b := Button.new()
			var unlocked: bool = i <= GameState.highest_unlocked_level and i <= GameState.LEVEL_SCENES.size()
			var done_mark: String = "✓ " if GameState.is_level_completed(i) else ""
			b.text = (done_mark + b1_names[i - 1]) if unlocked else ("🔒 %d" % i)
			b.disabled = not unlocked
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 9)
			var lvl_idx: int = i
			b.pressed.connect(func() -> void: GameState.go_to_level(lvl_idx))
			if i <= 5:
				levels_row1.add_child(b)
			else:
				levels_row2.add_child(b)
	else:
		sectors_header.text = "БІОМ 2 — ЗАРАЖЕНЕ МІСТО (СЕКТОРИ 11–20 + БОС 2 БРОНЕМАШИНА):"
		var b2_names: Array[String] = [
			"11: Проспект", "12: Бита", "13: Ліки III", "14: Стрільці", "15: Зачистка",
			"16: Будинок", "17: СБУ", "18: Ліки IV", "19: Кордон", "20: БОС 2"
		]
		for offset in range(10):
			var lvl_idx: int = 11 + offset
			var b := Button.new()
			var playable: bool = lvl_idx <= GameState.LEVEL_SCENES.size()
			var unlocked: bool = playable and lvl_idx <= GameState.highest_unlocked_level
			var done_mark: String = "✓ " if GameState.is_level_completed(lvl_idx) else ""
			b.text = (done_mark + b2_names[offset]) if unlocked else ("🔒 %d" % lvl_idx)
			b.disabled = not unlocked
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 9)
			var target_id: int = lvl_idx
			b.pressed.connect(func() -> void: GameState.go_to_level(target_id))
			if offset < 5:
				levels_row1.add_child(b)
			else:
				levels_row2.add_child(b)

	var target_lvl: int = min(GameState.highest_unlocked_level, GameState.LEVEL_SCENES.size())
	play_next_btn.text = "Грати: Сектор %d ▶" % target_lvl


func _on_play_next() -> void:
	var target_lvl: int = min(GameState.highest_unlocked_level, GameState.LEVEL_SCENES.size())
	GameState.go_to_level(target_lvl)


func _on_reset() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		reset_btn.text = "Точно?"
		return
	GameState.reset_progress()
	code_feedback.text = ""
	active_biome_tab = 1
	_refresh_ui()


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
	if msg.begins_with("Невідомий"):
		AudioManager.play_sfx("code_bad", -3.0, 0.04)
	else:
		AudioManager.play_sfx("code_ok", -2.5, 0.03)
	_refresh_ui()

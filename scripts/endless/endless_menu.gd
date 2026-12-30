extends Control

## Endless Mode Biome Selection & Records Lobby.
## Lets the Hero start in any of 5 distinct biomes (Hell, Jungle, Laboratory, Dungeon, Factory)
## or click Random Biome, while displaying per-biome and overall persistent Records.

const BIOMES: Array[Dictionary] = [
	{"id": "hell", "name_key": "endless_biome_hell", "color": Color(1.0, 0.44, 0.28, 1.0)},
	{"id": "jungle", "name_key": "endless_biome_jungle", "color": Color(0.45, 0.94, 0.48, 1.0)},
	{"id": "lab", "name_key": "endless_biome_lab", "color": Color(0.42, 0.94, 1.0, 1.0)},
	{"id": "dungeon", "name_key": "endless_biome_dungeon", "color": Color(0.84, 0.62, 1.0, 1.0)},
	{"id": "factory", "name_key": "endless_biome_factory", "color": Color(1.0, 0.78, 0.32, 1.0)},
]

var _title_lbl: Label = null
var _sub_lbl: Label = null
var _overall_lbl: Label = null
var _biome_cards: Dictionary = {}
var _random_btn: Button = null
var _back_btn: Button = null


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.play_ambience("")
	AudioManager.play_music("bgm_menu_newyear" if GameState.is_new_year_season() else "bgm_menu_base")

	_build_ui()
	if not Loc.language_changed.is_connected(_refresh_ui):
		Loc.language_changed.connect(_refresh_ui)
	_refresh_ui()


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_refresh_ui):
		Loc.language_changed.disconnect(_refresh_ui)


func _biome_icon(bid: String) -> Texture2D:
	match bid:
		"hell": return UiIcons.FIRE
		"jungle": return UiIcons.LEAF
		"lab": return UiIcons.FLASK
		"dungeon": return UiIcons.SKULL
		"factory": return UiIcons.GEAR
	return UiIcons.INFINITY


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.07, 0.10, 1.0)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_theme_constant_override("separation", 6)
	hdr.add_child(UiIcons.make_icon_rect(UiIcons.INFINITY, "InfIcon"))
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 15)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	hdr.add_child(_title_lbl)
	vbox.add_child(hdr)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 9)
	_sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.92, 1.0))
	vbox.add_child(_sub_lbl)

	# Overall Records banner
	var rec_row := HBoxContainer.new()
	rec_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rec_row.add_theme_constant_override("separation", 5)
	rec_row.add_child(UiIcons.make_icon_rect(UiIcons.TROPHY, "TrophyIcon"))
	_overall_lbl = Label.new()
	_overall_lbl.add_theme_font_size_override("font_size", 9)
	_overall_lbl.add_theme_color_override("font_color", Color(0.56, 0.96, 0.72, 1.0))
	rec_row.add_child(_overall_lbl)
	vbox.add_child(rec_row)

	# 5 Biome Cards Grid
	var grid := HBoxContainer.new()
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("separation", 8)
	vbox.add_child(grid)

	for b in BIOMES:
		var bid: String = str(b["id"])
		var col: Color = b["color"]
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.11, 0.15, 0.96)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = col
		sb.corner_radius_top_left = 3
		sb.corner_radius_top_right = 3
		sb.corner_radius_bottom_left = 3
		sb.corner_radius_bottom_right = 3
		panel.add_theme_stylebox_override("panel", sb)
		grid.add_child(panel)

		var cm := MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 6)
		cm.add_theme_constant_override("margin_top", 8)
		cm.add_theme_constant_override("margin_right", 6)
		cm.add_theme_constant_override("margin_bottom", 8)
		panel.add_child(cm)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 6)
		cm.add_child(cv)

		var icon_row := HBoxContainer.new()
		icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
		var ic := UiIcons.make_icon_rect(_biome_icon(bid), "Icon_" + bid)
		ic.custom_minimum_size = Vector2(20.0, 20.0)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_row.add_child(ic)
		cv.add_child(icon_row)

		var n_lbl := Label.new()
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n_lbl.add_theme_font_size_override("font_size", 11)
		n_lbl.add_theme_color_override("font_color", col)
		cv.add_child(n_lbl)

		var r_lbl := Label.new()
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_size_override("font_size", 8)
		r_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.92, 1.0))
		cv.add_child(r_lbl)

		var k_lbl := Label.new()
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k_lbl.add_theme_font_size_override("font_size", 8)
		k_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.80, 1.0))
		cv.add_child(k_lbl)

		var play_b := Button.new()
		play_b.add_theme_font_size_override("font_size", 9)
		UiIcons.set_btn_icon(play_b, UiIcons.PLAY)
		play_b.pressed.connect(func() -> void: _start_biome(bid))
		cv.add_child(play_b)

		_biome_cards[bid] = {"name": n_lbl, "rec": r_lbl, "kills": k_lbl, "btn": play_b}

	# Footer: Back to Menu + Random Biome
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	vbox.add_child(foot)

	_back_btn = Button.new()
	_back_btn.add_theme_font_size_override("font_size", 10)
	_back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		GameState.go_to_main_menu()
	)
	foot.add_child(_back_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)

	_random_btn = Button.new()
	_random_btn.add_theme_font_size_override("font_size", 10)
	UiIcons.set_btn_icon(_random_btn, UiIcons.DICE)
	_random_btn.pressed.connect(_on_random_biome)
	foot.add_child(_random_btn)


func _refresh_ui(_lang: String = "") -> void:
	_title_lbl.text = Loc.t("endless_title")
	_sub_lbl.text = Loc.t("endless_subtitle")
	_back_btn.text = Loc.t("btn_menu")
	_random_btn.text = Loc.t("endless_random")

	if GameState.endless_best_wave_overall > 0:
		var best_bname: String = Loc.t("endless_biome_" + GameState.endless_best_biome_overall)
		_overall_lbl.text = Loc.tf("endless_overall", [
			GameState.endless_best_wave_overall, best_bname,
			GameState.endless_total_kills, GameState.endless_total_bosses
		])
	else:
		_overall_lbl.text = Loc.t("endless_no_record")

	for b in BIOMES:
		var bid: String = str(b["id"])
		var rec: Dictionary = GameState.endless_biome_records.get(bid, {"best_wave": 0, "best_kills": 0, "bosses": 0})
		var c: Dictionary = _biome_cards[bid]
		(c["name"] as Label).text = Loc.t(str(b["name_key"]))
		(c["rec"] as Label).text = Loc.tf("endless_best_short", [int(rec.get("best_wave", 0))])
		(c["kills"] as Label).text = "K:%d | B:%d" % [int(rec.get("best_kills", 0)), int(rec.get("bosses", 0))]
		(c["btn"] as Button).text = Loc.t("menu_start").split(" ")[0]


func _start_biome(bid: String) -> void:
	AudioManager.play_sfx("ui_click", -4.0)
	GameState.go_to_endless_arena(bid)


func _on_random_biome() -> void:
	var pick: Dictionary = BIOMES[randi() % BIOMES.size()]
	_start_biome(str(pick["id"]))

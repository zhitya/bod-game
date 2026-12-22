extends Control

## 4-panel illustrated pixel-art transition comic played after defeating Boss 1 (Sector 10)
## before entering Biome 2 (Ruined Zaporizhzhia, Sector 11).
## Supports trilingual EN / DE / UK captions, typewriter reveal, [Space]/Click advance,
## [Left/Right] navigation, and [ESC] skip with crash-safe deferred scene transition.

const PANEL_COUNT: int = 4
const PANEL_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/biome2_comic/panel_1.png"),
	preload("res://assets/sprites/biome2_comic/panel_2.png"),
	preload("res://assets/sprites/biome2_comic/panel_3.png"),
	preload("res://assets/sprites/biome2_comic/panel_4.png"),
]
const PANEL_SFX: Array[String] = [
	"checkpoint_chime",
	"gate_open",
	"boss2_minigun_spinup",
	"victory_jingle",
]
const TYPEWRITER_CPS: float = 42.0

@onready var header_label: Label = $Margin/VBox/TopBar/HeaderLabel
@onready var progress_label: Label = $Margin/VBox/TopBar/ProgressLabel
@onready var skip_btn: Button = $Margin/VBox/TopBar/SkipBtn
@onready var panel_tex_rect: TextureRect = $Margin/VBox/ComicFrame/PanelTexture
@onready var caption_box: Control = $Margin/VBox/CaptionBox
@onready var panel_tag_label: Label = $Margin/VBox/CaptionBox/CaptionMargin/CaptionVBox/TagLabel
@onready var caption_label: Label = $Margin/VBox/CaptionBox/CaptionMargin/CaptionVBox/CaptionLabel
@onready var prev_btn: Button = $Margin/VBox/Footer/PrevBtn
@onready var next_btn: Button = $Margin/VBox/Footer/NextBtn

var current_panel: int = 0
var _full_caption: String = ""
var _shown_chars: float = 0.0
var _text_done: bool = false
var _fade_tween: Tween = null
var _last_tap_ms: int = -1000
var _finishing: bool = false


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	AudioManager.play_ambience("amb_city")
	AudioManager.play_music("bgm_safehouse", 0.94)

	skip_btn.pressed.connect(_finish_cutscene)
	prev_btn.pressed.connect(_on_prev_pressed)
	next_btn.pressed.connect(_on_next_pressed)
	UiIcons.set_btn_icon(next_btn, UiIcons.PLAY)

	if not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)

	_show_panel(0)


func _exit_tree() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_refresh_panel_texts(true)


func _process(delta: float) -> void:
	if not _text_done:
		_shown_chars += TYPEWRITER_CPS * delta
		var vis: int = int(_shown_chars)
		if vis >= _full_caption.length():
			caption_label.visible_characters = -1
			_text_done = true
		else:
			caption_label.visible_characters = vis


func _unhandled_input(event: InputEvent) -> void:
	if _finishing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			_finish_cutscene()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT, KEY_D]:
			_on_next_pressed()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode in [KEY_LEFT, KEY_A]:
			_on_prev_pressed()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_pointer_advance(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_try_pointer_advance(event.position)


func _try_pointer_advance(pos: Vector2) -> void:
	var on_art: bool = panel_tex_rect != null and panel_tex_rect.get_global_rect().has_point(pos)
	var on_caption: bool = caption_box != null and caption_box.get_global_rect().has_point(pos)
	if not on_art and not on_caption:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_tap_ms < 120:
		get_viewport().set_input_as_handled()
		return
	_last_tap_ms = now_ms
	_on_next_pressed()
	get_viewport().set_input_as_handled()


func _show_panel(idx: int) -> void:
	current_panel = clampi(idx, 0, PANEL_COUNT - 1)
	panel_tex_rect.texture = PANEL_TEXTURES[current_panel]
	panel_tex_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(panel_tex_rect, "modulate:a", 1.0, 0.28)
	AudioManager.play_sfx(PANEL_SFX[current_panel], -9.0, 0.03)
	_refresh_panel_texts(false)


func _refresh_panel_texts(instant: bool) -> void:
	header_label.text = Loc.t("b2_comic_header")
	progress_label.text = "%d / %d" % [current_panel + 1, PANEL_COUNT]
	skip_btn.text = Loc.t("intro_skip")
	prev_btn.text = Loc.t("intro_prev")
	prev_btn.disabled = (current_panel <= 0)

	var p_num: int = current_panel + 1
	panel_tag_label.text = Loc.t("b2_comic_p%d_tag" % p_num)
	_full_caption = Loc.t("b2_comic_p%d_text" % p_num)
	caption_label.text = _full_caption
	if instant:
		caption_label.visible_characters = -1
		_text_done = true
	else:
		_shown_chars = 0.0
		_text_done = false
		caption_label.visible_characters = 0

	if current_panel >= PANEL_COUNT - 1:
		next_btn.text = Loc.t("b2_comic_finish")
	else:
		next_btn.text = Loc.t("intro_next")


func _on_prev_pressed() -> void:
	if _finishing:
		return
	if current_panel > 0:
		AudioManager.play_sfx("ui_click", -6.0)
		_show_panel(current_panel - 1)


func _on_next_pressed() -> void:
	if _finishing:
		return
	if not _text_done:
		caption_label.visible_characters = -1
		_text_done = true
		return
	if current_panel < PANEL_COUNT - 1:
		_show_panel(current_panel + 1)
	else:
		_finish_cutscene()


func _finish_cutscene() -> void:
	if _finishing:
		return
	_finishing = true
	if skip_btn != null:
		skip_btn.disabled = true
	if prev_btn != null:
		prev_btn.disabled = true
	if next_btn != null:
		next_btn.disabled = true
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	AudioManager.play_sfx("ui_click", -4.0)
	GameState.biome2_comic_seen = true
	if GameState.has_save_data():
		GameState.save_progress()
	GameState.call_deferred("go_to_level", 11)

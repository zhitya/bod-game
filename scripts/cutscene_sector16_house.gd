extends Node2D

## Sector 16 End Cutscene: Hero enters the safehouse, meets the survivor companion,
## and chooses [E] to recruit him or [Q] to refuse (hero walks out alone).
## Zero Bullet-Time conflict + 0.45s anti-misclick grace period!
enum Phase { WALK_IN, CHOICE, REPLY_ACCEPT, REPLY_REFUSE, EXIT_HOUSE, DONE }

const SANTA_TEX: Texture2D = preload("res://assets/sprites/player_santa.png")

@onready var hero_sprite: Sprite2D = $HeroSprite
@onready var ally_sprite: Sprite2D = $AllySprite
@onready var scene_title: Label = $UI/TopBar/SceneTitle
@onready var ally_speech: Label = $UI/AllySpeech
@onready var hero_speech: Label = $UI/HeroSpeech
@onready var choice_box: VBoxContainer = $UI/HeroChoiceBox
@onready var choice_prompt: Label = $UI/HeroChoiceBox/Prompt
@onready var accept_btn: Button = $UI/HeroChoiceBox/AcceptBtn
@onready var refuse_btn: Button = $UI/HeroChoiceBox/RefuseBtn
@onready var done_panel: ColorRect = $UI/DonePanel
@onready var done_title: Label = $UI/DonePanel/Center/VBox/Title
@onready var done_details: Label = $UI/DonePanel/Center/VBox/Details
@onready var next_btn: Button = $UI/DonePanel/Center/VBox/Buttons/NextBtn
@onready var shop_btn: Button = $UI/DonePanel/Center/VBox/Buttons/ShopBtn

var phase: Phase = Phase.WALK_IN
var phase_timer: float = 0.0
var choice_ready_timer: float = 0.0
var anim_timer: float = 0.0
var accepted_choice: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.play_music("bgm_safehouse", 1.0)
	AudioManager.play_ambience("")
	if GameState.kolomoychyk_bought:
		hero_sprite.texture = SANTA_TEX
	hero_sprite.position = Vector2(80.0, 260.0)
	hero_sprite.flip_h = false
	ally_sprite.position = Vector2(436.0, 256.0)
	ally_sprite.flip_h = true

	ally_speech.visible = false
	hero_speech.visible = false
	choice_box.visible = false
	done_panel.visible = false

	accept_btn.pressed.connect(func() -> void: choose_accept())
	refuse_btn.pressed.connect(func() -> void: choose_refuse())
	next_btn.pressed.connect(func() -> void: GameState.go_to_level(17))
	UiIcons.set_btn_icon(next_btn, UiIcons.PLAY)
	shop_btn.pressed.connect(func() -> void: GameState.go_to_shop())
	_apply_localized_labels()


## Populate all static cutscene labels and buttons using the active localization.
func _apply_localized_labels() -> void:
	scene_title.text = Loc.t("cs16_title")
	choice_prompt.text = Loc.t("cs16_prompt")
	accept_btn.text = Loc.t("cs16_opt_accept")
	refuse_btn.text = Loc.t("cs16_opt_refuse")
	next_btn.text = Loc.t("cs16_btn_next")
	shop_btn.text = Loc.t("btn_base_shop")


func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.CHOICE or choice_ready_timer > 0.0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			choose_accept()
		elif event.physical_keycode == KEY_Q:
			choose_refuse()


func choose_accept() -> void:
	if phase != Phase.CHOICE:
		return
	accepted_choice = true
	GameState.set_ally_recruited(true)
	choice_box.visible = false
	ally_speech.visible = false
	hero_speech.text = Loc.t("cs16_hero_accept")
	hero_speech.visible = true
	_play_voice_blips("dialog_blip_hero", 5)
	phase = Phase.REPLY_ACCEPT
	phase_timer = 1.65


func choose_refuse() -> void:
	if phase != Phase.CHOICE:
		return
	accepted_choice = false
	GameState.set_ally_recruited(false)
	choice_box.visible = false
	ally_speech.visible = false
	hero_speech.text = Loc.t("cs16_hero_refuse")
	hero_speech.visible = true
	_play_voice_blips("dialog_blip_hero", 4)
	phase = Phase.REPLY_REFUSE
	phase_timer = 1.45


func _process(delta: float) -> void:
	match phase:
		Phase.WALK_IN:
			hero_sprite.position.x = move_toward(hero_sprite.position.x, 224.0, 115.0 * delta)
			_animate_walk(hero_sprite, delta, 1, 2)
			if abs(hero_sprite.position.x - 224.0) < 1.0:
				hero_sprite.frame = 0
				ally_speech.text = Loc.t("cs16_ally_greet")
				ally_speech.visible = true
				_play_voice_blips("dialog_blip_ally", 6)
				choice_box.visible = true
				choice_ready_timer = 0.45
				phase = Phase.CHOICE
		Phase.CHOICE:
			if choice_ready_timer > 0.0:
				choice_ready_timer = max(0.0, choice_ready_timer - delta)
				accept_btn.disabled = choice_ready_timer > 0.0
				refuse_btn.disabled = choice_ready_timer > 0.0
		Phase.REPLY_ACCEPT:
			phase_timer -= delta
			if phase_timer <= 0.0:
				ally_speech.text = Loc.t("cs16_ally_deal")
				ally_speech.visible = true
				_play_voice_blips("dialog_blip_ally", 4)
				hero_sprite.flip_h = true
				ally_sprite.flip_h = true
				phase = Phase.EXIT_HOUSE
				phase_timer = 1.6
		Phase.REPLY_REFUSE:
			phase_timer -= delta
			if phase_timer <= 0.0:
				hero_sprite.flip_h = true
				phase = Phase.EXIT_HOUSE
				phase_timer = 1.5
		Phase.EXIT_HOUSE:
			hero_sprite.position.x = move_toward(hero_sprite.position.x, 68.0, 125.0 * delta)
			_animate_walk(hero_sprite, delta, 1, 2)
			if accepted_choice:
				ally_sprite.position.x = move_toward(ally_sprite.position.x, 126.0, 125.0 * delta)
				_animate_walk(ally_sprite, delta, 1, 2)
			phase_timer -= delta
			if abs(hero_sprite.position.x - 68.0) < 2.0 or phase_timer <= 0.0:
				hero_sprite.frame = 0
				ally_sprite.frame = 0
				_show_done_panel()


func _animate_walk(sp: Sprite2D, delta: float, f1: int, f2: int) -> void:
	anim_timer += delta
	if anim_timer >= 0.14:
		anim_timer = 0.0
		sp.frame = f2 if sp.frame == f1 else f1


func _play_voice_blips(blip_id: String, count: int) -> void:
	for i in range(count):
		var delay: float = float(i) * 0.095
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			AudioManager.play_sfx(blip_id, -4.5, 0.12, 30)
		)


func _show_done_panel() -> void:
	phase = Phase.DONE
	AudioManager.play_sfx("victory_jingle", -2.5, 0.0)
	done_title.text = Loc.t("cs16_done_title")
	if accepted_choice:
		done_details.text = Loc.tf("cs16_done_accept", [GameState.banked_coins])
	else:
		done_details.text = Loc.tf("cs16_done_refuse", [GameState.banked_coins])
	done_panel.visible = true

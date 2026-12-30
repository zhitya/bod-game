extends Node2D

## Secret Halloween Trophy Room (reached after defeating Boss Hell Lord).
## Displays the framed Minigun in the center for 1000 coins ([E]).
## If the hero lacks 1000 coins -> teleports to Shop/Lobby (portal remains open to return).
## If purchased -> plays the Goblin Theft cutscene ("Hey, that's mine!") and chases into Goblin Lair.

enum CutscenePhase { EXPLORE, NO_COINS_EXIT, GOBLIN_RUN_IN, GOBLIN_STEAL, HERO_SHOUT, HERO_CHASE }

const SANTA_TEX: Texture2D = preload("res://assets/sprites/player_santa.png")

@onready var hero_sprite: Sprite2D = $HeroSprite
@onready var minigun_frame: Sprite2D = $MinigunFrame
@onready var goblin_sprite: Sprite2D = $GoblinThief
@onready var title_label: Label = $UI/TopBar/TitleLabel
@onready var coins_label: Label = $UI/TopBar/CoinsLabel
@onready var prompt_label: Label = $PromptAboveHero
@onready var speech_label: Label = $SpeechLabel
@onready var status_label: Label = $UI/StatusLabel

var phase: CutscenePhase = CutscenePhase.EXPLORE
var phase_timer: float = 0.0
var anim_timer: float = 0.0
var goblin_anim_timer: float = 0.0
var near_pedestal: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.set_pause_fx(false)
	AudioManager.play_ambience("")
	AudioManager.play_music("bgm_halloween", 1.0)

	if GameState.kolomoychyk_bought:
		hero_sprite.texture = SANTA_TEX
	hero_sprite.position = Vector2(128.0, 282.0)
	hero_sprite.flip_h = false
	minigun_frame.position = Vector2(320.0, 232.0)
	minigun_frame.visible = true
	goblin_sprite.position = Vector2(676.0, 276.0)
	goblin_sprite.flip_h = true
	goblin_sprite.visible = false

	prompt_label.visible = false
	speech_label.visible = false
	status_label.text = ""

	if not Loc.language_changed.is_connected(_refresh_labels):
		Loc.language_changed.connect(_refresh_labels)
	_refresh_labels("")


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_refresh_labels):
		Loc.language_changed.disconnect(_refresh_labels)


func _refresh_labels(_lang: String) -> void:
	title_label.text = Loc.t("hw_title")
	var total_coins: int = GameState.banked_coins + GameState.run_coins
	coins_label.text = Loc.tf("secret_coins", [total_coins])


func touch_context() -> int:
	return TouchControls.Context.WALK if phase == CutscenePhase.EXPLORE else TouchControls.Context.NONE


func touch_escape_exits() -> bool:
	return phase == CutscenePhase.EXPLORE


func _unhandled_input(event: InputEvent) -> void:
	if phase != CutscenePhase.EXPLORE:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E and near_pedestal:
			attempt_buy()
		elif event.physical_keycode == KEY_ESCAPE:
			GameState.go_to_shop()


## Attempt to purchase the framed Minigun for 1000 coins; returns true if theft cutscene started.
func attempt_buy() -> bool:
	if phase != CutscenePhase.EXPLORE:
		return false
	prompt_label.visible = false
	if not GameState.try_spend_total_coins(GameState.MINIGUN_COST):
		# Not enough coins -> notify briefly and teleport to Shop/Lobby
		phase = CutscenePhase.NO_COINS_EXIT
		phase_timer = 0.95
		AudioManager.play_sfx("shop_denied", -2.5, 0.04)
		status_label.text = Loc.t("hw_no_coins")
		return false

	# Paid 1000 coins -> trigger Goblin Theft cutscene!
	AudioManager.play_sfx("shop_buy", -2.5, 0.03)
	AudioManager.play_sfx("goblin_laugh", -1.5, 0.05)
	GameState.mark_minigun_stolen()
	_refresh_labels("")
	goblin_sprite.visible = true
	goblin_sprite.position = Vector2(668.0, 276.0)
	goblin_sprite.flip_h = true
	hero_sprite.frame = 0
	hero_sprite.flip_h = false
	phase = CutscenePhase.GOBLIN_RUN_IN
	return true


func _process(delta: float) -> void:
	match phase:
		CutscenePhase.EXPLORE:
			var move_dir: float = Input.get_axis("move_left", "move_right")
			if abs(move_dir) > 0.05:
				hero_sprite.position.x = clampf(hero_sprite.position.x + move_dir * 130.0 * delta, 46.0, 594.0)
				hero_sprite.flip_h = move_dir < 0.0
				_animate_walk(hero_sprite, delta)
			else:
				hero_sprite.frame = 0
			near_pedestal = abs(hero_sprite.position.x - minigun_frame.position.x) <= 72.0
			prompt_label.visible = near_pedestal
			if near_pedestal:
				prompt_label.text = Loc.t("hw_buy_prompt")
				prompt_label.position = Vector2(clampf(hero_sprite.position.x - 110.0, 16.0, 410.0), hero_sprite.position.y - 46.0)

		CutscenePhase.NO_COINS_EXIT:
			phase_timer -= delta
			if phase_timer <= 0.0:
				GameState.go_to_shop()

		CutscenePhase.GOBLIN_RUN_IN:
			goblin_sprite.position.x = move_toward(goblin_sprite.position.x, 344.0, 260.0 * delta)
			_animate_goblin(delta)
			if abs(goblin_sprite.position.x - 344.0) < 2.0:
				AudioManager.play_sfx("goblin_laugh", -1.0, 0.08)
				speech_label.text = Loc.t("hw_goblin_laugh")
				speech_label.add_theme_color_override("font_color", Color(0.54, 0.96, 0.42, 1.0))
				speech_label.position = Vector2(260.0, 184.0)
				speech_label.visible = true
				goblin_sprite.flip_h = false
				phase = CutscenePhase.GOBLIN_STEAL

		CutscenePhase.GOBLIN_STEAL:
			# Goblin sprints off to the right carrying the entire golden frame + Minigun!
			goblin_sprite.position.x = move_toward(goblin_sprite.position.x, 690.0, 290.0 * delta)
			minigun_frame.position = goblin_sprite.position + Vector2(6.0, -28.0)
			speech_label.position = Vector2(clampf(goblin_sprite.position.x - 90.0, 16.0, 440.0), 174.0)
			_animate_goblin(delta)
			if goblin_sprite.position.x >= 675.0:
				goblin_sprite.visible = false
				minigun_frame.visible = false
				speech_label.text = Loc.t("hw_hero_hey")
				speech_label.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0, 1.0))
				speech_label.position = Vector2(clampf(hero_sprite.position.x - 90.0, 16.0, 440.0), hero_sprite.position.y - 52.0)
				speech_label.visible = true
				_play_hero_blips()
				phase = CutscenePhase.HERO_SHOUT
				phase_timer = 1.25

		CutscenePhase.HERO_SHOUT:
			phase_timer -= delta
			if phase_timer <= 0.0:
				hero_sprite.flip_h = false
				phase = CutscenePhase.HERO_CHASE

		CutscenePhase.HERO_CHASE:
			hero_sprite.position.x = move_toward(hero_sprite.position.x, 676.0, 210.0 * delta)
			speech_label.position = Vector2(clampf(hero_sprite.position.x - 90.0, 16.0, 440.0), hero_sprite.position.y - 52.0)
			_animate_walk(hero_sprite, delta)
			if hero_sprite.position.x >= 664.0:
				GameState.go_to_goblin_lair()


func _animate_walk(sp: Sprite2D, delta: float) -> void:
	anim_timer += delta
	if anim_timer >= 0.13:
		anim_timer = 0.0
		sp.frame = 2 if sp.frame == 1 else 1


func _animate_goblin(delta: float) -> void:
	goblin_anim_timer += delta
	if goblin_anim_timer >= 0.09:
		goblin_anim_timer = 0.0
		goblin_sprite.frame = (goblin_sprite.frame + 1) % 4


func _play_hero_blips() -> void:
	for i in range(4):
		get_tree().create_timer(float(i) * 0.09).timeout.connect(func() -> void:
			AudioManager.play_sfx("dialog_blip_hero", -4.0, 0.12, 30)
		)

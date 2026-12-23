extends Node2D

## Unavoidable Sector 27 story beat: a spider cocoons the hero, approaches,
## stings, and the hero blacks out. Crash-safe: story stage is saved before play,
## and any load during this beat resumes here until the settlement finishes.

enum Phase { COCOON, APPROACH, STING, FADE, DONE }

const HERO_TEX: Texture2D = preload("res://assets/sprites/player.png")
const SANTA_TEX: Texture2D = preload("res://assets/sprites/player_santa.png")
const SPIDER_TEX: Texture2D = preload("res://assets/sprites/metro/enemy_metro_spider.png")
const COCOON_TEX: Texture2D = preload("res://assets/sprites/metro/prop_hero_cocoon.png")
const BG_TEX: Texture2D = preload("res://assets/sprites/metro/bg_metro_cocoon.png")

@onready var bg: Sprite2D = $BG
@onready var hero_sprite: Sprite2D = $HeroSprite
@onready var cocoon_sprite: Sprite2D = $CocoonSprite
@onready var spider_sprite: Sprite2D = $SpiderSprite
@onready var fade: ColorRect = $UI/Fade
@onready var caption: Label = $UI/Caption
@onready var title: Label = $UI/Title

var phase: Phase = Phase.COCOON
var phase_timer: float = 0.0
var anim_timer: float = 0.0
var _finished: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	GameState.time_stop_active = false
	AudioManager.set_jetpack_active(false)
	AudioManager.set_bullet_time_fx(false)
	AudioManager.play_music("bgm_biome3_metro", 0.92)
	AudioManager.play_ambience("amb_metro")
	GameState.mark_metro_story_stage(GameState.METRO_STORY_COCOON)
	bg.texture = BG_TEX
	hero_sprite.texture = SANTA_TEX if GameState.kolomoychyk_bought else HERO_TEX
	hero_sprite.hframes = 6
	hero_sprite.frame = 5
	hero_sprite.position = Vector2(250.0, 248.0)
	cocoon_sprite.texture = COCOON_TEX
	cocoon_sprite.position = Vector2(250.0, 236.0)
	cocoon_sprite.visible = false
	spider_sprite.texture = SPIDER_TEX
	spider_sprite.hframes = 6
	spider_sprite.flip_h = true
	spider_sprite.position = Vector2(520.0, 252.0)
	fade.color = Color(0.04, 0.03, 0.05, 0.0)
	Loc.language_changed.connect(_on_language_changed)
	_refresh_texts()
	phase = Phase.COCOON
	phase_timer = 1.6


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	_refresh_texts()


func _refresh_texts() -> void:
	title.text = Loc.t("cs27_title")
	match phase:
		Phase.COCOON:
			caption.text = Loc.t("cs27_cocoon")
		Phase.APPROACH:
			caption.text = Loc.t("cs27_approach")
		Phase.STING:
			caption.text = Loc.t("cs27_sting")
		Phase.FADE, Phase.DONE:
			caption.text = Loc.t("cs27_blackout")


func _process(delta: float) -> void:
	if _finished:
		return
	anim_timer += delta
	if anim_timer >= 0.12:
		anim_timer = 0.0
		spider_sprite.frame = (spider_sprite.frame + 1) % 6
	match phase:
		Phase.COCOON:
			phase_timer -= delta
			if phase_timer <= 0.0:
				hero_sprite.visible = false
				cocoon_sprite.visible = true
				caption.text = Loc.t("cs27_approach")
				phase = Phase.APPROACH
		Phase.APPROACH:
			spider_sprite.position.x = move_toward(spider_sprite.position.x, 292.0, 78.0 * delta)
			if absf(spider_sprite.position.x - 292.0) < 1.5:
				caption.text = Loc.t("cs27_sting")
				AudioManager.play_sfx("spider_web", -3.0, 0.05, 40, true)
				phase = Phase.STING
				phase_timer = 1.15
		Phase.STING:
			phase_timer -= delta
			spider_sprite.position.x = 286.0 + sin(Time.get_ticks_msec() * 0.02) * 2.0
			if phase_timer <= 0.0:
				caption.text = Loc.t("cs27_blackout")
				phase = Phase.FADE
				phase_timer = 1.35
		Phase.FADE:
			phase_timer -= delta
			var a: float = clampf(1.0 - phase_timer / 1.35, 0.0, 1.0)
			fade.color = Color(0.04, 0.03, 0.05, a)
			if phase_timer <= 0.0:
				_finish_to_settlement()


func _unhandled_input(event: InputEvent) -> void:
	# Skip only after the sting so the cocoon, approach, and bite always play.
	if phase != Phase.STING:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		caption.text = Loc.t("cs27_blackout")
		phase = Phase.FADE
		phase_timer = 0.45


func _finish_to_settlement() -> void:
	if _finished:
		return
	_finished = true
	phase = Phase.DONE
	GameState.mark_metro_story_stage(GameState.METRO_STORY_SETTLEMENT)
	GameState.go_to_metro_settlement()

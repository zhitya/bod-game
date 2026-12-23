extends Node2D

## Survivor settlement sub-biome after the Sector 27 sting.
## Hero wakes in one of several rooms, survivors help, the strongest owned weapon
## is removed once (UV Carbine Mk.I stays), and +2 Max HP is granted once. Then Sector 28.

const HERO_TEX: Texture2D = preload("res://assets/sprites/player.png")
const SANTA_TEX: Texture2D = preload("res://assets/sprites/player_santa.png")
const ALLY_TEX: Texture2D = preload("res://assets/sprites/companion_ally.png")
const ROOM_PATHS: Array[String] = [
	"res://assets/sprites/metro/bg_settlement_clinic.png",
	"res://assets/sprites/metro/bg_settlement_bunk.png",
	"res://assets/sprites/metro/bg_settlement_mess.png",
	"res://assets/sprites/metro/bg_settlement_workshop.png",
]

@onready var bg: Sprite2D = $BG
@onready var hero_sprite: Sprite2D = $HeroSprite
@onready var survivor_sprite: Sprite2D = $SurvivorSprite
@onready var title: Label = $UI/TopBar/Title
@onready var speech: Label = $UI/Speech
@onready var details: Label = $UI/Details
@onready var continue_btn: Button = $UI/ContinueBtn

var _ready_timer: float = 0.45
var _applied: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.enemy_time_scale = 1.0
	AudioManager.set_jetpack_active(false)
	AudioManager.play_music("bgm_safehouse", 1.0)
	AudioManager.play_ambience("")
	GameState.mark_metro_story_stage(GameState.METRO_STORY_SETTLEMENT)
	var room_idx: int = GameState.pick_metro_settlement_room()
	var room_tex: Texture2D = load(ROOM_PATHS[room_idx]) as Texture2D
	if room_tex != null:
		bg.texture = room_tex
	hero_sprite.texture = SANTA_TEX if GameState.kolomoychyk_bought else HERO_TEX
	hero_sprite.hframes = 6
	hero_sprite.frame = 0
	survivor_sprite.texture = ALLY_TEX
	survivor_sprite.hframes = 5
	survivor_sprite.flip_h = true
	continue_btn.pressed.connect(_on_continue)
	continue_btn.disabled = true
	Loc.language_changed.connect(_on_language_changed)
	_apply_help_once()
	_refresh_texts()


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	_refresh_texts()


func _process(delta: float) -> void:
	if _ready_timer > 0.0:
		_ready_timer = max(0.0, _ready_timer - delta)
		continue_btn.disabled = _ready_timer > 0.0


func _apply_help_once() -> void:
	if _applied:
		return
	_applied = true
	GameState.apply_metro_settlement_help()


func _refresh_texts() -> void:
	title.text = Loc.t("settle_title")
	speech.text = Loc.t("settle_speech")
	var removed_key: String = GameState.metro_weapon_removed_label
	var removed: String = Loc.t("settle_weapon_none") if removed_key.is_empty() else Loc.t(removed_key)
	details.text = Loc.tf("settle_details", [removed, GameState.METRO_SETTLEMENT_HP])
	continue_btn.text = Loc.t("settle_continue")


func _on_continue() -> void:
	if _ready_timer > 0.0:
		return
	GameState.finish_metro_settlement()

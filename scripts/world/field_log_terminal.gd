extends Node2D

## Creative Extra #6: Collectible Spec-Ops Field Log Radio Terminal ([E] opens a page, the fight waits).
## Ties gameplay back to the Intro Comic backstory and rewards +25 Bio-Coins on first discovery.

@export var log_key: String = "field_log_1"
@export var coin_bonus: int = 25

const RADIO_TEX: Texture2D = preload("res://assets/sprites/world/world_field_log.png")

var _read_once: bool = false
var _sprite: Sprite2D = null
var _prompt_lbl: Label = null


func _ready() -> void:
	add_to_group("interactable")
	z_index = -1

	_sprite = Sprite2D.new()
	_sprite.texture = RADIO_TEX
	_sprite.position = Vector2(0.0, -10.0)
	add_child(_sprite)

	_prompt_lbl = Label.new()
	_prompt_lbl.position = Vector2(-36.0, -30.0)
	_prompt_lbl.custom_minimum_size = Vector2(72.0, 12.0)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 7)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 1.0, 1.0))
	_prompt_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 1.0))
	_prompt_lbl.add_theme_constant_override("outline_size", 2)
	_prompt_lbl.visible = false
	add_child(_prompt_lbl)


func _process(_delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p := players[0] as Node2D
	var near: bool = p.global_position.distance_squared_to(global_position) <= 28.0 * 28.0
	_prompt_lbl.visible = near
	if near:
		_prompt_lbl.text = Loc.t("prompt_radio")


func can_interact(_actor: Node2D) -> bool:
	return true


func interact(_actor: Node2D) -> void:
	AudioManager.play_sfx("checkpoint_chime", -4.0, 0.06)
	var lvl := get_tree().current_scene as Node2D
	var hud: Node = lvl.get_node_or_null("HUD") if lvl != null else null
	var beat := StoryBeat.open(lvl)
	if beat != null:
		await beat.read(Loc.t(log_key), RADIO_TEX)
		if not is_instance_valid(beat) or not beat.is_inside_tree():
			return
		await beat.close()
	elif hud != null:
		hud.call("show_toast", Loc.t(log_key), Color(0.56, 0.96, 1.0, 1.0), 4.6)
	if _read_once or not is_inside_tree():
		return
	_read_once = true
	_sprite.modulate = Color(0.72, 0.96, 0.84, 1.0)
	var coins: int = GameState.scale_coin_reward(coin_bonus)
	GameState.add_run_coins(coins)
	if beat != null and hud != null:
		hud.call("show_toast", Loc.tf("toast_log_reward", [coins]), Color(1.0, 0.86, 0.35, 1.0), 2.2)

class_name GateGuard
extends MetroInteractable

## East gate guard at the start of Sector 29. Sells back the weapon the settlement kept in Sector 27.

const SHEET: Texture2D = preload("res://assets/sprites/metro/settlement/npc_guard.png")
const TOAST_COLOR := Color(1.0, 0.86, 0.35, 1.0)
const GREET_PX: float = 44.0

var _sprite: Sprite2D = null
var _t: float = 0.0
var _greeted: bool = false


func _build() -> void:
	z_index = -1
	_sprite = add_sprite(SHEET, 4, Vector2(0.0, -13.0))


func _usable() -> bool:
	return GameState.can_buy_back()


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	_sprite.frame = int(_t / 0.6) % 2
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	_sprite.flip_h = p.global_position.x < global_position.x
	if not _usable():
		return
	# The base class knows no arguments, and the price depends on the weapon.
	_prompt.text = Loc.tf("guard29_prompt", [GameState.get_buy_back_cost()])
	if not _greeted and p.global_position.distance_to(global_position) <= GREET_PX:
		_greeted = true
		_say(Loc.t("guard29_hello"), 4.6)


func _on_use(player: Node) -> void:
	if not GameState.buy_back_metro_weapon():
		AudioManager.play_sfx("dialog_blip_ally", -5.0, 0.10, 30)
		_say(Loc.tf("guard29_poor", [GameState.get_buy_back_cost()]), 3.0)
		return
	player.reload_campaign_weapons(GameState.get_buy_back_weapon_id())
	AudioManager.play_sfx("shield_ready", -3.0, 0.02)
	_say(Loc.tf("guard29_sold", [Loc.t(GameState.metro_weapon_removed_label)]), 4.0)


func _say(text: String, sec: float) -> void:
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
	if hud != null:
		hud.call("show_toast", text, TOAST_COLOR, sec)

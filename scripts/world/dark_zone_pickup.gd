extends Area2D

## Tactical reward pickup hidden inside high-risk Dark Zones:
## - BIO_HEART (0): Restores +2 HP, or grants +1 temporary Overheal Heart for the current sector when at full HP.
## - NANO_ARMOR (1): Grants +2 tactical armor charges that block hits during the current sector.
## - COIN_CACHE (2): Spawns a rich burst of magnetic coins (100% value, unaffected by enemy drop halving).

enum BonusType { BIO_HEART = 0, NANO_ARMOR = 1, COIN_CACHE = 2 }

@export var bonus_type: BonusType = BonusType.BIO_HEART
@export var coin_amount: int = 50
@export var armor_charges: int = 2

const TEX: Texture2D = preload("res://assets/sprites/world/pickup_dark_bonus.png")
const COIN_SCENE: PackedScene = preload("res://scenes/coin.tscn")

var _sprite: Sprite2D = null
var _t: float = 0.0
var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_t = fmod(abs(global_position.x * 0.03), TAU)

	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 3
	_sprite.frame = clampi(int(bonus_type), 0, 2)
	add_child(_sprite)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18.0, 18.0)
	cs.shape = rect
	add_child(cs)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_t += delta * 3.4
	_sprite.position.y = sin(_t) * 2.0
	queue_redraw()


func _draw() -> void:
	if _collected:
		return
	var glow_alpha: float = 0.16 + 0.08 * sin(_t * 1.4)
	var col: Color
	match bonus_type:
		BonusType.BIO_HEART:
			col = Color(1.0, 0.32, 0.46, glow_alpha)
		BonusType.NANO_ARMOR:
			col = Color(0.38, 0.94, 1.0, glow_alpha)
		_:
			col = Color(1.0, 0.84, 0.28, glow_alpha)
	draw_circle(Vector2(0.0, _sprite.position.y if _sprite != null else 0.0), 10.0, col)


func _on_body_entered(body: Node2D) -> void:
	if _collected or body == null or not body.is_in_group("player"):
		return
	_collected = true
	var hud_node: Node = null
	if get_tree().current_scene != null:
		hud_node = get_tree().current_scene.get_node_or_null("HUD")

	match bonus_type:
		BonusType.BIO_HEART:
			if body.has_method("apply_dark_heart_bonus"):
				body.apply_dark_heart_bonus()
			elif body.has_method("heal"):
				body.heal(2)
			AudioManager.play_sfx("checkpoint_chime", -2.5, 0.06)
			if hud_node != null and hud_node.has_method("show_toast"):
				hud_node.show_toast(Loc.t("toast_dark_heart"), Color(1.0, 0.44, 0.56, 1.0), 2.5)
		BonusType.NANO_ARMOR:
			if body.has_method("grant_tactical_armor"):
				body.grant_tactical_armor(max(1, armor_charges))
			AudioManager.play_sfx("shield_ready", -2.0, 0.04)
			if hud_node != null and hud_node.has_method("show_toast"):
				hud_node.show_toast(Loc.tf("toast_dark_armor", [max(1, armor_charges)]), Color(0.44, 0.96, 1.0, 1.0), 2.5)
		BonusType.COIN_CACHE:
			var scaled: int = GameState.scale_coin_reward(max(10, coin_amount))
			_spawn_coin_burst(scaled)
			AudioManager.play_sfx("checkpoint_chime", -2.5, 0.10)
			if hud_node != null and hud_node.has_method("show_toast"):
				hud_node.show_toast(Loc.tf("toast_dark_coins", [scaled]), Color(1.0, 0.85, 0.30, 1.0), 2.5)

	queue_free()


func _spawn_coin_burst(total_value: int) -> void:
	var container: Node = get_parent()
	if get_tree().current_scene != null and get_tree().current_scene.get_node_or_null("Pickups") != null:
		container = get_tree().current_scene.get_node("Pickups")
	if container == null:
		GameState.add_run_coins(total_value)
		return
	var count: int = 5
	var base_val: int = total_value / count
	var rem: int = total_value % count
	for i in range(count):
		var c := COIN_SCENE.instantiate()
		c.global_position = global_position + Vector2(float(i - 2) * 5.0, -4.0)
		c.value = base_val + (1 if i < rem else 0)
		container.call_deferred("add_child", c)

extends StaticBody2D

## Biome 1 Hazard Tier 3: Thorny Hanging Vine descending from ceilings or undersides of platforms.
## Forms an impassable barrier blocking paths/jetpack skips; when severable=true, shooting its
## glowing amber Root Bulb at the top cuts the vine permanently.

@export var height_tiles: int = 4
@export var contact_damage: int = 1
@export var severable: bool = false
@export var bulb_hp: float = 6.0

const VINE_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_thorny_vine.png")
const BULB_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_vine_bulb.png")

var _cut: bool = false
var _hp: float = 6.0
var _sway_t: float = 0.0
var _visual_root: Node2D = null
var _bulb_sprite: Sprite2D = null
var _flash_t: float = 0.0


func _ready() -> void:
	_hp = bulb_hp
	# Layer 1 (World) blocks movement & bullets; Layer 3 (Enemies) when severable so bullets call take_damage
	collision_layer = 5 if severable else 1
	collision_mask = 0
	_build_vine()


func _build_vine() -> void:
	var h_px: float = float(max(2, height_tiles)) * 16.0
	_visual_root = Node2D.new()
	add_child(_visual_root)
	for i in range(max(2, height_tiles)):
		var sp := Sprite2D.new()
		sp.texture = VINE_TEX
		sp.position = Vector2(0.0, 8.0 + float(i) * 16.0)
		_visual_root.add_child(sp)
	if severable:
		_bulb_sprite = Sprite2D.new()
		_bulb_sprite.texture = BULB_TEX
		_bulb_sprite.position = Vector2(0.0, 6.0)
		_visual_root.add_child(_bulb_sprite)

	# Solid collision blocking hero & enemies
	var solid := CollisionShape2D.new()
	var srect := RectangleShape2D.new()
	srect.size = Vector2(10.0, h_px)
	solid.shape = srect
	solid.position = Vector2(0.0, h_px * 0.5)
	add_child(solid)

	# Slightly wider hurt aura so brushing the crimson thorns deals contact damage
	var hurt := Area2D.new()
	hurt.collision_layer = 16
	hurt.collision_mask = 2
	hurt.set_meta("contact_damage", contact_damage)
	var hcs := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(15.0, h_px)
	hcs.shape = hrect
	hcs.position = Vector2(0.0, h_px * 0.5)
	hurt.add_child(hcs)
	hurt.body_entered.connect(func(b: Node2D) -> void:
		if not _cut and b != null and b.is_in_group("player") and b.has_method("take_damage"):
			b.take_damage(contact_damage, global_position + Vector2(0.0, h_px * 0.5), true)
	)
	add_child(hurt)


func _process(delta: float) -> void:
	if _cut:
		return
	_sway_t += delta * GameState.enemy_time_scale * 2.2
	_visual_root.position.x = sin(_sway_t) * 0.9
	if _flash_t > 0.0:
		_flash_t -= delta
		if _bulb_sprite != null:
			_bulb_sprite.modulate = Color(2.0, 2.0, 1.4, 1.0) if _flash_t > 0.0 else Color.WHITE


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if not severable or _cut or amount <= 0.0:
		return
	_hp -= amount
	_flash_t = 0.09
	AudioManager.play_sfx("enemy_hit", -6.0, 0.08, 60)
	if _hp <= 0.0:
		_cut = true
		AudioManager.play_sfx("vine_cut", -2.5, 0.05)
		queue_free()

extends StaticBody2D

## Destructible silk knot that holds the exit web. Guns can break it.
signal destroyed(anchor: Node2D)

@export var max_hp: float = 8.0

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_web_anchor.png")

var hp: float = 8.0
var _broken: bool = false
var _sprite: Sprite2D = null
var _flash_t: float = 0.0


func _ready() -> void:
	hp = max_hp
	collision_layer = 4
	collision_mask = 0
	add_to_group("web_anchors")
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, 14.0)
	cs.shape = rect
	add_child(cs)


func _process(delta: float) -> void:
	if _broken or _sprite == null:
		return
	if _flash_t > 0.0:
		_flash_t -= delta
		_sprite.modulate = Color(2.2, 2.2, 1.6, 1.0)
	else:
		_sprite.modulate = Color.WHITE


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if _broken or amount <= 0.0:
		return
	hp -= amount
	_flash_t = 0.10
	AudioManager.play_sfx("enemy_hit", -5.0, 0.10, 50)
	if hp <= 0.0:
		_broken = true
		AudioManager.play_sfx("web_cut", -2.0, 0.05)
		destroyed.emit(self)
		queue_free()

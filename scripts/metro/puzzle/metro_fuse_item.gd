extends MetroInteractable

## Loose traction fuse. The hero carries one at a time to a MetroFuseBox.

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_fuse.png")
const CARRY_META: String = "metro_fuse"

var taken: bool = false
var _sprite: Sprite2D = null
var _t: float = 0.0


func _build() -> void:
	prompt_key = "prompt_take_fuse"
	_prompt.position.y = -30.0
	_sprite = add_sprite(TEX, 1, Vector2(0.0, -7.0))


func _usable() -> bool:
	return not taken


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	_sprite.position.y = -8.0 + sin(_t * 3.2) * 2.0
	_sprite.modulate = Color.WHITE.lerp(Color(1.5, 1.4, 1.1), 0.5 + 0.5 * sin(_t * 5.0))


func _on_use(player: Node) -> void:
	if player.has_meta(CARRY_META):
		return
	taken = true
	visible = false
	var icon := Sprite2D.new()
	icon.name = "CarriedFuse"
	icon.texture = TEX
	icon.position = Vector2(0.0, -26.0)
	icon.z_index = 5
	player.add_child(icon)
	player.set_meta(CARRY_META, true)
	AudioManager.play_sfx("cargo_pickup", -3.0, 0.05)
	toast("toast_fuse_taken", Color(0.98, 0.86, 0.45, 1.0))

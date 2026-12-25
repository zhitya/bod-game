extends MetroInteractable

## Distribution box with an empty holder. Inserting a fuse powers every linked target.

const TEX: Texture2D = preload("res://assets/sprites/metro/prop_fuse_box.png")

var powered: bool = false
var _sprite: Sprite2D = null


func _build() -> void:
	prompt_key = "prompt_fuse_box"
	_sprite = add_sprite(TEX, 2, Vector2(0.0, -18.0))


func _usable() -> bool:
	return not powered


func _on_use(player: Node) -> void:
	if not player.has_meta("metro_fuse"):
		AudioManager.play_sfx("shop_denied", -5.0, 0.04)
		toast("toast_need_fuse", Color(0.96, 0.55, 0.42, 1.0))
		return
	player.remove_meta("metro_fuse")
	var icon: Node = player.get_node_or_null("CarriedFuse")
	if icon != null:
		icon.queue_free()
	powered = true
	_sprite.frame = 1
	AudioManager.play_sfx("lever_clunk", -2.0, 0.05)
	toast("toast_power_on", Color(0.55, 0.95, 0.62, 1.0))
	fire_targets()

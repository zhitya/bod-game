class_name UiIcons
extends RefCounted

## Crisp 10x10 pixel-art UI icon registry replacing Unicode emojis across Menus, Shop, and HUD.
## Guarantees identical pixel-sharp rendering on both WebAssembly (HTML5) and Desktop exports.

const PLAY: Texture2D = preload("res://assets/sprites/ui_icons/icon_play.png")
const WARN: Texture2D = preload("res://assets/sprites/ui_icons/icon_warn.png")
const SAVE: Texture2D = preload("res://assets/sprites/ui_icons/icon_save.png")
const STAR: Texture2D = preload("res://assets/sprites/ui_icons/icon_star.png")
const SNOWFLAKE: Texture2D = preload("res://assets/sprites/ui_icons/icon_snowflake.png")
const PUMPKIN: Texture2D = preload("res://assets/sprites/ui_icons/icon_pumpkin.png")
const CROWN: Texture2D = preload("res://assets/sprites/ui_icons/icon_crown.png")
const FIRE: Texture2D = preload("res://assets/sprites/ui_icons/icon_fire.png")
const LOCK: Texture2D = preload("res://assets/sprites/ui_icons/icon_lock.png")
const GOBLIN: Texture2D = preload("res://assets/sprites/ui_icons/icon_goblin.png")
const CHECK: Texture2D = preload("res://assets/sprites/ui_icons/icon_check.png")
const SANTA: Texture2D = preload("res://assets/sprites/ui_icons/icon_santa.png")
const BOOK: Texture2D = preload("res://assets/sprites/ui_icons/icon_book.png")
const INFINITY: Texture2D = preload("res://assets/sprites/ui_icons/icon_infinity.png")
const TROPHY: Texture2D = preload("res://assets/sprites/ui_icons/icon_trophy.png")
const LEAF: Texture2D = preload("res://assets/sprites/ui_icons/icon_leaf.png")
const FLASK: Texture2D = preload("res://assets/sprites/ui_icons/icon_flask.png")
const SKULL: Texture2D = preload("res://assets/sprites/ui_icons/icon_skull.png")
const GEAR: Texture2D = preload("res://assets/sprites/ui_icons/icon_gear.png")
const DICE: Texture2D = preload("res://assets/sprites/ui_icons/icon_dice.png")


## Assign a crisp pixel icon to a Button (or clear it when tex is null).
static func set_btn_icon(btn: Button, tex: Texture2D) -> void:
	if btn == null:
		return
	btn.icon = tex
	btn.expand_icon = false
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Create a crisp 10x10 TextureRect icon suitable for HBoxContainers beside Labels.
static func make_icon_rect(tex: Texture2D, node_name: String = "IconRect") -> TextureRect:
	var r := TextureRect.new()
	r.name = node_name
	r.texture = tex
	r.custom_minimum_size = Vector2(10.0, 10.0)
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

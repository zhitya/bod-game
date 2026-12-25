extends AnimatableBody2D

## Full-size metro car wedged in a cramped tunnel.
## hollow = false: a solid block, the hero can only pass over the roof.
## hollow = true: a cutaway cabin; closed_left / closed_right shut its end doors.
## activate() rolls the car by travel, which is how a powered winch frees the way.
## Position marks the BOTTOM-CENTER on the rails.

@export var hollow: bool = false
@export var closed_left: bool = false
@export var closed_right: bool = false
## Cargo wedged between roof and ceiling, so the car plugs the whole tunnel.
@export var roof_load: bool = false
@export var travel: Vector2 = Vector2.ZERO
@export var travel_sec: float = 2.6

const TEX_OUT: Texture2D = preload("res://assets/sprites/metro/world_wagon_big.png")
const TEX_CUT: Texture2D = preload("res://assets/sprites/metro/world_wagon_cut.png")
const TEX_LOAD: Texture2D = preload("res://assets/sprites/metro/prop_metro_rubble.png")
const W: float = 176.0
const H: float = 62.0

var moved: bool = false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	z_index = -1
	var sp := Sprite2D.new()
	sp.texture = TEX_CUT if hollow else TEX_OUT
	sp.position = Vector2(0.0, -H * 0.5)
	add_child(sp)
	if hollow:
		_box(Rect2(-W * 0.5, -H, W, 7.0))
		_box(Rect2(-W * 0.5, -H, 4.0, H if closed_left else 22.0))
		_box(Rect2(W * 0.5 - 4.0, -H, 4.0, H if closed_right else 22.0))
	else:
		_box(Rect2(-W * 0.5, -H, W, H))
	if roof_load:
		for i in range(2):
			var pile := Sprite2D.new()
			pile.texture = TEX_LOAD
			pile.position = Vector2(-32.0 + 64.0 * float(i), -H - 24.0)
			add_child(pile)
		_box(Rect2(-64.0, -H - 48.0, 128.0, 48.0))


func _box(r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	add_child(cs)


func activate() -> void:
	if moved or travel == Vector2.ZERO:
		return
	moved = true
	AudioManager.play_sfx("metro_hole_rumble", 0.0, 0.03)
	AudioManager.play_sfx("boss2_minigun_spinup", -5.0, 0.03)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(self, "position", position + travel, travel_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: AudioManager.play_sfx("cargo_drop", -1.0, 0.05))

class_name LabDrawer
extends Node2D

## Morgue drawer. It rattles when the hero comes close, then slides open: a specimen, a find or nothing at all.

signal opened(content: String)

const NEAR_PX: float = 74.0
const RATTLE_SEC: float = 0.75

var content: String = ""
var _strip: Sprite2D = null
var _t: float = -1.0


func setup(p_content: String) -> void:
	content = p_content
	z_index = -1
	_strip = LabKit.strip(self, "prop_drawer", 3, 0, Vector2.ZERO)


func _physics_process(delta: float) -> void:
	if _strip.frame == 2:
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	if _t < 0.0:
		if absf(p.global_position.x - global_position.x) < NEAR_PX:
			_t = 0.0
			AudioManager.play_sfx("cargo_hit", -8.0, 0.1)
		return
	_t += delta * GameState.enemy_time_scale
	_strip.position.x = roundf(sin(_t * 46.0) * 1.4)
	_strip.frame = 1 if _t > RATTLE_SEC * 0.6 else 0
	if _t >= RATTLE_SEC:
		_strip.position.x = 0.0
		_strip.frame = 2
		AudioManager.play_sfx("gate_open", -8.0, 0.08)
		PuzzlePiece.burst(self, global_position + Vector2(0.0, 6.0), Color(0.80, 0.94, 1.0), 18)
		opened.emit(content)

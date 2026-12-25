extends Node2D

## Three breakers that must be closed in a set order; the order is drawn on a MetroOrderHint.
## A wrong breaker trips the whole panel. Symbols: 0 triangle, 1 circle, 2 square.

signal solved

@export var order: Array[int] = [2, 0, 1]
@export var spacing: float = 58.0
@export var target_paths: Array[NodePath] = []

const SWITCH_SCRIPT: Script = preload("res://scripts/metro/puzzle/metro_breaker_switch.gd")

var is_solved: bool = false
var _progress: int = 0
var _switches: Array[Node2D] = []


func _ready() -> void:
	for i in range(3):
		var sw := Node2D.new()
		sw.set_script(SWITCH_SCRIPT)
		sw.symbol = i
		sw.panel = self
		sw.position = Vector2((float(i) - 1.0) * spacing, 0.0)
		add_child(sw)
		_switches.append(sw)


func press(symbol: int) -> void:
	if is_solved:
		return
	if symbol != order[_progress]:
		_trip()
		return
	_switches[symbol].set_closed(true)
	AudioManager.play_sfx("lever_clunk", -3.0, 0.04)
	_progress += 1
	if _progress >= order.size():
		is_solved = true
		_toast("toast_breakers_ok", Color(0.55, 0.95, 0.62, 1.0))
		AudioManager.play_sfx("code_ok", -3.0, 0.02)
		for path in target_paths:
			var n: Node = get_node_or_null(path)
			if n == null:
				continue
			if n.has_method("activate"):
				n.activate()
			elif n.has_method("open_gate"):
				n.open_gate()
		solved.emit()


func _trip() -> void:
	_progress = 0
	for sw in _switches:
		sw.set_closed(false)
		sw.spark()
	AudioManager.play_sfx("code_bad", -3.0, 0.03)
	_toast("toast_breakers_trip", Color(0.98, 0.48, 0.34, 1.0))


func _toast(key: String, color: Color) -> void:
	var lvl := get_tree().current_scene
	if lvl != null and lvl.get_node_or_null("HUD") != null:
		lvl.get_node("HUD").call("show_toast", Loc.t(key), color, 2.4)

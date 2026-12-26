class_name LabLadder
extends Node2D

## Library ladder on a rail. [E] at its foot rolls it to the next stop.

const SCENE: PackedScene = preload("res://scenes/world/world_ladder.tscn")
const SPEED: float = 120.0

var stops: Array = []
var _at: int = 0
var _switch: PuzzleSwitch = null


func setup(p_stops: Array, tiles: int) -> void:
	stops = p_stops
	position.x = stops[0]
	var ladder := SCENE.instantiate()
	ladder.set("height_tiles", tiles)
	ladder.set("style_id", 0)
	add_child(ladder)
	_switch = PuzzleSwitch.new()
	_switch.prompt_key = "lab_push_ladder"
	_switch.prompt_offset = Vector2(0.0, -34.0)
	add_child(_switch)
	_switch.used.connect(func(_i: int) -> void:
		_at = (_at + 1) % stops.size()
		AudioManager.play_sfx("gate_open", -9.0, 0.05))


func _physics_process(delta: float) -> void:
	position.x = move_toward(position.x, stops[_at], SPEED * delta)
	_switch.live = position.x == stops[_at]

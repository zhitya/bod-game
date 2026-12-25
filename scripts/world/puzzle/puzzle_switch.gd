class_name PuzzleSwitch
extends MetroInteractable

## One [E] switch or hatch of a choice riddle.

signal used(index: int)

var index: int = 0
var live: bool = true
var strip: Sprite2D = null


func _usable() -> bool:
	return live


func _on_use(_player: Node) -> void:
	used.emit(index)

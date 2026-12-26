class_name ShootNode
extends StaticBody2D

## Prop that only reacts to player shots (layer 3, like levers): orbs, panes, hooks, moving targets.

signal shot(node: ShootNode, from_pos: Vector2)

var strip: Sprite2D = null
var last_amount: float = 0.0


static func make(host: Node, prop: String, frames: int, frame: int, at: Vector2, hit: Vector2) -> ShootNode:
	var n := ShootNode.new()
	n.collision_layer = 4
	n.collision_mask = 0
	n.strip = PuzzlePiece.add_strip(n, prop, frames, frame, Vector2.ZERO)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = hit
	cs.shape = r
	n.add_child(cs)
	host.add_child(n)
	n.global_position = at
	return n


func take_damage(amount: float, from_pos: Vector2 = Vector2.ZERO) -> void:
	if amount > 0.0:
		last_amount = amount
		shot.emit(self, from_pos)


func mute() -> void:
	set_deferred("collision_layer", 0)

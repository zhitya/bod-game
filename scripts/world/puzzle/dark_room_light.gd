class_name DarkRoomLight
extends PuzzlePiece

## Switch board that lights a dark den for good.
## kind "plain": reach the board. "fuse": bring the glowing cell first. "relays": shoot two relays first.

var room: Node2D = null
var kind: String = "plain"
var _board: PuzzleSwitch = null
var _cell: Sprite2D = null
var _has_cell: bool = false
var _relays_left: int = 0


func setup(def: Dictionary) -> void:
	kind = str(def.get("kind", "plain"))
	_board = PuzzleSwitch.new()
	_board.prompt_key = "pz_light_on"
	add_child(_board)
	_board.global_position = def["board"]
	_board.strip = add_strip(_board, "breaker", 6, style * 2, Vector2(0.0, -15.0))
	# The board stays visible inside the shroud (z 8) so the goal can be spotted from afar.
	_board.z_index = 9
	_board.used.connect(_on_board)
	if kind == "fuse":
		_cell = add_strip(self, "cell", 1, 0, Vector2.ZERO)
		_cell.global_position = (def["cell"] as Vector2) + Vector2(0.0, -9.0)
		_cell.z_index = 9
	elif kind == "relays":
		for at: Vector2 in def["relays"]:
			var o := ShootNode.make(self, "orb", 9, style * 3 + 1, at, Vector2(15.0, 16.0))
			o.z_index = 9
			_relays_left += 1
			o.shot.connect(func(n: ShootNode, _f: Vector2) -> void:
				if n.strip.frame % 3 == 1:
					n.strip.frame += 1
					n.mute()
					_relays_left -= 1
					AudioManager.play_sfx("lever_clunk", -5.0, 0.05))


func _process(_delta: float) -> void:
	if _cell == null or done:
		return
	var p := hero()
	if p == null:
		return
	if _has_cell:
		_cell.global_position = _cell.global_position.lerp(p.global_position + Vector2(-10.0 * float(p.get("facing")), -18.0), 0.2)
	elif p.global_position.distance_to(_cell.global_position) < 18.0:
		_has_cell = true
		AudioManager.play_sfx("cargo_pickup", -4.0, 0.05)


func _on_board(_i: int) -> void:
	if (kind == "fuse" and not _has_cell) or _relays_left > 0:
		AudioManager.play_sfx("cargo_drop", -6.0, 0.05)
		var hud := get_tree().current_scene.get_node_or_null("HUD")
		if hud != null:
			hud.show_toast(Loc.t("pz_no_cell" if kind == "fuse" else "pz_no_relays"), Color(1.0, 0.7, 0.35), 2.2)
		return
	_board.live = false
	_board.strip.frame += 1
	if _cell != null:
		_cell.queue_free()
		_cell = null
	AudioManager.play_sfx("lever_clunk", 0.0, 0.03)
	if room != null and is_instance_valid(room):
		room.call("light_up")
	finish()

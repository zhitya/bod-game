class_name LabCapsules
extends PuzzlePiece

## Living capsules: stray shots crack the glass and wake the specimen. Cutting the power first puts it to sleep.
## Both ways open the door; only sparing every one of them earns the reward. Prepares the rule of the Sector 40 boss.

signal broken(at: Vector2)
signal all_spared

const GLASS_HP: float = 14.0

var spared: int = 0
var _left: int = 0
var _total: int = 0
var _hp: Dictionary = {}


func setup(def: Dictionary) -> void:
	var pts: Array = def["pts"]
	var switches: Array = def["switches"]
	_left = pts.size()
	_total = _left
	for i in pts.size():
		var cap := ShootNode.new()
		cap.collision_layer = 4
		cap.collision_mask = 0
		cap.strip = LabKit.strip(cap, "prop_capsule", 4, 0, Vector2(0.0, -46.0))
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(32.0, 64.0)
		cs.shape = r
		cs.position.y = -46.0
		cap.add_child(cs)
		add_child(cap)
		cap.position = pts[i]
		_hp[cap] = GLASS_HP
		cap.shot.connect(_on_shot)
		var s := PuzzleSwitch.new()
		s.index = i
		s.prompt_key = "lab_cut_power"
		add_child(s)
		s.position = switches[i]
		s.strip = add_strip(s, "breaker", 6, 2, Vector2(0.0, -15.0))
		# A wire on the wall shows which capsule the switch feeds.
		var wire := Line2D.new()
		wire.width = 1.0
		wire.default_color = Color(0.36, 0.86, 0.66, 0.7)
		wire.z_index = -2
		var from: Vector2 = s.position + Vector2(0.0, -26.0)
		var to: Vector2 = cap.position + Vector2(0.0, -92.0)
		wire.points = PackedVector2Array([from, Vector2(from.x, to.y - 14.0 - 7.0 * i), Vector2(to.x, to.y - 14.0 - 7.0 * i), to])
		add_child(wire)
		cap.set_meta("switch", s)
		cap.set_meta("wire", wire)
		s.used.connect(func(_i: int) -> void: _sleep(cap))


func _on_shot(cap: ShootNode, _from: Vector2) -> void:
	if not _hp.has(cap):
		return
	_hp[cap] = float(_hp[cap]) - float(cap.last_amount)
	AudioManager.play_sfx("hit_armor_ricochet", -8.0, 0.1)
	cap.strip.frame = 3
	if float(_hp[cap]) > 0.0:
		get_tree().create_timer(0.12).timeout.connect(func() -> void:
			if _hp.has(cap):
				cap.strip.frame = 0)
		return
	cap.strip.frame = 2
	AudioManager.play_sfx("glass_break", -5.0, 0.05)
	burst(self, cap.global_position + Vector2(0.0, -46.0), Color(0.56, 0.94, 0.82), 26)
	broken.emit(cap.global_position)
	_close(cap)


func _sleep(cap: ShootNode) -> void:
	if not _hp.has(cap):
		return
	cap.strip.frame = 1
	spared += 1
	AudioManager.play_sfx("lever_clunk", -1.0, 0.03)
	_close(cap)


func _close(cap: ShootNode) -> void:
	_hp.erase(cap)
	cap.mute()
	var s: PuzzleSwitch = cap.get_meta("switch")
	s.live = false
	s.strip.frame = 3
	(cap.get_meta("wire") as Line2D).default_color = Color(0.30, 0.34, 0.36, 0.6)
	_left -= 1
	if _left <= 0:
		if spared == _total:
			all_spared.emit()
		finish()

class_name LabGasZone
extends PuzzlePiece

## Toxic corridor. Without the hazmat suit the gas kills within seconds. The suit works while its filter lasts;
## canisters inside the zone refill it. Turning every valve vents the corridor for good.

const DOSE: float = 1.0
const DOSE_EVERY: float = 0.45
const FILTER_SEC: float = 16.0

var rect: Rect2 = Rect2()
var has_suit: bool = false
var filter_left: float = FILTER_SEC
var valves_left: int = 0
var _dose_t: float = 0.0
var _clouds: Array[CPUParticles2D] = []
var _haze: ColorRect = null
var _label: Label = null
var _canisters: Array[Sprite2D] = []


func setup(def: Dictionary) -> void:
	rect = def["rect"]
	_haze = ColorRect.new()
	_haze.position = rect.position
	_haze.size = rect.size
	_haze.color = Color(0.62, 0.74, 0.20, 0.11)
	_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_haze.z_index = 6
	add_child(_haze)
	for i in int(rect.size.x / 120.0):
		var c := CPUParticles2D.new()
		c.amount = 22
		c.lifetime = 3.2
		c.preprocess = 3.0
		c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		c.emission_rect_extents = Vector2(60.0, 40.0)
		c.gravity = Vector2(0.0, -7.0)
		c.initial_velocity_max = 12.0
		c.spread = 180.0
		c.scale_amount_min = 2.0
		c.scale_amount_max = 5.0
		c.color = Color(0.74, 0.82, 0.28, 0.32)
		c.position = Vector2(rect.position.x + 60.0 + 120.0 * i, rect.end.y - 40.0)
		c.z_index = 7
		add_child(c)
		_clouds.append(c)
	for at: Vector2 in def["canisters"]:
		var s := add_strip(self, "filter", 1, 0, at + Vector2(0.0, -10.0))
		s.z_index = 7
		_canisters.append(s)
	for at: Vector2 in def["valves"]:
		var v := PuzzleSwitch.new()
		v.prompt_key = "lab_valve"
		add_child(v)
		v.position = at
		v.z_index = 7
		v.strip = add_strip(v, "vent_valve", 2, 0, Vector2(0.0, -15.0))
		valves_left += 1
		v.used.connect(func(_i: int) -> void:
			v.live = false
			v.strip.frame = 1
			valves_left -= 1
			AudioManager.play_sfx("lever_clunk", -2.0, 0.04)
			if valves_left <= 0:
				_vent())
	_label = make_label(self, Vector2.ZERO, 120.0, Color(0.96, 0.92, 0.5))
	_label.visible = false


func _physics_process(delta: float) -> void:
	if done:
		return
	var p := hero()
	if p == null or bool(p.get("is_dead")):
		_label.visible = false
		return
	var inside: bool = rect.has_point(p.global_position + Vector2(0.0, -6.0))
	for c in _canisters.duplicate():
		if has_suit and (c as Sprite2D).global_position.distance_to(p.global_position) < 20.0:
			filter_left = FILTER_SEC
			AudioManager.play_sfx("shield_ready", -4.0, 0.04)
			_canisters.erase(c)
			(c as Sprite2D).queue_free()
	if not inside:
		# Clean air slowly dries the filter, so a second attempt is always possible.
		filter_left = minf(FILTER_SEC, filter_left + delta * 6.0)
		_dose_t = 0.0
		_label.visible = false
		return
	if has_suit and filter_left > 0.0:
		filter_left = maxf(0.0, filter_left - delta)
	else:
		_dose_t -= delta
		if _dose_t <= 0.0:
			_dose_t = DOSE_EVERY
			_poison(p)
	_label.visible = true
	_label.global_position = p.global_position + Vector2(-60.0, -34.0)
	_label.text = Loc.tf("lab_filter", [ceili(filter_left)]) if has_suit else Loc.t("lab_no_suit")
	_label.modulate = Color(1.0, 0.4, 0.35) if not has_suit or filter_left < 5.0 else Color.WHITE


## Gas ignores shields, armour and invulnerability frames.
func _poison(p: Node) -> void:
	p.set("current_hp", maxf(0.0, float(p.get("current_hp")) - DOSE))
	p.emit_signal("health_changed", p.get("current_hp"), p.get("max_hp"))
	AudioManager.play_sfx("player_hurt", -5.0, 0.1)
	burst(self, (p as Node2D).global_position + Vector2(0.0, -10.0), Color(0.74, 0.86, 0.3), 6)
	if float(p.get("current_hp")) <= 0.0:
		p.set("current_hp", 0.01)
		p.set("invuln_timer", 0.0)
		p.set("shield_ready", false)
		p.set("tactical_armor_charges", 0)
		p.call("take_damage", 99.0, Vector2.ZERO, false)


func _vent() -> void:
	for c in _clouds:
		c.emitting = false
	create_tween().tween_property(_haze, "color:a", 0.0, 1.6)
	_label.visible = false
	AudioManager.play_sfx("jetpack_empty", 0.0, 0.03)
	finish()

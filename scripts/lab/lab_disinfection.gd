class_name LabDisinfection
extends PuzzlePiece

## Disinfection lock. The console starts a cycle: warning, burning ultraviolet everywhere except the niche,
## then the exit door stays open for a short time.

enum Phase { IDLE, WARN, BURN, OPEN }

const WARN_SEC: float = 2.4
const BURN_SEC: float = 2.6
const OPEN_SEC: float = 3.4

var phase: Phase = Phase.IDLE
var _t: float = 0.0
var _zone: Rect2 = Rect2()
var _niche: Rect2 = Rect2()
var _light: ColorRect = null
var _door: StaticBody2D = null
var _console: PuzzleSwitch = null
var _hurt_t: float = 0.0


func setup(def: Dictionary) -> void:
	_zone = def["zone"]
	_niche = def["niche"]
	_light = ColorRect.new()
	_light.position = _zone.position
	_light.size = _zone.size
	_light.color = Color(0.55, 0.45, 1.0, 0.0)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.z_index = 5
	add_child(_light)
	var n := Polygon2D.new()
	n.polygon = PackedVector2Array([_niche.position, Vector2(_niche.end.x, _niche.position.y), _niche.end, Vector2(_niche.position.x, _niche.end.y)])
	n.color = Color(0.05, 0.07, 0.09, 0.9)
	n.z_index = -1
	add_child(n)
	for x: float in [_niche.position.x, _niche.end.x]:
		var post := Polygon2D.new()
		post.polygon = PackedVector2Array([Vector2(x - 3, _niche.position.y - 4), Vector2(x + 3, _niche.position.y - 4), Vector2(x + 3, _niche.end.y), Vector2(x - 3, _niche.end.y)])
		post.color = Color(0.86, 0.68, 0.22)
		post.z_index = -1
		add_child(post)
	_console = PuzzleSwitch.new()
	_console.prompt_key = "lab_start_cycle"
	add_child(_console)
	_console.position = def["console"]
	_console.strip = add_strip(_console, "console", 3, 0, Vector2(0.0, -17.0))
	_console.used.connect(func(_i: int) -> void: _enter(Phase.WARN))
	_door = def["door"]


func _enter(p: Phase) -> void:
	phase = p
	_console.live = p == Phase.IDLE
	_console.strip.frame = {Phase.IDLE: 0, Phase.WARN: 2, Phase.BURN: 2, Phase.OPEN: 1}[p]
	_t = {Phase.IDLE: 0.0, Phase.WARN: WARN_SEC, Phase.BURN: BURN_SEC, Phase.OPEN: OPEN_SEC}[p]
	_door.call("set_open", p == Phase.OPEN or done)
	if p != Phase.IDLE:
		AudioManager.play_sfx("lever_clunk", -3.0, 0.03)


func _physics_process(delta: float) -> void:
	var p := hero()
	if p == null:
		return
	if phase == Phase.OPEN and p.global_position.x > _door.global_position.x + 14.0 and not done:
		_door.call("set_open", true)
		finish()
		phase = Phase.IDLE
	if phase == Phase.IDLE:
		_light.color.a = move_toward(_light.color.a, 0.0, delta)
		return
	_t -= delta
	match phase:
		Phase.WARN:
			_light.color.a = 0.10 if int(_t * 8.0) % 2 == 0 else 0.0
		Phase.BURN:
			_light.color.a = 0.42 + 0.06 * sin(_t * 40.0)
			_hurt_t -= delta
			if _zone.has_point(p.global_position) and not _niche.has_point(p.global_position) and _hurt_t <= 0.0:
				_hurt_t = 0.5
				p.call("take_damage", 1.0, Vector2.ZERO, false)
		Phase.OPEN:
			_light.color.a = 0.0
	if _t <= 0.0:
		_enter({Phase.WARN: Phase.BURN, Phase.BURN: Phase.OPEN, Phase.OPEN: Phase.IDLE}[phase])

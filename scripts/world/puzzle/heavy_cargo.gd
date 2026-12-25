class_name HeavyCargo
extends CharacterBody2D

## Heavy prop for weight riddles. [E] lifts it over the head, [E] again throws it (or sets it down when standing).
## The carrier walks slower, jumps lower and cannot shoot, dash or fly. Any hit knocks the load out of the hands.
## A thrown load hurts enemies; a load lost in a pit returns to its place.

signal lifted

enum Kind { BOULDER, SACK, BATTERY, BLOCK, WHEEL, CRATE, CRYO, ENERGY_RED, ENERGY_BLUE }

const MOVE_SCALE: float = 0.72
const JUMP_SCALE: float = 0.86
const THROW_DAMAGE: int = 6

var kind: Kind = Kind.BOULDER
var home: Vector2 = Vector2.ZERO
var locked: bool = false
var carrier: Node2D = null
var _prompt: Label = null
var _flying: bool = false
var _sprite: Sprite2D = null


static func make(host: Node, p_kind: int, at: Vector2) -> HeavyCargo:
	var c := HeavyCargo.new()
	c.kind = p_kind as Kind
	host.add_child(c)
	c.global_position = at
	c.home = at
	return c


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("heavy_cargo")
	collision_layer = 0
	collision_mask = 65
	_sprite = PuzzlePiece.add_strip(self, "cargo", 9, int(kind), Vector2(0.0, -9.0))
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14.0, 14.0)
	cs.shape = r
	cs.position = Vector2(0.0, -7.0)
	add_child(cs)
	_prompt = PuzzlePiece.make_label(self, Vector2(0.0, -34.0), 120.0, Color(0.98, 0.92, 0.42))
	z_index = 1


func can_interact(player: Node) -> bool:
	return not locked and carrier == null and player.get("carried_cargo") == null


func interact(player: Node) -> void:
	carrier = player as Node2D
	player.set_carried_cargo(self)
	player.weapons_locked = true
	_flying = false
	AudioManager.play_sfx("cargo_pickup", -3.5, 0.05)
	lifted.emit()


## Called by the player on [E], by a hit, or when another item takes the hands.
func drop_to_ground(knocked: bool = false) -> void:
	if carrier == null:
		return
	var p := carrier
	carrier = null
	if p.get("carried_cargo") == self:
		p.set_carried_cargo(null)
	p.set("weapons_locked", false)
	var dir: float = float(p.get("facing"))
	var run: float = absf((p.get("velocity") as Vector2).x)
	global_position = p.global_position + Vector2(0.0, -18.0)
	if knocked:
		velocity = Vector2(-dir * 40.0, -60.0)
	elif run > 20.0 or not (p as CharacterBody2D).is_on_floor():
		velocity = Vector2(dir * 150.0, -90.0)
		_flying = true
		AudioManager.play_sfx("man2_bat_swing", -7.0, 0.08)
	else:
		velocity = Vector2(dir * 24.0, 0.0)
	AudioManager.play_sfx("cargo_drop", -4.0, 0.06)


## The player relays damage here, as with the delivery container.
func take_damage(_amount: int, _from: Vector2 = Vector2.ZERO) -> void:
	drop_to_ground(true)
	if kind == Kind.CRYO:
		_shatter.call_deferred()


func mark_delivered() -> void:
	drop_to_ground()


func resting() -> bool:
	return carrier == null and is_on_floor() and velocity.length() < 12.0


func go_home() -> void:
	velocity = Vector2.ZERO
	_flying = false
	global_position = home
	PuzzlePiece.burst(get_parent(), home, Color(0.8, 0.8, 0.7), 8)


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	_prompt.visible = p != null and carrier == null and can_interact(p) and p.global_position.distance_to(global_position) < 28.0
	if _prompt.visible:
		_prompt.text = Loc.t("pz_lift")
	if carrier != null:
		if not is_instance_valid(carrier) or bool(carrier.get("is_dead")) or carrier.get("carried_cargo") != self:
			drop_to_ground(true)
			return
		global_position = carrier.global_position + Vector2(0.0, -15.0)
		return
	velocity.y += 680.0 * delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
	move_and_slide()
	if _flying:
		_sprite.rotation += signf(velocity.x) * 8.0 * delta
		_hit_foes()
		if is_on_floor() or is_on_wall():
			_flying = false
			_sprite.rotation = 0.0
			AudioManager.play_sfx("cargo_drop", -2.0, 0.1)
			if kind == Kind.CRYO:
				_shatter()
	if global_position.y > FoeBrain.PIT_Y:
		go_home()


## A thrown or shot-down cryo container bursts; the dispenser puts a new one in its place.
func _shatter() -> void:
	PuzzlePiece.burst(get_parent(), global_position, Color(0.7, 0.95, 1.0), 26)
	AudioManager.play_sfx("shield_block", -1.0, 0.08)
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null and p.global_position.distance_to(global_position) < 36.0:
		p.call("take_damage", 1.0, global_position, false)
	go_home()


func _hit_foes() -> void:
	var foes := get_tree().current_scene.get_node_or_null("Entities/Enemies")
	if foes == null:
		return
	for e in foes.get_children():
		if e is Node2D and e.has_method("take_damage") and (e as Node2D).global_position.distance_to(global_position) < 20.0:
			e.take_damage(THROW_DAMAGE, global_position)
			_flying = false
			velocity = Vector2(-velocity.x * 0.3, -60.0)
			_sprite.rotation = 0.0
			return

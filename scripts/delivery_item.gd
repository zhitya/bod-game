extends CharacterBody2D

## Fragile Bio-Cure Delivery Container (Option 1A):
## - Picked up on touch, carried on Survivor's back.
## - Pressing E places it safely on ground/platform (or picks it back up).
## - Takes damage when carried and player is hit, OR directly from enemies/enemy bullets when placed down.
signal hp_changed(current_hp: int, max_hp: int)
signal state_changed(is_carried: bool)
signal destroyed(item: Node2D)

enum CargoState { ON_GROUND, CARRIED, DELIVERED, DESTROYED }

@export var max_hp: int = 3
@export var gravity: float = 680.0
@export var invuln_duration: float = 0.65
@export var kill_y: float = 400.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var pickup_area: Area2D = $PickupArea
@onready var hurtbox: Area2D = $Hurtbox
@onready var body_collider: CollisionShape2D = $CollisionShape2D

var current_hp: int = 3
var state: CargoState = CargoState.ON_GROUND
var carrier: Node2D = null
var spawn_index: int = 0
var _invuln_timer: float = 0.0
var _pickup_cooldown: float = 0.0


func _ready() -> void:
	current_hp = max_hp
	pickup_area.body_entered.connect(_on_pickup_body_entered)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	_update_visual()
	hp_changed.emit(current_hp, max_hp)


func _physics_process(delta: float) -> void:
	if state == CargoState.DESTROYED or state == CargoState.DELIVERED:
		return

	if _invuln_timer > 0.0:
		_invuln_timer = max(0.0, _invuln_timer - delta)
		sprite.modulate.a = 0.4 if int(_invuln_timer * 18.0) % 2 == 0 else 1.0
		if _invuln_timer <= 0.0:
			sprite.modulate.a = 1.0

	if _pickup_cooldown > 0.0:
		_pickup_cooldown = max(0.0, _pickup_cooldown - delta)

	if state == CargoState.CARRIED and carrier != null and is_instance_valid(carrier):
		var back_offset := Vector2(-6.0 * float(carrier.get("facing")), -9.0)
		global_position = carrier.global_position + back_offset
		velocity = Vector2.ZERO
	elif state == CargoState.ON_GROUND:
		if not is_on_floor():
			velocity.y += gravity * delta
		else:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		move_and_slide()
		if global_position.y > kill_y:
			take_damage(max_hp)


func pick_up(by_player: Node2D) -> void:
	if state != CargoState.ON_GROUND or _pickup_cooldown > 0.0:
		return
	carrier = by_player
	state = CargoState.CARRIED
	body_collider.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)  # While carried, player takes hit and relays damage to cargo
	if by_player.has_method("set_carried_cargo"):
		by_player.set_carried_cargo(self)
	AudioManager.play_sfx("cargo_pickup", -3.5, 0.05)
	state_changed.emit(true)


func drop_to_ground() -> void:
	if state != CargoState.CARRIED:
		return
	var drop_pos: Vector2 = global_position
	if carrier != null and is_instance_valid(carrier):
		drop_pos = carrier.global_position + Vector2(8.0 * float(carrier.get("facing")), -6.0)
		if carrier.has_method("set_carried_cargo"):
			carrier.set_carried_cargo(null)
	carrier = null
	state = CargoState.ON_GROUND
	_pickup_cooldown = 0.45
	global_position = drop_pos
	velocity = Vector2(0.0, -30.0)
	body_collider.set_deferred("disabled", false)
	hurtbox.set_deferred("monitoring", true)
	AudioManager.play_sfx("cargo_drop", -4.0, 0.06)
	state_changed.emit(false)


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if state == CargoState.DESTROYED or state == CargoState.DELIVERED or _invuln_timer > 0.0 or amount <= 0:
		return
	current_hp = max(0, current_hp - amount)
	_invuln_timer = invuln_duration
	AudioManager.play_sfx("cargo_hit", -2.5, 0.07)
	_update_visual()
	hp_changed.emit(current_hp, max_hp)
	if current_hp <= 0:
		_destroy()


func mark_delivered() -> void:
	state = CargoState.DELIVERED
	if carrier != null and is_instance_valid(carrier) and carrier.has_method("set_carried_cargo"):
		carrier.set_carried_cargo(null)
	carrier = null
	queue_free()


func _update_visual() -> void:
	if current_hp >= max_hp:
		sprite.frame = 0
	elif current_hp == 2:
		sprite.frame = 1
	else:
		sprite.frame = 2


func _destroy() -> void:
	state = CargoState.DESTROYED
	if carrier != null and is_instance_valid(carrier) and carrier.has_method("set_carried_cargo"):
		carrier.set_carried_cargo(null)
	carrier = null
	_spawn_shatter_particles()
	destroyed.emit(self)
	queue_free()


func _spawn_shatter_particles() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var burst := CPUParticles2D.new()
	burst.global_position = global_position
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 16
	burst.lifetime = 0.4
	burst.explosiveness = 0.95
	burst.spread = 180.0
	burst.initial_velocity_min = 30.0
	burst.initial_velocity_max = 95.0
	burst.gravity = Vector2(0.0, 120.0)
	burst.color = Color(0.33, 0.94, 1.0, 1.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 2.5
	parent_node.add_child(burst)
	get_tree().create_timer(0.5).timeout.connect(burst.queue_free)


func _on_pickup_body_entered(body: Node2D) -> void:
	if state == CargoState.ON_GROUND and body.is_in_group("player") and not body.get("is_dead"):
		pick_up(body)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if state != CargoState.ON_GROUND:
		return
	var dmg: int = 0
	if area.has_meta("contact_damage"):
		dmg = int(area.get_meta("contact_damage"))
	elif area.get_parent() != null and "contact_damage" in area.get_parent():
		dmg = int(area.get_parent().contact_damage)
	if dmg > 0:
		take_damage(dmg, area.global_position)

extends Area2D

@export var speed: float = 260.0
@export var damage: int = 1
@export var lifetime: float = 1.6
@export var explosion_radius: float = 0.0
@export var explosion_damage: int = 0
@export var pierce_count: int = 0
@export var armor_pierce_floor: float = 0.0
@export var ignore_veteran_nerf: bool = false

var direction: Vector2 = Vector2.RIGHT
var _has_hit: bool = false
var _remaining_pierces: int = 0
var _hit_targets: Array[Node] = []
var _override_texture: Texture2D = null
var _override_color: Color = Color.WHITE
var _age: float = 0.0
var _frozen_in_time: bool = false
var _freeze_travel_px: float = 0.0
var _burst_released: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func setup(p_direction: Vector2, p_weapon: WeaponData = null) -> void:
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.RIGHT
	if p_weapon != null:
		speed = p_weapon.bullet_speed
		damage = p_weapon.damage
		lifetime = p_weapon.bullet_lifetime
		explosion_radius = p_weapon.explosion_radius
		explosion_damage = p_weapon.explosion_damage
		pierce_count = p_weapon.pierce_count
		armor_pierce_floor = p_weapon.armor_pierce_floor
		ignore_veteran_nerf = p_weapon.ignore_veteran_nerf
		_remaining_pierces = max(0, pierce_count)
		_override_texture = p_weapon.projectile_texture
		_override_color = p_weapon.projectile_color


func _ready() -> void:
	_remaining_pierces = max(_remaining_pierces, pierce_count)
	if _override_texture != null:
		sprite.texture = _override_texture
	sprite.modulate = _override_color
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


## Apply Endless Mode run-only roguelike stat modifiers cleanly onto this projectile.
func apply_run_modifiers(dmg_mult: float, range_mult: float, extra_pierce: int, extra_aoe_rad: float) -> void:
	if dmg_mult > 1.0:
		damage = max(1, int(round(float(damage) * dmg_mult)))
	if range_mult != 1.0:
		lifetime = max(0.15, lifetime * range_mult)
	if extra_pierce > 0:
		pierce_count += extra_pierce
		_remaining_pierces += extra_pierce
	if extra_aoe_rad > 0.0 and explosion_radius <= 0.0:
		explosion_radius = extra_aoe_rad
		explosion_damage = max(1, int(ceil(float(damage) * 0.6)))


func _physics_process(delta: float) -> void:
	# Time-Freeze Burst: bullets fired during [E] Time-Stop travel 14px out of the muzzle,
	# suspend in stasis, then unleash together at 1.35x speed when time resumes!
	if GameState.time_stop_active:
		if not _frozen_in_time:
			var step_px: float = speed * delta
			position += direction * step_px
			_freeze_travel_px += step_px
			if _freeze_travel_px >= 14.0:
				_frozen_in_time = true
		if _frozen_in_time:
			var pulse: float = 0.85 + 0.15 * sin(float(Time.get_ticks_msec()) * 0.018)
			sprite.modulate = Color(0.55, 0.92, 1.0, pulse)
		return
	elif _frozen_in_time:
		_frozen_in_time = false
		if not _burst_released:
			_burst_released = true
			speed *= 1.35
		sprite.modulate = _override_color

	position += direction * speed * delta
	_age += delta
	# Visual fade-out & taper during the final 22% of effective bullet range (pause-safe!)
	if lifetime > 0.0:
		var frac: float = _age / lifetime
		if frac >= 0.78:
			var t: float = clampf((frac - 0.78) / 0.22, 0.0, 1.0)
			sprite.modulate.a = lerpf(1.0, 0.0, t)
			sprite.scale.y = lerpf(1.0, 0.45, t)
		if _age >= lifetime:
			_dissipate_at_range()


## Silently dissolve the projectile at maximum effective range (no free RPG airburst).
func _dissipate_at_range() -> void:
	if _has_hit:
		return
	_has_hit = true
	var parent_node := get_parent()
	if parent_node != null:
		var wisp := CPUParticles2D.new()
		wisp.global_position = global_position
		wisp.one_shot = true
		wisp.emitting = true
		wisp.amount = 3
		wisp.lifetime = 0.12
		wisp.explosiveness = 0.9
		wisp.spread = 120.0
		wisp.initial_velocity_min = 8.0
		wisp.initial_velocity_max = 22.0
		wisp.gravity = Vector2.ZERO
		wisp.color = Color(_override_color.r, _override_color.g, _override_color.b, 0.65)
		parent_node.add_child(wisp)
		get_tree().create_timer(0.18).timeout.connect(wisp.queue_free)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	if body in _hit_targets:
		return
	if _try_damage(body):
		_hit_targets.append(body)
		if _remaining_pierces > 0:
			_remaining_pierces -= 1
			if explosion_radius > 0.0:
				_trigger_explosion(body, true)
			AudioManager.play_sfx("rail_pierce", -5.0, 0.08, 40)
			_spawn_hit_spark(false)
			return
		AudioManager.play_sfx("hit_flesh", -6.0, 0.10, 35)
		_hit_and_free(false, body)
	else:
		# Solid world wall/tile always stops even piercing bullets
		_hit_and_free(false, null)


func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	var parent_node := area.get_parent()
	if parent_node != null and parent_node.has_method("take_zone_damage") and area.has_meta("damage_multiplier"):
		if parent_node in _hit_targets:
			return
		var mult: float = float(area.get_meta("damage_multiplier"))
		if armor_pierce_floor > 0.0:
			mult = max(mult, armor_pierce_floor)
		var is_armor: bool = bool(area.get_meta("is_armor"))
		parent_node.take_zone_damage(_effective_damage_for(parent_node), global_position, mult, is_armor)
		_hit_targets.append(parent_node)
		if not is_armor and _remaining_pierces > 0:
			_remaining_pierces -= 1
			if explosion_radius > 0.0:
				_trigger_explosion(parent_node, true)
			AudioManager.play_sfx("rail_pierce", -5.0, 0.08, 40)
			_spawn_hit_spark(false)
			return
		AudioManager.play_sfx("hit_armor_ricochet" if is_armor else "hit_crit", -4.5 if is_armor else -5.5, 0.09, 40)
		_hit_and_free(is_armor, parent_node)
		return
	var direct_target: Node = null
	if area.has_method("take_damage") and not (area in _hit_targets):
		if _try_damage(area):
			direct_target = area
	elif parent_node != null and parent_node.has_method("take_damage") and not (parent_node in _hit_targets):
		if _try_damage(parent_node):
			direct_target = parent_node
	if direct_target != null:
		_hit_targets.append(direct_target)
		if _remaining_pierces > 0:
			_remaining_pierces -= 1
			if explosion_radius > 0.0:
				_trigger_explosion(direct_target, true)
			AudioManager.play_sfx("rail_pierce", -5.0, 0.08, 40)
			_spawn_hit_spark(false)
			return
		AudioManager.play_sfx("hit_flesh", -6.0, 0.10, 35)
		_hit_and_free(false, direct_target)


func _effective_damage_for(target: Node) -> int:
	# Compensate Veteran 0.75x shot nerf on standard/boss targets without double-buffing fixed-HP bosses
	if ignore_veteran_nerf and target != null and not ("fixed_max_hp" in target):
		var mult: float = GameState.get_player_shot_damage_mult()
		if mult > 0.01 and mult < 0.99:
			return int(round(float(damage) / mult))
	return damage


func _try_damage(target: Node) -> bool:
	if target != null and target.has_method("take_damage"):
		target.take_damage(_effective_damage_for(target), global_position)
		return true
	return false


func _hit_and_free(armor_hit: bool = false, direct_target: Node = null) -> void:
	_has_hit = true
	if explosion_radius > 0.0:
		var is_micro: bool = explosion_radius <= 30.0
		AudioManager.play_sfx("hit_crit" if is_micro else "xmas_rpg_boom", -4.5 if is_micro else -1.5, 0.08, 55)
		_trigger_explosion(direct_target, is_micro)
	else:
		_spawn_hit_spark(armor_hit)
	queue_free()


func _trigger_explosion(direct_target: Node, is_micro_incendiary: bool = false) -> void:
	# AoE splash damage to nearby enemies within explosion_radius
	var enemies_parent := get_tree().current_scene.get_node_or_null("Entities/Enemies")
	if enemies_parent != null and explosion_damage > 0:
		for enemy in enemies_parent.get_children():
			if enemy == direct_target or not is_instance_valid(enemy):
				continue
			if enemy is Node2D and enemy.global_position.distance_to(global_position) <= explosion_radius:
				if enemy.has_method("take_damage"):
					enemy.take_damage(explosion_damage, global_position)

	# Visual explosion burst (compact orange-red for Minigun Mk.III, festive red/green/gold for Festive RPG)
	var parent_node := get_parent()
	if parent_node == null:
		return
	var colors: Array[Color] = [Color(1.0, 0.25, 0.32, 1.0), Color(0.22, 0.88, 0.35, 1.0), Color(1.0, 0.88, 0.28, 1.0)]
	if is_micro_incendiary:
		colors = [Color(1.0, 0.42, 0.16, 1.0), Color(1.0, 0.88, 0.32, 1.0)]
	for col in colors:
		var burst := CPUParticles2D.new()
		burst.global_position = global_position
		burst.one_shot = true
		burst.emitting = true
		burst.amount = 6 if is_micro_incendiary else 10
		burst.lifetime = 0.22 if is_micro_incendiary else 0.36
		burst.explosiveness = 0.95
		burst.spread = 180.0
		burst.initial_velocity_min = 24.0 if is_micro_incendiary else 35.0
		burst.initial_velocity_max = 75.0 if is_micro_incendiary else 115.0
		burst.gravity = Vector2(0.0, 95.0)
		burst.color = col
		burst.scale_amount_min = 1.2 if is_micro_incendiary else 1.5
		burst.scale_amount_max = 2.4 if is_micro_incendiary else 3.0
		parent_node.add_child(burst)
		get_tree().create_timer(0.30 if is_micro_incendiary else 0.45).timeout.connect(burst.queue_free)


func _spawn_hit_spark(armor_hit: bool = false) -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var spark := CPUParticles2D.new()
	spark.global_position = global_position
	spark.one_shot = true
	spark.emitting = true
	spark.amount = 6
	spark.lifetime = 0.16
	spark.explosiveness = 0.95
	spark.spread = 180.0
	spark.initial_velocity_min = 25.0
	spark.initial_velocity_max = 65.0
	spark.gravity = Vector2.ZERO
	spark.color = Color(0.68, 0.72, 0.76, 1.0) if armor_hit else Color(0.42, 0.96, 1.0, 1.0)
	spark.scale_amount_min = 1.0
	spark.scale_amount_max = 2.0
	parent_node.add_child(spark)
	get_tree().create_timer(0.25).timeout.connect(spark.queue_free)

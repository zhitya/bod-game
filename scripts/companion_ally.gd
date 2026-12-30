extends Node2D

## Story Ally Companion (recruited in the Sector 16 Safehouse cutscene via [E]).
## Immortal survivor ally who smoothly follows the player, avoids overlapping Mama (mamamimi),
## and fights with the same weapon the hero holds, at exactly half of its damage output.
signal shot_fired(projectile: Node2D)

## Share of the hero weapon damage per second.
@export var power_share: float = 0.5
@export var detect_radius: float = 230.0
@export var follow_offset_x: float = 24.0

const BULLET_SCENE: PackedScene = preload("res://scenes/bullet.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var sight_ray: RayCast2D = $SightRay

var player: Node2D = null
var enemies_container: Node2D = null
var cooldown_timer: float = 0.65
var shoot_anim_timer: float = 0.0
var anim_timer: float = 0.0
var facing: float = 1.0
var mag_left: int = -1
var _mag_weapon_id: String = ""


func setup(p_player: Node2D, p_enemies: Node2D, p_offset_x: float = 24.0) -> void:
	player = p_player
	enemies_container = p_enemies
	follow_offset_x = p_offset_x


func _draw() -> void:
	# Subtle cyan ally ground pip so player always distinguishes friend from foe
	draw_rect(Rect2(-5.0, -1.0, 10.0, 2.0), Color(0.38, 0.94, 1.0, 0.72))


func _has_line_of_sight(target_global: Vector2) -> bool:
	sight_ray.target_position = sight_ray.to_local(target_global)
	sight_ray.force_raycast_update()
	return not sight_ray.is_colliding()


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	var p_facing: float = float(player.get("facing")) if "facing" in player else 1.0
	var target_pos: Vector2 = player.global_position + Vector2(-follow_offset_x * p_facing, 0.0)
	var delta_pos: Vector2 = target_pos - global_position
	var dist: float = delta_pos.length()

	if dist > 175.0:
		global_position = target_pos
	elif dist > 2.0:
		global_position = global_position.lerp(target_pos, min(1.0, 6.8 * delta))
		if abs(delta_pos.x) > 1.5 and shoot_anim_timer <= 0.0:
			facing = sign(delta_pos.x)

	cooldown_timer = max(0.0, cooldown_timer - delta)
	if shoot_anim_timer > 0.0:
		shoot_anim_timer = max(0.0, shoot_anim_timer - delta)

	if cooldown_timer <= 0.0 and not player.get("is_dead"):
		var target_enemy: Node2D = _find_visible_enemy()
		if target_enemy != null:
			_fire_hero_weapon(target_enemy)

	sprite.flip_h = facing < 0.0
	_update_anim(delta, dist)


func _find_visible_enemy() -> Node2D:
	if enemies_container == null:
		return null
	var best: Node2D = null
	var best_dist: float = detect_radius
	for child in enemies_container.get_children():
		if not is_instance_valid(child) or not (child is Node2D):
			continue
		if child.has_method("is_talking") and child.is_talking():
			continue
		if "hp" in child and float(child.get("hp")) <= 0.0:
			continue
		var aim_pt: Vector2 = child.global_position + Vector2(0.0, -12.0)
		var d: float = global_position.distance_to(aim_pt)
		if d < best_dist and _has_line_of_sight(aim_pt):
			best_dist = d
			best = child
	return best


func _hero_weapon() -> WeaponData:
	return player.get("weapon") as WeaponData if player != null and "weapon" in player else null


func _fire_hero_weapon(target: Node2D) -> void:
	var weapon: WeaponData = _hero_weapon()
	if weapon == null:
		cooldown_timer = 0.5
		return
	var origin: Vector2 = global_position + Vector2(8.0 * facing, -11.0)
	var target_pt: Vector2 = target.global_position + Vector2(0.0, -12.0)
	var dir: Vector2 = (target_pt - origin).normalized()
	if abs(dir.x) > 0.05:
		facing = sign(dir.x)
		origin = global_position + Vector2(8.0 * facing, -11.0)
		dir = (target_pt - origin).normalized()

	# Damage is whole numbers, so round it and stretch the cooldown to keep the exact power share.
	var shot_damage: int = max(1, int(floor(float(weapon.damage) * power_share)))
	var stretch: float = float(shot_damage) / maxf(0.01, float(weapon.damage) * power_share)
	var count: int = max(1, weapon.pellets)
	var spread_rad: float = deg_to_rad(weapon.spread_deg)
	for i in range(count):
		var t: float = 0.0 if count == 1 else float(i) / float(count - 1) - 0.5
		var offset: float = randf_range(-0.5, 0.5) * spread_rad if count == 1 else t * spread_rad
		var scene: PackedScene = weapon.bullet_scene if weapon.bullet_scene != null else BULLET_SCENE
		var bullet := scene.instantiate()
		bullet.global_position = origin
		bullet.setup(dir.rotated(offset), weapon)
		bullet.damage = shot_damage
		bullet.explosion_damage = int(ceil(float(weapon.explosion_damage) * power_share))
		shot_fired.emit(bullet)
	cooldown_timer = maxf(0.05, weapon.fire_cooldown * stretch)

	# Magazine weapons reload like the hero's, so the half-power share holds over time.
	if weapon.mag_size > 0:
		if _mag_weapon_id != weapon.weapon_id or mag_left <= 0:
			_mag_weapon_id = weapon.weapon_id
			mag_left = weapon.mag_size
		mag_left -= 1
		if mag_left <= 0:
			cooldown_timer = maxf(cooldown_timer, weapon.reload_duration)
	_play_shot_sfx(weapon.weapon_id)
	shoot_anim_timer = 0.24


func _play_shot_sfx(wid: String) -> void:
	if wid.begins_with("bio_shotgun"):
		AudioManager.play_sfx("bio_shotgun", -9.0, 0.10, 60)
	elif wid.begins_with("rail_rifle"):
		AudioManager.play_sfx("rail_pulse_fire", -9.0, 0.10, 60)
	elif wid.begins_with("festive_rpg"):
		AudioManager.play_sfx("xmas_rpg_fire", -8.0, 0.10, 60)
	elif wid == "minigun":
		AudioManager.play_sfx("minigun_player_shot", -10.0, 0.12, 60)
	else:
		AudioManager.play_sfx("ally_pistol", -8.0, 0.10, 60)


func _update_anim(delta: float, move_dist: float) -> void:
	if shoot_anim_timer > 0.12:
		sprite.frame = 4
		return
	elif shoot_anim_timer > 0.0:
		sprite.frame = 3
		return
	if move_dist > 5.0:
		anim_timer += delta
		if anim_timer >= 0.13:
			anim_timer = 0.0
			sprite.frame = 2 if sprite.frame == 1 else 1
	else:
		sprite.frame = 0
		anim_timer = 0.0

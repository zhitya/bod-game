extends Node2D

## Story Ally Companion (recruited in the Sector 16 Safehouse cutscene via [E]).
## Immortal survivor ally who smoothly follows the player, avoids overlapping Mama (mamamimi),
## and fires aimed handgun support shots (2 dmg every 1.5s, respects walls & boss armor).
signal shot_fired(projectile: Node2D)

@export var fire_cooldown: float = 1.5
@export var shot_damage: int = 2
@export var shot_speed: float = 310.0
@export var detect_radius: float = 230.0
@export var follow_offset_x: float = 24.0

const ALLY_BULLET_SCENE: PackedScene = preload("res://scenes/ally_bullet.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var sight_ray: RayCast2D = $SightRay

var player: Node2D = null
var enemies_container: Node2D = null
var cooldown_timer: float = 0.65
var shoot_anim_timer: float = 0.0
var anim_timer: float = 0.0
var facing: float = 1.0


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
			_fire_pistol(target_enemy)
			cooldown_timer = fire_cooldown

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
		if "hp" in child and float(child.get("hp")) <= 0.0:
			continue
		var aim_pt: Vector2 = child.global_position + Vector2(0.0, -12.0)
		var d: float = global_position.distance_to(aim_pt)
		if d < best_dist and _has_line_of_sight(aim_pt):
			best_dist = d
			best = child
	return best


func _fire_pistol(target: Node2D) -> void:
	var origin: Vector2 = global_position + Vector2(8.0 * facing, -11.0)
	var target_pt: Vector2 = target.global_position + Vector2(0.0, -12.0)
	var dir: Vector2 = (target_pt - origin).normalized()
	if abs(dir.x) > 0.05:
		facing = sign(dir.x)
		origin = global_position + Vector2(8.0 * facing, -11.0)
		dir = (target_pt - origin).normalized()

	var bullet := ALLY_BULLET_SCENE.instantiate()
	bullet.global_position = origin
	bullet.direction = dir
	bullet.speed = shot_speed
	bullet.damage = shot_damage
	shot_fired.emit(bullet)
	AudioManager.play_sfx("ally_pistol", -5.5, 0.08)
	shoot_anim_timer = 0.24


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

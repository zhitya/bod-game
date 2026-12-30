extends Node2D

## Mama Companion (activated by secret code "mamamimi").
## Smoothly follows the Survivor across all platforms, pits, and jetpack flights,
## and throws an ultra-powerful Slipper (25 damage) at the nearest enemy every 10.0 seconds!
signal slipper_thrown(projectile: Node2D)

@export var throw_cooldown: float = 10.0
@export var slipper_damage: int = 25
@export var detect_radius: float = 420.0
@export var follow_offset_x: float = 22.0

const SLIPPER_SCENE: PackedScene = preload("res://scenes/slipper_projectile.tscn")

@onready var sprite: Sprite2D = $Sprite2D

var player: Node2D = null
var enemies_container: Node2D = null
var cooldown_timer: float = 2.0  # First throw ready quickly after entering level, then strictly every 10s!
var throw_anim_timer: float = 0.0
var anim_timer: float = 0.0
var facing: float = 1.0


func setup(p_player: Node2D, p_enemies: Node2D) -> void:
	player = p_player
	enemies_container = p_enemies


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	# Smoothly follow just behind the hero (works across pits, platforms, and jetpack!)
	var p_facing: float = float(player.get("facing")) if "facing" in player else 1.0
	var target_pos: Vector2 = player.global_position + Vector2(-follow_offset_x * p_facing, 0.0)
	var delta_pos: Vector2 = target_pos - global_position
	var dist: float = delta_pos.length()

	if dist > 180.0:
		global_position = target_pos
	elif dist > 2.0:
		global_position = global_position.lerp(target_pos, min(1.0, 6.5 * delta))
		if abs(delta_pos.x) > 1.5 and throw_anim_timer <= 0.0:
			facing = sign(delta_pos.x)

	# 10-second ultra-powerful Slipper throw!
	cooldown_timer = max(0.0, cooldown_timer - delta)
	if throw_anim_timer > 0.0:
		throw_anim_timer = max(0.0, throw_anim_timer - delta)

	if cooldown_timer <= 0.0 and not player.get("is_dead"):
		var target_enemy: Node2D = _find_nearest_enemy()
		if target_enemy != null:
			_throw_slipper(target_enemy)
			cooldown_timer = throw_cooldown

	sprite.flip_h = facing < 0.0
	_update_anim(delta, dist)


func _find_nearest_enemy() -> Node2D:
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
		var d: float = global_position.distance_to(child.global_position)
		if d < best_dist:
			best_dist = d
			best = child
	return best


func _throw_slipper(target: Node2D) -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -10.0)
	var dir: Vector2 = (target.global_position - origin).normalized()
	if abs(dir.x) > 0.05:
		facing = sign(dir.x)
	var slipper := SLIPPER_SCENE.instantiate()
	slipper.global_position = origin
	slipper.setup(dir, target, slipper_damage)
	slipper_thrown.emit(slipper)
	AudioManager.play_sfx("mama_throw", -3.0, 0.05)
	throw_anim_timer = 0.42


func _update_anim(delta: float, move_dist: float) -> void:
	if throw_anim_timer > 0.0:
		sprite.frame = 3
		return
	if move_dist > 5.0:
		anim_timer += delta
		if anim_timer >= 0.14:
			anim_timer = 0.0
			sprite.frame = 2 if sprite.frame == 1 else 1
	else:
		sprite.frame = 0
		anim_timer = 0.0

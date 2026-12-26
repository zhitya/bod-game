class_name EnemyLabFoe
extends CharacterBody2D

## Shared body of the code-built foes of Sectors 37-39: health, flash, gravity, contact damage and death.

signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)

var max_hp: int = 20
var coin_reward: int = 30
var hp: float = 20.0
var facing: float = -1.0
var dead: bool = false
var sprite: Sprite2D = null
var player: Node2D = null
var _flash: float = 0.0


func build(prop: String, frames: int, size: Vector2, sprite_y: float, contact: bool = true) -> void:
	hp = float(max_hp) * GameState.get_enemy_hp_mult()
	collision_layer = 4
	collision_mask = 1
	sprite = LabKit.strip(self, prop, frames, 0, Vector2(0.0, sprite_y))
	var shape := RectangleShape2D.new()
	shape.size = size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position.y = -size.y * 0.5
	add_child(cs)
	if not contact:
		return
	var touch := Area2D.new()
	touch.collision_layer = 4
	touch.collision_mask = 2
	touch.set_meta("contact_damage", 1)
	var tcs := CollisionShape2D.new()
	tcs.shape = shape
	tcs.position.y = -size.y * 0.5
	touch.add_child(tcs)
	add_child(touch)


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if dead or amount <= 0:
		return
	hp -= float(amount) if amount >= 999 else float(amount) * GameState.get_player_shot_damage_mult()
	_flash = 0.08
	sprite.modulate = Color(2.2, 2.2, 2.2)
	if hp <= 0.0:
		dead = true
		velocity = Vector2.ZERO
		set_deferred("collision_layer", 0)
		for c in get_children():
			if c is Area2D:
				c.set_deferred("monitorable", false)
		sprite.modulate = Color.WHITE
		died.emit(self)
		on_death()


## Returns the scaled delta and refreshes the target.
func begin(delta: float) -> float:
	var dt: float = delta * GameState.enemy_time_scale
	if _flash > 0.0:
		_flash -= dt
		if _flash <= 0.0:
			sprite.modulate = Color.WHITE
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node2D
	return dt


func hero_alive() -> bool:
	return player != null and not bool(player.get("is_dead"))


func walk(dt: float) -> void:
	velocity.y += 680.0 * dt
	velocity.x *= GameState.enemy_time_scale
	move_and_slide()
	sprite.flip_h = facing < 0.0


func on_death() -> void:
	queue_free()

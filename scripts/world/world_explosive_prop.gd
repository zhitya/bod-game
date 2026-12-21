extends StaticBody2D

## Creative Extra #2: Destructible Explosive Trap (Pressurized Spore Pod in Biome 1 / Fuel Drum in Biome 2).
## Shooting it triggers a 58px AoE blast dealing heavy damage to nearby enemies (and chaining nearby drums).

@export var biome_style: int = 2  # 1 = Spore Pod, 2 = Fuel Drum
@export var max_hp: float = 2.0
@export var blast_radius: float = 60.0
@export var blast_damage: int = 8

const TEX_POD: Texture2D = preload("res://assets/sprites/world/world_explosive_pod.png")
const TEX_DRUM: Texture2D = preload("res://assets/sprites/world/world_explosive_drum.png")

var hp: float = 2.0
var _exploded: bool = false
var _sprite: Sprite2D = null


func _ready() -> void:
	add_to_group("explosive_props")
	hp = max_hp
	collision_layer = 4  # Layer 3 (Enemies) so player shots detonate it
	collision_mask = 0

	_sprite = Sprite2D.new()
	_sprite.texture = TEX_DRUM if biome_style >= 2 else TEX_POD
	_sprite.position = Vector2(0.0, -10.0)
	add_child(_sprite)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14.0, 18.0)
	cs.shape = rect
	cs.position = Vector2(0.0, -9.0)
	add_child(cs)


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if _exploded or amount <= 0.0:
		return
	hp -= amount
	_sprite.modulate = Color(2.2, 1.4, 1.0, 1.0)
	if hp <= 0.0:
		_detonate()


func _detonate() -> void:
	if _exploded:
		return
	_exploded = true
	AudioManager.play_sfx("xmas_rpg_boom", -2.0, 0.08)

	# Damage enemies within blast_radius
	var enemies_parent := get_tree().current_scene.get_node_or_null("Entities/Enemies")
	if enemies_parent != null:
		for e in enemies_parent.get_children():
			if e is Node2D and is_instance_valid(e) and e.global_position.distance_to(global_position) <= blast_radius:
				if e.has_method("take_damage"):
					e.take_damage(blast_damage, global_position)

	# Chain-detonate nearby explosive props after a tiny stagger
	for other in get_tree().get_nodes_in_group("explosive_props"):
		if other != self and other is Node2D and is_instance_valid(other):
			if (other as Node2D).global_position.distance_to(global_position) <= blast_radius:
				if other.has_method("take_damage"):
					other.call_deferred("take_damage", 99.0, global_position)

	# Explosion particles
	var col: Color = Color(1.0, 0.48, 0.16, 1.0) if biome_style >= 2 else Color(0.86, 0.36, 0.98, 1.0)
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0.0, -10.0)
	p.one_shot = true
	p.emitting = true
	p.amount = 18
	p.lifetime = 0.36
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0.0, 90.0)
	p.color = col
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	get_tree().current_scene.add_child(p)
	get_tree().create_timer(0.45).timeout.connect(p.queue_free)
	queue_free()

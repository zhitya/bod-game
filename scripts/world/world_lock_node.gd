extends StaticBody2D

## Destructible Gate Lock Node (Bio-Root Cyst in Biome 1 / Sparking Fuse Box in Biome 2).
## Accepts damage from ALL player weapons, pulses with a glowing tether cable to its linked gate,
## and calls register_unlock() on the target WorldGate when destroyed.

@export var target_gate_id: String = "gate_1"
@export var biome_style: int = 1  # 1 = Bio-Root Cyst, 2 = Sparking Fuse Box
@export var max_hp: float = 6.0

const TEX_ROOT: Texture2D = preload("res://assets/sprites/world/world_lock_root.png")
const TEX_FUSE: Texture2D = preload("res://assets/sprites/world/world_lock_fuse.png")

var hp: float = 6.0
var _destroyed: bool = false
var _sprite: Sprite2D = null
var _linked_gate: Node2D = null
var _pulse_t: float = 0.0
var _flash_t: float = 0.0


func _ready() -> void:
	hp = max_hp
	collision_layer = 4  # Layer 3 (Enemies) so all player bullets hit it
	collision_mask = 0

	_sprite = Sprite2D.new()
	_sprite.texture = TEX_FUSE if biome_style >= 2 else TEX_ROOT
	add_child(_sprite)

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(15.0, 15.0)
	cs.shape = rect
	add_child(cs)
	call_deferred("_resolve_gate")


func _resolve_gate() -> void:
	for g in get_tree().get_nodes_in_group("world_gates"):
		if g is Node2D and str(g.get("gate_id")) == target_gate_id:
			_linked_gate = g as Node2D
			queue_redraw()
			break


func _process(delta: float) -> void:
	if _destroyed:
		return
	_pulse_t += delta * 5.0
	if _flash_t > 0.0:
		_flash_t -= delta
		_sprite.modulate = Color(2.2, 2.2, 1.5, 1.0)
	else:
		var glow: float = 0.92 + 0.14 * sin(_pulse_t)
		_sprite.modulate = Color(glow, glow, glow, 1.0)


func take_damage(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> void:
	if _destroyed or amount <= 0.0:
		return
	hp -= amount
	_flash_t = 0.10
	AudioManager.play_sfx("enemy_hit", -5.0, 0.10, 50)
	if hp <= 0.0:
		_destroyed = true
		AudioManager.play_sfx("vine_cut" if biome_style == 1 else "hit_crit", -2.0, 0.05)
		_spawn_shatter()
		if _linked_gate == null:
			_resolve_gate()
		if _linked_gate != null and _linked_gate.has_method("register_unlock"):
			_linked_gate.register_unlock()
		queue_free()


func _spawn_shatter() -> void:
	var p := CPUParticles2D.new()
	p.global_position = global_position
	p.one_shot = true
	p.emitting = true
	p.amount = 12
	p.lifetime = 0.32
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 85.0
	p.gravity = Vector2(0.0, 110.0)
	p.color = Color(1.0, 0.78, 0.24, 1.0) if biome_style >= 2 else Color(0.95, 0.42, 0.86, 1.0)
	get_tree().current_scene.add_child(p)
	get_tree().create_timer(0.4).timeout.connect(p.queue_free)


func _draw() -> void:
	if _linked_gate == null or not is_instance_valid(_linked_gate):
		return
	var target_local: Vector2 = to_local(_linked_gate.global_position + Vector2(0.0, -24.0))
	var col: Color = Color(1.0, 0.78, 0.25, 0.62) if biome_style >= 2 else Color(0.92, 0.36, 0.85, 0.62)
	draw_dashed_line(Vector2.ZERO, target_local, col, 1.2, 4.0)

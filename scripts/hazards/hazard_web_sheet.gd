extends Area2D

## Static or stuck spider web. Slows the hero like slime and deals 1 damage on a cooldown.
## Player shots reduce sheet HP so webs can be cleared instead of permanently trapping a tunnel.
@export var sheet_hp: float = 5.0
@export var contact_damage: float = 1.0
@export var damage_cooldown: float = 1.25
@export var lifetime_sec: float = 0.0

const SHEET_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_web_sheet.png")

var _hp: float = 5.0
var _player_inside: Node2D = null
var _dmg_timer: float = 0.55
var _life: float = 0.0
var _sprite: Sprite2D = null


func _ready() -> void:
	# Layer 4 (Enemies) so player bullets with mask 5 can chip the sheet.
	collision_layer = 4
	collision_mask = 2
	_hp = sheet_hp
	_life = lifetime_sec
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET_TEX
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40.0, 24.0)
	cs.shape = rect
	add_child(cs)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if amount <= 0:
		return
	_hp -= float(amount)
	if _sprite != null:
		_sprite.modulate = Color(1.4, 1.4, 1.3, 1.0)
	if _hp <= 0.0:
		AudioManager.play_sfx("web_cut", -5.0, 0.08, 80, true)
		_release_player()
		queue_free()


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	if lifetime_sec > 0.0:
		_life -= dt
		if _life <= 0.0:
			_release_player()
			queue_free()
			return
	if _player_inside != null and is_instance_valid(_player_inside):
		_dmg_timer -= dt
		if _dmg_timer <= 0.0:
			_dmg_timer = damage_cooldown
			if _player_inside.has_method("take_damage"):
				_player_inside.take_damage(contact_damage, global_position)


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		_player_inside = body
		_dmg_timer = 0.45
		if body.has_method("enter_slime"):
			body.enter_slime()


func _on_body_exited(body: Node2D) -> void:
	if body == _player_inside:
		_release_player()


func _release_player() -> void:
	if _player_inside != null and is_instance_valid(_player_inside) and _player_inside.has_method("exit_slime"):
		_player_inside.exit_slime()
	_player_inside = null

extends Area2D

## Spider silk glob. Damages and briefly slows the hero, then sticks as a short-lived web sheet.
@export var speed: float = 150.0
@export var damage: float = 1.0
@export var lifetime: float = 2.4

const WEB_SHEET_SCENE: PackedScene = preload("res://scenes/hazards/hazard_web_sheet.tscn")

var direction: Vector2 = Vector2.RIGHT
var _has_hit: bool = false
var _anim_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(p_direction: Vector2, p_speed: float = 150.0, p_damage: float = 1.0) -> void:
	direction = p_direction.normalized() if p_direction.length_squared() > 0.0001 else Vector2.RIGHT
	speed = p_speed
	damage = p_damage


func _ready() -> void:
	collision_layer = 16
	collision_mask = 3
	set_meta("contact_damage", damage)
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	position += direction * speed * dt
	_anim_timer += dt
	lifetime -= dt
	if lifetime <= 0.0:
		_stick_and_free()
		return
	if _anim_timer >= 0.09:
		_anim_timer = 0.0
		sprite.frame = 1 if sprite.frame == 0 else 0


func _on_body_entered(body: Node2D) -> void:
	if _has_hit:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, global_position)
		_apply_slow(body)
	_stick_and_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	var parent_node := area.get_parent()
	if parent_node != null and parent_node.is_in_group("player") and parent_node.has_method("take_damage"):
		parent_node.take_damage(damage, global_position)
		_apply_slow(parent_node)
		_stick_and_free()


func _apply_slow(player: Node) -> void:
	if player.has_method("enter_slime"):
		player.enter_slime()
		get_tree().create_timer(1.15).timeout.connect(func() -> void:
			if is_instance_valid(player) and player.has_method("exit_slime"):
				player.exit_slime()
		)


func _stick_and_free() -> void:
	if _has_hit:
		return
	_has_hit = true
	var parent_node := get_parent()
	if parent_node != null:
		var sheet := WEB_SHEET_SCENE.instantiate()
		sheet.position = (parent_node as Node2D).to_local(global_position) if parent_node is Node2D else global_position
		if "lifetime_sec" in sheet:
			sheet.lifetime_sec = 4.5
		# Impacts arrive inside a physics callback, so the new Area2D must join later.
		parent_node.call_deferred("add_child", sheet)
	queue_free()

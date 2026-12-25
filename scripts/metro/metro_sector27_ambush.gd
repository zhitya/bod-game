extends Area2D

## Sector 27 finale. Just before the beacon a giant spider drops in front of the hero,
## pins him with silk, and hands over to the cocoon cutscene. The beacon itself stays locked.

const SPIDER_TEX: Texture2D = preload("res://assets/sprites/metro/boss_broodmother.png")
const WEB_TEX: Texture2D = preload("res://assets/sprites/hazards/hazard_web_sheet.png")
const FLOOR_Y: float = 320.0

@export var ceiling_y: float = 48.0

var _sprung: bool = false
var _spider: Node2D = null
var _sprite: Sprite2D = null
var _thread_top: float = 48.0
var _thread_on: bool = false
var _shake: float = 0.0
var _player: CharacterBody2D = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_thread_top = ceiling_y
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24.0, FLOOR_Y - ceiling_y)
	cs.shape = rect
	cs.position = Vector2(0.0, (ceiling_y + FLOOR_Y) * 0.5 - global_position.y)
	add_child(cs)
	body_entered.connect(_on_body_entered)
	call_deferred("_lock_exit")


func _lock_exit() -> void:
	var exit: Area2D = get_tree().current_scene.get_node_or_null("World/ExitZone") as Area2D
	if exit != null:
		exit.monitoring = false


func _on_body_entered(body: Node2D) -> void:
	if _sprung or not body.is_in_group("player") or bool(body.get("is_dead")):
		return
	_sprung = true
	_player = body as CharacterBody2D
	call_deferred("_play")


func _play() -> void:
	var level: Node = get_tree().current_scene
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	_player.set("invuln_timer", 99.0)
	AudioManager.set_jetpack_active(false)
	AudioManager.stop_music(0.6)
	for e in level.get_node("Entities/Enemies").get_children():
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for p in level.get_node("Projectiles").get_children():
		p.queue_free()
	var hud: Node = level.get_node_or_null("HUD")
	if hud != null:
		(hud as CanvasLayer).visible = false

	var tw := create_tween()
	# The hero lands and freezes while dust falls from the vault.
	tw.tween_property(_player, "global_position:y", FLOOR_Y, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_shake = 0.7
		AudioManager.play_sfx("metro_hole_rumble", 1.0, 0.02)
		_dust(Vector2(_player.global_position.x + 120.0, ceiling_y + 6.0), 40))
	tw.tween_interval(0.85)
	tw.tween_callback(_spawn_spider)
	tw.tween_interval(0.05)
	tw.tween_callback(func() -> void:
		var drop := create_tween()
		drop.tween_property(_spider, "global_position:y", 176.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		drop.tween_interval(0.35)
		drop.tween_callback(func() -> void: _thread_on = false; queue_redraw())
		drop.tween_property(_spider, "global_position:y", FLOOR_Y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		drop.tween_callback(func() -> void:
			_shake = 0.6
			AudioManager.play_sfx("horseman_stomp", 0.0, 0.02)
			_dust(Vector2(_spider.global_position.x, FLOOR_Y - 4.0), 46)))
	tw.tween_interval(1.75)
	tw.tween_callback(func() -> void:
		_sprite.frame = 9
		AudioManager.play_sfx("boss1_roar", -1.0, 0.02))
	tw.tween_interval(0.75)
	tw.tween_callback(func() -> void:
		_sprite.frame = 10
		AudioManager.play_sfx("spider_web", 2.0, 0.02)
		_shoot_silk())
	tw.tween_interval(0.75)
	var layer := CanvasLayer.new()
	layer.layer = 40
	var fade := ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.03, 0.02, 0.04, 0.0)
	layer.add_child(fade)
	add_child(layer)
	tw.tween_property(fade, "color:a", 1.0, 0.45)
	tw.tween_callback(func() -> void:
		if level.has_method("finish_sector27_by_ambush"):
			level.finish_sector27_by_ambush())


func _spawn_spider() -> void:
	_spider = Node2D.new()
	_spider.z_index = 4
	_sprite = Sprite2D.new()
	_sprite.texture = SPIDER_TEX
	_sprite.hframes = 18
	_sprite.frame = 8
	_sprite.flip_h = true
	_sprite.position = Vector2(0.0, -56.0)
	_spider.add_child(_sprite)
	add_child(_spider)
	_spider.global_position = Vector2(_player.global_position.x + 128.0, ceiling_y - 10.0)
	_thread_on = true
	AudioManager.play_sfx("wulf_growl", 0.0, 0.02)


func _shoot_silk() -> void:
	for i in range(5):
		var web := Sprite2D.new()
		web.texture = WEB_TEX
		web.z_index = 5
		add_child(web)
		web.global_position = _spider.global_position + Vector2(-70.0, -30.0)
		web.rotation = randf() * TAU
		web.scale = Vector2(0.4, 0.4)
		var goal: Vector2 = _player.global_position + Vector2(randf_range(-7.0, 7.0), randf_range(-16.0, -2.0))
		var tw := create_tween()
		tw.tween_interval(0.07 * float(i))
		tw.tween_property(web, "global_position", goal, 0.16)
		tw.parallel().tween_property(web, "scale", Vector2.ONE, 0.16)


func _dust(at: Vector2, amount: int) -> void:
	var dust := CPUParticles2D.new()
	dust.one_shot = true
	dust.amount = amount
	dust.lifetime = 0.9
	dust.explosiveness = 0.7
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(70.0, 3.0)
	dust.spread = 180.0
	dust.gravity = Vector2(0.0, 240.0)
	dust.initial_velocity_min = 15.0
	dust.initial_velocity_max = 80.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 3.0
	dust.color = Color(0.60, 0.50, 0.46, 0.95)
	add_child(dust)
	dust.global_position = at
	dust.emitting = true


func _process(delta: float) -> void:
	if _thread_on:
		queue_redraw()
	if _player == null or _player.get("camera") == null:
		return
	var cam: Camera2D = _player.get("camera")
	_shake = maxf(0.0, _shake - delta)
	cam.offset = Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)) * _shake if _shake > 0.0 else Vector2.ZERO


func _draw() -> void:
	if _thread_on and _spider != null:
		var x: float = _spider.global_position.x
		draw_line(to_local(Vector2(x, _thread_top)), to_local(_spider.global_position + Vector2(0.0, -70.0)), Color(0.92, 0.88, 0.80, 0.9), 2.0)

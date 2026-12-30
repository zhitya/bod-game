extends Node2D

## Secret New Year Level (unlocked via code "platonluchuyfr" + falling into 1st pit on Sector 9).
@onready var player: CharacterBody2D = $Entities/Player
@onready var friend_npc: Sprite2D = $World/FriendNPC
@onready var prompt_label: Label = $PromptAbovePlayer
@onready var return_zone: Area2D = $World/ReturnPortal
@onready var coins_label: Label = $HUD/CoinsLabel
@onready var status_label: Label = $HUD/StatusLabel

var _anim_timer: float = 0.0
var _near_friend: bool = false
var _helped: bool = false
var _transitioning: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	AudioManager.play_music("bgm_menu_newyear", 1.0)
	AudioManager.play_ambience("")
	player.global_position = Vector2(128.0, 312.0)
	player.set_level_bounds(Rect2(0.0, 0.0, 640.0, 360.0))
	# Secret code "grid": optional world-space tile overlay for screenshots / orientation.
	GridOverlay.attach_to(self, Rect2(0.0, 0.0, 640.0, 360.0))
	prompt_label.visible = false
	status_label.text = ""
	return_zone.body_entered.connect(_on_return_entered)
	_update_coins_ui()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_coins_ui() -> void:
	var total: int = GameState.banked_coins + GameState.run_coins
	coins_label.text = Loc.tf("secret_coins", [total])


func _process(delta: float) -> void:
	if _transitioning:
		return

	if not _helped and friend_npc.visible:
		_anim_timer += delta
		if _anim_timer >= 0.45:
			_anim_timer = 0.0
			friend_npc.frame = 1 if friend_npc.frame == 0 else 0

		var dist: float = abs(player.global_position.x - friend_npc.global_position.x)
		_near_friend = dist <= 56.0 and abs(player.global_position.y - friend_npc.global_position.y) <= 48.0
		prompt_label.visible = _near_friend
		if _near_friend:
			prompt_label.text = Loc.t("secret_prompt")
			prompt_label.position = player.global_position + Vector2(-130.0, -40.0)
	else:
		prompt_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E and _near_friend and not _helped:
			_try_help_friend()
		elif event.physical_keycode == KEY_ESCAPE:
			_return_to_sector_9()


func touch_escape_exits() -> bool:
	return not _transitioning


func _try_help_friend() -> void:
	if not GameState.try_spend_total_coins(100):
		AudioManager.play_sfx("shop_denied", -3.0, 0.04)
		status_label.text = Loc.t("secret_no_coins")
		return

	_helped = true
	_transitioning = true
	AudioManager.play_sfx("code_ok", -2.0, 0.02)
	prompt_label.visible = false
	GameState.mark_secret_friend_helped()
	_update_coins_ui()
	_spawn_festive_sparkles(friend_npc.global_position)
	friend_npc.visible = false
	status_label.text = Loc.t("secret_helped")

	await get_tree().create_timer(0.85).timeout
	_return_to_sector_9()


func _spawn_festive_sparkles(pos: Vector2) -> void:
	var burst := CPUParticles2D.new()
	burst.global_position = pos + Vector2(0.0, -8.0)
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 24
	burst.lifetime = 0.65
	burst.explosiveness = 0.9
	burst.spread = 180.0
	burst.initial_velocity_min = 30.0
	burst.initial_velocity_max = 95.0
	burst.gravity = Vector2(0.0, 60.0)
	burst.color = Color(1.0, 0.9, 0.35, 1.0)
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.0
	add_child(burst)


func _on_return_entered(body: Node2D) -> void:
	if not _transitioning and body == player:
		_return_to_sector_9()


func _return_to_sector_9() -> void:
	_transitioning = true
	GameState.go_to_level(9)

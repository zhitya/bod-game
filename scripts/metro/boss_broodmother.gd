extends CharacterBody2D

## Biome 3 boss: Broodmother. Armored carapace (0.40x) vs abdomen weakspot (1.0x).
## Spits web volleys, drops ceiling silk, and summons dump insects with a hard cap.
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal died(boss: Node2D)
signal projectile_fired(proj: Node2D)
signal minion_spawn_requested(pos: Vector2)
signal boss_warning(text: String)

enum BossState { IDLE, TELEGRAPH, SPIT, RECOVER, DEAD }

@export var max_hp: int = 280
@export var coin_reward: int = 550
@export var contact_damage: int = 1
@export var web_damage: int = 1
@export var armor_damage_mult: float = 0.40

const WEB_SCENE: PackedScene = preload("res://scenes/metro/spider_web_shot.tscn")

@onready var sprite: Sprite2D = $Sprite2D
@onready var armor_box: Area2D = $ArmorHurtbox
@onready var weak_box: Area2D = $AbdomenHurtbox
@onready var contact_hitbox: Area2D = $ContactHitbox

var boss_name: String = "BROODMOTHER"
var scaled_max_hp: float = 280.0
var hp: float = 280.0
var state: BossState = BossState.IDLE
var facing: float = -1.0
var attack_timer: float = 1.6
var telegraph_timer: float = 0.0
var recover_timer: float = 0.0
var minion_timer: float = 7.0
var hit_flash_timer: float = 0.0
var anim_timer: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	scaled_max_hp = float(max_hp) * GameState.get_enemy_hp_mult()
	hp = scaled_max_hp
	boss_name = Loc.t("boss3_name")
	Loc.language_changed.connect(_on_language_changed)
	armor_box.set_meta("damage_multiplier", armor_damage_mult)
	armor_box.set_meta("is_armor", true)
	weak_box.set_meta("damage_multiplier", 1.0)
	weak_box.set_meta("is_armor", false)
	contact_hitbox.set_meta("contact_damage", contact_damage)
	GameState.apply_sguvno_if_active(sprite, Vector2(1.6, 1.6))
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	boss_name = Loc.t("boss3_name")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	take_zone_damage(amount, source_position, 1.0, false)


func take_zone_damage(amount: int, _source_position: Vector2, mult: float, _is_armor: bool) -> void:
	if state == BossState.DEAD or amount <= 0:
		return
	var eff: float = float(amount) * mult * GameState.get_player_shot_damage_mult()
	hp = max(0.0, hp - eff)
	hit_flash_timer = 0.08
	sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if state == BossState.DEAD:
		return
	var dt: float = delta * GameState.enemy_time_scale
	if hit_flash_timer > 0.0:
		hit_flash_timer -= dt
		if hit_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player != null:
		facing = sign(_player.global_position.x - global_position.x)
		if facing == 0.0:
			facing = -1.0
		sprite.flip_h = facing < 0.0
		_update_facing_zones()

	var phase: int = 1
	var ratio: float = hp / max(1.0, scaled_max_hp)
	if ratio < 0.30:
		phase = 3
	elif ratio < 0.65:
		phase = 2

	minion_timer -= dt
	if minion_timer <= 0.0 and phase >= 2:
		minion_timer = 6.5 if phase == 2 else 5.0
		minion_spawn_requested.emit(global_position + Vector2(-40.0 * facing, 0.0))

	match state:
		BossState.IDLE:
			attack_timer -= dt
			if attack_timer <= 0.0:
				state = BossState.TELEGRAPH
				telegraph_timer = 0.70
				boss_warning.emit(Loc.t("boss3_warn_web"))
		BossState.TELEGRAPH:
			telegraph_timer -= dt
			if telegraph_timer <= 0.0:
				_spit_webs(phase)
				state = BossState.RECOVER
				recover_timer = 1.7 if phase == 1 else 1.5
		BossState.RECOVER:
			recover_timer -= dt
			if recover_timer <= 0.0:
				state = BossState.IDLE
				attack_timer = 1.3 if phase < 3 else 0.95

	anim_timer += dt
	if anim_timer >= 0.16:
		anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % (2 if GameState.sguvno_mode else 3)


func _update_facing_zones() -> void:
	armor_box.position.x = 14.0 * facing
	weak_box.position.x = -16.0 * facing


func _spit_webs(phase: int) -> void:
	if _player == null:
		return
	var base: Vector2 = (_player.global_position + Vector2(0.0, -7.0) - global_position).normalized()
	var count: int = 2 if phase == 1 else (3 if phase == 2 else 4)
	for i in range(count):
		var spread: float = (float(i) - float(count - 1) * 0.5) * 0.18
		var shot := WEB_SCENE.instantiate()
		shot.global_position = global_position + Vector2(18.0 * facing, -10.0)
		if shot.has_method("setup"):
			shot.setup(base.rotated(spread), 145.0 + float(phase) * 8.0, float(web_damage))
		projectile_fired.emit(shot)
	AudioManager.play_sfx("spider_web", -3.0, 0.06, 70, true)


func _die() -> void:
	state = BossState.DEAD
	sprite.frame = 3 if not GameState.sguvno_mode else sprite.frame
	died.emit(self)
	AudioManager.play_sfx("insect_die", -2.0, 0.05)
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(self):
		queue_free()

class_name BossCaretaker
extends CharacterBody2D

## Head Caretaker, boss of Sector 40. LabArena runs the fight and calls raise_shield() / drop_shield().
## Forms 1-2: a quick man in a coat. The shield fed by three capsules swallows every bullet until their power is cut.
## Form 3: he takes the full dose and turns into the animal he promised to everyone. No shield, only claws and leaps.
## The HP pool is flat: difficulty never inflates it. Each form ends exactly at its own third of the bar.

signal died(enemy: Node2D)
signal projectile_fired(projectile: Node2D)
signal boss_health_changed(current_hp: float, max_hp: float, boss_name: String)
signal boss_warning(text: String)
signal phase_ended(next_phase: int)
signal provoked
signal defeated

enum State { TALK, WALK, DASH_TELL, DASH, THROW_TELL, THROW, CLAW_TELL, CLAW, LEAP_TELL, LEAP, SLAM, TIRED, CHANGE, DOWN }

const MAX_HP: float = 420.0
const GRAVITY: float = 680.0
const HUMAN_FRAMES: int = 14
const MUTANT_FRAMES: int = 13
const DASH_SPEED: float = 340.0

var festive_hat_offset: Vector2 = Vector2(2.0, -52.0)
var festive_hat_scale: Vector2 = Vector2(1.3, 1.3)
var coin_reward: int = 700
var boss_name: String = ""
var scaled_max_hp: float = MAX_HP
var hp: float = MAX_HP
var phase: int = 1
var state: State = State.TALK
var shielded: bool = false
var facing: float = -1.0
var left_x: float = 40.0
var right_x: float = 760.0
var _t: float = 0.0
var _anim: float = 0.0
var _flash: float = 0.0
var _combo: int = 0
var _shots: int = 0
var _hit_done: bool = false
var _player: Node2D = null
var _human: Sprite2D = null
var _mutant: Sprite2D = null
var _body: CollisionShape2D = null
var _touch: Area2D = null
var _touch_shape: CollisionShape2D = null
var _aura: Line2D = null


func _ready() -> void:
	boss_name = Loc.t("voice_keeper")
	Loc.language_changed.connect(_on_language_changed)
	collision_layer = 4
	collision_mask = 1
	z_index = 1
	_human = LabKit.strip(self, "boss_caretaker", HUMAN_FRAMES, 0, Vector2(0.0, -28.0))
	_mutant = LabKit.strip(self, "boss_mutant", MUTANT_FRAMES, 0, Vector2(0.0, -44.0))
	_mutant.visible = false
	_body = CollisionShape2D.new()
	add_child(_body)
	_touch = Area2D.new()
	_touch.collision_layer = 0
	_touch.collision_mask = 2
	_touch.set_meta("contact_damage", 1)
	_touch_shape = CollisionShape2D.new()
	_touch.add_child(_touch_shape)
	add_child(_touch)
	_resize(Vector2(18.0, 44.0))
	_aura = Line2D.new()
	_aura.width = 2.0
	_aura.closed = true
	_aura.default_color = Color(0.82, 0.5, 1.0, 0.85)
	_aura.visible = false
	add_child(_aura)


func _exit_tree() -> void:
	Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	boss_name = Loc.t("voice_keeper")
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)


func _resize(size: Vector2) -> void:
	var r := RectangleShape2D.new()
	r.size = size
	_body.shape = r
	_body.position.y = -size.y * 0.5
	var q := RectangleShape2D.new()
	q.size = size - Vector2(4.0, 6.0)
	_touch_shape.shape = q
	_touch_shape.position.y = -size.y * 0.5


#region damage
func raise_shield() -> void:
	shielded = true


func drop_shield() -> void:
	if not shielded:
		return
	shielded = false
	AudioManager.play_sfx("web_cut", 0.0, 0.03)
	PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -24.0), Color(0.82, 0.5, 1.0), 40)
	_enter(State.TIRED, 2.6)


## Companions hold their fire while he speaks.
func is_talking() -> bool:
	return state == State.TALK


func start_fight() -> void:
	if state == State.TALK:
		_enter(State.WALK, 0.8)


func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if amount <= 0 or state in [State.DOWN, State.CHANGE]:
		return
	if state == State.TALK:
		# A bullet is an answer too.
		provoked.emit()
		return
	if shielded:
		AudioManager.play_sfx("hit_armor_ricochet", -8.0, 0.1, 60)
		_aura.width = 5.0
		return
	hp = maxf(_floor_hp(), hp - float(amount) * (1.0 if amount >= 999 else GameState.get_player_shot_damage_mult()))
	_flash = 0.07
	_look().modulate = Color(2.2, 2.0, 2.2)
	boss_health_changed.emit(hp, scaled_max_hp, boss_name)
	if hp > _floor_hp():
		return
	velocity = Vector2.ZERO
	if phase < 3:
		phase += 1
		_enter(State.CHANGE, 2.2)
		AudioManager.play_sfx("boss2_warn", -3.0, 0.02)
		phase_ended.emit(phase)
	else:
		_enter(State.DOWN, 0.0)
		_mutant.visible = false
		_human.visible = true
		_human.modulate = Color.WHITE
		_human.frame = 12
		PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -30.0), Color(0.82, 0.5, 1.0), 60)
		AudioManager.play_sfx("boss1_death", -4.0, 0.03)
		set_deferred("collision_layer", 0)
		defeated.emit()


func _floor_hp() -> float:
	return MAX_HP * float(3 - phase) / 3.0


## The arena calls this when his last words are over.
func finish_story() -> void:
	died.emit(self)
#endregion


func _look() -> Sprite2D:
	return _mutant if phase == 3 and _mutant.visible else _human


func _enter(s: State, time: float) -> void:
	state = s
	_t = time
	_hit_done = false


func _physics_process(delta: float) -> void:
	var dt: float = delta * GameState.enemy_time_scale
	_t -= dt
	_anim += dt
	if _flash > 0.0:
		_flash -= dt
		if _flash <= 0.0:
			_look().modulate = Color.WHITE
	_draw_aura(dt)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if state != State.LEAP:
		velocity.x = 0.0
	velocity.y += GRAVITY * dt
	if _player != null and not bool(_player.get("is_dead")):
		_act(_player.global_position - global_position)
		_touch_hero()
	var full: Vector2 = velocity
	velocity.x *= GameState.enemy_time_scale
	move_and_slide()
	if state == State.LEAP:
		velocity.x = full.x
	global_position.x = clampf(global_position.x, left_x, right_x)
	_human.flip_h = facing < 0.0
	_mutant.flip_h = facing < 0.0
	_mutant.position.x = 6.0 * facing


func _draw_aura(dt: float) -> void:
	_aura.visible = shielded
	if not shielded:
		return
	_aura.width = move_toward(_aura.width, 2.0, dt * 14.0)
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = TAU * i / 20.0
		var r: float = 1.0 + 0.05 * sin(_anim * 5.0 + i * 1.9)
		pts.append(Vector2(cos(a) * 24.0 * r, -24.0 + sin(a) * 34.0 * r))
	_aura.points = pts


func _touch_hero() -> void:
	if state in [State.TALK, State.TIRED, State.CHANGE, State.DOWN]:
		return
	if _touch.overlaps_body(_player):
		_player.call("take_damage", 1.5 if state == State.DASH else 1.0, global_position, false)


func _act(d: Vector2) -> void:
	var side: float = 1.0 if d.x >= 0.0 else -1.0
	match state:
		State.TALK:
			facing = side
			_human.frame = int(_anim * 1.6) % 2
		State.CHANGE:
			_change()
		State.TIRED:
			_look().frame = 12
			if _t <= 0.0:
				_enter(State.WALK, 0.5)
		State.WALK:
			facing = side
			if phase < 3:
				_walk_human(d)
			else:
				_walk_mutant(d)
		State.DASH_TELL:
			_human.frame = 6
			_human.position.x = sin(_t * 60.0)
			if _t <= 0.0:
				_human.position.x = 0.0
				_enter(State.DASH, 0.58)
				AudioManager.play_sfx("dash_whoosh", -2.0, 0.05)
		State.DASH:
			_human.frame = 7 + int(_anim * 12.0) % 2
			velocity.x = facing * DASH_SPEED
			if _t <= 0.0 or is_on_wall():
				# From the second form on he turns around for one more run.
				if phase == 2 and _shots == 0:
					_shots = 1
					facing = side
					_enter(State.DASH_TELL, 0.34)
				else:
					_enter(State.TIRED, 0.95)
		State.THROW_TELL:
			_human.frame = 9
			facing = side
			if _t <= 0.0:
				_enter(State.THROW, 0.35)
				_throw(d)
		State.THROW:
			_human.frame = 10
			if _t <= 0.0:
				_enter(State.WALK, 1.0)
		State.CLAW_TELL:
			_mutant.frame = 6
			if _t <= 0.0:
				_enter(State.CLAW, 0.26)
				AudioManager.play_sfx("boss1_slash", -2.0, 0.05)
		State.CLAW:
			_mutant.frame = 7
			velocity.x = facing * 150.0
			if not _hit_done and d.x * facing > -10.0 and d.x * facing < 66.0 and d.y > -46.0:
				_hit_done = true
				_player.call("take_damage", 1.5, global_position, false)
			if _t <= 0.0:
				_enter(State.TIRED, 0.55)
		State.LEAP_TELL:
			_mutant.frame = 8
			facing = side
			if _t <= 0.0:
				_enter(State.LEAP, 0.0)
				var air: float = 0.86
				velocity = Vector2(clampf(d.x / air, -330.0, 330.0), -0.5 * GRAVITY * air)
				AudioManager.play_sfx("boss1_roar", -6.0, 0.08)
		State.LEAP:
			_mutant.frame = 9
			if is_on_floor() and velocity.y >= 0.0 and _t < -0.2:
				_enter(State.SLAM, 0.22)
				_slam()
		State.SLAM:
			_mutant.frame = 10
			if _t <= 0.0:
				_enter(State.TIRED, 1.25)


func _walk_human(d: Vector2) -> void:
	var far: bool = absf(d.x) > 70.0
	_human.frame = 2 + int(_anim * 7.0) % 4 if far else int(_anim * 1.6) % 2
	if far:
		velocity.x = facing * (58.0 if phase == 1 else 78.0)
	if _t > 0.0:
		return
	_combo += 1
	if _combo % 2 == 1:
		_enter(State.THROW_TELL, 0.55)
		AudioManager.play_sfx("dialog_blip_ally", -8.0, 0.05)
	else:
		_shots = 0
		_enter(State.DASH_TELL, 0.62)
		AudioManager.play_sfx("boss2_warn", -9.0, 0.05)


func _walk_mutant(d: Vector2) -> void:
	_mutant.frame = 2 + int(_anim * 10.0) % 4
	velocity.x = facing * 112.0
	if _t > 0.0:
		return
	if absf(d.x) < 62.0 and d.y > -50.0:
		_enter(State.CLAW_TELL, 0.42)
		AudioManager.play_sfx("man1_lunge", -4.0, 0.05)
	elif absf(d.x) > 110.0 or d.y < -40.0:
		_enter(State.LEAP_TELL, 0.55)
		AudioManager.play_sfx("boss2_warn", -8.0, 0.05)


## Three syringes in the first form, five in the second. The gaps stay wide enough for one hero.
func _throw(d: Vector2) -> void:
	var from: Vector2 = global_position + Vector2(18.0 * facing, -32.0)
	var base: Vector2 = (d + Vector2(0.0, -7.0) - (from - global_position)).normalized()
	var n: int = 3 if phase == 1 else 5
	for i in n:
		var m := LabMissile.new()
		m.launch("prop_syringe", 1, from, base.rotated(deg_to_rad(15.0 * (i - (n - 1) * 0.5))) * 205.0)
		projectile_fired.emit(m)
	AudioManager.play_sfx("man2_bat_swing", -4.0, 0.05)


func _slam() -> void:
	velocity = Vector2.ZERO
	AudioManager.play_sfx("boss2_grenade_boom", -4.0, 0.05)
	for dir: float in [-1.0, 1.0]:
		var w := LabShock.new()
		w.dir = dir
		w.position = global_position + Vector2(26.0 * dir, 0.0)
		projectile_fired.emit(w)


func _change() -> void:
	if phase == 2:
		_human.frame = 11
	else:
		_human.frame = 13 if _t > 1.2 else 12
		if _t < 0.8 and not _mutant.visible:
			_human.visible = false
			_mutant.visible = true
			_mutant.frame = 11
			# The seasonal hat was cut for a human head.
			var hat := get_node_or_null("FestiveHat") as Node2D
			if hat != null:
				hat.visible = false
			_resize(Vector2(34.0, 58.0))
			AudioManager.play_sfx("hell_lord_roar", -2.0, 0.03)
			PuzzlePiece.burst(get_parent(), global_position + Vector2(0.0, -30.0), Color(0.82, 0.5, 1.0), 60)
	if _t <= 0.0:
		_enter(State.WALK, 0.6)

class_name LabArena
extends Node2D

## Runs the fight of Sector 40: the Caretaker's offer, the capsules that feed his shield, the beams and the last words.
## Capsule rule from Sector 32: cut the power and the sleeper lives; break the glass and a specimen joins the fight.

const INTRO: Array = ["vox40_hello", "vox40_offer", "vox40_choice"]
const OUTRO: Array = ["vox40_end1", "vox40_end2", "vox40_end3"]
## After the offer he waits this long. A shot is an answer, silence is one too.
const SILENCE_SEC: float = 4.0

enum State { QUIET, OFFER, SILENCE, FIGHT, FALLEN, LAST_WORDS, OVER }

var sector: LabSector = null
var data: Dictionary = {}
var boss: BossCaretaker = null
var capsules: LabCapsules = null
var saved: int = 0
var _beams: Array[LabLaser] = []
var _state: State = State.QUIET
var _first: bool = false
var _silence: float = SILENCE_SEC
var _answering: bool = false


func setup(p_sector: LabSector, p_data: Dictionary) -> void:
	sector = p_sector
	data = p_data
	boss = BossCaretaker.new()
	boss.position = data["boss"]
	sector.level.call("register_spawned_enemy", boss)
	# The bar belongs to the fight, not to the talk.
	sector.level.get("hud").call("hide_boss_bar")
	boss.provoked.connect(_on_provoked)
	# The glass between them stops most bullets, so the shot itself counts and not the hit.
	sector.level.get("player").connect("shot_fired", func(_bullet: Node2D) -> void: _on_provoked())
	boss.phase_ended.connect(_on_phase_ended)
	boss.defeated.connect(_on_defeated)
	_arm()
	_first = StoryBeat.first_time("offer", sector.level.get("level_index"))
	if _first:
		AudioManager.stop_music(0.8)


func _physics_process(delta: float) -> void:
	match _state:
		State.QUIET:
			var hero := sector.level.get("player") as CharacterBody2D
			var x: float = hero.global_position.x
			if x > data["talk_x"] and (hero.is_on_floor() or x > float(data["talk_x"]) + 110.0):
				_meet()
		State.SILENCE:
			if not _answering:
				# A trigger held since before the talk is not an answer, and neither are its bullets.
				if Input.is_action_pressed("shoot") or TouchControls.fire_held:
					_clear_shots()
				else:
					_answering = true
			_silence -= delta
			if _silence <= 0.0:
				_start()
		State.LAST_WORDS:
			if not sector.intercom.is_talking():
				_state = State.OVER
				boss.finish_story()


## The offer is made once. After a retry the fight starts straight away.
func _meet() -> void:
	if _state != State.QUIET:
		return
	var beat: StoryBeat = null
	if _first:
		beat = StoryBeat.open(sector.level, {"alive": [boss, sector.zones], "clear_shots": true})
	if beat == null:
		_start()
		return
	_state = State.OFFER
	_lower_hero(beat)
	# Hero, heart and Caretaker fit into one frame.
	await beat.look(Vector2(375.0, 180.0), 0.7)
	for key: String in INTRO:
		await beat.say("voice_keeper", key)
	if not is_inside_tree() or not is_instance_valid(beat):
		return
	var skipped: bool = beat.skipped
	await beat.close()
	if not is_inside_tree():
		return
	if skipped:
		_start()
	else:
		_state = State.SILENCE


## He may have been caught in the air, and nobody listens in mid-jump.
func _lower_hero(beat: StoryBeat) -> void:
	var hero := sector.level.get("player") as CharacterBody2D
	var from: Vector2 = hero.global_position
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 320.0), 1, [hero.get_rid()])
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	hero.velocity = Vector2.ZERO
	(hero.get_node("Sprite2D") as Sprite2D).frame = 0
	if hit.is_empty():
		return
	var to := Vector2(from.x, hit["position"].y)
	beat.glide(0.25, func(k: float) -> void: hero.global_position = from.lerp(to, k * k))


## A shot opens the talk. After the talk it is the answer.
func _on_provoked() -> void:
	if _state == State.QUIET:
		# Comes from inside a physics step.
		_meet.call_deferred()
	elif _state == State.SILENCE and _answering:
		sector.intercom.say("voice_keeper", "vox40_provoked")
		_start()


func _clear_shots() -> void:
	for p in sector.level.get_node("Projectiles").get_children():
		p.queue_free()


func _start() -> void:
	_state = State.FIGHT
	boss.start_fight()
	if sector.zones != null:
		sector.zones.hide_title()
	var hud: Node = sector.level.get("hud")
	hud.call("set_arena_layout", true)
	boss.boss_health_changed.emit(boss.hp, boss.scaled_max_hp, boss.boss_name)
	AudioManager.play_music("bgm_boss4_caretaker")
	boss.boss_warning.emit(Loc.t("lab_boss_shield"))


## Fresh capsules for every shield. Deferred deaths of old ones never open the new shield.
func _arm() -> void:
	if capsules != null:
		capsules.queue_free()
	capsules = LabCapsules.new()
	capsules.style = 3
	capsules.z_index = -1
	add_child(capsules)
	capsules.setup(data["capsules"])
	capsules.broken.connect(func(at: Vector2) -> void: sector.spawn("specimen", at + Vector2(0.0, -10.0), true).add_to_group("arena_foes"), CONNECT_DEFERRED)
	var mine := capsules
	capsules.solved.connect(func() -> void:
		saved += mine.spared
		boss.drop_shield()
		if mine.spared == 3:
			sector.drop_loot("heart", data["loot"]))
	boss.raise_shield()


func _on_phase_ended(next: int) -> void:
	if next == 2:
		sector.intercom.say("voice_keeper", "vox40_second")
		_arm.call_deferred()
		boss.boss_warning.emit(Loc.t("lab_boss_shield"))
		for l: Array in data["beams"]:
			var beam := LabLaser.new()
			add_child(beam)
			beam.position = Vector2(l[0], LabSector.FLOOR_Y)
			beam.setup(LabSector.CEILING_Y, 1.0, 2.6, l[1])
			_beams.append(beam)
	else:
		sector.intercom.say("voice_keeper", "vox40_third")
		boss.boss_warning.emit(Loc.t("lab_boss_mutant"))
		for b in _beams:
			b.shut_down()


## The room goes quiet before he speaks; the win screen comes after his last word.
## finish_story() has to be reached on every path, or the sector never ends.
func _on_defeated() -> void:
	_state = State.FALLEN
	for e in get_tree().get_nodes_in_group("arena_foes"):
		if is_instance_valid(e):
			e.call_deferred("take_damage", 9999)
	_clear_shots()
	sector.level.get("hud").call("hide_boss_bar")
	sector.intercom.hush()
	var lines: Array = OUTRO + ["vox40_saved" if saved == 6 else "vox40_broken"]
	await get_tree().create_timer(1.0, false).timeout
	if not is_inside_tree():
		return
	var beat := StoryBeat.open(sector.level, {"alive": [boss, sector.zones], "clear_shots": true})
	if beat == null:
		_state = State.LAST_WORDS
		for key: String in lines:
			sector.intercom.say("voice_keeper", key)
		return
	_lower_hero(beat)
	var hero := sector.level.get("player") as Node2D
	await beat.look(Vector2((hero.global_position.x + boss.global_position.x) * 0.5, 180.0), 0.6)
	for key: String in lines:
		await beat.say("voice_keeper", key)
	if not is_inside_tree() or not is_instance_valid(beat):
		return
	await beat.close()
	if is_inside_tree():
		_state = State.OVER
		boss.finish_story()

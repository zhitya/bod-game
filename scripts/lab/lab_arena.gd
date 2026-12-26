class_name LabArena
extends Node2D

## Runs the fight of Sector 40: the Caretaker's offer, the capsules that feed his shield, the beams and the last words.
## Capsule rule from Sector 32: cut the power and the sleeper lives; break the glass and a specimen joins the fight.

const INTRO: Array = ["vox40_hello", "vox40_offer", "vox40_choice"]
const OUTRO: Array = ["vox40_end1", "vox40_end2", "vox40_end3"]

var sector: LabSector = null
var data: Dictionary = {}
var boss: BossCaretaker = null
var capsules: LabCapsules = null
var saved: int = 0
var _beams: Array[LabLaser] = []
var _state: int = 0


func setup(p_sector: LabSector, p_data: Dictionary) -> void:
	sector = p_sector
	data = p_data
	boss = BossCaretaker.new()
	boss.position = data["boss"]
	sector.level.call("register_spawned_enemy", boss)
	boss.provoked.connect(_on_provoked)
	boss.phase_ended.connect(_on_phase_ended)
	boss.defeated.connect(_on_defeated)
	_arm()


func _physics_process(_delta: float) -> void:
	if _state == 0 and sector.level.get("player").global_position.x > data["talk_x"]:
		_state = 1
		for key: String in INTRO:
			sector.intercom.say("voice_keeper", key)
	elif _state == 1 and not sector.intercom.is_talking():
		_start()
	elif _state == 3 and not sector.intercom.is_talking():
		_state = 4
		boss.finish_story()


func _on_provoked() -> void:
	if _state > 1:
		return
	sector.intercom.hush()
	sector.intercom.say("voice_keeper", "vox40_provoked")
	_start()


func _start() -> void:
	_state = 2
	boss.start_fight()
	var hud: Node = sector.level.get("hud")
	(hud.get("boss_bar_container") as Control).position.y = 322.0
	(hud.get("controls_hint") as Control).visible = false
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
func _on_defeated() -> void:
	_state = 3
	for e in get_tree().get_nodes_in_group("arena_foes"):
		if is_instance_valid(e):
			e.call_deferred("take_damage", 9999)
	for p in sector.level.get_node("Projectiles").get_children():
		p.queue_free()
	sector.level.get("hud").call("hide_boss_bar")
	sector.intercom.hush()
	for key: String in OUTRO:
		sector.intercom.say("voice_keeper", key)
	sector.intercom.say("voice_keeper", "vox40_saved" if saved == 6 else "vox40_broken")

class_name LevelOpening
extends RefCounted

## First seconds of a sector on the first visit: the boss makes an entrance, other sectors show their name.
## A retry or a replay starts at once.

## level: [height the boss comes from, or 0; x he comes from, or 0; seconds; frames while moving; sound]
const ENTRANCES: Dictionary = {
	10: [-60.0, 0.0, 0.75, [0, 1, 2], "boss1_roar"],
	20: [0.0, 900.0, 0.95, [0, 1], "boss2_minigun_spinup"],
	30: [40.0, 0.0, 0.60, [8], "boss1_roar"],
}
const TITLE_SEC: float = 1.0


static func play(level: Node2D) -> void:
	var n: int = level.get("level_index")
	if not str(level.get("secret_stage_id")).is_empty() or n == 40:
		return
	# Sectors 31-39 name their rooms on screen, a second title would cover the first.
	if not ENTRANCES.has(n) and n > 30:
		return
	if not StoryBeat.first_time("open%d" % n, n):
		return
	var parts: PackedStringArray = Loc.get_sector_title(n, str(level.get("level_title"))).split(" — ", true, 1)
	var big: String = parts[parts.size() - 1]
	if ENTRANCES.has(n):
		_boss_entrance(level, ENTRANCES[n], parts[0], big)
	else:
		_title(level, parts[0], big)


## The fight goes on under the title. It lies below the HUD, so the reticle and the pause menu stay on top.
static func _title(level: Node2D, small: String, big: String) -> void:
	var band := StoryBeat.name_band(small, big, 122.0)
	var hud: Node = level.get("hud")
	hud.add_child(band)
	hud.move_child(band, 0)
	band.modulate.a = 0.0
	var tw := band.create_tween()
	tw.tween_property(band, "modulate:a", 1.0, 0.2)
	tw.tween_interval(TITLE_SEC)
	tw.tween_property(band, "modulate:a", 0.0, 0.25)
	tw.tween_callback(band.queue_free)


## The boss is paused all the time: only his picture travels, and he ends exactly where the scene put him.
static func _boss_entrance(level: Node2D, def: Array, small: String, big: String) -> void:
	var boss: Node2D = null
	for e in level.get("enemies_container").get_children():
		if e.has_signal("boss_health_changed"):
			boss = e
	var beat := StoryBeat.open(level, {"black": true, "any_key": true})
	if boss == null or beat == null:
		return
	var home: Vector2 = boss.global_position
	var from := Vector2(home.x if def[1] == 0.0 else def[1], home.y if def[0] == 0.0 else def[0])
	var sprite := boss.get_node("Sprite2D") as Sprite2D
	var frame: int = sprite.frame
	var frames: Array = def[3] if not GameState.sguvno_mode else [frame]
	boss.global_position = from
	beat.uncover(0.3)
	await beat.look(home, 0.5)
	await beat.glide(def[2], func(k: float) -> void:
		boss.global_position = from.lerp(home, k * k if def[1] == 0.0 else 1.0 - (1.0 - k) * (1.0 - k))
		sprite.frame = frames[int(k * 9.0) % frames.size()])
	if not is_instance_valid(beat) or not beat.is_inside_tree():
		return
	boss.global_position = home
	sprite.frame = frame
	if not beat.skipped:
		AudioManager.play_sfx(def[4], -2.0, 0.02)
		beat.shake(0.3)
	await beat.card(small, big, 1.15)
	if is_instance_valid(beat) and beat.is_inside_tree():
		await beat.close()

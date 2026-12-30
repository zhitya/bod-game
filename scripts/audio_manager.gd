extends Node

## Global Audio Engine for B.O.D. (Bads Own Dimension).
## Manages 4 audio buses (Master+Limiter, Music+LowPassFilter, SFX, Ambience),
## a 16-channel SFX pool with anti-spam cooldowns & pitch jitter, seamless 2-deck music crossfading,
## continuous Jetpack loop, Bullet-Time & Pause audio filters, and persistent volume levels.

const SFX_POOL_SIZE: int = 16
const SFX_BASE_PATH: String = "res://assets/audio/sfx/"
const MUSIC_BASE_PATH: String = "res://assets/audio/music/"
const FALLBACK_TRACK: String = "bgm_biome3_metro"
const AMB_BASE_PATH: String = "res://assets/audio/ambience/"
const MUSIC_DECK_DB: float = -5.0
## Evens out the measured loudness of the files (LUFS), so the secret rooms do not jump out after the shop.
const MUSIC_TRIM_DB: Dictionary = {
	"bgm_halloween": -5.5,
	"bgm_boss_goblin": -5.5,
	"bgm_boss_horseman": -4.0,
	"bgm_boss_hell_lord": -3.0,
	"bgm_hell": -2.5,
	"bgm_menu_base": 2.0,
	"bgm_menu_newyear": 1.0,
	"bgm_biome1_nature": 1.0,
	"bgm_biome2_city": 1.0,
}

var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _stream_cache: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _missing_sfx: Dictionary = {}

var _music_a: AudioStreamPlayer = null
var _music_b: AudioStreamPlayer = null
var _music_active_is_a: bool = true
var _current_music_id: String = ""
var _base_music_pitch: float = 1.0
var _music_tween: Tween = null

var _ambience_player: AudioStreamPlayer = null
var _current_amb_id: String = ""

var _jetpack_player: AudioStreamPlayer = null
var _coin_streak: int = 0
var _last_coin_ms: int = 0

var _music_lpf_idx: int = -1
var _bullet_time_on: bool = false
var _pause_on: bool = false

var vol_master: float = 0.85
var vol_music: float = 0.65
var vol_sfx: float = 0.85
var vol_ambience: float = 0.60


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_buses()
	_setup_players()
	apply_saved_volumes()


func _exit_tree() -> void:
	if _music_tween != null and _music_tween.is_running():
		_music_tween.kill()
	_stream_cache.clear()


func _setup_audio_buses() -> void:
	# Ensure Master has a Limiter so 50 minigun rounds never clip!
	var master_idx: int = AudioServer.get_bus_index("Master")
	var has_limiter: bool = false
	for i in range(AudioServer.get_bus_effect_count(master_idx)):
		if AudioServer.get_bus_effect(master_idx, i) is AudioEffectLimiter:
			has_limiter = true
			break
	if not has_limiter:
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -1.0
		AudioServer.add_bus_effect(master_idx, lim)

	# Create Music, SFX, Ambience buses if missing
	for bus_name in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

	# Add dynamic LowPassFilter on Music bus (disabled by default; toggled in Bullet-Time & Pause!)
	var music_idx: int = AudioServer.get_bus_index("Music")
	var lpf := AudioEffectLowPassFilter.new()
	lpf.cutoff_hz = 1100.0
	AudioServer.add_bus_effect(music_idx, lpf)
	_music_lpf_idx = AudioServer.get_bus_effect_count(music_idx) - 1
	AudioServer.set_bus_effect_enabled(music_idx, _music_lpf_idx, false)


func _setup_players() -> void:
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_sfx_pool.append(p)

	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicA"
	_music_a.bus = "Music"
	_music_a.volume_db = -80.0
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicB"
	_music_b.bus = "Music"
	_music_b.volume_db = -80.0
	add_child(_music_b)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = "Ambience"
	_ambience_player.volume_db = -14.0
	add_child(_ambience_player)

	_jetpack_player = AudioStreamPlayer.new()
	_jetpack_player.name = "JetpackLoop"
	_jetpack_player.bus = "SFX"
	_jetpack_player.volume_db = -7.0
	add_child(_jetpack_player)


func apply_saved_volumes() -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		vol_master = clampf(float(gs.get("vol_master")), 0.0, 1.0)
		vol_music = clampf(float(gs.get("vol_music")), 0.0, 1.0)
		vol_sfx = clampf(float(gs.get("vol_sfx")), 0.0, 1.0)
		vol_ambience = clampf(float(gs.get("vol_ambience")), 0.0, 1.0)
	_apply_bus_linear("Master", vol_master)
	_apply_bus_linear("Music", vol_music)
	_apply_bus_linear("SFX", vol_sfx)
	_apply_bus_linear("Ambience", vol_ambience)


func set_volume(bus_name: String, linear_val: float, save_now: bool = false) -> void:
	var v: float = clampf(linear_val, 0.0, 1.0)
	match bus_name:
		"Master": vol_master = v
		"Music": vol_music = v
		"SFX": vol_sfx = v
		"Ambience": vol_ambience = v
	_apply_bus_linear(bus_name, v)
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		match bus_name:
			"Master": gs.set("vol_master", v)
			"Music": gs.set("vol_music", v)
			"SFX": gs.set("vol_sfx", v)
			"Ambience": gs.set("vol_ambience", v)
		if save_now:
			gs.call("save_progress")


func get_volume(bus_name: String) -> float:
	match bus_name:
		"Master": return vol_master
		"Music": return vol_music
		"SFX": return vol_sfx
		"Ambience": return vol_ambience
	return 1.0


func _apply_bus_linear(bus_name: String, linear_val: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if linear_val <= 0.005:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(linear_val))


func _load_stream(full_path: String) -> AudioStream:
	if _stream_cache.has(full_path):
		return _stream_cache[full_path] as AudioStream
	if not ResourceLoader.exists(full_path):
		return null
	var st: AudioStream = load(full_path) as AudioStream
	if st != null:
		_stream_cache[full_path] = st
	return st


## Force seamless forward looping for music, ambience, and the jetpack hum.
## Done in code so a track keeps looping whatever its .import loop setting says.
func _load_looping_stream(full_path: String) -> AudioStream:
	var st: AudioStream = _load_stream(full_path)
	if st is AudioStreamWAV:
		var wav := st as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	return st


func play_sfx(sfx_id: String, volume_db: float = -3.0, pitch_jitter: float = 0.07, min_interval_ms: int = 38, enemy_scaled: bool = false) -> void:
	if sfx_id.is_empty():
		return
	var now_ms: int = Time.get_ticks_msec()
	if min_interval_ms > 0 and _last_played_ms.has(sfx_id):
		if now_ms - int(_last_played_ms[sfx_id]) < min_interval_ms:
			return
	var stream: AudioStream = _load_stream(SFX_BASE_PATH + sfx_id + ".wav")
	if stream == null:
		# Say it once per id: a silent hole in a warning sound is hard to notice.
		if not _missing_sfx.has(sfx_id):
			_missing_sfx[sfx_id] = true
			push_warning("Sound is missing: %s" % sfx_id)
		return
	_last_played_ms[sfx_id] = now_ms

	var p: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	p.stream = stream
	p.volume_db = volume_db
	var pitch: float = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	if enemy_scaled and _bullet_time_on:
		pitch *= 0.68
	p.pitch_scale = max(0.35, pitch)
	p.play()


func play_coin_pickup() -> void:
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_coin_ms < 750:
		_coin_streak = min(_coin_streak + 1, 10)
	else:
		_coin_streak = 0
	_last_coin_ms = now_ms
	var stream: AudioStream = _load_stream(SFX_BASE_PATH + "coin_pickup.wav")
	if stream == null:
		return
	var p: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	p.stream = stream
	p.volume_db = -4.0
	p.pitch_scale = 1.0 + float(_coin_streak) * 0.04
	p.play()


func set_jetpack_active(active: bool, is_mk2: bool = false) -> void:
	if not active:
		if _jetpack_player.playing:
			_jetpack_player.stop()
		return
	if _jetpack_player.stream == null:
		_jetpack_player.stream = _load_looping_stream(SFX_BASE_PATH + "jetpack_loop.wav")
	_jetpack_player.pitch_scale = 0.88 if is_mk2 else 1.05
	if _jetpack_player.stream != null and not _jetpack_player.playing:
		_jetpack_player.play()


func play_music(track_id: String, pitch: float = 1.0, fade_sec: float = 0.85) -> void:
	if track_id == _current_music_id and (_music_a.playing or _music_b.playing):
		_base_music_pitch = pitch
		_update_music_fx()
		return
	var stream: AudioStream = _load_looping_stream(MUSIC_BASE_PATH + track_id + ".wav")
	if stream == null:
		# Allow optional user-supplied .ogg override!
		stream = _load_looping_stream(MUSIC_BASE_PATH + track_id + ".ogg")
	if stream == null:
		# A track that has not been imported yet must not leave a level silent.
		push_warning("Music track is missing: %s" % track_id)
		stream = _load_looping_stream(MUSIC_BASE_PATH + FALLBACK_TRACK + ".wav")
	if stream == null:
		return
	_current_music_id = track_id
	_base_music_pitch = pitch

	var incoming: AudioStreamPlayer = _music_b if _music_active_is_a else _music_a
	var outgoing: AudioStreamPlayer = _music_a if _music_active_is_a else _music_b
	_music_active_is_a = not _music_active_is_a

	incoming.stream = stream
	incoming.pitch_scale = pitch * (0.78 if _bullet_time_on else 1.0)
	incoming.volume_db = -36.0
	incoming.play()

	if _music_tween != null and _music_tween.is_running():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", MUSIC_DECK_DB + float(MUSIC_TRIM_DB.get(track_id, 0.0)), fade_sec)
	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", -42.0, fade_sec)
		_music_tween.chain().tween_callback(outgoing.stop)
	_update_music_fx()


func stop_music(fade_sec: float = 0.5) -> void:
	_current_music_id = ""
	if _music_tween != null and _music_tween.is_running():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	if _music_a.playing:
		_music_tween.tween_property(_music_a, "volume_db", -45.0, fade_sec)
	if _music_b.playing:
		_music_tween.tween_property(_music_b, "volume_db", -45.0, fade_sec)
	_music_tween.chain().tween_callback(func() -> void:
		_music_a.stop()
		_music_b.stop()
	)


func play_ambience(amb_id: String) -> void:
	if amb_id.is_empty():
		_current_amb_id = ""
		_ambience_player.stop()
		return
	if amb_id == _current_amb_id and _ambience_player.playing:
		return
	var stream: AudioStream = _load_looping_stream(AMB_BASE_PATH + amb_id + ".wav")
	if stream == null:
		return
	_current_amb_id = amb_id
	_ambience_player.stream = stream
	_ambience_player.volume_db = -14.0
	_ambience_player.play()


func set_bullet_time_fx(active: bool) -> void:
	if _bullet_time_on == active:
		return
	_bullet_time_on = active
	play_sfx("slowmo_enter" if active else "slowmo_exit", -2.0, 0.02, 100)
	_update_music_fx()


func set_pause_fx(paused: bool) -> void:
	_pause_on = paused
	if paused:
		set_jetpack_active(false)
	_update_music_fx()


func _update_music_fx() -> void:
	var music_idx: int = AudioServer.get_bus_index("Music")
	if music_idx != -1 and _music_lpf_idx >= 0:
		AudioServer.set_bus_effect_enabled(music_idx, _music_lpf_idx, _bullet_time_on or _pause_on)
	var target_pitch: float = _base_music_pitch * (0.78 if _bullet_time_on else 1.0)
	if _music_a != null:
		_music_a.pitch_scale = target_pitch
	if _music_b != null:
		_music_b.pitch_scale = target_pitch

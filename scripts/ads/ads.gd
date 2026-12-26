extends Node

## Google AdMob (autoload `Ads`): one rewarded video, offered on the victory screen and never forced.
## Works only in the Android bundle that contains the AdMob plugin. Everywhere else (PC, Web, the APK
## from GitHub) `is_ready()` stays false and the game shows no trace of ads.
##
## Why there is no banner: the smallest one is 320x50 dp, half of this 640x360 screen in width. Google advises
## against banners on gameplay screens and beside buttons, and forbids covering content with them.
##
## Setup steps are in docs/ANDROID_RELEASE.md, "Phase A. Ads".

signal availability_changed
signal reward_earned
signal ad_closed

const PLUGIN_SCRIPT: String = "res://addons/AdmobPlugin/Admob.gd"
const PLUGIN_SINGLETON: String = "AdmobPlugin"
## Ad unit ID from the owner's AdMob account ("ca-app-pub-.../..."). It is not a secret.
## Empty = Google's test ads, which pay nothing. Keep it empty until the closed test is over.
const REWARDED_AD_UNIT_ID: String = ""

const MIN_REWARD: int = 10
const MAX_REWARD: int = 100
## Google drops a loaded ad after one hour.
const MAX_AD_AGE_SEC: float = 55.0 * 60.0
const RETRY_FIRST_SEC: float = 30.0
const RETRY_LAST_SEC: float = 600.0

var _admob: Node = null
var _initialized: bool = false
var _showing: bool = false
var _loaded_at: float = -1.0
var _retry_sec: float = RETRY_FIRST_SEC
var _muted_before: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton(PLUGIN_SINGLETON) and ResourceLoader.exists(PLUGIN_SCRIPT):
		_start()


func _start() -> void:
	_admob = load(PLUGIN_SCRIPT).new()
	if not REWARDED_AD_UNIT_ID.is_empty():
		_admob.set("android_real_rewarded_id", REWARDED_AD_UNIT_ID)
		_admob.set("is_real", true)
	_admob.connect("consent_info_updated", _on_consent_info)
	_admob.connect("consent_info_update_failed", func(_error: Variant) -> void: _initialize_if_allowed())
	_admob.connect("consent_form_loaded", func() -> void: _admob.call("show_consent_form"))
	_admob.connect("consent_form_failed_to_load", func(_error: Variant) -> void: _initialize_if_allowed())
	_admob.connect("consent_form_dismissed", func(_error: Variant) -> void: _initialize_if_allowed())
	_admob.connect("initialization_completed", _on_initialized)
	_admob.connect("rewarded_ad_loaded", _on_loaded)
	_admob.connect("rewarded_ad_failed_to_load", func(_info: Variant, _error: Variant) -> void: _retry_later())
	_admob.connect("rewarded_ad_user_earned_reward", func(_info: Variant, _reward: Variant) -> void: reward_earned.emit())
	_admob.connect("rewarded_ad_dismissed_full_screen_content", func(_info: Variant) -> void: _on_closed())
	_admob.connect("rewarded_ad_failed_to_show_full_screen_content", func(_info: Variant, _error: Variant) -> void: _on_closed())
	add_child(_admob)
	# Players in the EU, the UK and Switzerland are asked for consent first. No ad is requested before that.
	_admob.call("update_consent_info")


# --- Consent ------------------------------------------------------------------

func _consent_status() -> String:
	var consent: Object = _admob.call("get_consent_status")
	return consent.call("to_status_string") if consent != null else "UNKNOWN"


func _on_consent_info() -> void:
	if _consent_status() == "REQUIRED":
		_admob.call("load_consent_form")
	else:
		_initialize_if_allowed()


func _initialize_if_allowed() -> void:
	if not _initialized and _consent_status() in ["NOT_REQUIRED", "OBTAINED"]:
		_admob.call("initialize")


## The player must be able to change the consent later. The credits screen shows a button for it.
func has_privacy_options() -> bool:
	return _admob != null and bool(_admob.call("is_privacy_options_required"))


func show_privacy_options() -> void:
	if has_privacy_options():
		_admob.call("show_privacy_options_form")


# --- Rewarded video -----------------------------------------------------------

func _on_initialized(_status: Variant) -> void:
	if _initialized:
		return
	_initialized = true
	_load()


func _load() -> void:
	if _initialized and not _showing and _loaded_at < 0.0:
		_admob.call("load_rewarded_ad")


func _on_loaded(_info: Variant, _response: Variant) -> void:
	_loaded_at = Time.get_ticks_msec() / 1000.0
	_retry_sec = RETRY_FIRST_SEC
	availability_changed.emit()


func _retry_later() -> void:
	get_tree().create_timer(_retry_sec, true, false, true).timeout.connect(_load)
	_retry_sec = minf(_retry_sec * 2.0, RETRY_LAST_SEC)


func is_ready() -> bool:
	if _admob == null or _showing or _loaded_at < 0.0:
		return false
	if Time.get_ticks_msec() / 1000.0 - _loaded_at > MAX_AD_AGE_SEC:
		_admob.call("remove_rewarded_ad")
		_loaded_at = -1.0
		_load()
		return false
	return true


## Coins for one video: as many as the sector paid, so replaying an easy sector is still not worth it.
func reward_for(earned_coins: int) -> int:
	return mini(earned_coins, MAX_REWARD) if earned_coins >= MIN_REWARD else 0


## Call only from a button that names the reward.
func show_rewarded() -> bool:
	if not is_ready():
		return false
	_showing = true
	_loaded_at = -1.0
	_muted_before = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	_admob.call("show_rewarded_ad")
	return true


func _on_closed() -> void:
	if not _showing:
		return
	_showing = false
	AudioServer.set_bus_mute(0, _muted_before)
	ad_closed.emit()
	_load()

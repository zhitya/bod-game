extends Node2D

## Sector 15 only: unique Lyceum No. 31 facade and a localized sign.
## The shared city mid layer stays tiled; this landmark must not repeat.

@onready var sign_label: Label = $SignLabel


func _ready() -> void:
	_refresh_sign()
	if not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)


func _exit_tree() -> void:
	if Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_refresh_sign()


func _refresh_sign() -> void:
	if sign_label != null:
		sign_label.text = Loc.t("sector15_lyceum")

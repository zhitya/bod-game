class_name CreditsPanel
extends ColorRect

## Full-screen credits over the main menu. Any key or click closes it, except on the link buttons.

## Google Play requires the policy to be reachable from inside the app.
const PRIVACY_URL: String = "https://github.com/zhitya/bod-game/blob/main/docs/store/privacy-policy.md"

var _links: Array[Button] = []


func _ready() -> void:
	# The menu root has no size of its own, so the panel takes the viewport size.
	size = get_viewport_rect().size
	z_index = 50
	color = Color(0.03, 0.03, 0.06, 0.95)
	var box := VBoxContainer.new()
	box.size = size
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_line(box, "B.O.D.", 26, Color(1.0, 0.78, 0.3))
	_line(box, "Bads Own Dimension", 11, Color(0.75, 0.8, 0.86))
	_line(box, " ", 10, Color.WHITE)
	for i in [1, 2]:
		_line(box, Loc.t("credits_role%d" % i), 9, Color(0.5, 0.9, 0.95))
		_line(box, Loc.t("credits_name%d" % i), 14, Color(1.0, 0.96, 0.86))
		_line(box, " ", 5, Color.WHITE)
	_link(box, "credits_privacy", func() -> void: OS.shell_open(PRIVACY_URL))
	if Ads.has_privacy_options():
		_link(box, "credits_ad_choices", Ads.show_privacy_options)
	_line(box, Loc.t("credits_close"), 9, Color(0.7, 0.7, 0.75))


func _link(box: VBoxContainer, key: String, action: Callable) -> void:
	var b := Button.new()
	b.text = Loc.t(key)
	b.custom_minimum_size = Vector2(180.0, 24.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 9)
	b.pressed.connect(action)
	box.add_child(b)
	_links.append(b)


func _line(box: VBoxContainer, text: String, size_px: int, tint: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", tint)
	box.add_child(l)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		for b in _links:
			if b.get_global_rect().has_point(event.position):
				return
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		get_viewport().set_input_as_handled()
		queue_free()

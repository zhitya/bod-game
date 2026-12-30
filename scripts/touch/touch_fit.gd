class_name TouchFit
extends RefCounted

## Menus were drawn for a mouse. While the touch overlay is on, their buttons, sliders and text
## fields get at least the given height; a mouse player gets the old sizes back.

const SLIDER_HEIGHT: float = 24.0
const MIN_WIDTH: float = 36.0


static func fit(root: Node, height: float) -> void:
	for n in root.get_children():
		fit(n, height)
	if not (root is BaseButton or root is LineEdit or root is Slider):
		return
	var c := root as Control
	if not c.has_meta("mouse_size"):
		c.set_meta("mouse_size", c.custom_minimum_size)
	var size: Vector2 = c.get_meta("mouse_size")
	if TouchControls.is_enabled():
		size = size.max(Vector2(0.0, SLIDER_HEIGHT) if c is Slider else Vector2(MIN_WIDTH, height))
	c.custom_minimum_size = size

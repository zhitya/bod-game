extends CanvasLayer

## Creative Extra #4: Atmospheric Micro-Weather Overlay.
## Modes: 0 = Spore Fog Banks, 1 = Light Acid Drizzle, 2 = Distant Lightning Storm (DniproHES Sector 19).

enum WeatherMode { SPORE_FOG, ACID_DRIZZLE, LIGHTNING_STORM }

@export var mode: WeatherMode = WeatherMode.SPORE_FOG

var _flash_rect: ColorRect = null
var _lightning_timer: float = 4.5


func _ready() -> void:
	layer = 5
	match mode:
		WeatherMode.SPORE_FOG:
			var fog := CPUParticles2D.new()
			fog.position = Vector2(320.0, 210.0)
			fog.amount = 18
			fog.lifetime = 8.0
			fog.preprocess = 4.0
			fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			fog.emission_rect_extents = Vector2(340.0, 140.0)
			fog.direction = Vector2(-1.0, 0.05)
			fog.spread = 8.0
			fog.gravity = Vector2.ZERO
			fog.initial_velocity_min = 10.0
			fog.initial_velocity_max = 22.0
			fog.color = Color(0.54, 0.86, 0.56, 0.14)
			fog.scale_amount_min = 12.0
			fog.scale_amount_max = 26.0
			add_child(fog)
		WeatherMode.ACID_DRIZZLE, WeatherMode.LIGHTNING_STORM:
			var rain := CPUParticles2D.new()
			rain.position = Vector2(340.0, -10.0)
			rain.amount = 65 if mode == WeatherMode.LIGHTNING_STORM else 42
			rain.lifetime = 1.6
			rain.preprocess = 1.2
			rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			rain.emission_rect_extents = Vector2(360.0, 8.0)
			rain.direction = Vector2(-0.22, 1.0)
			rain.spread = 3.0
			rain.gravity = Vector2.ZERO
			rain.initial_velocity_min = 210.0
			rain.initial_velocity_max = 280.0
			rain.color = Color(0.66, 0.88, 0.72, 0.34) if mode == WeatherMode.ACID_DRIZZLE else Color(0.76, 0.88, 1.0, 0.36)
			rain.scale_amount_min = 1.0
			rain.scale_amount_max = 1.6
			add_child(rain)

			if mode == WeatherMode.LIGHTNING_STORM:
				_flash_rect = ColorRect.new()
				_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
				_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_flash_rect.color = Color(0.82, 0.92, 1.0, 0.0)
				add_child(_flash_rect)
				_lightning_timer = randf_range(3.0, 6.5)


func _process(delta: float) -> void:
	if mode != WeatherMode.LIGHTNING_STORM or _flash_rect == null:
		return
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = randf_range(5.5, 11.0)
		var tw := create_tween()
		tw.tween_property(_flash_rect, "color:a", 0.24, 0.05)
		tw.tween_property(_flash_rect, "color:a", 0.04, 0.08)
		tw.tween_property(_flash_rect, "color:a", 0.18, 0.05)
		tw.tween_property(_flash_rect, "color:a", 0.0, 0.35)

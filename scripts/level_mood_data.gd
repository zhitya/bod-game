class_name LevelMoodData
extends Resource

## Per-level color grading & ambient atmosphere profile.
## Tints background + terrain/props only, leaving active entities & bullets at full contrast!
@export var mood_name: String = "Туманний ранок"
@export var sky_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var far_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var mid_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var world_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var spore_amount: int = 40
@export var spore_color: Color = Color(0.68, 0.56, 0.76, 0.45)

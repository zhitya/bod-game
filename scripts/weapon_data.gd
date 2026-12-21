class_name WeaponData
extends Resource

## Data-driven weapon configuration supporting unlimited ammo, spread, multi-pellet,
## AoE explosive rockets (Festive RPG), upgrade tiers, and future soft-homing weapons.
@export var weapon_id: String = "uv_carbine_lv1"
@export var weapon_name: String = "UV Carbine Mk.I"
@export var tier: int = 1
@export var damage: int = 1
@export var bullet_speed: float = 260.0
@export var fire_cooldown: float = 0.18
@export var bullet_lifetime: float = 1.6
@export var pellets: int = 1
@export var spread_deg: float = 1.0
@export var explosion_radius: float = 0.0
@export var explosion_damage: int = 0
@export var pierce_count: int = 0
@export var homing_turn_rate: float = 0.0
@export var mag_size: int = 0
@export var reload_duration: float = 0.0
@export var root_while_firing: bool = false
@export var root_while_reloading: bool = false
@export var armor_pierce_floor: float = 0.0
@export var ignore_veteran_nerf: bool = false
@export var projectile_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var muzzle_flash_color: Color = Color(0.42, 0.96, 1.0, 1.0)
@export var projectile_texture: Texture2D
@export var bullet_scene: PackedScene

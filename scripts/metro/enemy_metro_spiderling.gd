extends "res://scripts/metro/enemy_metro_spider.gd"

## Small fast metro spider released by web anchors and the Broodmother.
## Shares every surface-crawling rule with the full-size spider.


func _init() -> void:
	max_hp = 6
	coin_reward = 10
	patrol_speed = 44.0
	chase_speed = 82.0
	detect_radius = 270.0
	shoot_cooldown = 2.0
	telegraph_duration = 0.32
	web_speed = 140.0

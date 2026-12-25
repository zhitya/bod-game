class_name PuzzleData
extends RefCounted

## Riddles of Sectors 1-30, one array per sector. Count grows inside each biome: 1 in x1-x3, 2 in x4-x6, 3 in x7-x9.
## Common keys: t = type, sign = [riddle key, position], gate = id of an existing gate that gets one more lock,
## new_gate = [x, height in tiles], loot = "heart" / "armor" / "coins", foes = [[scene name, count], ...],
## wave = "solve" (default), "lift" (when the load is picked up) or "fail" (only after a wrong answer).
## Floors of Biomes 1-2: 320, 224, 128, 32.

const SECTORS: Dictionary = {
	1: [
		{"t": "orbs", "pts": [Vector2(1010, 262), Vector2(1080, 214), Vector2(1160, 222)], "new_gate": [1240, 8], "sign": ["rz_light", Vector2(962, 320)], "foes": [["virus", 2]]},
	],
	2: [
		{"t": "orbs", "pts": [Vector2(880, 196), Vector2(965, 286), Vector2(1130, 196)], "new_gate": [1240, 12], "sign": ["rz_light", Vector2(850, 320)], "foes": [["virus", 1], ["proto_rat", 1]]},
	],
	3: [
		{"t": "weight", "kind": 0, "cargo": Vector2(500, 318), "plate": Vector2(680, 320), "bridge": {"at": Vector2(744, 320), "w": 52.0}, "gate": "gate_1", "sign": ["rz_weight1", Vector2(455, 320)], "foes": [["virus", 2]], "wave": "lift"},
	],
	4: [
		{"t": "orbs", "pts": [Vector2(905, 188)], "gate": "gate_1", "sign": ["rz_root", Vector2(850, 224)], "foes": [["virus2", 1]]},
		{"t": "weight", "kind": 1, "cargo": Vector2(1440, 318), "plate": Vector2(1780, 320), "loot": "heart", "sign": ["rz_weight1", Vector2(1400, 320)], "foes": [["proto_rat", 1], ["virus", 1]]},
	],
	5: [
		{"t": "targets", "kind": "queen", "need": 50, "center": Vector2(560, 130), "span": 120.0, "bell": Vector2(500, 224), "loot": "heart", "sign": ["rz_queen", Vector2(460, 224)]},
		{"t": "orbs", "mode": "timed", "time": 5.0, "pts": [Vector2(880, 280), Vector2(985, 196), Vector2(1080, 270)], "gate": "gate_1", "sign": ["rz_light", Vector2(830, 320)], "foes": [["virus", 2], ["virus2", 1]]},
	],
	6: [
		{"t": "weight", "kind": 1, "cargo": Vector2(640, 318), "plate": Vector2(500, 224), "gate": "gate_1", "sign": ["rz_weight1", Vector2(600, 320)], "foes": [["virus2", 1], ["virus", 1]]},
		{"t": "orbs", "mode": "echo", "pts": [Vector2(1150, 92), Vector2(1270, 92), Vector2(1390, 92)], "gate": "gate_2", "sign": ["rz_echo", Vector2(1100, 128)], "foes": [["virus2", 2]]},
	],
	7: [
		{"t": "orbs", "mode": "timed", "time": 5.0, "pts": [Vector2(430, 190), Vector2(540, 286), Vector2(630, 190)], "gate": "gate_1", "sign": ["rz_root", Vector2(380, 224)], "foes": [["virus2", 1], ["virus", 1]]},
		{"t": "hatch", "pts": [Vector2(1060, 224), Vector2(1180, 224)], "gate": "gate_2", "sign": ["rz_dark", Vector2(985, 224)], "foes": [["wulf_infected", 1]], "wave": "fail"},
		{"t": "weight", "kind": 1, "cargo": Vector2(1640, 318), "plate": Vector2(1510, 224), "hero_plate": Vector2(1740, 224), "gate": "gate_3", "sign": ["rz_double", Vector2(1595, 320)], "foes": [["proto_rat", 2]]},
	],
	8: [
		{"t": "weight", "kind": 0, "cargo": Vector2(660, 318), "plate": Vector2(500, 224), "gate": "gate_1", "sign": ["rz_weight1", Vector2(610, 320)], "foes": [["virus", 2]], "wave": "lift"},
		{"t": "orbs", "mode": "echo", "pts": [Vector2(1050, 92), Vector2(1130, 92), Vector2(1210, 92), Vector2(1290, 92)], "gate": "gate_2", "sign": ["rz_echo", Vector2(1040, 128)], "foes": [["virus2", 2]]},
		{"t": "hatch", "pts": [Vector2(1690, 224), Vector2(1790, 224)], "gate": "gate_3", "sign": ["rz_dark", Vector2(1660, 320)], "foes": [["wulf_infected", 1], ["virus2", 1]], "wave": "fail"},
	],
	9: [
		{"t": "orbs", "mode": "timed", "time": 4.0, "pts": [Vector2(430, 190), Vector2(560, 286), Vector2(700, 190)], "gate": "gate_1", "sign": ["rz_root", Vector2(380, 224)], "foes": [["virus2", 2]]},
		{"t": "weight", "kind": 1, "cargo": Vector2(1190, 318), "plate": Vector2(930, 224), "hero_plate": Vector2(1230, 224), "gate": "gate_2", "sign": ["rz_double", Vector2(1160, 320)], "foes": [["proto_rat", 2]], "wave": "lift"},
		{"t": "hatch", "pts": [Vector2(1510, 224), Vector2(1700, 224)], "gate": "gate_3", "sign": ["rz_dark", Vector2(1560, 224)], "foes": [["wulf_infected", 1], ["virus2", 1]], "wave": "fail"},
	],
	10: [{"t": "sign", "sign": ["rz_boss1", Vector2(112, 320)]}],
	11: [
		{"t": "windows", "pts": [Vector2(800, 200), Vector2(845, 200), Vector2(890, 200)], "new_gate": [936, 11], "sign": ["rz_window", Vector2(750, 320)], "foes": [["infected_man1", 2]]},
	],
	12: [
		{"t": "windows", "pts": [Vector2(560, 158), Vector2(610, 158), Vector2(660, 158)], "gate": "gate_1", "sign": ["rz_window", Vector2(510, 224)], "foes": [["infected_man1", 1], ["infected_man2", 1]]},
	],
	13: [
		{"t": "weight", "kind": 2, "cargo": Vector2(560, 318), "plate": Vector2(880, 224), "gate": "gate_1", "sign": ["rz_battery", Vector2(515, 320)], "foes": [["infected_man2", 1]], "wave": "lift"},
	],
	14: [
		{"t": "cipher", "lamp": Vector2(640, 224), "pts": [Vector2(800, 224), Vector2(870, 224), Vector2(940, 224)], "gate": "gate_1", "sign": ["rz_cipher", Vector2(590, 224)], "foes": [["infected_man2", 1]], "wave": "fail"},
		{"t": "weight", "kind": 2, "cargo": Vector2(1650, 224), "plate": Vector2(1960, 320), "loot": "armor", "sign": ["rz_battery", Vector2(1610, 224)], "foes": [["infected_man1", 2]]},
	],
	15: [
		{"t": "targets", "kind": "drone", "need": 75, "center": Vector2(1880, 60), "span": 120.0, "bell": Vector2(1840, 128), "loot": "armor", "sign": ["rz_drone", Vector2(1800, 128)]},
		{"t": "cipher", "lamp": Vector2(440, 224), "pts": [Vector2(560, 224), Vector2(630, 224), Vector2(700, 224)], "gate": "gate_1", "sign": ["rz_cipher", Vector2(395, 224)], "foes": [["infected_man2", 1]], "wave": "fail"},
		{"t": "orbs", "mode": "timed", "time": 6.0, "pts": [Vector2(1140, 286), Vector2(1330, 190), Vector2(1440, 286)], "gate": "gate_2", "sign": ["rz_lamps", Vector2(1010, 320)], "foes": [["infected_man3", 1], ["infected_man1", 1]]},
	],
	16: [
		{"t": "windows", "pts": [Vector2(560, 158), Vector2(610, 158), Vector2(660, 158)], "gate": "gate_1", "sign": ["rz_window", Vector2(510, 224)], "foes": [["infected_man2", 1], ["infected_man1", 1]]},
		{"t": "cipher", "lamp": Vector2(1200, 128), "pts": [Vector2(1300, 128), Vector2(1370, 128), Vector2(1440, 128)], "gate": "gate_2", "sign": ["rz_cipher", Vector2(1160, 128)], "foes": [["infected_man2", 1], ["infected_soldier", 1]], "wave": "fail"},
	],
	17: [
		{"t": "drop", "plate": Vector2(440, 320), "top": 130.0, "boards": [224.0], "gate": "gate_1", "sign": ["rz_drop", Vector2(385, 320)], "foes": [["infected_man2", 1]]},
		{"t": "orbs", "mode": "echo", "pts": [Vector2(1010, 190), Vector2(1100, 190), Vector2(1190, 190)], "gate": "gate_2", "sign": ["rz_echo2", Vector2(990, 224)], "foes": [["infected_man3", 1], ["infected_man1", 1]]},
		{"t": "weight", "kind": 3, "cargo": Vector2(1880, 318), "plate": Vector2(1700, 224), "gate": "gate_3", "sign": ["rz_shield", Vector2(1770, 224)], "foes": [["infected_sbu", 1]]},
	],
	18: [
		{"t": "cipher", "lamp": Vector2(440, 224), "pts": [Vector2(540, 224), Vector2(600, 224), Vector2(660, 224)], "gate": "gate_1", "sign": ["rz_cipher", Vector2(395, 224)], "foes": [["infected_man2", 2]], "wave": "fail"},
		{"t": "drop", "plate": Vector2(1230, 320), "top": 46.0, "boards": [128.0, 224.0], "gate": "gate_2", "sign": ["rz_drop", Vector2(1165, 320)], "foes": [["infected_soldier", 1]]},
		{"t": "orbs", "mode": "timed", "time": 7.0, "pts": [Vector2(1800, 286), Vector2(1950, 190), Vector2(2070, 286)], "gate": "gate_3", "sign": ["rz_shield", Vector2(1720, 320)], "foes": [["infected_sbu", 1], ["infected_man3", 1]]},
	],
	19: [
		{"t": "drop", "plate": Vector2(560, 320), "top": 130.0, "boards": [224.0], "gate": "gate_1", "sign": ["rz_drop", Vector2(500, 320)], "foes": [["infected_man3", 1]]},
		{"t": "cipher", "lamp": Vector2(1010, 224), "pts": [Vector2(1100, 224), Vector2(1170, 224), Vector2(1240, 224)], "gate": "gate_2", "sign": ["rz_cipher", Vector2(970, 224)], "foes": [["infected_soldier", 1], ["infected_man2", 1]], "wave": "fail"},
		{"t": "weight", "kind": 2, "cargo": Vector2(1800, 318), "plate": Vector2(1690, 224), "hero_plate": Vector2(1850, 224), "gate": "gate_3", "sign": ["rz_shield", Vector2(1755, 320)], "foes": [["infected_sbu", 1], ["infected_man1", 1]]},
	],
	20: [{"t": "sign", "sign": ["rz_boss2", Vector2(96, 320)]}],
	21: [
		{"t": "orbs", "pts": [Vector2(780, 190), Vector2(890, 190), Vector2(980, 250)], "new_gate": [1040, 12], "sign": ["rz_signals", Vector2(780, 320)], "foes": [["proto_rat", 1], ["metro_roach", 1]]},
	],
	22: [
		{"t": "weight", "kind": 4, "cargo": Vector2(400, 318), "plate": Vector2(965, 320), "new_gate": [1012, 12], "sign": ["rz_wheel", Vector2(360, 320)], "foes": [["metro_roach", 2]]},
	],
	23: [{"t": "sign", "sign": ["rz_train", Vector2(170, 320)]}],
	24: [
		{"t": "orbs", "mode": "timed", "time": 5.0, "pts": [Vector2(960, 190), Vector2(1080, 190), Vector2(1340, 190)], "new_gate": [1400, 12], "sign": ["rz_signals", Vector2(940, 320)], "foes": [["metro_spider", 1], ["metro_roach", 1]]},
		{"t": "weight", "kind": 4, "cargo": Vector2(1620, 318), "plate": Vector2(2090, 320), "new_gate": [2250, 12], "sign": ["rz_wheel", Vector2(1585, 320)], "foes": [["metro_beetle", 1]], "wave": "lift"},
	],
	25: [
		{"t": "targets", "kind": "cart", "need": 100, "center": Vector2(1240, 306), "span": 96.0, "bell": Vector2(960, 320), "loot": "coins", "sign": ["rz_cart", Vector2(920, 320)]},
		{"t": "sign", "sign": ["rz_pump", Vector2(180, 320)]},
	],
	26: [
		{"t": "orbs", "mode": "echo", "pts": [Vector2(1620, 200), Vector2(1700, 200), Vector2(1780, 200)], "new_gate": [1850, 12], "sign": ["rz_echo3", Vector2(1590, 320)], "foes": [["metro_spider", 1], ["metro_fly", 1]]},
	],
	27: [
		{"t": "orbs", "mode": "timed", "time": 5.0, "pts": [Vector2(780, 190), Vector2(890, 190), Vector2(980, 270)], "new_gate": [1040, 12], "sign": ["rz_signals", Vector2(780, 320)], "foes": [["metro_fly", 2]]},
		{"t": "weight", "kind": 5, "cargo": Vector2(1390, 318), "plate": Vector2(1600, 320), "new_gate": [1720, 12], "sign": ["rz_live", Vector2(1355, 320)], "foes": [["metro_spider", 2]], "wave": "lift"},
		{"t": "hatch", "pts": [Vector2(2190, 320), Vector2(2260, 320)], "loot": "armor", "sign": ["rz_dark", Vector2(2150, 320)], "foes": [["metro_lurker", 1]], "wave": "fail"},
	],
	28: [
		{"t": "orbs", "mode": "echo", "pts": [Vector2(780, 190), Vector2(860, 190), Vector2(940, 190)], "new_gate": [1040, 12], "sign": ["rz_echo3", Vector2(780, 320)], "foes": [["metro_wasp", 1], ["metro_roach", 1]]},
		{"t": "weight", "kind": 5, "cargo": Vector2(1350, 318), "plate": Vector2(1600, 320), "new_gate": [1745, 12], "sign": ["rz_live", Vector2(1315, 320)], "foes": [["metro_spider", 2]], "wave": "lift"},
		{"t": "hatch", "pts": [Vector2(2430, 320), Vector2(2490, 320)], "new_gate": [2540, 12], "sign": ["rz_dark", Vector2(2240, 320)], "foes": [["metro_lurker", 1], ["metro_spider", 1]], "wave": "fail"},
	],
	29: [
		{"t": "orbs", "mode": "timed", "time": 4.0, "pts": [Vector2(780, 190), Vector2(890, 190), Vector2(980, 270)], "new_gate": [1040, 12], "sign": ["rz_signals", Vector2(780, 320)], "foes": [["metro_spider", 1], ["metro_wasp", 1]]},
		{"t": "weight", "kind": 5, "cargo": Vector2(1360, 318), "plate": Vector2(1600, 320), "new_gate": [1710, 12], "sign": ["rz_live", Vector2(1325, 320)], "foes": [["metro_spider", 3]], "wave": "lift"},
		{"t": "orbs", "mode": "echo", "pts": [Vector2(2690, 190), Vector2(2760, 190), Vector2(2830, 190), Vector2(2900, 190)], "new_gate": [2960, 12], "sign": ["rz_echo3", Vector2(2660, 320)], "foes": [["metro_lurker", 1], ["metro_spider", 1]]},
	],
	30: [{"t": "sign", "sign": ["rz_boss3", Vector2(112, 320)]}],
}

## Dark dens: center and size replace the old small room (sectors 22-29 get a new one). board = light switch.
const DENS: Dictionary = {
	3: {"center": Vector2(1190, 246), "size": Vector2(390, 180), "board": Vector2(1330, 224)},
	4: {"center": Vector2(1450, 190), "size": Vector2(480, 280), "board": Vector2(1640, 128)},
	5: {"center": Vector2(860, 200), "size": Vector2(520, 270), "board": Vector2(1010, 320), "kind": "fuse", "cell": Vector2(690, 224)},
	6: {"center": Vector2(1260, 190), "size": Vector2(540, 290), "board": Vector2(1450, 224), "kind": "relays", "relays": [Vector2(1080, 190), Vector2(1330, 286)]},
	7: {"center": Vector2(1100, 210), "size": Vector2(440, 250), "board": Vector2(1230, 320), "kind": "fuse", "cell": Vector2(960, 320), "flicker": true},
	8: {"center": Vector2(1760, 150), "size": Vector2(560, 360), "board": Vector2(1880, 32), "kind": "relays", "relays": [Vector2(1580, 100), Vector2(1900, 286)]},
	9: {"center": Vector2(1070, 210), "size": Vector2(470, 260), "board": Vector2(1100, 128), "kind": "fuse", "cell": Vector2(940, 320), "flicker": true},
	12: {"center": Vector2(1190, 246), "size": Vector2(390, 180), "board": Vector2(1330, 224)},
	13: {"center": Vector2(1450, 190), "size": Vector2(480, 280), "board": Vector2(1640, 128)},
	14: {"center": Vector2(1490, 190), "size": Vector2(540, 290), "board": Vector2(1700, 128), "kind": "fuse", "cell": Vector2(1390, 320)},
	15: {"center": Vector2(1240, 190), "size": Vector2(540, 290), "board": Vector2(1400, 128), "kind": "relays", "relays": [Vector2(1060, 190), Vector2(1270, 286)]},
	16: {"center": Vector2(1370, 190), "size": Vector2(560, 290), "board": Vector2(1500, 224), "kind": "fuse", "cell": Vector2(1150, 320), "flicker": true},
	17: {"center": Vector2(620, 200), "size": Vector2(520, 270), "board": Vector2(620, 128), "kind": "relays", "relays": [Vector2(520, 190), Vector2(760, 286)], "flicker": true},
	18: {"center": Vector2(1920, 150), "size": Vector2(600, 360), "board": Vector2(2040, 32), "kind": "fuse", "cell": Vector2(1760, 320)},
	19: {"center": Vector2(1170, 200), "size": Vector2(520, 270), "board": Vector2(1190, 128), "kind": "relays", "relays": [Vector2(960, 190), Vector2(1360, 286)], "flicker": true},
	22: {"center": Vector2(1560, 220), "size": Vector2(560, 230), "board": Vector2(1770, 320)},
	24: {"center": Vector2(1960, 224), "size": Vector2(540, 210), "board": Vector2(2170, 320), "kind": "fuse", "cell": Vector2(1830, 320)},
	28: {"center": Vector2(2080, 220), "size": Vector2(560, 230), "board": Vector2(2320, 320), "kind": "relays", "relays": [Vector2(1880, 210), Vector2(2190, 210)], "flicker": true},
	29: {"center": Vector2(2300, 220), "size": Vector2(660, 230), "board": Vector2(2590, 320), "kind": "fuse", "cell": Vector2(2020, 320), "flicker": true},
}

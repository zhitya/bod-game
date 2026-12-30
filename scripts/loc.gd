extends Node

## Central trilingual localization Autoload for B.O.D. (Bads Own Dimension).
## Supported locales: "en" (English, default), "de" (German), "uk" (Ukrainian).
## All UI panels, HUD labels, level titles/hints, boss warnings, and cutscenes
## resolve text via Loc.t(key) / Loc.tf(key, args) so switching languages updates live.

signal language_changed(new_lang: String)

const SUPPORTED_LANGUAGES: Array[String] = ["en", "de", "uk"]
const DEFAULT_LANGUAGE: String = "en"

var current_language: String = DEFAULT_LANGUAGE

## Master translation table: key -> { "en": ..., "de": ..., "uk": ... }.
## All German and Ukrainian strings are crafted to stay compact within the 640x360 viewport.
const STRINGS: Dictionary = {
	# --- Main Menu ---
	"menu_subtitle": {
		"en": "Post-Virus Pixel Action Platformer (Biomes 1-4 | Sectors 1-40)",
		"de": "Post-Virus Pixel-Action-Plattformer (Biome 1-4 | Sektoren 1-40)",
		"uk": "Поствірусний піксельний екшн-платформер (Біоми 1-4 | Сектори 1-40)",
	},
	"menu_subtitle_ny": {
		"en": "Post-Virus Action Platformer | WINTER HOLIDAY EVENT",
		"de": "Post-Virus Action-Plattformer | WINTER-EVENT",
		"uk": "Поствірусний екшн-платформер | НОВОРІЧНИЙ ІВЕНТ",
	},
	"menu_continue": {
		"en": "CONTINUE: SECTOR %d",
		"de": "WEITER: SEKTOR %d",
		"uk": "ПРОДОВЖИТИ: СЕКТОР %d",
	},
	"menu_start": {
		"en": "START GAME (SECTOR 1)",
		"de": "SPIEL STARTEN (SEKTOR 1)",
		"uk": "ПОЧАТИ ГРУ (СЕКТОР 1)",
	},
	"menu_intro_btn": {
		"en": "Intro",
		"de": "Intro",
		"uk": "Вступ",
	},
	"menu_endless_btn": {
		"en": "Endless Mode",
		"de": "Endlos-Modus",
		"uk": "Безкінечний режим",
	},
	# --- Endless Mode (5 Biomes, Wave 20 Bosses, 5-Rarity Upgrades, Records) ---
	"endless_title": {
		"en": "ENDLESS MODE — CHOOSE YOUR BIOME",
		"de": "ENDLOS-MODUS — WÄHLE EIN BIOM",
		"uk": "БЕЗКІНЕЧНИЙ РЕЖИМ — ОБЕРИ БІОМ",
	},
	"endless_subtitle": {
		"en": "Every 5 waves: Rarity Upgrade Draft | Every 20 waves: Biome Boss!",
		"de": "Alle 5 Wellen: Seltenheits-Upgrade | Alle 20 Wellen: Biom-Boss!",
		"uk": "Кожні 5 хвиль: вибір апгрейду за рідкістю | Кожні 20 хвиль: Бос біому!",
	},
	"endless_random": {
		"en": "Random Biome",
		"de": "Zufälliges Biom",
		"uk": "Випадковий біом",
	},
	"endless_overall": {
		"en": "BEST RECORD: Wave %d (%s) | Total Kills: %d | Bosses Slain: %d",
		"de": "REKORD: Welle %d (%s) | Kills: %d | Bosse besiegt: %d",
		"uk": "РЕКОРД: Хвиля %d (%s) | Вбито: %d | Босів здолано: %d",
	},
	"endless_no_record": {
		"en": "No Endless records yet — pick a biome and survive!",
		"de": "Noch keine Endlos-Rekorde — wähle ein Biom und überlebe!",
		"uk": "Рекордів ще немає — обери біом і витримай якомога більше хвиль!",
	},
	"endless_biome_hell": {"en": "Hell", "de": "Hölle", "uk": "Пекло"},
	"endless_biome_jungle": {"en": "Jungle", "de": "Dschungel", "uk": "Джунглі"},
	"endless_biome_lab": {"en": "Laboratory", "de": "Labor", "uk": "Лабораторія"},
	"endless_biome_dungeon": {"en": "Dungeon", "de": "Kerker", "uk": "Данжеон"},
	"endless_biome_factory": {"en": "Factory", "de": "Fabrik", "uk": "Завод"},
	"endless_best_short": {"en": "Best: W%d", "de": "Rek: W%d", "uk": "Рек: Х%d"},
	"endless_wave_hud": {"en": "WAVE %d", "de": "WELLE %d", "uk": "ХВИЛЯ %d"},
	"endless_boss_wave": {"en": "WAVE %d — BOSS!", "de": "WELLE %d — BOSS!", "uk": "ХВИЛЯ %d — БОС!"},
	"endless_wave_incoming": {"en": "WAVE %d INCOMING...", "de": "WELLE %d STARTET...", "uk": "ХВИЛЯ %d ПОЧИНАЄТЬСЯ..."},
	"endless_boss_incoming": {"en": "[!] WAVE %d BIOME BOSS: %s!", "de": "[!] WELLE %d BIOM-BOSS: %s!", "uk": "[!] ХВИЛЯ %d БОС БІОМУ: %s!"},
	"endless_boss_cleared": {"en": "BOSS SLAIN! FULL HEAL +1 MAX HP & +250 COINS!", "de": "BOSS BESIEGT! VOLLHEILUNG +1 MAX HP & +250 MÜNZEN!", "uk": "БОСА ЗДОЛАНО! ПОВНЕ HP, +1 MAX HP І +250 КОЇНІВ!"},
	"endless_draft_title": {"en": "WAVE %d CLEARED — PICK AN UPGRADE [1 / 2 / 3]:", "de": "WELLE %d GESCHAFFT — WÄHLE EIN UPGRADE [1 / 2 / 3]:", "uk": "ХВИЛЮ %d ПРОЙДЕНО — ОБЕРИ АПГРЕЙД [1 / 2 / 3]:"},
	"endless_gameover_title": {"en": "ENDLESS RUN ENDED", "de": "ENDLOS-LAUF BEENDET", "uk": "ЗАБІГ ЗАВЕРШЕНО"},
	"endless_new_record": {"en": "NEW PERSONAL RECORD!", "de": "NEUER PERSÖNLICHER REKORD!", "uk": "НОВИЙ ОСОБИСТИЙ РЕКОРД!"},
	"endless_run_summary": {
		"en": "Biome: %s | Wave: %d | Kills: %d | Bosses: %d | Banked: +%d coins",
		"de": "Biom: %s | Welle: %d | Kills: %d | Bosse: %d | Bank: +%d Münzen",
		"uk": "Біом: %s | Хвиля: %d | Знищено: %d | Боси: %d | У банк: +%d коїнів",
	},
	"endless_records_hdr": {"en": "BIOME RECORDS (BEST WAVE / KILLS):", "de": "BIOM-REKORDE (BESTE WELLE / KILLS):", "uk": "РЕКОРДИ ПО БІОМАХ (ХВИЛЯ / ВБИТО):"},
	"endless_btn_biomes": {"en": "Biomes", "de": "Biome", "uk": "Біоми"},
	"boss_lab_name": {"en": "BATCH 3 PATIENT", "de": "PATIENT DER CHARGE 3", "uk": "ПАЦІЄНТ СКЛАДУ № 3"},
	"boss_dungeon_name": {"en": "BONE WARDEN", "de": "KNOCHENWÄCHTER", "uk": "КІСТЯНИЙ ВАРТОВИЙ"},
	# --- 5 Rarity Tiers (35% / 15% / 7% / 1% / 0.5%) & 15 Endless Upgrades ---
	"rar_normal": {"en": "NORMAL (35.00%)", "de": "NORMAL (35.00%)", "uk": "НОРМАЛЬНА (35.00%)"},
	"rar_rare": {"en": "RARE (15.00%)", "de": "SELTEN (15.00%)", "uk": "РІДКА (15.00%)"},
	"rar_epic": {"en": "EPIC (7.00%)", "de": "EPISCH (7.00%)", "uk": "ЕПІЧНА (7.00%)"},
	"rar_legendary": {"en": "LEGENDARY (1.00%)", "de": "LEGENDÄR (1.00%)", "uk": "ЛЕГЕНДАРНА (1.00%)"},
	"rar_mythic": {"en": "MYTHIC (0.50%)", "de": "MYTHISCH (0.50%)", "uk": "МІФІЧНА (0.50%)"},
	"eu_n_heal": {"en": "Field Patch\nRestore +2 HP", "de": "Verband\nHeile +2 HP", "uk": "Аптечка\nВідновити +2 HP"},
	"eu_n_speed": {"en": "Light Boots\n+10% Move Speed", "de": "Leichte Stiefel\n+10% Lauftempo", "uk": "Легкі чоботи\n+10% швидкості"},
	"eu_n_firerate": {"en": "Oiled Trigger\n+12% Fire Rate", "de": "Geölter Abzug\n+12% Feuerrate", "uk": "Змащений затвор\n+12% скорострільності"},
	"eu_n_range": {"en": "Long Barrel\n+18% Bullet Range", "de": "Langer Lauf\n+18% Reichweite", "uk": "Подовжений ствол\n+18% дальності куль"},
	"eu_r_maxhp": {"en": "Bio-Armor\n+1 Max HP & Full Heal", "de": "Bio-Rüstung\n+1 Max HP & Vollheilung", "uk": "Біо-броня\n+1 Max HP і повне HP"},
	"eu_r_dmg": {"en": "Hollow-Point\n+22% Bullet Damage", "de": "Hohlspitz\n+22% Schaden", "uk": "Посилені кулі\n+22% урону зброї"},
	"eu_r_pierce": {"en": "Armor-Piercing\n+1 Bullet Pierce", "de": "Panzerbrechend\n+1 Durchschlag", "uk": "Бронебійні\n+1 пробиття ворогів"},
	"eu_r_shield": {"en": "Kinetic Shield\nEnergy Shield (8s)", "de": "Kinetikschild\nEnergieschild (8s)", "uk": "Кінетичний щит\nЕнергощит (реген 8с)"},
	"eu_e_twin": {"en": "Twin Barrel\n+1 Extra Bullet / Shot", "de": "Doppellauf\n+1 Extra-Schuss", "uk": "Подвійний ствол\n+1 додаткова куля!"},
	"eu_e_vamp": {"en": "Vampiric Rounds\n+1 HP every 8 Kills", "de": "Vampirmunition\n+1 HP alle 8 Kills", "uk": "Вампірські кулі\n+1 HP за кожні 8 вбивств"},
	"eu_e_fury": {"en": "Overclock Core\n+35% Dmg & +18% RoF", "de": "Übertaktung\n+35% Sch. & +18% Rate", "uk": "Розгін ядра\n+35% урон і +18% темп"},
	"eu_l_explosive": {"en": "Explosive Rounds\n26px AoE Every Shot!", "de": "Explosivgeschosse\n26px AoE jeder Schuss!", "uk": "Вибухові набої\nВибух 26px кожним пострілом!"},
	"eu_l_titan": {"en": "Titan Suit\n+3 Max HP, Heal, +45% Dmg", "de": "Titan-Anzug\n+3 Max HP, Heil., +45% Sch.", "uk": "Костюм Титана\n+3 Max HP, повне HP, +45% урон"},
	"eu_m_godslayer": {"en": "GODSLAYER\n+80% Dmg, +35% RoF, +2 Pr.", "de": "GÖTTERTÖTER\n+80% Sch., +35% Rate, +2 D.", "uk": "ВБИВЦЯ БОГІВ\n+80% урон, +35% темп, +2 проб."},
	"eu_m_omega": {"en": "OMEGA BARRAGE\n+2 Bullets, AoE & +3 Max HP!", "de": "OMEGA-SALVE\n+2 Kugeln, AoE & +3 Max HP!", "uk": "ОМЕГА-ЗАЛП\n+2 кулі, вибухи і +3 Max HP!"},
	"menu_shop": {
		"en": "Base / Upgrades & Sector Select",
		"de": "Basis / Upgrades & Sektorwahl",
		"uk": "База / Апгрейди та вибір сектора",
	},
	"menu_new_game": {
		"en": "New Game (Reset Save)",
		"de": "Neues Spiel (Reset)",
		"uk": "Нова гра (Скинути сейв)",
	},
	"menu_new_game_confirm": {
		"en": "Sure? Click again to reset!",
		"de": "Sicher? Nochmals klicken!",
		"uk": "Точно скинути? Натисни ще раз!",
	},
	"menu_quit": {
		"en": "Quit Game",
		"de": "Beenden",
		"uk": "Вийти з гри",
	},
	"menu_save_header": {
		"en": "SAVED: Cleared %d/%d | Coins: %d | Kills: %d",
		"de": "GESPEICHERT: %d/%d geschafft | Münzen: %d | Kills: %d",
		"uk": "ЗБЕРЕЖЕНО: Пройдено %d/%d | Коїни: %d | Знищено: %d",
	},
	"menu_save_time": {
		"en": "Auto-save active | Last saved: %s",
		"de": "Auto-Speichern aktiv | Zuletzt: %s",
		"uk": "Автозбереження активне | Останній запис: %s",
	},
	"menu_save_auto": {
		"en": "automatically",
		"de": "automatisch",
		"uk": "автоматично",
	},
	"menu_fresh_header": {
		"en": "AUTO-SAVE ENABLED",
		"de": "AUTO-SPEICHERN AKTIV",
		"uk": "АВТОЗБЕРЕЖЕННЯ УВІМКНЕНО",
	},
	"menu_fresh_desc": {
		"en": "All cleared sectors, weapons, upgrades, and hero stats save automatically.",
		"de": "Alle Sektoren, Waffen, Upgrades und Werte werden automatisch gespeichert.",
		"uk": "Усі пройдені сектори, зброя, апгрейди та параметри героя зберігаються автоматично.",
	},
	"menu_fresh_footer": {
		"en": "Sectors 1-40 (Wilds + Infected City + Dump Metro + Laboratory)",
		"de": "Sektoren 1-40 (Wildnis + Infizierte Stadt + Müll-Metro + Labor)",
		"uk": "Сектори 1-40 (Природа + Заражене місто + Метро-звалище + Лабораторія)",
	},
	"lbl_music": {"en": "Music:", "de": "Musik:", "uk": "Музика:"},
	"lbl_sfx": {"en": "SFX:", "de": "Effekte:", "uk": "Ефекти:"},
	"lbl_music_short": {"en": "Mus:", "de": "Mus:", "uk": "Муз:"},
	"lbl_sfx_short": {"en": "SFX:", "de": "SFX:", "uk": "SFX:"},
	"lbl_lang": {"en": "Lang:", "de": "Sprache:", "uk": "Мова:"},

	# --- Hero Summary Tags ---
	"tag_xmas_rpg": {"en": "Festive RPG", "de": "Fest-RPG", "uk": "Новорічне РПГ"},
	"tag_minigun": {"en": "Minigun", "de": "Minigun", "uk": "Мініган"},
	"tag_champion": {"en": "[CHAMPION]", "de": "[CHAMPION]", "uk": "[ЧЕМПІОН]"},
	"tag_shield": {"en": "Shield Lv.%d", "de": "Schild Lv.%d", "uk": "Щит Lv.%d"},
	"tag_jetpack": {"en": "Jetpack", "de": "Jetpack", "uk": "Джетпак"},
	"tag_jetpack_mk2": {"en": "Jetpack Mk.II", "de": "Jetpack Mk.II", "uk": "Джетпак Mk.II"},
	"tag_slowmo": {"en": "Bullet-Time Lv.%d", "de": "Zeitlupe Lv.%d", "uk": "Bullet-Time Lv.%d"},
	"tag_dash": {"en": "Dash Lv.%d", "de": "Sprint Lv.%d", "uk": "Ривок Lv.%d"},
	"tag_magnet": {"en": "Magnet Lv.%d", "de": "Magnet Lv.%d", "uk": "Магніт Lv.%d"},
	"tag_ally": {"en": "Ally", "de": "Gefährte", "uk": "Напарник"},

	# --- Difficulty ---
	"diff_label": {"en": "Difficulty:", "de": "Stufe:", "uk": "Складність:"},
	"diff_normal": {"en": "Normal", "de": "Normal", "uk": "Нормальна"},
	"diff_hard": {"en": "Hard", "de": "Schwer", "uk": "Складна"},
	"diff_veteran": {"en": "Veteran", "de": "Veteran", "uk": "Ветеран"},
	"diff_btn_1": {"en": "1) Normal", "de": "1) Normal", "uk": "1) Нормальна"},
	"diff_btn_2": {"en": "2) Hard", "de": "2) Schwer", "uk": "2) Складна"},
	"diff_btn_3": {"en": "3) Veteran", "de": "3) Veteran", "uk": "3) Ветеран"},
	"diff_desc_normal": {
		"en": "NORMAL — 1.0x Enemy HP | 1/2 Player Dmg | 100% Coins",
		"de": "NORMAL — 1.0x Gegner-HP | 1/2 Schaden | 100% Münzen",
		"uk": "НОРМАЛЬНА — 1.0× HP ворогів | 1/2 урон по герою | 100% коїнів",
	},
	"diff_desc_hard": {
		"en": "HARD — 1.5x Enemy HP | 2/3 Player Dmg | 100% Coins",
		"de": "SCHWER — 1.5x Gegner-HP | 2/3 Schaden | 100% Münzen",
		"uk": "СКЛАДНА — 1.5× HP ворогів | 2/3 урон по герою | 100% коїнів",
	},
	"diff_desc_veteran": {
		"en": "VETERAN — 2.0x Enemy HP | 0.75x Shot Dmg | 2/4 Dmg | 50% Coins",
		"de": "VETERAN — 2.0x Gegner-HP | 0.75x Schuss | 2/4 Schaden | 50% Münzen",
		"uk": "ВЕТЕРАН — 2.0× HP ворогів | 0.75× урон куль | 2/4 урон | 50% коїнів",
	},

	# --- Shop / Base Screen ---
	"shop_title": {"en": "B.O.D. - Menu", "de": "B.O.D. - Menü", "uk": "B.O.D. - Меню"},
	"shop_title_ny": {"en": "B.O.D. - Menu", "de": "B.O.D. - Menü", "uk": "B.O.D. - Меню"},
	"shop_bank": {"en": "BANK: %d", "de": "BANK: %d", "uk": "БАНК: %d"},
	"shop_saved_tag": {"en": "Saved", "de": "Gespeichert", "uk": "Збережено"},
	"tab_b1": {"en": "BIOME 1: Wilds (1-10)", "de": "BIOM 1: Wildnis (1-10)", "uk": "БІОМ 1: Природа (1-10)"},
	"tab_b1_active": {"en": "BIOME 1: Wilds (1-10)", "de": "BIOM 1: Wildnis (1-10)", "uk": "БІОМ 1: Природа (1-10)"},
	"tab_b2": {"en": "BIOME 2: City (11-20)", "de": "BIOM 2: Stadt (11-20)", "uk": "БІОМ 2: Місто (11-20)"},
	"tab_b2_active": {"en": "BIOME 2: City (11-20)", "de": "BIOM 2: Stadt (11-20)", "uk": "БІОМ 2: Місто (11-20)"},
	"tab_b2_locked": {
		"en": "BIOME 2 (after Boss 1)",
		"de": "BIOM 2 (nach Boss 1)",
		"uk": "БІОМ 2 (після Боса 1)",
	},
	"sectors_b1_hdr": {
		"en": "BIOME 1 — INFECTED WILDS (SECTORS 1-10 + BOSS INTER VIRUS):",
		"de": "BIOM 1 — INFIZIERTE WILDNIS (SEKTOREN 1-10 + BOSS INTER VIRUS):",
		"uk": "БІОМ 1 — ЗАРАЖЕНА ПРИРОДА (СЕКТОРИ 1-10 + БОС INTER VIRUS):",
	},
	"sectors_b2_hdr": {
		"en": "BIOME 2 — INFECTED CITY (SECTORS 11-20 + BOSS 2 ARMORED APC):",
		"de": "BIOM 2 — INFIZIERTE STADT (SEKTOREN 11-20 + BOSS 2 PANZERWAGEN):",
		"uk": "БІОМ 2 — ЗАРАЖЕНЕ МІСТО (СЕКТОРИ 11-20 + БОС 2 БРОНЕМАШИНА):",
	},
	"tab_b3": {"en": "BIOME 3: Metro (21-30)", "de": "BIOM 3: Metro (21-30)", "uk": "БІОМ 3: Метро (21-30)"},
	"tab_b3_active": {"en": "BIOME 3: Metro (21-30)", "de": "BIOM 3: Metro (21-30)", "uk": "БІОМ 3: Метро (21-30)"},
	"tab_b3_locked": {
		"en": "BIOME 3 (after Boss 2)",
		"de": "BIOM 3 (nach Boss 2)",
		"uk": "БІОМ 3 (після Боса 2)",
	},
	"sectors_b3_hdr": {
		"en": "BIOME 3 — DUMP METRO (SECTORS 21-30 + BOSS 3 BROODMOTHER):",
		"de": "BIOM 3 — MÜLL-METRO (SEKTOREN 21-30 + BOSS 3 BRUTMUTTER):",
		"uk": "БІОМ 3 — МЕТРО-ЗВАЛИЩЕ (СЕКТОРИ 21-30 + БОС 3 МАТКА):",
	},
	"upg_hp_name": {"en": "HEALTH", "de": "LEBEN", "uk": "ЗДОРОВ'Я"},
	"upg_hp_info": {"en": "Max HP: %d (+%d/3)", "de": "Max. HP: %d (+%d/3)", "uk": "Макс. HP: %d (+%d/3)"},
	"upg_shield_name": {"en": "ENERGY SHIELD", "de": "ENERGIESCHILD", "uk": "ЕНЕРГОЩИТ"},
	"upg_shield_0": {"en": "Blocks 1 hit (14s)", "de": "Blockt 1 Treffer (14s)", "uk": "Блок 1 удару (14с)"},
	"upg_shield_1": {"en": "Lv.1 (14s -> 10s)", "de": "Lv.1 (14s -> 10s)", "uk": "Lv.1 (14с -> 10с)"},
	"upg_shield_2": {"en": "Lv.2 (regen 10s)", "de": "Lv.2 (Regen 10s)", "uk": "Lv.2 (реген 10с)"},
	"upg_shotgun_0": {"en": "5 pellets (22°)", "de": "5 Schrot (22°)", "uk": "5 дробин (22°)"},
	"upg_shotgun_1": {"en": "Unlocked [1-4]", "de": "Frei [1-4]", "uk": "Відкрито [1-4]"},
	"upg_jetpack_name": {"en": "JETPACK", "de": "JETPACK", "uk": "ДЖЕТПАК"},
	"upg_jetpack_0": {"en": "6.5s flight [Shift/RMB]", "de": "6.5s Flug [Shift/RMK]", "uk": "Політ 6.5с [Shift/ПКМ]"},
	"upg_jetpack_1": {"en": "6.5s [Shift/RMB]", "de": "6.5s [Shift/RMK]", "uk": "6.5с [Shift/ПКМ]"},
	"upg_jetpack_mk2_owned": {"en": "10s Mk.II!", "de": "10s Mk.II!", "uk": "10с Mk.II!"},
	"upg_kolo_name": {"en": "Kolomoychyk", "de": "Kolomoychyk", "uk": "Коломойчик"},
	"upg_kolo_info": {
		"en": "helped out — maybe another surprise?",
		"de": "geholfen — vielleicht noch eine Überraschung?",
		"uk": "допоміг а може ще сюрприз буде?",
	},
	"upg_rail_name": {"en": "RAIL-PULSE (NEW)", "de": "RAIL-PULSE (NEU)", "uk": "RAIL-PULSE (NEW)"},
	"upg_rail_0": {"en": "3 dmg, pierces 1 foe", "de": "3 Sch., durchschlägt 1", "uk": "3 урон, пробиття 1"},
	"upg_rail_1": {"en": "Mk.1 -> Mk.2 (4 dmg, p.2)", "de": "Mk.1 -> Mk.2 (4 Sch., p.2)", "uk": "Mk.1 -> Mk.2 (4 ур., пр.2)"},
	"upg_rail_2": {"en": "Mk.2 -> Mk.3 (5 dmg, p.3)", "de": "Mk.2 -> Mk.3 (5 Sch., p.3)", "uk": "Mk.2 -> Mk.3 (5 ур., пр.3)"},
	"upg_rail_3": {"en": "Mk.3 MAX (5 dmg, p.3)", "de": "Mk.3 MAX (5 Sch., p.3)", "uk": "Mk.3 МАКС (5 ур., пр.3)"},
	"upg_slowmo_name": {"en": "BULLET-TIME [Q]", "de": "ZEITLUPE [Q]", "uk": "BULLET-TIME [Q]"},
	"upg_slowmo_0": {"en": "0.35x foes (3.5s, CD 14s)", "de": "0.35x Zeit (3.5s, CD 14s)", "uk": "0.35× час (3.5с, КД 14с)"},
	"upg_slowmo_1": {"en": "Lv.1 -> Lv.2 (5.0s, CD 10s)", "de": "Lv.1 -> Lv.2 (5.0s, CD 10s)", "uk": "Lv.1 -> Lv.2 (5.0с, КД 10с)"},
	"upg_slowmo_2": {"en": "Lv.2 MAX (5.0s, CD 10s)", "de": "Lv.2 MAX (5.0s, CD 10s)", "uk": "Lv.2 МАКС (5.0с, КД 10с)"},
	"upg_dash_name": {"en": "DASH + SPRINT [C]", "de": "DASH + SPRINT [C]", "uk": "РИВОК+СПРИНТ [C]"},
	"upg_dash_0": {"en": "+18% speed + dash (i-frames)", "de": "+18% Tempo + Dash", "uk": "+18% біг + ривок (i-frames)"},
	"upg_dash_1": {"en": "Lv.1 -> Lv.2 (+30%, CD 1.4s)", "de": "Lv.1 -> Lv.2 (+30%, CD 1.4s)", "uk": "Lv.1 -> Lv.2 (+30%, КД 1.4с)"},
	"upg_dash_2": {"en": "Lv.2 MAX (+30%, CD 1.4s)", "de": "Lv.2 MAX (+30%, CD 1.4s)", "uk": "Lv.2 МАКС (+30%, КД 1.4с)"},
	"upg_jpmk2_name": {"en": "JETPACK MK.II", "de": "JETPACK MK.II", "uk": "ДЖЕТПАК MK.II"},
	"upg_jpmk2_need": {"en": "Buy Biome 1 Jetpack first", "de": "Erst Biom-1-Jetpack kaufen", "uk": "Спочатку купи Джетпак B1"},
	"upg_jpmk2_0": {"en": "10s flight, 1.1s charge", "de": "10s Flug, 1.1s Laden", "uk": "10с політ, 1.1с заряд"},
	"upg_jpmk2_1": {"en": "10s flight / 1.1s charge", "de": "10s Flug / 1.1s Laden", "uk": "10с політ / 1.1с заряд"},
	"upg_mag_name": {"en": "BIO-MAGNET", "de": "BIO-MAGNET", "uk": "БІО-МАГНІТ"},
	"upg_mag_0": {"en": "160px radius + 25% coins", "de": "160px Radius + 25% Münzen", "uk": "Радіус 160px + 25% коїн"},
	"upg_mag_1": {"en": "Lv.1 -> Lv.2 (240px + 50%)", "de": "Lv.1 -> Lv.2 (240px + 50%)", "uk": "Lv.1 -> Lv.2 (240px + 50%)"},
	"upg_mag_2": {"en": "Lv.2 MAX (240px + 50%)", "de": "Lv.2 MAX (240px + 50%)", "uk": "Lv.2 МАКС (240px + 50%)"},
	"upg_mg_name": {"en": "MINIGUN", "de": "MINIGUN", "uk": "МІНІГАН"},
	"upg_mg_1": {"en": "Mk.1->2 (13d, 26m, 4s)", "de": "Mk.1->2 (13S, 26M, 4s)", "uk": "Mk.1->2 (13ур, 26п, 4с)"},
	"upg_mg_2": {"en": "Mk.2->3 (16d, 32m, AoE)", "de": "Mk.2->3 (16S, 32M, AoE)", "uk": "Mk.2->3 (16ур, 32п, AoE)"},
	"upg_mg_3": {"en": "Mk.3 MAX (16d, 32m, AoE)", "de": "Mk.3 MAX (16S, 32M, AoE)", "uk": "Mk.3 МАКС (16ур, 32п, AoE)"},
	"btn_max": {"en": "MAX", "de": "MAX", "uk": "МАКС."},
	"btn_bought": {"en": "OWNED", "de": "GEKAUFT", "uk": "КУПЛЕНО"},
	"btn_buy_cost": {"en": "Buy (%d)", "de": "Kaufen (%d)", "uk": "Купити (%d)"},
	"btn_buy_mk1": {"en": "Buy Mk.1 (%d)", "de": "Mk.1 (%d)", "uk": "Купити Mk.1 (%d)"},
	"btn_menu": {"en": "Menu", "de": "Menü", "uk": "Меню"},
	"btn_reset": {"en": "Reset", "de": "Reset", "uk": "Скинути"},
	"btn_reset_sure": {"en": "Sure?", "de": "Sicher?", "uk": "Точно?"},
	"lbl_codes": {"en": "Codes:", "de": "Codes:", "uk": "Коди:"},
	"btn_play_sector": {"en": "Play: Sector %d", "de": "Spielen: Sektor %d", "uk": "Грати: Сектор %d"},

	# --- Secret Codes Feedback ---
	"code_sguvno_on": {"en": "Code Sguvno: ON!", "de": "Code Sguvno: AN!", "uk": "Код Sguvno: УВІМКНЕНО!"},
	"code_sguvno_off": {"en": "Code Sguvno: OFF", "de": "Code Sguvno: AUS", "uk": "Код Sguvno: ВИМКНЕНО"},
	"code_platon": {
		"en": "Secret active! Check the 1st pit in Sector 9...",
		"de": "Geheimnis aktiv! Prüfe die 1. Grube in Sektor 9...",
		"uk": "Секрет активовано! Перевір 1-шу яму на Секторі 9...",
	},
	"code_platon_off": {"en": "Code platonluchuyfr: OFF", "de": "Code platonluchuyfr: AUS", "uk": "Код platonluchuyfr: ВИМКНЕНО"},
	"code_mama_on": {
		"en": "Code mamamimi: MAMA JOINED! (Slipper every 10s)",
		"de": "Code mamamimi: MAMA HILFT! (Pantoffel alle 10s)",
		"uk": "Код mamamimi: МАМА В КОМАНДІ! (Тапок раз на 10с)",
	},
	"code_mama_off": {"en": "Code mamamimi: OFF", "de": "Code mamamimi: AUS", "uk": "Код mamamimi: ВИМКНЕНО"},
	"code_grid_on": {"en": "Code grid: ON!", "de": "Code grid: AN!", "uk": "Код grid: УВІМКНЕНО!"},
	"code_grid_off": {"en": "Code grid: OFF", "de": "Code grid: AUS", "uk": "Код grid: ВИМКНЕНО"},
	"code_kirieshki": {
		"en": "You must be a master of the game to earn the best.",
		"de": "Du musst ein Meister des Spiels sein, um das Beste zu verdienen.",
		"uk": "Треба бути майстром гри, щоб найкраще отримати.",
	},
	"code_kirieshki_off": {"en": "Code kirieshki: OFF", "de": "Code kirieshki: AUS", "uk": "Код kirieshki: ВИМКНЕНО"},
	"code_unknown": {"en": "Unknown code: '%s'", "de": "Unbekannter Code: '%s'", "uk": "Невідомий код: '%s'"},

	# --- Kirieshki Secret Questline (Veteran 20/20 -> Hell 1-3 -> Boss Hell Lord) ---
	"vet_progress": {
		"en": "Vet Bosses: %d/2 (S10 & S20)",
		"de": "Vet-Bosse: %d/2 (S10 & S20)",
		"uk": "Вет-Боси: %d/2 (С10 і С20)",
	},
	"btn_portal_hell": {
		"en": "HELL (%d/3)",
		"de": "HÖLLE (%d/3)",
		"uk": "ПЕКЛО (%d/3)",
	},
	"btn_portal_halloween": {
		"en": "Halloween Room",
		"de": "Halloween-Raum",
		"uk": "Гелловін-кімната",
	},
	"btn_portal_goblin": {
		"en": "Goblin Lair",
		"de": "Goblin-Versteck",
		"uk": "Лігво Гобліна",
	},
	"hell_title_1": {
		"en": "HELL I — Obsidian Crags",
		"de": "HÖLLE I — Obsidianklippen",
		"uk": "ПЕКЛО I — Обсидіанові кручі",
	},
	"hell_title_2": {
		"en": "HELL II — Magma Catacombs",
		"de": "HÖLLE II — Magma-Katakomben",
		"uk": "ПЕКЛО II — Катакомби магми",
	},
	"hell_title_3": {
		"en": "HELL III — Skull Throne (HELL LORD)",
		"de": "HÖLLE III — Schädelthron (HÖLLENLORD)",
		"uk": "ПЕКЛО III — Трон Черепів (ЛОРД ПЕКЛА)",
	},
	"hell_hint_1": {
		"en": "HELL I: Watch for fast Dagger Imps and boiling lava pits! Reach the portal!",
		"de": "HÖLLE I: Vorsicht vor Dolch-Imps und Lavagruben! Erreiche das Portal!",
		"uk": "ПЕКЛО I: Стережися швидких демонів із ножами та лави! Дійди до порталу!",
	},
	"hell_hint_2": {
		"en": "HELL II: Winged Demons hover in short bursts and spit sulfur orbs! Clear all demons!",
		"de": "HÖLLE II: Geflügelte Dämonen schweben kurz und speien Feuerkugeln! Besiege alle!",
		"uk": "ПЕКЛО II: Крилаті демони підлітають і плюють сіркою! Знищ усіх демонів!",
	},
	"hell_hint_3": {
		"en": "HELL LORD: Jump over sword waves, dodge falling magma & glowing lava geysers!",
		"de": "HÖLLENLORD: Spring über Schwertwellen, weiche Magma & Lavageysiren aus!",
		"uk": "ЛОРД ПЕКЛА: Перестрибуй хвилі меча, ухиляйся від магми й лавових гейзерів!",
	},
	"obj_hell_boss": {
		"en": "HELL BOSS: DEFEAT THE HELL LORD",
		"de": "HÖLLENBOSS: BESIEGE DEN HÖLLENLORD",
		"uk": "БОС ПЕКЛА: ПЕРЕМОГТИ ЛОРДА",
	},
	"win_hell_boss": {
		"en": "HELL LORD DEFEATED! HALLOWEEN ROOM UNLOCKED!",
		"de": "HÖLLENLORD BESIEGT! HALLOWEEN-RAUM FREIGESCHALTET!",
		"uk": "ЛОРДА ПЕКЛА ПЕРЕМОЖЕНО! ВІДКРИТО ГЕЛЛОВІН-КІМНАТУ!",
	},
	"boss_hell_name": {
		"en": "HELL LORD",
		"de": "HÖLLENLORD",
		"uk": "ЛОРД ПЕКЛА",
	},
	"hell_warn_cleave": {
		"en": "[!] FLAMING GREATSWORD CLEAVE!",
		"de": "[!] FLAMMENSCHWERT-HIEB!",
		"uk": "[!] ВОГНЯНИЙ РОЗМАХ МЕЧА!",
	},
	"hell_warn_hover": {
		"en": "[!] HELL LORD TAKES FLIGHT — MAGMA RAIN!",
		"de": "[!] HÖLLENLORD FLIEGT — MAGMAREGEN!",
		"uk": "[!] ЛОРД ПЕКЛА ЗЛІТАЄ — ДОЩ ІЗ МАГМИ!",
	},
	"hell_warn_geysers": {
		"en": "[!] LAVA GEYSERS ERUPTING — MOVE!",
		"de": "[!] LAVAGEYSIRE BRECHEN AUS — WEG DA!",
		"uk": "[!] ЛАВОВІ ГЕЙЗЕРИ — ВІДХОДЬ!",
	},
	"toast_hell_unlocked": {
		"en": "VETERAN BOSSES CLEARED (2/2)! TELEPORTING TO HELL...",
		"de": "VETERAN-BOSSE BESIEGT (2/2)! TELEPORT IN DIE HÖLLE...",
		"uk": "БОСІВ ВЕТЕРАНА ЗДОЛАНО (2/2)! ТЕЛЕПОРТАЦІЯ В ПЕКЛО...",
	},
	# --- Halloween Trophy Room, Goblin Cutscene & Goblin Lair (M5.2B) ---
	"hw_title": {
		"en": "HALLOWEEN TROPHY ROOM",
		"de": "HALLOWEEN-TROPHÄENRAUM",
		"uk": "ГЕЛЛОВІН-КІМНАТА",
	},
	"hw_buy_prompt": {
		"en": "Buy weapon? [E] (1000 coins)",
		"de": "Waffe kaufen? [E] (1000 Münzen)",
		"uk": "Купити зброю? [E] (1000 коїнів)",
	},
	"hw_no_coins": {
		"en": "Not enough coins (need 1000)! Returning to Shop...",
		"de": "Zu wenig Münzen (1000 nötig)! Zurück zum Shop...",
		"uk": "Недостатньо коїнів (потрібно 1000)! Телепорт у Магазин...",
	},
	"hw_hero_hey": {
		"en": "\"Hey, that's mine!\"",
		"de": "\"Hey, das gehört mir!\"",
		"uk": "«Гей, це моє!»",
	},
	"hw_goblin_laugh": {
		"en": "\"Hehehe! Mine now!\"",
		"de": "\"Hehehe! Jetzt meins!\"",
		"uk": "«Хе-хе-хе! Тепер моє!»",
	},
	"goblin_lair_title": {
		"en": "GOBLIN LAIR — GRAND GOBLIN LORD",
		"de": "GOBLIN-VERSTECK — GROSSER GOBLIN-LORD",
		"uk": "ЛІГВО ГОБЛІНА — ЛОРД ВЕЛИКИЙ ГОБЛІН",
	},
	"goblin_lair_hint": {
		"en": "GOBLIN LORD: Dodge stolen Minigun bursts & bombs! Strike during his reload!",
		"de": "GOBLIN-LORD: Weiche Minigun-Salven & Bomben aus! Greif beim Nachladen an!",
		"uk": "ЛОРД ГОБЛІН: Ухиляйся від черг Мінігана й бомб! Бий під час його перезарядки!",
	},
	"goblin_intro_line": {
		"en": "\"If you want yours back, you have to go through me!\"",
		"de": "\"Wenn du deins zurückwillst, musst du an mir vorbei!\"",
		"uk": "«Якщо ти хочеш своє дістати, то треба пройти через мене!»",
	},
	"boss_goblin_name": {
		"en": "GRAND GOBLIN LORD",
		"de": "GROSSER GOBLIN-LORD",
		"uk": "ЛОРД ВЕЛИКИЙ ГОБЛІН",
	},
	"obj_goblin_boss": {
		"en": "GOBLIN LAIR: DEFEAT THE GRAND GOBLIN LORD",
		"de": "GOBLIN-VERSTECK: BESIEGE DEN GOBLIN-LORD",
		"uk": "ЛІГВО ГОБЛІНА: ПЕРЕМОГТИ ЛОРДА ГОБЛІНА",
	},
	"win_goblin_boss": {
		"en": "GOBLIN LORD DEFEATED! MINIGUN & HORSEMAN ARENA UNLOCKED!",
		"de": "GOBLIN-LORD BESIEGT! MINIGUN & REITER-ARENA FREI!",
		"uk": "ЛОРДА ГОБЛІНА ПЕРЕМОЖЕНО! ВІДКРИТО МІНІГАН І ВЕРШНИКА!",
	},
	"goblin_warn_burst": {
		"en": "[!] STOLEN MINIGUN BURST — DODGE!",
		"de": "[!] MINIGUN-SALVE — AUSWEICHEN!",
		"uk": "[!] ЧЕРГА З МІНІГАНА — УХИЛЯЙСЯ!",
	},
	"goblin_warn_bombs": {
		"en": "[!] GOBLIN BOMBS INCOMING!",
		"de": "[!] GOBLIN-BOMBEN IM ANFLUG!",
		"uk": "[!] ЛЕТЯТЬ ГОБЛІНСЬКІ БОМБИ!",
	},
	# --- Ultimate Secret Boss: Headless Horseman (v1.5) ---
	"btn_portal_horseman": {
		"en": "HORSEMAN",
		"de": "REITER",
		"uk": "ВЕРШНИК",
	},
	"btn_portal_horseman_won": {
		"en": "HORSEMAN",
		"de": "REITER",
		"uk": "ВЕРШНИК",
	},
	"horseman_arena_title": {
		"en": "HALLOWEEN HALL — HEADLESS HORSEMAN",
		"de": "HALLOWEEN-HALLE — KOPFLOSER REITER",
		"uk": "ГЕЛЛОВІН-ЗАЛА — ВЕРШНИК БЕЗ ГОЛОВИ",
	},
	"horseman_arena_hint": {
		"en": "HEADLESS HORSEMAN: Jump over fiery hoof shockwaves & pumpkins — punish his stagger!",
		"de": "KOPFLOSER REITER: Spring über Huf-Schockwellen & Kürbisse — nutze seine Pause!",
		"uk": "ВЕРШНИК БЕЗ ГОЛОВИ: Перестрибуй вогняні хвилі копит і гарбузи — бий у вікні перепочинку!",
	},
	"boss_horseman_name": {
		"en": "HEADLESS HORSEMAN",
		"de": "KOPFLOSER REITER",
		"uk": "ВЕРШНИК БЕЗ ГОЛОВИ",
	},
	"obj_horseman_boss": {
		"en": "ULTIMATE BOSS: DEFEAT THE HEADLESS HORSEMAN",
		"de": "ULTIMATIVER BOSS: BESIEGE DEN KOPFLOSEN REITER",
		"uk": "СУПЕРБОС: ПЕРЕМОГТИ ВЕРШНИКА БЕЗ ГОЛОВИ",
	},
	"win_horseman_boss": {
		"en": "HEADLESS HORSEMAN DEFEATED! +2 MAX HP, 2.2s RELOAD & +2000 COINS!",
		"de": "KOPFLOSER REITER BESIEGT! +2 MAX HP, 2.2s LADEN & +2000 MÜNZEN!",
		"uk": "ВЕРШНИКА ПЕРЕМОЖЕНО! +2 MAX HP, 2.2с ПЕРЕЗАРЯДКА І +2000 КОЇНІВ!",
	},
	"horseman_intro_line": {
		"en": "\"Your weapon is forged... now face the Headless Horseman!\"",
		"de": "\"Deine Waffe ist geschmiedet... stell dich dem Kopflosen Reiter!\"",
		"uk": "«Твоя зброя загартована... тепер бийся з Вершником без голови!»",
	},
	"horseman_warn_leap": {
		"en": "[!] STALLION THUNDER LEAP — JUMP THE SHOCKWAVES!",
		"de": "[!] DONNERSPRUNG — SPRING ÜBER DIE SCHOCKWELLEN!",
		"uk": "[!] ГРОМОВИЙ СТРИБОК КОНЯ — ПЕРЕСТРИБУЙ ХВИЛІ!",
	},
	"horseman_warn_charge": {
		"en": "[!] SPECTRAL SABRE CHARGE!",
		"de": "[!] GEISTERSÄBEL-ANSTURM!",
		"uk": "[!] ГАЛОП-ТАРАН ШАБЛЕЮ!",
	},
	"horseman_warn_pumpkins": {
		"en": "[!] BLAZING PUMPKIN BARRAGE!",
		"de": "[!] FLAMMENDE KÜRBIS-SALVE!",
		"uk": "[!] ЗАЛП ПАЛАЮЧИХ ГАРБУЗІВ!",
	},

	# --- HUD & Pause ---
	"hud_shield_ready": {"en": "SHIELD Lv.%d: READY", "de": "SCHILD Lv.%d: BEREIT", "uk": "ЩИТ Lv.%d: АКТИВНИЙ"},
	"hud_shield_charge": {"en": "SHIELD Lv.%d: %d%%", "de": "SCHILD Lv.%d: %d%%", "uk": "ЩИТ Lv.%d: ЗАРЯД %d%%"},
	"hud_coins": {"en": "COINS: %d (+%d)", "de": "MÜNZEN: %d (+%d)", "uk": "КОЇНИ: %d (+%d)"},
	"hud_weapon": {"en": "WEAPON: %s", "de": "WAFFE: %s", "uk": "ЗБРОЯ: %s"},
	"hud_weapon_ammo": {"en": "WEAPON: %s [%d/%d]", "de": "WAFFE: %s [%d/%d]", "uk": "ЗБРОЯ: %s [%d/%d]"},
	"hud_weapon_reload": {"en": "WEAPON: %s [RELOAD %.1fs]", "de": "WAFFE: %s [LADEN %.1fs]", "uk": "ЗБРОЯ: %s [ПЕРЕЗАРЯДКА %.1fс]"},
	"hud_enemies": {"en": "ENEMIES: %d/%d", "de": "GEGNER: %d/%d", "uk": "ВОРОГИ: %d/%d"},
	"hud_time_active": {"en": "[Q] TIME: %d%%", "de": "[Q] ZEIT: %d%%", "uk": "[Q] ЧАС: %d%%"},
	"hud_time_ready": {"en": "[Q] TIME: READY", "de": "[Q] ZEIT: BEREIT", "uk": "[Q] ЧАС: ГОТОВО"},
	"hud_dash_ready": {"en": "[C] DASH: READY", "de": "[C] DASH: BEREIT", "uk": "[C] РИВОК: ГОТОВО"},
	"hud_dash_cd": {"en": "[C] DASH: %d%%", "de": "[C] DASH: %d%%", "uk": "[C] РИВОК: %d%%"},
	"hud_armor": {"en": "ARMOR: x%d", "de": "PANZER: x%d", "uk": "БРОНЯ: x%d"},
	"toast_dark_heart": {
		"en": "BIO-HEART: +2 HP / OVERHEAL!",
		"de": "BIO-HERZ: +2 HP / ÜBERHEILUNG!",
		"uk": "БІО-СЕРЦЕ: +2 HP / НАД-ЖИТТЯ!",
	},
	"toast_dark_armor": {
		"en": "NANO-ARMOR: +%d HIT BLOCKS!",
		"de": "NANO-PANZER: +%d TREFFER-SCHUTZ!",
		"uk": "БРОНЕПЛАСТИНА: +%d БЛОКИ УДАРІВ!",
	},
	"toast_dark_coins": {
		"en": "DARK CACHE: +%d COINS!",
		"de": "GEHEIMVERSTECK: +%d MÜNZEN!",
		"uk": "ТАЄМНА СХОВАНКА: +%d КОЇНІВ!",
	},
	"hud_saved": {"en": "Progress Saved", "de": "Gespeichert", "uk": "Прогрес збережено"},
	"obj_reach_exit": {"en": "GOAL: REACH THE BEACON", "de": "ZIEL: LEUCHTFEUER ERREICHEN", "uk": "МЕТА: ДІЙТИ ДО МАЯКА"},
	"obj_eliminate": {"en": "GOAL: CLEAR THE SECTOR", "de": "ZIEL: SEKTOR SÄUBERN", "uk": "МЕТА: ЗАЧИСТИТИ СЕКТОР"},
	"obj_delivery": {"en": "GOAL: DELIVER MEDICINE TO BEACON", "de": "ZIEL: ARZNEI ABLIEFERN", "uk": "МЕТА: ДОСТАВИТИ ЛІКИ ДО МАЯКА"},
	"obj_boss1": {"en": "BIOME 1 BOSS: DESTROY INTER VIRUS", "de": "BIOM 1 BOSS: INTER VIRUS BESIEGEN", "uk": "БОС БІОМУ 1: ЗНИЩИТИ INTER VIRUS"},
	"obj_boss2": {"en": "BIOME 2 BOSS: DESTROY ARMORED APC", "de": "BIOM 2 BOSS: PANZERWAGEN ZERSTÖREN", "uk": "БОС БІОМУ 2: ЗНИЩИТИ БРОНЕМАШИНУ"},
	"obj_boss3": {"en": "BIOME 3 BOSS: DESTROY THE BROODMOTHER", "de": "BIOM 3 BOSS: BRUTMUTTER ZERSTÖREN", "uk": "БОС БІОМУ 3: ЗНИЩИТИ МАТКУ"},
	"win_sector": {"en": "SECTOR CLEARED", "de": "SEKTOR GESCHAFFT", "uk": "СЕКТОР ПРОЙДЕНО"},
	"win_boss1": {"en": "BIOME 1 CLEARED! INTER VIRUS DEFEATED!", "de": "BIOM 1 GESCHAFFT! INTER VIRUS BESIEGT!", "uk": "БІОМ 1 ЗАВЕРШЕНО! БОС INTER VIRUS ЗНИЩЕНИЙ!"},
	"win_boss2": {"en": "BIOME 2 CLEARED! ARMORED APC DESTROYED!", "de": "BIOM 2 GESCHAFFT! PANZERWAGEN ZERSTÖRT!", "uk": "БІОМ 2 ЗАВЕРШЕНО! ВІЙСЬКОВУ БРОНЕМАШИНУ ЗНИЩЕНО!"},
	"win_boss3": {"en": "BIOME 3 CLEARED! BROODMOTHER DESTROYED!", "de": "BIOM 3 GESCHAFFT! BRUTMUTTER ZERSTÖRT!", "uk": "БІОМ 3 ЗАВЕРШЕНО! МАТКУ ЗНИЩЕНО!"},
	"gameover_title": {"en": "FATAL INFECTION", "de": "TÖDLICHE INFEKTION", "uk": "ЗАРАЖЕННЯ ФАТАЛЬНЕ"},
	"gameover_delivery": {
		"en": "MEDICINE DESTROYED TWICE — MISSION FAILED",
		"de": "ARZNEI 2x ZERSTÖRT — FEHLGESCHLAGEN",
		"uk": "ВАНТАЖ ЗНИЩЕНО ДВІЧІ — МІСІЮ ПРОВАЛЕНО",
	},
	"win_details": {
		"en": "Enemies: %d/%d | Banked: +%d coins (Bank: %d)",
		"de": "Gegner: %d/%d | Erhalten: +%d Münzen (Bank: %d)",
		"uk": "Ворогів: %d/%d | Зараховано: +%d коїнів (Банк: %d)",
	},
	"lose_details": {
		"en": "Enemies: %d/%d | Lost run coins: %d",
		"de": "Gegner: %d/%d | Verlorene Münzen: %d",
		"uk": "Ворогів: %d/%d | Втрачено коїнів забігу: %d",
	},
	"btn_next_sector": {"en": "Next Sector", "de": "Nächster Sektor", "uk": "Наступний сектор"},
	"btn_base_shop": {"en": "Base / Upgrades", "de": "Basis / Upgrades", "uk": "База / Апгрейди"},
	"btn_retry": {"en": "Retry (R)", "de": "Nochmal (R)", "uk": "Повторити (R)"},
	"deliv_carried": {
		"en": "MEDICINE ON BACK (%d/%d HP | Tries: %d)  %s BEACON (%dm) [E: drop]",
		"de": "ARZNEI (%d/%d HP | Versuche: %d)  %s ZIEL (%dm) [E: ablegen]",
		"uk": "ЛІКИ НА СПИНІ (%d/%d HP | Спроб: %d)  %s ДО МАЯКА (%dм) [E: поставити]",
	},
	"deliv_ground": {
		"en": "MEDICINE ON GROUND (%d/%d HP | Tries: %d)  %s CARGO (%dm)",
		"de": "ARZNEI AM BODEN (%d/%d HP | Versuche: %d)  %s KISTE (%dm)",
		"uk": "ЛІКИ НА ЗЕМЛІ (%d/%d HP | Спроб: %d)  %s ВАНТАЖ (%dм)",
	},
	"toast_checkpoint": {
		"en": "CHECKPOINT ACTIVATED!",
		"de": "CHECKPOINT AKTIVIERT!",
		"uk": "ЧЕКПОІНТ АКТИВОВАНО!",
	},
	"toast_checkpoint_respawn": {
		"en": "RESPAWNED AT CHECKPOINT (%d left)",
		"de": "AM CHECKPOINT WIEDERBELEBT (%d übrig)",
		"uk": "ВІДРОДЖЕННЯ НА ЧЕКПОІНТІ (лишилось: %d)",
	},
	"toast_gate_opened": {
		"en": "PASSAGE UNLOCKED!",
		"de": "DURCHGANG GEÖFFNET!",
		"uk": "ПРОХІД ВІДКРИТО!",
	},
	"hud_next_foe": {
		"en": "REMAINING FOE: %s (%dm)",
		"de": "LETZTER GEGNER: %s (%dm)",
		"uk": "ВОРОГ ПОРУЧ: %s (%dм)",
	},
	"prompt_lever": {
		"en": "[E] Pull Lever",
		"de": "[E] Hebel ziehen",
		"uk": "[E] Важіль",
	},
	"prompt_generator": {
		"en": "[E] Start Generator",
		"de": "[E] Generator starten",
		"uk": "[E] Запустити генератор",
	},
	"toast_generator_on": {
		"en": "GENERATOR ONLINE — GATE OPEN",
		"de": "GENERATOR LÄUFT — TOR OFFEN",
		"uk": "ГЕНЕРАТОР ПРАЦЮЄ — БРАМУ ВІДКРИТО",
	},
	"toast_web_anchor_broken": {
		"en": "ANCHOR TORN — SPIDERS OUT!",
		"de": "ANKER GERISSEN — SPINNEN RAUS!",
		"uk": "ЯКІР ЗІРВАНО — ПАВУКИ ВИЛІЗЛИ!",
	},
	"toast_web_gate_opened": {
		"en": "WEB GATE DOWN — EXIT OPEN",
		"de": "NETZTOR GEFALLEN — AUSGANG OFFEN",
		"uk": "ПАВУТИННУ БРАМУ ЗНЯТО — ВИХІД ВІДКРИТО",
	},
	"field_log_1": {
		"en": "LOG #01: 'Bunker sealed 50 yrs ago. Zero bodies inside. Where did everyone go?'",
		"de": "LOG #01: 'Bunker vor 50 J. versiegelt. Keine Leichen drin. Wo sind alle?'",
		"uk": "ЗАПИС #01: «Бункер закрили 50 р. тому. Всередині жодного тіла. Куди всі зникли?»",
	},
	"field_log_2": {
		"en": "LOG #02: 'Operative Lena felt a tiny prick on her sleeve. Suit scan showed 0% breach...'",
		"de": "LOG #02: 'Soldatin Lena spürte einen winzigen Stich am Ärmel. Scan zeigte 0% Leck...'",
		"uk": "ЗАПИС #02: «Боєць Лена відчула легкий укол на рукаві. Сканер показав цілісність...»",
	},
	"field_log_3": {
		"en": "LOG #03 (Zaporizhzhia): 'DniproHES cordon failed. Immune survivors regrouping near the bridge.'",
		"de": "LOG #03 (Saporischschja): 'DniproHES-Sperre fiel. Immune sammeln sich an der Brücke.'",
		"uk": "ЗАПИС #03 (Запоріжжя): «Кордон біля ДніпроГЕС прорвано. Імунні тримаються біля мосту.»",
	},
	"field_log_4": {
		"en": "LOG #04: 'Bridge lost. We are going down into the metro. The formula is still in lab BIO-04.'",
		"de": "LOG #04: 'Brücke verloren. Wir gehen in die Metro. Die Formel liegt noch in Labor BIO-04.'",
		"uk": "ЗАПИС #04: «Міст утрачено. Ідемо вниз, у метро. Формула досі в лабораторії БІО-04.»",
	},
	"toast_log_reward": {
		"en": "+%d coins",
		"de": "+%d Münzen",
		"uk": "+%d коїнів",
	},
	"prompt_radio": {
		"en": "[E] Field Log",
		"de": "[E] Funklog",
		"uk": "[E] Запис",
	},
	"toast_need_cargo": {
		"en": "PICK UP THE MEDICINE CONTAINER FIRST!",
		"de": "HEBE ZUERST DIE ARZNEI AUF!",
		"uk": "СПОЧАТКУ ПІДБЕРИ КОНТЕЙНЕР ІЗ ЛІКАМИ!",
	},
	"toast_cargo_respawn": {
		"en": "CARGO DESTROYED! SECOND CHANCE — NEW SPAWN POINT!",
		"de": "KISTE ZERSTÖRT! ZWEITE CHANCE — NEUER SPAWNPUNKT!",
		"uk": "ВАНТАЖ ЗНИЩЕНО! ДРУГИЙ ШАНС — НОВА ТОЧКА СПАВНУ!",
	},
	"pause_title": {"en": "PAUSED", "de": "PAUSE", "uk": "ПАУЗА"},
	"pause_stats": {
		"en": "Cleared: %d/%d | Bank: %d coins\n%s",
		"de": "Geschafft: %d/%d | Bank: %d Münzen\n%s",
		"uk": "Пройдено: %d/%d | Банк: %d коїнів\n%s",
	},
	"pause_resume": {"en": "Resume [ESC]", "de": "Weiter [ESC]", "uk": "Продовжити [ESC]"},
	"pause_shop": {"en": "Base / Upgrades (Save)", "de": "Basis / Upgrades (Speichern)", "uk": "База / Апгрейди (Зберегти)"},
	"pause_retry": {"en": "Restart Sector", "de": "Sektor neu starten", "uk": "Повторити сектор"},
	"pause_menu": {"en": "Main Menu (Save)", "de": "Hauptmenü (Speichern)", "uk": "Головне меню (Зберегти)"},

	# --- Bosses & Warnings ---
	"boss1_name": {"en": "INTER VIRUS (BIOME 1)", "de": "INTER VIRUS (BIOM 1)", "uk": "INTER VIRUS (БІОМ 1)"},
	"boss2_name": {"en": "ARMORED APC (BIOME 2)", "de": "PANZERWAGEN (BIOM 2)", "uk": "БРОНЕМАШИНА (БІОМ 2)"},
	"boss3_name": {"en": "BROODMOTHER (BIOME 3)", "de": "BRUTMUTTER (BIOM 3)", "uk": "МАТКА (БІОМ 3)"},
	"boss3_warn_web": {
		"en": "[!] BROODMOTHER SPITS WEBS — KEEP MOVING!",
		"de": "[!] BRUTMUTTER SPEIT NETZE — IN BEWEGUNG BLEIBEN!",
		"uk": "[!] МАТКА ПЛЮЄ ПАВУТИННЯМ — РУХАЙСЯ!",
	},
	"boss3_warn_bite": {
		"en": "[!] SHE LUNGES — JUMP OR DASH BACK!",
		"de": "[!] SIE SPRINGT ZU — SPRING ODER WEICH AUS!",
		"uk": "[!] МАТКА КИДАЄТЬСЯ — СТРИБАЙ АБО ВІДСКОЧ!",
	},
	"boss3_warn_climb": {
		"en": "[!] SHE CLIMBS TO THE CEILING",
		"de": "[!] SIE KLETTERT AN DIE DECKE",
		"uk": "[!] МАТКА ЛІЗЕ НА СТЕЛЮ",
	},
	"boss3_warn_drop": {
		"en": "[!] SHE DROPS — LEAVE THE MARK!",
		"de": "[!] SIE LÄSST SICH FALLEN — RAUS AUS DER ZONE!",
		"uk": "[!] МАТКА ПАДАЄ — ТІКАЙ З МІТКИ!",
	},
	"prompt_use": {
		"en": "[E] Use",
		"de": "[E] Benutzen",
		"uk": "[E] Використати",
	},
	"prompt_take_fuse": {
		"en": "[E] Take fuse",
		"de": "[E] Sicherung nehmen",
		"uk": "[E] Взяти запобіжник",
	},
	"prompt_fuse_box": {
		"en": "[E] Insert fuse",
		"de": "[E] Sicherung einsetzen",
		"uk": "[E] Вставити запобіжник",
	},
	"prompt_breaker": {
		"en": "[E] Close breaker",
		"de": "[E] Schalter schließen",
		"uk": "[E] Увімкнути автомат",
	},
	"prompt_valve": {
		"en": "[E] Turn valve",
		"de": "[E] Ventil drehen",
		"uk": "[E] Повернути вентиль",
	},
	"toast_fuse_taken": {
		"en": "FUSE TAKEN — FIND THE EMPTY BOX",
		"de": "SICHERUNG GENOMMEN — SUCH DEN LEEREN KASTEN",
		"uk": "ЗАПОБІЖНИК УЗЯТО — ЗНАЙДИ ПОРОЖНІЙ ЩИТОК",
	},
	"toast_need_fuse": {
		"en": "THE HOLDER IS EMPTY. A FUSE IS NEEDED",
		"de": "DER HALTER IST LEER. SICHERUNG NÖTIG",
		"uk": "ТРИМАЧ ПОРОЖНІЙ. ПОТРІБЕН ЗАПОБІЖНИК",
	},
	"toast_power_on": {
		"en": "POWER IS BACK",
		"de": "STROM IST WIEDER DA",
		"uk": "ЖИВЛЕННЯ ВІДНОВЛЕНО",
	},
	"toast_breakers_ok": {
		"en": "CORRECT ORDER — LINE SWITCHED",
		"de": "RICHTIGE FOLGE — LEITUNG GESCHALTET",
		"uk": "ПОРЯДОК ПРАВИЛЬНИЙ — ЛІНІЮ ПЕРЕМКНУТО",
	},
	"toast_breakers_trip": {
		"en": "WRONG ORDER — PANEL TRIPPED. CHECK THE DIAGRAM",
		"de": "FALSCHE FOLGE — AUSGELÖST. SIEH AUF DEN PLAN",
		"uk": "НЕ ТОЙ ПОРЯДОК — ЗАХИСТ СПРАЦЮВАВ. ГЛЯНЬ СХЕМУ",
	},
	"cs27_rescue": {
		"en": "\"Fire! Burn it off him! He is still breathing!\"",
		"de": "\"Feuer! Brennt es weg! Er atmet noch!\"",
		"uk": "«Вогонь! Паліть її! Він ще дихає!»",
	},
	"cs27_ride": {
		"en": "\"Hold on, friend. Four hundred metres to the gate.\"",
		"de": "\"Halt durch, Freund. Vierhundert Meter bis zum Tor.\"",
		"uk": "«Тримайся, друже. Чотириста метрів до шлюзу.»",
	},
	"cs27_skip": {
		"en": "[ESC] Skip",
		"de": "[ESC] Überspringen",
		"uk": "[ESC] Пропустити",
	},
	"prompt_talk": {
		"en": "[E] Talk",
		"de": "[E] Reden",
		"uk": "[E] Поговорити",
	},
	"prompt_read": {
		"en": "[E] Read the map",
		"de": "[E] Karte lesen",
		"uk": "[E] Прочитати карту",
	},
	"settle_obj_medic": {
		"en": "GOAL: Talk to the medic",
		"de": "ZIEL: Sprich mit der Ärztin",
		"uk": "ЦІЛЬ: Поговори з лікаркою",
	},
	"settle_obj_commander": {
		"en": "GOAL: Find the commander at the market, ground level",
		"de": "ZIEL: Finde den Kommandanten unten auf dem Markt",
		"uk": "ЦІЛЬ: Знайди командира на ринку, нижній ярус",
	},
	"settle_obj_map": {
		"en": "GOAL: Read the route map on the top level",
		"de": "ZIEL: Lies die Karte auf der obersten Ebene",
		"uk": "ЦІЛЬ: Прочитай карту маршруту на верхньому ярусі",
	},
	"settle_obj_airlock": {
		"en": "GOAL: The airlock is open — ground level, far right",
		"de": "ZIEL: Die Schleuse ist offen — unten ganz rechts",
		"uk": "ЦІЛЬ: Шлюз відкрито — нижній ярус, праворуч",
	},
	"settle_done": {
		"en": "SECTOR 27 CLEARED",
		"de": "SEKTOR 27 GESCHAFFT",
		"uk": "СЕКТОР 27 ПРОЙДЕНО",
	},
	"settle_next": {
		"en": "[E] Next",
		"de": "[E] Weiter",
		"uk": "[E] Далі",
	},
	"settle_map_head": {
		"en": "THE LINE AHEAD",
		"de": "DIE STRECKE VOR DIR",
		"uk": "ЛІНІЯ ПОПЕРЕДУ",
	},
	"settle_map_28": {
		"en": "28 — Convoy\ncarry the medicine",
		"de": "28 — Konvoi\nArznei tragen",
		"uk": "28 — Конвой\nдонеси ліки",
	},
	"settle_map_29": {
		"en": "29 — Last platform\nbuy your gun back",
		"de": "29 — Letzter Bahnsteig\nWaffe zurückkaufen",
		"uk": "29 — Остання платформа\nвідкупи зброю",
	},
	"settle_map_30": {
		"en": "30 — THE NEST\nBroodmother",
		"de": "30 — DAS NEST\nBrutmutter",
		"uk": "30 — ГНІЗДО\nМатка",
	},
	"settle_map_body": {
		"en": "She walks on walls and on the ceiling. When a thread hangs over you, leave the mark on the floor. After the fall she is stunned: aim at the egg sac. Beyond the nest is the laboratory.",
		"de": "Sie läuft über Wände und Decke. Hängt ein Faden über dir, verlass die Markierung. Nach dem Sturz ist sie benommen: Ziel auf den Eiersack. Hinter dem Nest liegt das Labor.",
		"uk": "Вона ходить по стінах і стелі. Якщо над тобою нитка — тікай з мітки на підлозі. Після падіння вона оглушена: цілься в мішок із яйцями. За гніздом — лабораторія.",
	},
	"npc_medic_name": {
		"en": "Oksana, medic",
		"de": "Oksana, Ärztin",
		"uk": "Оксана, лікарка",
	},
	"npc_medic_1": {
		"en": "Slowly. You were in silk for two days. The antidote works, your hands will stop shaking.",
		"de": "Langsam. Du warst zwei Tage in der Seide. Das Gegengift wirkt, das Zittern hört auf.",
		"uk": "Повільно. Ти два дні пролежав у шовку. Протиотрута діє, руки скоро перестануть тремтіти.",
	},
	"npc_medic_2": {
		"en": "We are two hundred people on four levels. Water below, then power, food, and air on top. If one level stops, all of us stop.",
		"de": "Wir sind zweihundert Menschen auf vier Ebenen. Unten Wasser, dann Strom, Essen, oben Luft. Steht eine Ebene still, stehen alle.",
		"uk": "Нас двісті людей на чотирьох ярусах. Внизу вода, далі струм, їжа, а нагорі повітря. Стане один ярус — станемо всі.",
	},
	"npc_medic_3": {
		"en": "It was Commander Taras who cut you out. He is down at the market. Thank him.",
		"de": "Kommandant Taras hat dich herausgeschnitten. Er ist unten auf dem Markt. Bedank dich bei ihm.",
		"uk": "Витягнув тебе командир Тарас. Він унизу, на ринку. Подякуй йому.",
	},
	"npc_medic_3_ally": {
		"en": "Your friend Mykyta ran here through the tunnels and called us. Commander Taras cut you out. He is down at the market. Thank him.",
		"de": "Dein Freund Mykyta kam durch die Tunnel gerannt und holte uns. Kommandant Taras hat dich herausgeschnitten. Er ist unten auf dem Markt. Bedank dich bei ihm.",
		"uk": "Твій друг Микита прибіг сюди тунелями й покликав нас. А витягнув тебе командир Тарас. Він унизу, на ринку. Подякуй йому.",
	},
	"npc_commander_name": {
		"en": "Taras, commander",
		"de": "Taras, Kommandant",
		"uk": "Тарас, командир",
	},
	"npc_commander_1": {
		"en": "On your feet already? Good. We burned six metres of web to get you.",
		"de": "Schon auf den Beinen? Gut. Wir haben sechs Meter Netz verbrannt, um dich zu holen.",
		"uk": "Уже на ногах? Добре. Ми спалили шість метрів павутини, щоб тебе дістати.",
	},
	"npc_commander_2": {
		"en": "The guard on the east gate has nothing left to shoot with. I will not lie: we need your best weapon more than you do.",
		"de": "Die Wache am Osttor hat nichts mehr zum Schießen. Ich lüge nicht: Wir brauchen deine beste Waffe dringender als du.",
		"uk": "Варті на східній брамі нічим стріляти. Не брехатиму: твоя найкраща зброя нам потрібніша, ніж тобі.",
	},
	"npc_commander_3": {
		"en": "We keep: %s. In return you get our plate vest: +%d Max HP for good. Fair trade.",
		"de": "Wir behalten: %s. Dafür bekommst du unsere Plattenweste: +%d Max. HP für immer. Fairer Tausch.",
		"uk": "Забираємо: %s. Натомість ось наш бронежилет: +%d макс. HP назавжди. Чесний обмін.",
	},
	"npc_commander_4": {
		"en": "The route map hangs on the top level, by the radio post. Read it, and the guard will open the airlock.",
		"de": "Die Streckenkarte hängt ganz oben beim Funkposten. Lies sie, dann öffnet die Wache die Schleuse.",
		"uk": "Карта маршруту висить на верхньому ярусі, біля радіорубки. Прочитай її — і вартовий відкриє шлюз.",
	},
	"npc_water_name": {
		"en": "Grandpa Mykhailo",
		"de": "Opa Mychajlo",
		"uk": "Дід Михайло",
	},
	"npc_water_1": {
		"en": "Four tanks: gravel, sand, charcoal, UV lamp. In that order. Mix them up and you spend a week at the medic.",
		"de": "Vier Tanks: Kies, Sand, Kohle, UV-Lampe. In dieser Reihenfolge. Sonst liegst du eine Woche bei der Ärztin.",
		"uk": "Чотири баки: гравій, пісок, вугілля, УФ-лампа. Саме в такому порядку. Переплутаєш — тиждень у лікарки.",
	},
	"npc_water_2": {
		"en": "Three litres a day each. Before the spiders we pumped five.",
		"de": "Drei Liter pro Tag und Kopf. Vor den Spinnen waren es fünf.",
		"uk": "По три літри на людину щодня. До павуків качали по п'ять.",
	},
	"npc_cook_name": {
		"en": "Halyna, cook",
		"de": "Halyna, Köchin",
		"uk": "Галина, кухарка",
	},
	"npc_cook_1": {
		"en": "Mushroom soup. Do not ask which mushrooms.",
		"de": "Pilzsuppe. Frag nicht, welche Pilze.",
		"uk": "Грибний суп. Не питай, які саме гриби.",
	},
	"npc_cook_2": {
		"en": "Eat. Heroes with an empty stomach fall first.",
		"de": "Iss. Helden mit leerem Magen fallen zuerst.",
		"uk": "Їж. Голодні герої падають першими.",
	},
	"npc_trader_name": {
		"en": "Zoya, trader",
		"de": "Zoja, Händlerin",
		"uk": "Зоя, торговка",
	},
	"npc_trader_1": {
		"en": "Fuses, filters, bearings. Everything from the stuck trains. You came through there, right?",
		"de": "Sicherungen, Filter, Lager. Alles aus den festgefahrenen Zügen. Da kamst du doch durch?",
		"uk": "Запобіжники, фільтри, підшипники. Усе із застряглих потягів. Ти ж звідти прийшов?",
	},
	"npc_trader_2": {
		"en": "No charge for you today. Bring back stories.",
		"de": "Heute nehme ich nichts von dir. Bring Geschichten mit.",
		"uk": "З тебе сьогодні грошей не беру. Принеси історій.",
	},
	"npc_kid_name": {
		"en": "Danko",
		"de": "Danko",
		"uk": "Данко",
	},
	"npc_kid_1": {
		"en": "Is it true you fought her with your bare hands?",
		"de": "Stimmt es, dass du mit bloßen Händen gegen sie gekämpft hast?",
		"uk": "А правда, що ти бився з нею голіруч?",
	},
	"npc_kid_2": {
		"en": "When I grow up I will shoot spiders off the ceiling too!",
		"de": "Wenn ich groß bin, schieße ich auch Spinnen von der Decke!",
		"uk": "Виросту — теж збиватиму павуків зі стелі!",
	},
	"npc_tea_name": {
		"en": "Tea stall",
		"de": "Teestand",
		"uk": "Чайна",
	},
	"npc_tea_1": {
		"en": "Thyme from the third level. One cup and the metro smells like summer.",
		"de": "Thymian von der dritten Ebene. Eine Tasse, und die Metro riecht nach Sommer.",
		"uk": "Чебрець із третього ярусу. Одна чашка — і в метро пахне літом.",
	},
	"npc_guard_name": {
		"en": "Airlock guard",
		"de": "Schleusenwache",
		"uk": "Вартовий шлюзу",
	},
	"npc_guard_1": {
		"en": "Nobody leaves without the route. Read the map on the top level first.",
		"de": "Niemand geht ohne Route raus. Lies zuerst die Karte ganz oben.",
		"uk": "Без маршруту нікого не випускаю. Спершу прочитай карту нагорі.",
	},
	"npc_guard_2": {
		"en": "Last week three went out by memory. We are still waiting.",
		"de": "Letzte Woche gingen drei aus dem Gedächtnis los. Wir warten noch.",
		"uk": "Минулого тижня троє пішли з пам'яті. Досі чекаємо.",
	},
	"npc_power_name": {
		"en": "Artem, electrician",
		"de": "Artem, Elektriker",
		"uk": "Артем, електрик",
	},
	"npc_power_1": {
		"en": "Traction batteries from the wagons, forty-eight volts a string. The bicycles top them up, twenty minutes per person.",
		"de": "Fahrbatterien aus den Waggons, achtundvierzig Volt je Strang. Die Räder laden nach, zwanzig Minuten pro Person.",
		"uk": "Тягові акумулятори з вагонів, сорок вісім вольтів на гілку. Велосипеди підзаряджають: по двадцять хвилин на людину.",
	},
	"npc_power_2": {
		"en": "Lamps and fans go first. Heaters only after ten at night, or the breaker trips.",
		"de": "Zuerst Lampen und Lüfter. Heizung erst nach zehn, sonst fliegt der Schalter raus.",
		"uk": "Спершу лампи й вентилятори. Обігрівачі лише після десятої, бо вибиває автомат.",
	},
	"npc_farmer_name": {
		"en": "Petro, farmer",
		"de": "Petro, Bauer",
		"uk": "Петро, фермер",
	},
	"npc_farmer_1": {
		"en": "Tomatoes, beans, lettuce. Roots in water, violet light sixteen hours a day.",
		"de": "Tomaten, Bohnen, Salat. Wurzeln im Wasser, violettes Licht sechzehn Stunden am Tag.",
		"uk": "Помідори, квасоля, салат. Коріння у воді, фіолетове світло шістнадцять годин на добу.",
	},
	"npc_farmer_2": {
		"en": "The plants also give back some of our air. Do not step on the hoses!",
		"de": "Die Pflanzen geben uns auch etwas Luft zurück. Tritt nicht auf die Schläuche!",
		"uk": "Рослини ще й повітря трохи повертають. Тільки не наступи на шланги!",
	},
	"npc_farmer2_name": {
		"en": "Old gardener",
		"de": "Alter Gärtner",
		"uk": "Старий садівник",
	},
	"npc_farmer2_1": {
		"en": "These seeds are from the surface. One day we will plant them there again.",
		"de": "Diese Samen sind von oben. Eines Tages pflanzen wir sie dort wieder.",
		"uk": "Це насіння ще з поверхні. Колись посадимо його там знову.",
	},
	"npc_air_name": {
		"en": "Ruslan, air shift",
		"de": "Ruslan, Luftschicht",
		"uk": "Руслан, повітряна зміна",
	},
	"npc_air_1": {
		"en": "Five fans pull air through three filters: dust, charcoal, spores. I change the spore filter every morning.",
		"de": "Fünf Lüfter ziehen die Luft durch drei Filter: Staub, Kohle, Sporen. Den Sporenfilter wechsle ich jeden Morgen.",
		"uk": "П'ять вентиляторів тягнуть повітря крізь три фільтри: пил, вугілля, спори. Споровий міняю щоранку.",
	},
	"npc_air_2": {
		"en": "If you hear silence up here, run.",
		"de": "Wenn es hier oben still wird, lauf.",
		"uk": "Якщо тут раптом стане тихо — тікай.",
	},
	"npc_radio_name": {
		"en": "Lina, radio post",
		"de": "Lina, Funkposten",
		"uk": "Ліна, радіорубка",
	},
	"npc_radio_1": {
		"en": "I listen to the laboratory line. Someone still switches the light on there every night.",
		"de": "Ich höre die Laborleitung ab. Dort macht jede Nacht noch jemand Licht an.",
		"uk": "Слухаю лінію лабораторії. Там досі щоночі хтось вмикає світло.",
	},
	"npc_radio_2": {
		"en": "The map is to the right. The red cross is the nest.",
		"de": "Die Karte hängt rechts. Das rote Zeichen ist das Nest.",
		"uk": "Карта праворуч. Червона позначка — це гніздо.",
	},
	"npc_commander_wait": {
		"en": "Oksana first. If she says you can walk, we talk.",
		"de": "Erst Oksana. Wenn sie sagt, du kannst laufen, reden wir.",
		"uk": "Спершу Оксана. Скаже, що можеш ходити, — поговоримо.",
	},
	"npc_guard_open": {
		"en": "Route read? Then go. The airlock is open. Come back alive.",
		"de": "Route gelesen? Dann geh. Die Schleuse ist offen. Komm lebend zurück.",
		"uk": "Маршрут прочитав? Тоді йди. Шлюз відкрито. Повертайся живим.",
	},
	"npc_guard_open_ally": {
		"en": "Route read? Then go. Mykyta is already waiting outside. Come back alive, both of you.",
		"de": "Route gelesen? Dann geh. Mykyta wartet schon draußen. Kommt beide lebend zurück.",
		"uk": "Маршрут прочитав? Тоді йди. Микита уже чекає за шлюзом. Повертайтеся живими.",
	},
	"guard29_hello": {
		"en": "The gate is still standing. Your gun did that. Take it back, I only need the price of the rounds.",
		"de": "Das Tor steht noch, dank deiner Waffe. Nimm sie zurück, ich brauche nur das Geld für die Munition.",
		"uk": "Брама стоїть, і це завдяки твоїй зброї. Забирай її, мені треба лише на набої.",
	},
	"guard29_prompt": {
		"en": "[E] Buy back (%d coins)",
		"de": "[E] Zurückkaufen (%d Münzen)",
		"uk": "[E] Відкупити (%d коїнів)",
	},
	"guard29_sold": {
		"en": "Yours again: %s. She is one stop away. Aim at the egg sac.",
		"de": "Gehört wieder dir: %s. Sie ist eine Station entfernt. Ziel auf den Eiersack.",
		"uk": "Знову твоя зброя: %s. До Матки одна станція. Цілься в мішок із яйцями.",
	},
	"guard29_poor": {
		"en": "Not enough coins: %d needed. I will keep it oiled for you.",
		"de": "Zu wenig Münzen: %d nötig. Ich halte sie so lange in Schuss.",
		"uk": "Бракує коїнів: треба %d. Поки що догляну її для тебе.",
	},
	"pz_lift": {
		"en": "[E] Lift",
		"de": "[E] Heben",
		"uk": "[E] Підняти",
	},
	"pz_start_round": {
		"en": "[E] Start target round",
		"de": "[E] Zielrunde starten",
		"uk": "[E] Почати стрільбу",
	},
	"pz_light_on": {
		"en": "[E] Turn on the light",
		"de": "[E] Licht einschalten",
		"uk": "[E] Увімкнути світло",
	},
	"pz_light_done": {
		"en": "The light is back. The darkness is gone.",
		"de": "Das Licht ist wieder da.",
		"uk": "Світло увімкнено. Темряви більше немає.",
	},
	"pz_no_cell": {
		"en": "No power. Find the glowing cell nearby.",
		"de": "Kein Strom. Suche die leuchtende Zelle.",
		"uk": "Немає живлення. Знайди сяйливий елемент поруч.",
	},
	"pz_no_relays": {
		"en": "The board is dead. Shoot both relays.",
		"de": "Schalttafel tot. Schieß auf beide Relais.",
		"uk": "Щиток мертвий. Прострели обидва реле.",
	},
	"pz_solved": {
		"en": "Riddle solved",
		"de": "Rätsel gelöst",
		"uk": "Загадку розгадано",
	},
	"pz_lock_done": {
		"en": "One lock open. Find the next one.",
		"de": "Ein Schloss offen. Suche das nächste.",
		"uk": "Один замок відкрито. Шукай наступний.",
	},
	"pz_ambush": {
		"en": "The noise woke them!",
		"de": "Der Lärm hat sie geweckt!",
		"uk": "Шум їх розбудив!",
	},
	"rz_light": {
		"en": "What grows without sun, yet fears the light? Shoot every glowing capsule.",
		"de": "Was wächst ohne Sonne und fürchtet doch das Licht? Schieß auf jede leuchtende Kapsel.",
		"uk": "Що росте без сонця, але боїться світла? Прострели кожну сяйливу капсулу.",
	},
	"rz_weight1": {
		"en": "The root obeys only weight. Carry the load onto the moss plate.",
		"de": "Die Wurzel gehorcht nur dem Gewicht. Trag die Last auf die Moosplatte.",
		"uk": "Корінь слухається лише ваги. Занеси вантаж на мохову плиту.",
	},
	"rz_root": {
		"en": "The root holds the gate until its pulse goes out. Shoot the bulbs, then find the lever.",
		"de": "Die Wurzel hält das Tor, bis ihr Puls erlischt. Schieß auf die Knollen, dann such den Hebel.",
		"uk": "Корінь тримає браму, доки не згасне пульс. Прострели бульби, тоді шукай важіль.",
	},
	"rz_echo": {
		"en": "The forest hums a tune. Shoot the capsules in the order they flash.",
		"de": "Der Wald summt ein Lied. Schieß in der Reihenfolge des Blinkens.",
		"uk": "Ліс наспівує мелодію. Стріляй у тому порядку, в якому спалахують капсули.",
	},
	"rz_echo2": {
		"en": "The city blinks in code. Repeat the order of the lamps.",
		"de": "Die Stadt blinkt im Code. Wiederhole die Reihenfolge der Lampen.",
		"uk": "Місто блимає шифром. Повтори порядок ламп.",
	},
	"rz_echo3": {
		"en": "Signals never lie about the route. Repeat their order.",
		"de": "Signale lügen nie über den Weg. Wiederhole ihre Folge.",
		"uk": "Світлофори не брешуть про маршрут. Повтори їхній порядок.",
	},
	"rz_queen": {
		"en": "The queen spore dances for 15 seconds. Score 50 and the stash is yours. Aim at the core.",
		"de": "Die Sporenkönigin tanzt 15 Sekunden. Bei 50 Punkten gehört das Versteck dir. Ziel auf den Kern.",
		"uk": "Спора-королева танцює 15 секунд. Набери 50 очок, і схованка твоя. Цілься в ядро.",
	},
	"rz_dark": {
		"en": "Two walk into the dark, only one returns with coins. Listen for the quiet one.",
		"de": "Zwei gehen ins Dunkel, nur einer kehrt mit Münzen zurück. Wähle den stillen.",
		"uk": "Двоє йдуть у темряву, але лише один повертається з монетами. Обирай тихішого.",
	},
	"rz_double": {
		"en": "One holds the left, one the right. The sack has only one pair of hands to help: yours.",
		"de": "Einer hält links, einer rechts. Dem Sack helfen nur deine Hände.",
		"uk": "Один тримає ліворуч, другий праворуч. Мішок і ти, більше нікого.",
	},
	"rz_boss1": {
		"en": "Hit the shell and hear it ring; hit the heart and break its rhythm. Shoot the open pink cores.",
		"de": "Triff den Panzer, und er klingt; triff das Herz, und der Takt bricht. Schieß auf die rosa Kerne.",
		"uk": "Б'єш у панцир, чуєш дзвін; цілиш у серце, ламаєш ритм. Стріляй у відкриті рожеві ядра.",
	},
	"rz_window": {
		"en": "Which window never opens, yet lets a bullet through? Shoot the relay behind it.",
		"de": "Welches Fenster öffnet nie und lässt doch die Kugel durch? Schieß auf das Relais dahinter.",
		"uk": "Яке вікно не відчиняється, але пропускає кулю? Влуч у реле за ним.",
	},
	"rz_battery": {
		"en": "The shutter is hungry for current. Bring the battery to the red contact.",
		"de": "Das Tor hungert nach Strom. Bring die Batterie zum roten Kontakt.",
		"uk": "Ролет голодний до струму. Принеси акумулятор на червоний контакт.",
	},
	"rz_cipher": {
		"en": "Three voices on the air, only one tells the truth. Trust the sign that burns longest.",
		"de": "Drei Stimmen im Äther, nur eine sagt die Wahrheit. Trau dem Zeichen, das am längsten leuchtet.",
		"uk": "Три голоси в ефірі, лише один каже правду. Вір знаку, що горить найдовше.",
	},
	"rz_drone": {
		"en": "An old training drone: 75 points. The red eye pays most, the white plate costs you.",
		"de": "Alte Übungsdrohne: 75 Punkte. Das rote Auge zählt am meisten, das weiße Schild kostet.",
		"uk": "Старий навчальний дрон: 75 очок. Червоне око найцінніше, біла табличка забирає очки.",
	},
	"rz_lamps": {
		"en": "Three lamps on one short breath. Hit them all before the first goes out.",
		"de": "Drei Lampen in einem Atemzug. Triff alle, bevor die erste erlischt.",
		"uk": "Три лампи на один подих. Влуч в усі, доки не згасла перша.",
	},
	"rz_drop": {
		"en": "What hangs by a thread opens the way when it falls. Shoot the hook.",
		"de": "Was am Faden hängt, öffnet im Fall den Weg. Schieß auf den Haken.",
		"uk": "Що висить на нитці, падінням відкриває шлях. Прострели гак.",
	},
	"rz_shield": {
		"en": "The shield holds the front, but the back never sees the shot. Jump over it, then fire.",
		"de": "Der Schild hält die Front, der Rücken sieht den Schuss nicht. Spring drüber, dann feuere.",
		"uk": "Щит тримає фронт, але спина не знає про постріл. Перестрибни й стріляй.",
	},
	"rz_boss2": {
		"en": "Thunder warns twice: first metal, then fire. When the barrels spin, get behind steel.",
		"de": "Donner warnt zweimal: erst Metall, dann Feuer. Drehen die Läufe, geh hinter Stahl.",
		"uk": "Грім попереджає двічі: спочатку метал, потім вогонь. Стволи крутяться, ховайся за сталь.",
	},
	"rz_signals": {
		"en": "The line is closed while the lamps burn amber. Put out every signal.",
		"de": "Die Strecke ist gesperrt, solange die Lampen gelb brennen. Lösch jedes Signal.",
		"uk": "Лінію закрито, доки лампи горять жовтим. Загаси кожен сигнал.",
	},
	"rz_wheel": {
		"en": "The switch waits for the weight of a train. A wheel will do.",
		"de": "Die Weiche wartet auf das Gewicht eines Zuges. Ein Rad genügt.",
		"uk": "Стрілка чекає на вагу потяга. Вистачить і колеса.",
	},
	"rz_train": {
		"en": "Square, triangle, circle, but free the rails first.",
		"de": "Quadrat, Dreieck, Kreis, doch erst die Gleise frei.",
		"uk": "Квадрат, трикутник, коло, але спочатку звільни рейки.",
	},
	"rz_pump": {
		"en": "Water lifts the one who cut the current.",
		"de": "Das Wasser hebt den, der den Strom abschaltet.",
		"uk": "Вода піднімає того, хто вимкнув струм.",
	},
	"rz_cart": {
		"en": "The cart makes two passes. Score 100: barrels pay 10, the small lamp pays 25.",
		"de": "Der Wagen fährt zweimal. 100 Punkte: Fässer 10, die kleine Lampe 25.",
		"uk": "Візок проїде двічі. Набери 100: бочка дає 10, маленька лампа 25.",
	},
	"rz_live": {
		"en": "Who spins a rope where there is no ceiling? Lift the crate and look up.",
		"de": "Wer spinnt ein Seil, wo keine Decke ist? Heb die Kiste und schau nach oben.",
		"uk": "Хто плете мотузку там, де немає стелі? Підніми ящик і дивись угору.",
	},
	"rz_boss3": {
		"en": "The armor is strongest where silence is least. Lure her into a drop, then shoot the egg sac.",
		"de": "Der Panzer ist dort am stärksten, wo es am lautesten ist. Lock sie zum Sturz, dann schieß auf den Eiersack.",
		"uk": "Найміцніша броня там, де найменше тиші. Змусь її впасти, тоді стріляй у яйцевий мішок.",
	},
	"lab_hint_suit": {
		"en": "Hazmat suit on. The filter lasts 16 seconds in the gas.",
		"de": "Schutzanzug an. Der Filter hält 16 Sekunden im Gas.",
		"uk": "Захисний костюм на тобі. Фільтра вистачить на 16 секунд у газі.",
	},
	"lab_take_suit": {
		"en": "[E] Put on the hazmat suit",
		"de": "[E] Schutzanzug anziehen",
		"uk": "[E] Одягнути захисний костюм",
	},
	"lab_no_suit": {
		"en": "TOXIC GAS! NO SUIT",
		"de": "GIFTGAS! KEIN ANZUG",
		"uk": "ОТРУЙНИЙ ГАЗ! НЕМАЄ КОСТЮМА",
	},
	"lab_filter": {
		"en": "Filter %d s",
		"de": "Filter %d s",
		"uk": "Фільтр %d с",
	},
	"lab_valve": {
		"en": "[E] Open the vent valve",
		"de": "[E] Lüftungsventil öffnen",
		"uk": "[E] Відкрити вентиляцію",
	},
	"lab_start_cycle": {
		"en": "[E] Start disinfection",
		"de": "[E] Desinfektion starten",
		"uk": "[E] Почати дезінфекцію",
	},
	"lab_read": {
		"en": "[E] Read the log",
		"de": "[E] Protokoll lesen",
		"uk": "[E] Прочитати запис",
	},
	"lab_code_was": {
		"en": "Staff on shift: %d",
		"de": "Personal im Dienst: %d",
		"uk": "Було на зміні: %d",
	},
	"lab_code_alive": {
		"en": "Survived: %d",
		"de": "Überlebt: %d",
		"uk": "Вижило: %d",
	},
	"rz_lab_laser": {
		"en": "The door is ajar, but the corridor remembers your steps. Cover the laser sensor with something heavy.",
		"de": "Die Tür steht offen, doch der Gang merkt sich deine Schritte. Verdecke den Lasersensor.",
		"uk": "Двері відчинені, але коридор пам'ятає твої кроки. Затули чимось лазерний датчик.",
	},
	"rz_lab_cryo": {
		"en": "Cold sleeps lightly. Carry the container to the sensor and set it down standing still: a throw will shatter it.",
		"de": "Kälte schläft leicht. Trag den Behälter zum Sensor und setz ihn im Stehen ab: Ein Wurf zerbricht ihn.",
		"uk": "Холод спить чутко. Донеси контейнер до сенсора й постав його стоячи на місці: від кидка він лусне.",
	},
	"rz_lab_suit": {
		"en": "Beyond this room the air kills. Dress before you go.",
		"de": "Hinter diesem Raum tötet die Luft. Zieh dich vorher um.",
		"uk": "За цією кімнатою вбиває саме повітря. Спершу одягнися.",
	},
	"rz_lab_gas": {
		"en": "Two valves breathe for the corridor. Your filter breathes for 16 seconds.",
		"de": "Zwei Ventile atmen für den Gang. Dein Filter atmet 16 Sekunden.",
		"uk": "Два вентилі дихають за коридор. Твій фільтр дихає 16 секунд.",
	},
	"rz_lab_clean": {
		"en": "Disinfection heals glass but kills haste. Wait in the niche, then run.",
		"de": "Desinfektion heilt Glas, doch Eile tötet sie. Warte in der Nische, dann lauf.",
		"uk": "Дезінфекція лікує скло, але вбиває поспіх. Перечекай у ніші, тоді біжи.",
	},
	"rz_lab_energy": {
		"en": "Water is blue, rust is red. Read the formula and bring the right block before the clock runs out.",
		"de": "Wasser ist blau, Rost ist rot. Lies die Formel und bring den richtigen Block rechtzeitig.",
		"uk": "Вода синя, іржа червона. Прочитай формулу й принеси правильний блок, доки йде відлік.",
	},
	"rz_lab_pendulum": {
		"en": "Holo pendulums: 125 points. Gold pays 25, the rim pays 10. The front disc hides the rear one.",
		"de": "Holo-Pendel: 125 Punkte. Gold 25, Rand 10. Die vordere Scheibe verdeckt die hintere.",
		"uk": "Голографічні маятники: 125 очок. Золото дає 25, край 10. Передній диск ховає задній.",
	},
	"rz_lab_code": {
		"en": "The code is not a number on the wall but the difference between what was and what survived.",
		"de": "Der Code ist keine Zahl an der Wand, sondern der Unterschied zwischen dem, was war, und dem, was überlebte.",
		"uk": "Код не цифра на стіні, а різниця між тим, що було, і тим, що вижило.",
	},
	"credits_btn": {
		"en": "Credits",
		"de": "Credits",
		"uk": "Автори",
	},
	"credits_role1": {
		"en": "Game Designer, Gameplay Programmer, Sound Designer",
		"de": "Game Designer, Gameplay Programmer, Sound Designer",
		"uk": "Геймдизайн, програмування, звук",
	},
	"credits_name1": {
		"en": "Sergii and Danylo Zhytnytskyi",
		"de": "Sergii und Danylo Zhytnytskyi",
		"uk": "Сергій та Данило Житницькі",
	},
	"credits_role2": {
		"en": "Mentalist",
		"de": "Mentalistin",
		"uk": "Менталістка",
	},
	"credits_name2": {
		"en": "Hanna Zhytnytska",
		"de": "Hanna Zhytnytska",
		"uk": "Ганна Житницька",
	},
	# --- Touch controls (Android) ---
	"touch_tag_use": {"en": "ACTION", "de": "AKTION", "uk": "ДІЯ"},
	"touch_cutscene": {"en": "Tap: next", "de": "Tippen: weiter", "uk": "Торкнись: далі"},
	"touch_cs16_accept": {"en": "1) Yes, I don't mind a friend", "de": "1) Ja, ein Freund hilft mir", "uk": "1) Так, я не проти друга"},
	"touch_cs16_refuse": {"en": "2) No, I want to go alone", "de": "2) Nein, ich gehe allein", "uk": "2) Ні, я піду сам"},
	"touch_finale": {"en": "Tap a card to read it, tap it again to decide", "de": "Karte antippen, zum Bestätigen noch einmal tippen", "uk": "Торкнись картки, щоб вибрати, і ще раз, щоб підтвердити"},
	"touch_btn": {"en": "Controls", "de": "Steuerung", "uk": "Керування"},
	"touch_title": {"en": "TOUCH CONTROLS", "de": "TOUCH-STEUERUNG", "uk": "СЕНСОРНЕ КЕРУВАННЯ"},
	"touch_yes": {"en": "on", "de": "an", "uk": "так"},
	"touch_no": {"en": "off", "de": "aus", "uk": "ні"},
	"touch_mode": {"en": "Buttons", "de": "Tasten", "uk": "Кнопки"},
	"touch_mode_auto": {"en": "after a touch", "de": "bei Berührung", "uk": "після дотику"},
	"touch_mode_on": {"en": "always", "de": "immer", "uk": "завжди"},
	"touch_mode_off": {"en": "never", "de": "nie", "uk": "ніколи"},
	"touch_aim": {"en": "Aiming", "de": "Zielen", "uk": "Приціл"},
	"touch_aim_stick": {"en": "aim stick", "de": "Zielstick", "uk": "стік прицілу"},
	"touch_aim_auto": {"en": "automatic", "de": "automatisch", "uk": "автоматично"},
	"touch_aim_tap": {"en": "tap target", "de": "Ziel antippen", "uk": "дотик до цілі"},
	"touch_fire": {"en": "Fire", "de": "Feuer", "uk": "Вогонь"},
	"touch_fire_hold": {"en": "while held", "de": "solange gehalten", "uk": "поки тримаєш"},
	"touch_fire_toggle": {"en": "tap on / tap off", "de": "Tippen an / aus", "uk": "дотик вмикає / вимикає"},
	"touch_assist": {"en": "Aim help", "de": "Zielhilfe", "uk": "Допомога прицілу"},
	"touch_move": {"en": "Movement", "de": "Bewegung", "uk": "Рух"},
	"touch_move_fixed": {"en": "fixed stick", "de": "fester Stick", "uk": "нерухомий стік"},
	"touch_move_floating": {"en": "stick under thumb", "de": "Stick am Daumen", "uk": "стік під пальцем"},
	"touch_move_dpad": {"en": "D-pad", "de": "Steuerkreuz", "uk": "хрестовина"},
	"touch_stick_jump": {"en": "Stick up jumps", "de": "Stick hoch springt", "uk": "Стік угору — стрибок"},
	"touch_left_handed": {"en": "Hand", "de": "Hand", "uk": "Рука"},
	"touch_vibration": {"en": "Vibration", "de": "Vibration", "uk": "Вібрація"},
	"touch_sensitivity": {"en": "Aim sensitivity", "de": "Zielempfindlichkeit", "uk": "Чутливість прицілу"},
	"touch_dead_zone": {"en": "Stick dead zone", "de": "Totzone des Sticks", "uk": "Мертва зона стіка"},
	"touch_opacity": {"en": "Opacity", "de": "Deckkraft", "uk": "Непрозорість"},
	"touch_preset_compact": {"en": "Compact", "de": "Kompakt", "uk": "Компактні"},
	"touch_preset_standard": {"en": "Standard", "de": "Standard", "uk": "Звичайні"},
	"touch_preset_large": {"en": "Large", "de": "Groß", "uk": "Великі"},
	"touch_more": {"en": "More options", "de": "Mehr Optionen", "uk": "Більше налаштувань"},
	"touch_back": {"en": "Back", "de": "Zurück", "uk": "Назад"},
	"touch_hand_right": {"en": "Right", "de": "Rechts", "uk": "Права"},
	"touch_hand_left": {"en": "Left", "de": "Links", "uk": "Ліва"},
	"touch_preview": {"en": "This is how it looks in a fight", "de": "So sieht es im Kampf aus", "uk": "Так це виглядає в бою"},
	"touch_own_layout": {"en": "Your own layout", "de": "Dein eigenes Layout", "uk": "Твоя власна розкладка"},
	"touch_retry": {"en": "Retry", "de": "Nochmal", "uk": "Повторити"},
	"touch_edit": {"en": "Move buttons", "de": "Tasten verschieben", "uk": "Перемістити кнопки"},
	"touch_reset": {"en": "Reset all", "de": "Zurücksetzen", "uk": "Скинути все"},
	"touch_reset_sure": {"en": "Tap again to reset", "de": "Nochmals tippen", "uk": "Торкнись ще раз"},
	"touch_done": {"en": "Done", "de": "Fertig", "uk": "Готово"},
	"touch_edit_hint": {"en": "Drag a button. Size and opacity apply to the selected one.", "de": "Taste ziehen. Größe und Deckkraft gelten für die gewählte.", "uk": "Перетягни кнопку. Розмір і непрозорість — для вибраної."},
	"touch_test_hint": {"en": "Test: press the buttons and move the sticks.", "de": "Test: Tasten drücken und Sticks bewegen.", "uk": "Проба: натискай кнопки й рухай стіки."},
	"touch_test": {"en": "Test", "de": "Testen", "uk": "Проба"},
	"touch_test_stop": {"en": "Stop test", "de": "Test beenden", "uk": "Кінець проби"},
	"touch_size": {"en": "Size", "de": "Größe", "uk": "Розмір"},
	"touch_hide": {"en": "Hide", "de": "Ausblenden", "uk": "Сховати"},
	"touch_show": {"en": "Show", "de": "Einblenden", "uk": "Показати"},
	"touch_el_move": {"en": "Movement", "de": "Bewegung", "uk": "Рух"},
	"touch_el_aim": {"en": "Aim and fire", "de": "Zielen und Feuern", "uk": "Приціл і вогонь"},
	"touch_el_jump": {"en": "Jump", "de": "Sprung", "uk": "Стрибок"},
	"touch_el_dash": {"en": "Dash", "de": "Dash", "uk": "Ривок"},
	"touch_el_jetpack": {"en": "Jetpack", "de": "Jetpack", "uk": "Джетпак"},
	"touch_el_slow": {"en": "Bullet-Time", "de": "Zeitlupe", "uk": "Уповільнення часу"},
	"touch_el_use": {"en": "Action", "de": "Aktion", "uk": "Дія"},
	"touch_el_weapon": {"en": "Next weapon", "de": "Nächste Waffe", "uk": "Наступна зброя"},
	"touch_leave_again": {"en": "Press again to leave", "de": "Zum Verlassen nochmals drücken", "uk": "Натисни ще раз, щоб вийти"},
	"touch_rotate": {"en": "Turn your phone sideways", "de": "Dreh dein Handy quer", "uk": "Поверни телефон горизонтально"},
	"touch_el_pause": {"en": "Pause", "de": "Pause", "uk": "Пауза"},
	"credits_ad_choices": {"en": "Ad privacy choices", "de": "Werbe-Einstellungen", "uk": "Налаштування реклами"},
	"ad_offer": {"en": "Watch a video ad: +%d coins", "de": "Werbevideo ansehen: +%d Münzen", "uk": "Подивитися рекламу: +%d коїнів"},
	"ad_thanks": {"en": "+%d coins added", "de": "+%d Münzen erhalten", "uk": "+%d коїнів додано"},
	"credits_privacy": {"en": "Privacy policy", "de": "Datenschutz", "uk": "Політика приватності"},
	"credits_close": {
		"en": "Back",
		"de": "Zurück",
		"uk": "Назад",
	},
	"labz_corridor": {
		"en": "Abandoned corridor",
		"de": "Verlassener Korridor",
		"uk": "Закинутий коридор",
	},
	"labz_corridor_line": {
		"en": "Nobody has walked here for years.",
		"de": "Seit Jahren ging hier niemand.",
		"uk": "Тут роками ніхто не ходив.",
	},
	"labz_wetlab": {
		"en": "Old laboratory",
		"de": "Altes Labor",
		"uk": "Стара лабораторія",
	},
	"labz_wetlab_line": {
		"en": "The flasks dried up. The capsules did not.",
		"de": "Die Kolben sind trocken. Die Kapseln nicht.",
		"uk": "Колби висохли. Капсули ні.",
	},
	"labz_tech": {
		"en": "Boiler room",
		"de": "Kesselraum",
		"uk": "Котельня",
	},
	"labz_tech_line": {
		"en": "The pressure is normal. Someone still checks it.",
		"de": "Der Druck ist normal. Jemand prüft ihn noch.",
		"uk": "Тиск у нормі. Його досі хтось перевіряє.",
	},
	"labz_greenhouse": {
		"en": "Greenhouse No. 3",
		"de": "Gewächshaus Nr. 3",
		"uk": "Теплиця № 3",
	},
	"labz_greenhouse_line": {
		"en": "The plants learned to breathe for themselves.",
		"de": "Die Pflanzen lernten, für sich zu atmen.",
		"uk": "Рослини навчилися дихати самі для себе.",
	},
	"labz_lock": {
		"en": "Disinfection lock",
		"de": "Desinfektionsschleuse",
		"uk": "Дезінфекційний шлюз",
	},
	"labz_lock_line": {
		"en": "Old tiles end here. So does the dust.",
		"de": "Hier enden die alten Fliesen. Und der Staub.",
		"uk": "Тут закінчується стара плитка. І пил теж.",
	},
	"labz_modern": {
		"en": "Genetics laboratory",
		"de": "Genetiklabor",
		"uk": "Генетична лабораторія",
	},
	"labz_modern_line": {
		"en": "Fresh gloves. A warm cup. Nobody in sight.",
		"de": "Frische Handschuhe. Eine warme Tasse. Niemand da.",
		"uk": "Свіжі рукавички. Тепла чашка. Нікого.",
	},
	"cs27_title": {
		"en": "SECTOR 27 — THE WEB TAKES YOU",
		"de": "SEKTOR 27 — DAS NETZ NIMMT DICH",
		"uk": "СЕКТОР 27 — ПАВУТИННЯ БЕРЕ ТЕБЕ",
	},
	"cs27_cocoon": {
		"en": "Something was waiting for him in front of the beacon.",
		"de": "Etwas hat vor dem Leuchtfeuer auf ihn gewartet.",
		"uk": "Щось чекало на нього перед самим маяком.",
	},
	"cs27_approach": {
		"en": "Layer by layer, the silk takes away his arms, his voice, the light.",
		"de": "Schicht um Schicht nimmt ihm die Seide die Arme, die Stimme, das Licht.",
		"uk": "Шар за шаром шовк забирає руки, голос, світло.",
	},
	"cs27_sting": {
		"en": "The visor cracks. The venom is cold.",
		"de": "Das Visier splittert. Das Gift ist kalt.",
		"uk": "Візор тріскає. Отрута холодна.",
	},
	"cs27_blackout": {
		"en": "Do not sleep... do not...",
		"de": "Nicht einschlafen... nicht...",
		"uk": "Не спати... тільки не...",
	},
	"settle_title": {
		"en": "SECTOR 27 — FOUR LEVELS SETTLEMENT",
		"de": "SEKTOR 27 — SIEDLUNG VIER EBENEN",
		"uk": "СЕКТОР 27 — ПОСЕЛЕННЯ «ЧОТИРИ ЯРУСИ»",
	},
	"settle_speech": {
		"en": "\"We cut you free. Rest. The tunnels still need you.\"",
		"de": "\"Wir haben dich befreit. Ruh dich aus. Die Tunnel brauchen dich.\"",
		"uk": "«Ми тебе витягли. Відпочинь. Тунелі ще потребують тебе.»",
	},
	"settle_details": {
		"en": "Survivors took your strongest weapon: %s. Extra protection: +%d Max HP.",
		"de": "Überlebende nahmen deine stärkste Waffe: %s. Extra-Schutz: +%d Max. HP.",
		"uk": "Вцілілі забрали найсильнішу зброю: %s. Додатковий захист: +%d макс. HP.",
	},
	"settle_weapon_none": {
		"en": "none left above UV Carbine Mk.I",
		"de": "keine über UV Carbine Mk.I",
		"uk": "немає вищої за UV Carbine Mk.I",
	},
	"settle_continue": {
		"en": "Continue to Sector 28",
		"de": "Weiter zu Sektor 28",
		"uk": "Далі до Сектора 28",
	},
	"settle_wpn_rail3": {"en": "Rail-Pulse Mk.III", "de": "Rail-Pulse Mk.III", "uk": "Rail-Pulse Mk.III"},
	"settle_wpn_rail2": {"en": "Rail-Pulse Mk.II", "de": "Rail-Pulse Mk.II", "uk": "Rail-Pulse Mk.II"},
	"settle_wpn_rail1": {"en": "Rail-Pulse Mk.I", "de": "Rail-Pulse Mk.I", "uk": "Rail-Pulse Mk.I"},
	"settle_wpn_shotgun": {"en": "Bio-Shotgun", "de": "Bio-Schrotflinte", "uk": "Біо-дробовик"},
	"settle_wpn_carbine3": {"en": "UV Carbine Mk.III", "de": "UV-Karabiner Mk.III", "uk": "UV-карабін Mk.III"},
	"settle_wpn_carbine2": {"en": "UV Carbine Mk.II", "de": "UV-Karabiner Mk.II", "uk": "UV-карабін Mk.II"},
	"settle_wpn_minigun": {"en": "Minigun", "de": "Minigun", "uk": "Мініган"},
	"settle_wpn_rpg": {"en": "Festive RPG", "de": "Fest-RPG", "uk": "Новорічне РПГ"},
	"boss2_warn_minigun": {
		"en": "[!] MINIGUN! 50 ROUNDS — TAKE COVER!",
		"de": "[!] MINIGUN! 50 SCHUSS — IN DECKUNG!",
		"uk": "[!] МІНІГАН! 50 ПАТРОНІВ — В УКРИТТЯ!",
	},
	"boss2_warn_grenade": {
		"en": "[!] INCOMING GRENADE — MOVE OUT OF COVER!",
		"de": "[!] GRANATE IM ANFLUG — DECKUNG VERLASSEN!",
		"uk": "[!] ЛЕТИТЬ ГРАНАТА — ЗМІНИ УКРИТТЯ!",
	},
	"boss2_warn_move": {
		"en": "[!] ARMORED APC REPOSITIONING!",
		"de": "[!] PANZERWAGEN WECHSELT POSITION!",
		"uk": "[!] БРОНЕМАШИНА МІНЯЄ ПОЗИЦІЮ!",
	},

	# --- Sector 16 Safehouse Cutscene ---
	"cs16_title": {
		"en": "SECTOR 16 — SAFEHOUSE SHELTER",
		"de": "SEKTOR 16 — UNTERSCHLUPF IM HAUS",
		"uk": "СЕКТОР 16 — УКРИТТЯ В ЖИТЛОВОМУ БУДИНКУ",
	},
	"cs16_ally_greet": {
		"en": "\"Hey friend! Need help saving the world?\"",
		"de": "\"Hallo Freund! Brauchst du Hilfe, um die Welt zu retten?\"",
		"uk": "«Привіт, друже! Допомогти тобі врятувати світ?»",
	},
	"cs16_prompt": {"en": "Choose your reply:", "de": "Wähle deine Antwort:", "uk": "Обери відповідь героя:"},
	"cs16_opt_accept": {
		"en": "1) Yes, I don't mind a friend — press [E]",
		"de": "1) Ja, ein Freund hilft mir — drücke [E]",
		"uk": "1) Так, я не проти друга — натисни [E]",
	},
	"cs16_opt_refuse": {
		"en": "2) No, I want to go alone — press [Q]",
		"de": "2) Nein, ich gehe allein — drücke [Q]",
		"uk": "2) Ні, я піду сам — натисни [Q]",
	},
	"cs16_hero_accept": {
		"en": "\"Yes, I'd be glad to have a friend's help!\"",
		"de": "\"Ja, gegen einen Freund als Hilfe habe ich nichts!\"",
		"uk": "«Так, друг мені не завадить!»",
	},
	"cs16_hero_refuse": {
		"en": "\"No, I don't trust strangers.\"",
		"de": "\"Nein, Fremden vertraue ich nicht.\"",
		"uk": "«Ні, я незнайомим не довіряю.»",
	},
	"cs16_ally_deal": {
		"en": "\"Deal! I'm Mykyta. I've got your back.\"",
		"de": "\"Abgemacht! Ich bin Mykyta. Ich gebe dir Rückendeckung.\"",
		"uk": "«Домовились! Я Микита. Прикрию твою спину.»",
	},
	"cs16_done_title": {"en": "SECTOR 16 CLEARED!", "de": "SEKTOR 16 GESCHAFFT!", "uk": "СЕКТОР 16 ПРОЙДЕНО!"},
	"cs16_done_accept": {
		"en": "Mykyta joined the squad and will fight alongside you!\n(Coin Bank: %d)",
		"de": "Mykyta kämpft ab jetzt an deiner Seite!\n(Münzbank: %d)",
		"uk": "Микита приєднався! Він допомагатиме тобі в наступних секторах.\n(Банк коїнів: %d)",
	},
	"cs16_done_refuse": {
		"en": "You left alone — the stranger stayed in the house.\n(Replay Sector 16 anytime to change your choice | Bank: %d)",
		"de": "Du bist allein gegangen — der Fremde blieb im Haus.\n(Wiederhole Sektor 16 für eine neue Wahl | Bank: %d)",
		"uk": "Ти пішов сам — напарник лишився в будинку.\n(Вибір можна змінити при перепроходженні Сектора 16 | Банк: %d)",
	},
	"cs16_btn_next": {"en": "Sector 17", "de": "Sektor 17", "uk": "Сектор 17"},

	# --- Shared button ---
	"intro_next": {
		"en": "Next [Space]",
		"de": "Weiter [Space]",
		"uk": "Далі [Space]",
	},

	# --- Intro cutscene ---
	"intro_outbreak": {
		"en": "Fifty years ago. Lab BIO-04 grew a virus nobody was supposed to release.",
		"de": "Vor fünfzig Jahren. Labor BIO-04 züchtete ein Virus, das niemand freisetzen durfte.",
		"uk": "П'ятдесят років тому. Лабораторія БІО-04 вирощувала вірус, який ніхто не мав випустити.",
	},
	"intro_sealed": {
		"en": "The glass cracked. The doors shut before the people could get out.",
		"de": "Das Glas brach. Die Türen schlossen, bevor die Menschen hinauskamen.",
		"uk": "Скло тріснуло. Двері зачинилися раніше, ніж люди встигли вийти.",
	},
	"intro_vault": {
		"en": "They sealed the laboratory and tried to forget it.",
		"de": "Man versiegelte das Labor und versuchte, es zu vergessen.",
		"uk": "Лабораторію опечатали й постаралися забути.",
	},
	"intro_years": {
		"en": "YEAR %d",
		"de": "JAHR %d",
		"uk": "РІК %d",
	},
	"intro_need": {
		"en": "Then the secret service needed what was left inside.",
		"de": "Dann brauchte der Geheimdienst, was darin geblieben war.",
		"uk": "Потім секретній службі знадобилося те, що лишилося всередині.",
	},
	"intro_squad": {
		"en": "A special squad went down. Their suits stopped every threat in the manual.",
		"de": "Ein Spezialtrupp stieg hinab. Die Anzüge hielten jede Gefahr aus dem Handbuch ab.",
		"uk": "Униз пішов спецзагін. Костюми захищали від усього, що було в інструкції.",
	},
	"intro_needle": {
		"en": "They found the materials. One of the soldiers reached for the last vial.",
		"de": "Sie fanden die Materialien. Eine Soldatin griff nach der letzten Ampulle.",
		"uk": "Матеріали знайшли. Боєць-дівчина потягнулася по останню ампулу.",
	},
	"intro_unnoticed": {
		"en": "One prick. She did not even notice.",
		"de": "Ein Stich. Sie bemerkte ihn nicht einmal.",
		"uk": "Один укол. Вона його навіть не помітила.",
	},
	"intro_empty": {
		"en": "Coats. Cups. Shoes. And not a single body.",
		"de": "Kittel. Tassen. Schuhe. Und keine einzige Leiche.",
		"uk": "Халати. Чашки. Взуття. І жодного тіла.",
	},
	"intro_scan": {
		"en": "PEOPLE: 0\nREMAINS: 0",
		"de": "MENSCHEN: 0\nÜBERRESTE: 0",
		"uk": "ЛЮДЕЙ: 0\nОСТАНКІВ: 0",
	},
	"intro_flight": {
		"en": "On the flight home she fell asleep.",
		"de": "Auf dem Rückflug schlief sie ein.",
		"uk": "Дорогою додому вона заснула.",
	},
	"intro_woke": {
		"en": "What woke up was Patient Zero.",
		"de": "Aufgewacht ist Patientin Null.",
		"uk": "Прокинулася вже нульова пацієнтка.",
	},
	"intro_fall": {
		"en": "The cities went dark one after another.",
		"de": "Die Städte erloschen, eine nach der anderen.",
		"uk": "Міста гасли одне за одним.",
	},
	"intro_immune": {
		"en": "The virus spared only a few people and a few animals.",
		"de": "Das Virus verschonte nur wenige Menschen und wenige Tiere.",
		"uk": "Вірус оминув лише одиниці людей і кількох звірів.",
	},
	"intro_mission": {
		"en": "You are one of the few. The answer still lies in that laboratory. Go and get it.",
		"de": "Du bist einer von ihnen. Die Antwort liegt noch immer in jenem Labor. Hol sie dir.",
		"uk": "Ти один із них. Відповідь досі лежить у тій самій лабораторії. Дійди до неї.",
	},

	# --- Road to the city and lab arrival cutscenes ---
	"road_heart": {
		"en": "The first heart of the hive has stopped.",
		"de": "Das erste Herz des Schwarms steht still.",
		"uk": "Перше серце вулика зупинилося.",
	},
	"road_ampoule": {
		"en": "Something was left inside it. An ampoule from the laboratory.",
		"de": "Darin steckte etwas. Eine Ampulle aus dem Labor.",
		"uk": "Усередині лишилася ампула. З тієї самої лабораторії.",
	},
	"road_cure": {
		"en": "So somebody was looking for a cure.",
		"de": "Also hat jemand nach einem Heilmittel gesucht.",
		"uk": "Отже, хтось шукав ліки.",
	},
	"road_forest": {
		"en": "The forest is silent for the first time.",
		"de": "Der Wald schweigt zum ersten Mal.",
		"uk": "Ліс уперше мовчить.",
	},
	"road_fox": {
		"en": "Not everyone here fell ill.",
		"de": "Nicht alle hier sind erkrankt.",
		"uk": "Тут захворіли не всі.",
	},
	"road_town": {
		"en": "ZAPORIZHZHIA",
		"de": "SAPORISCHSCHJA",
		"uk": "ЗАПОРІЖЖЯ",
	},
	"road_city": {
		"en": "The way to the laboratory runs through the city.",
		"de": "Der Weg zum Labor führt durch die Stadt.",
		"uk": "Дорога до лабораторії йде через місто.",
	},
	"road_armed": {
		"en": "The city did not empty out. It took up arms.",
		"de": "Die Stadt ist nicht leer. Sie hat sich bewaffnet.",
		"uk": "Місто не спорожніло. Воно озброїлося.",
	},
	"road_street": {
		"en": "The searchlights still work. They are looking for the living.",
		"de": "Die Scheinwerfer laufen noch. Sie suchen Lebende.",
		"uk": "Прожектори досі працюють. Вони шукають живих.",
	},
	"road_title": {
		"en": "BIOME 2",
		"de": "BIOM 2",
		"uk": "БІОМ 2",
	},
	"road_title_sub": {
		"en": "The city that shoots first",
		"de": "Die Stadt, die zuerst schießt",
		"uk": "Місто, яке стріляє першим",
	},
	"lab_nest": {
		"en": "The Broodmother falls. The metro goes quiet.",
		"de": "Die Brutmutter fällt. Die Metro verstummt.",
		"uk": "Матка впала. Метро затихло.",
	},
	"lab_suit": {
		"en": "One of her cocoons holds a suit of that same special squad.",
		"de": "In einem ihrer Kokons steckt ein Anzug jenes Spezialtrupps.",
		"uk": "В одному з її коконів костюм того самого спецзагону.",
	},
	"lab_map": {
		"en": "In the glove, a map. The route ends at the laboratory.",
		"de": "Im Handschuh eine Karte. Der Weg endet am Labor.",
		"uk": "У рукавиці мапа. Шлях закінчується біля лабораторії.",
	},
	"lab_map_note": {
		"en": "I CAME BACK TO CLOSE IT",
		"de": "ICH KAM ZURÜCK, UM ES ZU SCHLIESSEN",
		"uk": "Я ПОВЕРНУВСЯ, ЩОБ ЇЇ ЗАЧИНИТИ",
	},
	"lab_memory": {
		"en": "That day the owner of the map was closing the laboratory.",
		"de": "An jenem Tag schloss der Besitzer der Karte das Labor.",
		"uk": "Того дня власник мапи зачиняв лабораторію.",
	},
	"lab_figure": {
		"en": "At the far end of the corridor someone vanished. A human, by the look of it.",
		"de": "Am Ende des Korridors verschwand jemand. Dem Anschein nach ein Mensch.",
		"uk": "У дальньому кінці коридору зникла постать. Схоже, людина.",
	},
	"lab_doubt": {
		"en": "He told himself he had imagined it. And he locked the doors again.",
		"de": "Er redete sich ein, es sei Einbildung gewesen. Und verriegelte die Türen wieder.",
		"uk": "Мабуть, здалося, подумав він. І знову замкнув двері.",
	},
	"lab_gallery": {
		"en": "The old brick ends. Beyond it, someone keeps the lights on.",
		"de": "Der alte Ziegel endet. Dahinter lässt jemand das Licht brennen.",
		"uk": "Стара цегла скінчилася. Далі хтось стежить за світлом.",
	},
	"lab_gate": {
		"en": "The doors took a rocket. They almost held.",
		"de": "Die Türen fingen eine Rakete ab. Fast hätten sie gehalten.",
		"uk": "У двері влучила ракета. Вони майже витримали.",
	},
	"lab_screens": {
		"en": "The laboratory is empty. The cameras are on.",
		"de": "Das Labor ist leer. Die Kameras laufen.",
		"uk": "Лабораторія порожня. Але камери ввімкнулися.",
	},
	"lab_maze": {
		"en": "The door shut behind me on its own.",
		"de": "Die Tür schloss sich hinter mir von selbst.",
		"uk": "Двері за моєю спиною зачинилися самі.",
	},
	"lab_title": {
		"en": "GROUND ZERO LAB",
		"de": "LABOR NULL",
		"uk": "ЛАБОРАТОРІЯ «НУЛЬ»",
	},
	"lab_title_sub": {
		"en": "Someone was expecting you",
		"de": "Jemand hat dich erwartet",
		"uk": "На тебе тут чекали",
	},

	# --- Biome 4: Sectors 31-33 ---
	"tab_b4": {
		"en": "BIOME 4: Lab (31-40)",
		"de": "BIOM 4: Labor (31-40)",
		"uk": "БІОМ 4: Лаб. (31-40)",
	},
	"tab_b4_locked": {
		"en": "BIOME 4 (after Boss 3)",
		"de": "BIOM 4 (nach Boss 3)",
		"uk": "БІОМ 4 (після Боса 3)",
	},
	"sectors_b4_hdr": {
		"en": "BIOME 4 — GROUND ZERO LAB (SECTORS 31-40, MORE TO COME):",
		"de": "BIOM 4 — LABOR NULL (SEKTOREN 31-40, FORTSETZUNG FOLGT):",
		"uk": "БІОМ 4 — ЛАБОРАТОРІЯ «НУЛЬ» (СЕКТОРИ 31-40, ДАЛІ БУДЕ):",
	},
	"lab_cut_power": {
		"en": "[E] Cut the power",
		"de": "[E] Strom abschalten",
		"uk": "[E] Вимкнути живлення",
	},
	"lab_close_valve": {
		"en": "[E] Close the valve",
		"de": "[E] Ventil schließen",
		"uk": "[E] Закрити вентиль",
	},
	"lab_lockdown": {
		"en": "LOCKDOWN! Beat the staff to open the door",
		"de": "ABRIEGELUNG! Besiege das Personal",
		"uk": "БЛОКУВАННЯ! Здолай персонал, щоб відчинити двері",
	},
	"rz_lab_cards": {
		"en": "The lamp calls three patient cards. Only the true one burns long. Press its sign.",
		"de": "Die Lampe ruft drei Patientenkarten. Nur die wahre leuchtet lange. Drücke ihr Zeichen.",
		"uk": "Лампа викликає три картки пацієнтів. Правдива горить довго. Натисни її знак.",
	},
	"rz_lab_glass": {
		"en": "Someone sleeps behind the glass. Bullets will wake them. Follow the wire to the breaker.",
		"de": "Hinter dem Glas schläft jemand. Kugeln wecken ihn. Folge dem Draht zum Schalter.",
		"uk": "За склом хтось спить. Кулі його розбудять. Іди за дротом до рубильника.",
	},
	"rz_lab_valves": {
		"en": "Close the valves from the highest pressure to the lowest. A mistake ends in steam.",
		"de": "Schließe die Ventile vom höchsten zum niedrigsten Druck. Ein Fehler endet im Dampf.",
		"uk": "Закрий вентилі від найвищого тиску до найнижчого. Помилка обпече парою.",
	},
	"rz_lab_vent": {
		"en": "The crawlway is tight and the steam keeps a schedule. Hear the hiss, wait, go.",
		"de": "Der Schacht ist eng, der Dampf folgt einem Takt. Zischen hören, warten, gehen.",
		"uk": "Лаз тісний, а пара б'є за розкладом. Почув шипіння, перечекай, іди.",
	},
	"voice_unknown": {
		"en": "VOICE ON THE INTERCOM",
		"de": "STIMME AUS DEM LAUTSPRECHER",
		"uk": "ГОЛОС ІЗ ДИНАМІКА",
	},
	"voice_keeper": {
		"en": "HEAD CARETAKER",
		"de": "OBERSTER AUFSEHER",
		"uk": "ГОЛОВНИЙ ДОГЛЯДАЧ",
	},
	"vox31_hello": {
		"en": "Good day. You have no appointment. Then again, we have not had visitors for a long time.",
		"de": "Guten Tag. Sie haben keinen Termin. Allerdings hatten wir lange keinen Besuch.",
		"uk": "Доброго дня. Ви без запису. Проте гостей у нас давно не було.",
	},
	"vox31_beds": {
		"en": "The dying used to lie here. Look how many beds are empty. They did not die.",
		"de": "Hier lagen die Sterbenden. Sehen Sie, wie viele Betten leer sind. Sie sind nicht gestorben.",
		"uk": "Тут лежали приречені. Погляньте, скільки ліжок порожні. Ці люди не померли.",
	},
	"vox31_glass": {
		"en": "Please do not shoot at the glass. I only want to have a look at you.",
		"de": "Bitte nicht auf das Glas schießen. Ich möchte Sie nur ansehen.",
		"uk": "Прошу, не стріляйте у скло. Я лише хочу на вас подивитися.",
	},
	"vox31_wave": {
		"en": "Forgive them. They were more afraid of you than you were of them.",
		"de": "Verzeihen Sie ihnen. Sie hatten mehr Angst vor Ihnen als Sie vor ihnen.",
		"uk": "Вибачте їм. Вони боялися вас більше, ніж ви їх.",
	},
	"vox32_empty": {
		"en": "The drawers hold our first volunteers. They got an early batch. I still visit them.",
		"de": "In den Fächern liegen unsere ersten Freiwilligen. Sie bekamen eine frühe Charge. Ich besuche sie noch.",
		"uk": "У шухлядах наші перші добровольці. Їм дістався ранній склад. Я досі їх навідую.",
	},
	"vox32_name": {
		"en": "I am the Head Caretaker. I look after those who survived. There are more of us than you think.",
		"de": "Ich bin der Oberste Aufseher. Ich sorge für die Überlebenden. Wir sind mehr, als Sie denken.",
		"uk": "Я Головний Доглядач. Я дбаю про тих, хто вижив. Нас більше, ніж ви думаєте.",
	},
	"vox32_spared": {
		"en": "You cut the power instead of shooting. Thank you. They will sleep on.",
		"de": "Sie haben den Strom abgeschaltet, statt zu schießen. Danke. Sie schlafen weiter.",
		"uk": "Ви вимкнули живлення, а не стріляли. Дякую. Вони спатимуть далі.",
	},
	"vox32_killed": {
		"en": "There were people asleep behind that glass. Next time, look for the breaker.",
		"de": "Hinter dem Glas schliefen Menschen. Suchen Sie nächstes Mal den Schalter.",
		"uk": "За тим склом спали люди. Наступного разу шукайте рубильник.",
	},
	"vox33_warm": {
		"en": "Heat, light, clean water. We keep all of it running. What is left up there, where you come from?",
		"de": "Wärme, Licht, sauberes Wasser. Das alles erhalten wir. Was ist oben bei Ihnen geblieben?",
		"uk": "Тепло, світло, чиста вода. Усе це тримаємо ми. А що лишилося нагорі, у вас?",
	},
	"vox33_vent": {
		"en": "It is hot and tight in there for an ordinary human. For us it no longer is.",
		"de": "Für einen gewöhnlichen Menschen ist es dort eng und heiß. Für uns nicht mehr.",
		"uk": "Звичайній людині там тісно й гаряче. Нам уже ні.",
	},
	"vox33_drone": {
		"en": "That is only the repair drone. It does not understand that you are a guest.",
		"de": "Das ist nur die Reparaturdrohne. Sie versteht nicht, dass Sie ein Gast sind.",
		"uk": "Це лише ремонтний дрон. Він не розуміє, що ви гість.",
	},
	"vox33_suit": {
		"en": "The greenhouse is next. Take the suit, the air there is poison. I need you alive.",
		"de": "Als Nächstes kommt das Gewächshaus. Nehmen Sie den Anzug, die Luft ist giftig. Ich brauche Sie lebend.",
		"uk": "Далі теплиця. Візьміть костюм, повітря там отруйне. Ви потрібні мені живим.",
	},
	"log31_a": {
		"en": "Reception log, last page. All 43 of the staff are infected. The doors were locked from the outside.",
		"de": "Empfangsbuch, letzte Seite. Alle 43 Mitarbeiter sind infiziert. Die Türen wurden von außen verriegelt.",
		"uk": "Журнал реєстратури, остання сторінка. Заразилися всі 43 працівники. Двері замкнули ззовні.",
	},
	"log31_b": {
		"en": "Card 17. Day 1: fever. Day 3: no hope. Day 4, after the injection: up and asking for food. The veins turned violet.",
		"de": "Karte 17. Tag 1: Fieber. Tag 3: keine Hoffnung. Tag 4, nach der Spritze: steht auf und will essen. Die Adern sind violett.",
		"uk": "Картка 17. День 1: жар. День 3: надії немає. День 4, після вколу: встав і просить їсти. Вени стали фіолетові.",
	},
	"log31_c": {
		"en": "X-ray, card 17. Muscles like an animal's, twice our speed. The patient makes jokes.",
		"de": "Röntgen, Karte 17. Muskeln wie bei einem Tier, doppelt so schnell wie wir. Der Patient macht Witze.",
		"uk": "Рентген, картка 17. М'язи майже тваринні, удвічі швидший за нас. Пацієнт жартує.",
	},
	"log32_a": {
		"en": "Batch 3. Everyone lives, but the mind does not come back. Keep them cold until we find a remedy.",
		"de": "Charge 3. Alle leben, doch der Verstand kehrt nicht zurück. Kühl lagern, bis wir Rat wissen.",
		"uk": "Склад № 3. Усі живі, але розум не повертається. Тримати на холоді, доки не знайдемо раду.",
	},
	"log32_b": {
		"en": "Batch 7. Deaths: 0. Other viruses do nothing to them. IQ is up by thirty points. The eyes turn violet.",
		"de": "Charge 7. Todesfälle: 0. Andere Viren schaden ihnen nicht. IQ um dreißig Punkte höher. Die Augen werden violett.",
		"uk": "Склад № 7. Смертей: 0. Інші віруси їх не беруть. IQ вищий на тридцять пунктів. Очі стають фіолетові.",
	},
	"log32_c": {
		"en": "The couple from cards 17 and 22 had a son. Healthy. His eyes are violet too.",
		"de": "Das Paar von Karte 17 und 22 hat einen Sohn. Gesund. Auch seine Augen sind violett.",
		"uk": "У подружжя з карток 17 і 22 народився син. Здоровий. Очі теж фіолетові.",
	},
	"log33_a": {
		"en": "Boiler room rota. A shift lasts 20 hours. Nobody complains. Nobody gets tired.",
		"de": "Dienstplan Kesselraum. Eine Schicht dauert 20 Stunden. Niemand klagt. Niemand wird müde.",
		"uk": "Графік котельні. Зміна триває 20 годин. Ніхто не скаржиться. Ніхто не втомлюється.",
	},
	"log33_b": {
		"en": "Order of the Head Caretaker: prepare batch 7 as an aerosol. Enough for a whole city.",
		"de": "Anordnung des Obersten Aufsehers: Charge 7 als Aerosol vorbereiten. Genug für eine ganze Stadt.",
		"uk": "Наказ Головного Доглядача: підготувати склад № 7 як аерозоль. На ціле місто.",
	},
	"log33_c": {
		"en": "Four Levels settlement: 200 people. Explain first. Those who refuse will thank us later.",
		"de": "Siedlung Vier Ebenen: 200 Menschen. Zuerst erklären. Wer ablehnt, wird uns später danken.",
		"uk": "Поселення «Чотири яруси»: 200 людей. Спершу пояснити. Хто відмовиться, подякує згодом.",
	},
	"labz_reception": {
		"en": "Reception",
		"de": "Empfang",
		"uk": "Приймальне відділення",
	},
	"labz_reception_line": {
		"en": "The clock stopped at four. The queue did not.",
		"de": "Die Uhr blieb um vier stehen. Die Schlange nicht.",
		"uk": "Годинник став о четвертій. Черга ні.",
	},
	"labz_ward": {
		"en": "Ward 2",
		"de": "Station 2",
		"uk": "Палата № 2",
	},
	"labz_ward_line": {
		"en": "The drips are full. Someone changes them.",
		"de": "Die Infusionen sind voll. Jemand wechselt sie.",
		"uk": "Крапельниці повні. Їх хтось міняє.",
	},
	"labz_xray": {
		"en": "X-ray room",
		"de": "Röntgenraum",
		"uk": "Рентген-кабінет",
	},
	"labz_xray_line": {
		"en": "The bones are human. The rest is not quite.",
		"de": "Die Knochen sind menschlich. Der Rest nicht ganz.",
		"uk": "Кістки людські. Решта вже не зовсім.",
	},
	"labz_morgue": {
		"en": "Morgue",
		"de": "Leichenhalle",
		"uk": "Морг",
	},
	"labz_morgue_line": {
		"en": "Something is knocking from the inside.",
		"de": "Etwas klopft von innen.",
		"uk": "Щось стукає зсередини.",
	},
	"labz_cryo": {
		"en": "Cryo storage",
		"de": "Kryolager",
		"uk": "Кріосховище",
	},
	"labz_cryo_line": {
		"en": "Mind the ice. It does not mind you.",
		"de": "Achte auf das Eis. Es achtet nicht auf dich.",
		"uk": "Зважай на лід. Він на тебе не зважає.",
	},
	"labz_specimens": {
		"en": "Specimen hall",
		"de": "Probenhalle",
		"uk": "Зала зразків",
	},
	"labz_specimens_line": {
		"en": "They are not dead. They are waiting.",
		"de": "Sie sind nicht tot. Sie warten.",
		"uk": "Вони не мертві. Вони чекають.",
	},
	"labz_boiler": {
		"en": "Boiler house",
		"de": "Kesselhaus",
		"uk": "Котельня",
	},
	"labz_boiler_line": {
		"en": "The fire has not gone out for fifty years.",
		"de": "Das Feuer brennt seit fünfzig Jahren.",
		"uk": "Вогонь не гас п'ятдесят років.",
	},
	"labz_pumps": {
		"en": "Pump room",
		"de": "Pumpenraum",
		"uk": "Насосна",
	},
	"labz_pumps_line": {
		"en": "Fresh oil on every bearing.",
		"de": "Frisches Öl auf jedem Lager.",
		"uk": "На кожному підшипнику свіже мастило.",
	},
	"labz_vents": {
		"en": "Ventilation",
		"de": "Lüftung",
		"uk": "Вентиляція",
	},
	"labz_vents_line": {
		"en": "From here the air reaches every floor.",
		"de": "Von hier strömt die Luft in jedes Stockwerk.",
		"uk": "Звідси повітря йде на кожен поверх.",
	},
	"labz_control": {
		"en": "Control room",
		"de": "Leitstand",
		"uk": "Диспетчерська",
	},
	"labz_control_line": {
		"en": "The coffee in the mug is still hot.",
		"de": "Der Kaffee in der Tasse ist noch heiß.",
		"uk": "Кава в чашці ще гаряча.",
	},

	# --- Biome 4: Sectors 34-36 ---
	"lab_grow_light": {
		"en": "[E] Grow lamp",
		"de": "[E] Pflanzenlampe",
		"uk": "[E] Фітолампа",
	},
	"lab_airlock": {
		"en": "[E] Next airlock",
		"de": "[E] Nächste Schleuse",
		"uk": "[E] Наступний шлюз",
	},
	"lab_talk": {
		"en": "[E] Talk",
		"de": "[E] Reden",
		"uk": "[E] Поговорити",
	},
	"voice_gardener": {
		"en": "SOFIIA, GARDENER",
		"de": "SOFIJA, GÄRTNERIN",
		"uk": "СОФІЯ, САДІВНИЦЯ",
	},
	"rz_lab_vines": {
		"en": "The curtain fears violet light. The lamp does not burn long, so run.",
		"de": "Der Vorhang fürchtet violettes Licht. Die Lampe brennt nicht lange, also lauf.",
		"uk": "Завіса боїться фіолетового світла. Лампа горить недовго, тож біжи.",
	},
	"rz_lab_spray": {
		"en": "Three dry sprinklers hang above the sand. Hit all of them within eight seconds and it will rain.",
		"de": "Drei trockene Sprenger hängen über dem Sand. Triff alle in acht Sekunden, dann regnet es.",
		"uk": "Над піском висять три сухі розпилювачі. Влуч у всі за вісім секунд, і піде дощ.",
	},
	"rz_lab_sweep": {
		"en": "The light walks from left to right and does not look into the yellow niches.",
		"de": "Das Licht wandert von links nach rechts und schaut nicht in die gelben Nischen.",
		"uk": "Світло йде зліва направо і не зазирає в жовті ніші.",
	},
	"rz_lab_robot": {
		"en": "Its plate stops bullets. After a burst it overheats and opens its vents. Shoot then, or from behind.",
		"de": "Seine Platte hält Kugeln ab. Nach einer Salve überhitzt er und öffnet die Lüfter. Dann schießen, oder von hinten.",
		"uk": "Його щит тримає кулі. Після черги він перегрівається й відкриває решітки. Бий тоді або ззаду.",
	},
	"rz_lab_claws": {
		"en": "The solvent eats boots, not crates. Ride with the manipulators.",
		"de": "Das Lösungsmittel frisst Stiefel, keine Kisten. Fahr mit den Greifern.",
		"uk": "Розчинник їсть чоботи, а не ящики. Їдь разом із маніпуляторами.",
	},
	"rz_lab_vats": {
		"en": "Each vat grows a soldier in nine seconds. Every switch you throw is one enemy less.",
		"de": "Jeder Tank züchtet in neun Sekunden einen Soldaten. Jeder Schalter spart dir einen Gegner.",
		"uk": "Кожен чан вирощує солдата за дев'ять секунд. Кожен рубильник забирає в тебе одного ворога.",
	},
	"gard34_1": {
		"en": "Please do not shoot. I am only watering the plants.",
		"de": "Bitte nicht schießen. Ich gieße nur die Pflanzen.",
		"uk": "Не стріляйте, прошу. Я просто поливаю.",
	},
	"gard34_2": {
		"en": "I was dying when he gave me the injection. Now I am seventy and can lift this table with one hand.",
		"de": "Ich lag im Sterben, als er mir die Spritze gab. Heute bin ich siebzig und hebe diesen Tisch mit einer Hand.",
		"uk": "Я помирала, коли він зробив мені укол. Тепер мені сімдесят, і я піднімаю цей стіл однією рукою.",
	},
	"gard34_3": {
		"en": "He is kind. But he has stopped asking whether people want it.",
		"de": "Er ist gütig. Aber er fragt nicht mehr, ob die Menschen es wollen.",
		"uk": "Він добрий. Але він перестав питати, чи люди цього хочуть.",
	},
	"vox34_garden": {
		"en": "Our food grows here, and half of our medicine. Please keep off the beds.",
		"de": "Hier wächst unser Essen und die Hälfte unserer Medizin. Bitte nicht auf die Beete treten.",
		"uk": "Тут росте наша їжа й половина наших ліків. Прошу, не топчіть грядок.",
	},
	"vox34_dry": {
		"en": "We learned to live without your world. We even make our own rain.",
		"de": "Wir haben gelernt, ohne Ihre Welt zu leben. Sogar den Regen machen wir selbst.",
		"uk": "Ми навчилися жити без вашого світу. Навіть дощ робимо самі.",
	},
	"vox34_spores": {
		"en": "These spores kill an ordinary human within a minute. To us they do not even smell.",
		"de": "Diese Sporen töten einen gewöhnlichen Menschen in einer Minute. Wir riechen sie nicht einmal.",
		"uk": "Ці спори вбивають звичайну людину за хвилину. Для нас вони навіть не пахнуть.",
	},
	"vox35_light": {
		"en": "Ultraviolet burns everything foreign. It only keeps us warm.",
		"de": "Ultraviolett verbrennt alles Fremde. Uns wärmt es nur.",
		"uk": "Ультрафіолет випалює все чуже. Нас він лише гріє.",
	},
	"vox35_wait": {
		"en": "We do not let the disease out. We are waiting until the people above are ready for the cure.",
		"de": "Wir lassen die Seuche nicht hinaus. Wir warten, bis die Menschen oben für das Heilmittel bereit sind.",
		"uk": "Ми не випускаємо заразу. Ми чекаємо, доки люди нагорі будуть готові до ліків.",
	},
	"vox35_robots": {
		"en": "The robots see a threat in you. Convince me that they are wrong.",
		"de": "Die Roboter sehen in Ihnen eine Bedrohung. Überzeugen Sie mich, dass sie irren.",
		"uk": "Роботи бачать у вас загрозу. Переконайте мене, що вони помиляються.",
	},
	"vox35_wave": {
		"en": "You shoot well. Imagine what you could do after a single injection.",
		"de": "Sie schießen gut. Stellen Sie sich vor, was Sie nach einer einzigen Spritze könnten.",
		"uk": "Ви влучно стріляєте. Уявіть, що ви зможете після одного уколу.",
	},
	"vox36_cells": {
		"en": "You came for an answer. It is here, in every cell of my people.",
		"de": "Sie kamen wegen einer Antwort. Sie ist hier, in jeder Zelle meiner Leute.",
		"uk": "Ви прийшли по відповідь. Вона тут, у кожній клітині моїх людей.",
	},
	"vox36_squad": {
		"en": "A squad once came down here. A few drops of blood were left. We gave them bodies again. Not yet the memory.",
		"de": "Einst kam ein Trupp herunter. Ein paar Tropfen Blut blieben. Wir gaben ihnen wieder Körper. Noch keine Erinnerung.",
		"uk": "Колись сюди спускався загін. Лишилося кілька крапель крові. Тіла ми повернули. Пам'ять поки що ні.",
	},
	"vox36_window": {
		"en": "Look through the window. That is the future. It sleeps and fears nobody.",
		"de": "Schauen Sie durch das Fenster. Das ist die Zukunft. Sie schläft und fürchtet niemanden.",
		"uk": "Погляньте у вікно. Це майбутнє. Воно спить і нікого не боїться.",
	},
	"vox36_wave": {
		"en": "There is an ampoule on the table. I will not force you. Not yet.",
		"de": "Auf dem Tisch liegt eine Ampulle. Ich zwinge Sie nicht. Noch nicht.",
		"uk": "На столі лежить ампула. Я вас не змушую. Поки що.",
	},
	"log34_a": {
		"en": "A child's drawing. Dad, Mum and me. Everybody is violet. The sun is yellow.",
		"de": "Eine Kinderzeichnung. Papa, Mama und ich. Alle sind violett. Die Sonne ist gelb.",
		"uk": "Дитячий малюнок. Тато, мама і я. Усі фіолетові. Сонце жовте.",
	},
	"log34_b": {
		"en": "Someone spilled batch 7 on bed four. Bed four now bites.",
		"de": "Jemand hat Charge 7 auf Beet vier verschüttet. Beet vier beißt jetzt.",
		"uk": "Хтось пролив склад № 7 на четверту грядку. Тепер четверта грядка кусається.",
	},
	"log34_c": {
		"en": "There are 118 of us now. The harvest is enough for 300. The Caretaker says: grow more.",
		"de": "Wir sind jetzt 118. Die Ernte reicht für 300. Der Aufseher sagt: mehr anbauen.",
		"uk": "Нас уже 118. Урожаю вистачить на 300. Доглядач каже: садіть більше.",
	},
	"log35_a": {
		"en": "Airlock rule 1: nobody goes up except the Caretaker. Rule 2: do not ask him about it.",
		"de": "Schleusenregel 1: Niemand geht hinauf außer dem Aufseher. Regel 2: Frag ihn nicht danach.",
		"uk": "Правило шлюзу 1: нагору не виходить ніхто, крім Доглядача. Правило 2: не питайте його про це.",
	},
	"log35_b": {
		"en": "The guard robots will not fire at children. We checked it twice.",
		"de": "Die Wachroboter schießen nicht auf Kinder. Wir haben es zweimal geprüft.",
		"uk": "Охоронні роботи не стріляють у дітей. Ми перевірили двічі.",
	},
	"log35_c": {
		"en": "Vote: take the vaccine to the surface. For: 71. Against: 46. The Caretaker: for everyone.",
		"de": "Abstimmung: den Impfstoff nach oben bringen. Dafür: 71. Dagegen: 46. Der Aufseher: für alle.",
		"uk": "Голосування: нести вакцину нагору. За: 71. Проти: 46. Доглядач: за всіх.",
	},
	"log36_a": {
		"en": "Batch 7, final report. Mortality: 0 %. Side effect: us.",
		"de": "Charge 7, Abschlussbericht. Sterblichkeit: 0 %. Nebenwirkung: wir.",
		"uk": "Склад № 7, підсумок. Смертність: 0 %. Побічна дія: ми.",
	},
	"log36_b": {
		"en": "Clone 12 asked what his name was. We had no answer.",
		"de": "Klon 12 fragte, wie er heiße. Wir hatten keine Antwort.",
		"uk": "Клон № 12 спитав, як його звати. Ми не мали відповіді.",
	},
	"log36_c": {
		"en": "The hundredth child was born today. We named her Hope.",
		"de": "Heute wurde das hundertste Kind geboren. Wir nannten sie Hoffnung.",
		"uk": "Сьогодні народилася сота дитина. Назвали Надією.",
	},
	"labz_potting": {
		"en": "Potting room",
		"de": "Pflanzraum",
		"uk": "Розсадник",
	},
	"labz_potting_line": {
		"en": "Someone lives here and is not hiding.",
		"de": "Hier lebt jemand und versteckt sich nicht.",
		"uk": "Тут хтось живе й не ховається.",
	},
	"labz_tropics": {
		"en": "Tropical house",
		"de": "Tropenhaus",
		"uk": "Тропічна теплиця",
	},
	"labz_tropics_line": {
		"en": "The plants turn their heads after you.",
		"de": "Die Pflanzen drehen sich nach dir um.",
		"uk": "Рослини повертають голови тобі вслід.",
	},
	"labz_desert": {
		"en": "Dry house",
		"de": "Trockenhaus",
		"uk": "Посушлива теплиця",
	},
	"labz_desert_line": {
		"en": "No drop for three years. By design.",
		"de": "Seit drei Jahren kein Tropfen. Mit Absicht.",
		"uk": "Три роки ні краплі. Так задумано.",
	},
	"labz_fungus": {
		"en": "Mushroom house",
		"de": "Pilzhaus",
		"uk": "Грибниця",
	},
	"labz_fungus_line": {
		"en": "Do not breathe in.",
		"de": "Nicht einatmen.",
		"uk": "Не вдихай.",
	},
	"labz_uvhall": {
		"en": "Ultraviolet hall",
		"de": "Ultravioletthalle",
		"uk": "Зала ультрафіолету",
	},
	"labz_uvhall_line": {
		"en": "Even dust does not survive here.",
		"de": "Hier überlebt nicht einmal Staub.",
		"uk": "Тут не виживає навіть пил.",
	},
	"labz_scan": {
		"en": "Airlock chain",
		"de": "Schleusenkette",
		"uk": "Ланцюг шлюзів",
	},
	"labz_scan_line": {
		"en": "The door behind closes first.",
		"de": "Zuerst schließt die Tür hinter dir.",
		"uk": "Спершу зачиняються двері за спиною.",
	},
	"labz_guard": {
		"en": "Guard room",
		"de": "Wachraum",
		"uk": "Вартова",
	},
	"labz_guard_line": {
		"en": "Half of the lockers are empty.",
		"de": "Die Hälfte der Schränke ist leer.",
		"uk": "Половина шаф порожня.",
	},
	"labz_arms": {
		"en": "Manipulator hall",
		"de": "Greiferhalle",
		"uk": "Зала маніпуляторів",
	},
	"labz_arms_line": {
		"en": "The machines never take a break.",
		"de": "Die Maschinen machen nie Pause.",
		"uk": "Машини не роблять перерв.",
	},
	"labz_clones": {
		"en": "Clone hall",
		"de": "Klonhalle",
		"uk": "Зала клонів",
	},
	"labz_clones_line": {
		"en": "The same face eleven times.",
		"de": "Elfmal dasselbe Gesicht.",
		"uk": "Одне обличчя одинадцять разів.",
	},
	"labz_gene": {
		"en": "Genetics and nursery",
		"de": "Genetik und Säuglingsstation",
		"uk": "Генетика й дитяча",
	},
	"labz_gene_line": {
		"en": "Quiet, please. They are asleep.",
		"de": "Bitte leise. Sie schlafen.",
		"uk": "Тихіше, будь ласка. Вони сплять.",
	},

	# --- Biome 4: Sectors 37-40 ---
	"lab_push_ladder": {
		"en": "[E] Roll the ladder",
		"de": "[E] Leiter rollen",
		"uk": "[E] Покотити драбину",
	},
	"lab_take_book": {
		"en": "[E] Take the register",
		"de": "[E] Register nehmen",
		"uk": "[E] Взяти журнал",
	},
	"lab_touch": {
		"en": "[E] Check",
		"de": "[E] Prüfen",
		"uk": "[E] Перевірити",
	},
	"voice_teacher": {
		"en": "MARHARYTA, TEACHER",
		"de": "MARHARYTA, LEHRERIN",
		"uk": "МАРГАРИТА, ВЧИТЕЛЬКА",
	},
	"lab_boss_shield": {
		"en": "SHIELD! Cut the power of the three capsules",
		"de": "SCHILD! Kappe den Strom der drei Kapseln",
		"uk": "ЩИТ! Знеструм три капсули",
	},
	"lab_boss_mutant": {
		"en": "HE TOOK THE FULL DOSE!",
		"de": "ER HAT DIE VOLLE DOSIS GENOMMEN!",
		"uk": "ВІН ПРИЙНЯВ ПОВНУ ДОЗУ!",
	},
	"obj_boss4": {
		"en": "BIOME 4 BOSS: STOP THE HEAD CARETAKER",
		"de": "BIOM 4 BOSS: STOPPE DEN OBERSTEN AUFSEHER",
		"uk": "БОС БІОМУ 4: ЗУПИНИТИ ГОЛОВНОГО ДОГЛЯДАЧА",
	},
	"win_boss4": {
		"en": "BIOME 4 CLEARED! THE LABORATORY IS SILENT!",
		"de": "BIOM 4 GESCHAFFT! DAS LABOR SCHWEIGT!",
		"uk": "БІОМ 4 ЗАВЕРШЕНО! ЛАБОРАТОРІЯ МОВЧИТЬ!",
	},
	"rz_lab_records": {
		"en": "Three registers lie on the top shelves. The ladder rolls along its rail if you push it.",
		"de": "Drei Register liegen auf den obersten Regalen. Die Leiter rollt auf ihrer Schiene, wenn du sie anschiebst.",
		"uk": "Три журнали лежать на верхніх полицях. Драбина котиться по рейці, якщо її штовхнути.",
	},
	"rz_lab_holo": {
		"en": "Not everyone here has a body. Shoot the small projector, not the ghost.",
		"de": "Nicht jeder hier hat einen Körper. Triff den kleinen Projektor, nicht den Geist.",
		"uk": "Не в кожного тут є тіло. Бий маленький проєктор, а не привида.",
	},
	"rz_lab_bridges": {
		"en": "Bridges of light blink before they vanish. The coolant below forgives nobody.",
		"de": "Lichtbrücken blinken, bevor sie verschwinden. Das Kühlmittel darunter verzeiht niemandem.",
		"uk": "Мости зі світла блимають перед тим, як зникнути. Охолоджувач унизу не прощає нікому.",
	},
	"rz_lab_double": {
		"en": "He repeats your steps and answers every shot. Shoot, then jump.",
		"de": "Er wiederholt deine Schritte und beantwortet jeden Schuss. Schieß, dann spring.",
		"uk": "Він повторює твої кроки й відповідає на кожен постріл. Стріляй і одразу стрибай.",
	},
	"rz_lab_home": {
		"en": "Look at every thing, then turn your back. One of them will change. Touch that one.",
		"de": "Sieh dir alles an, dann dreh dich um. Ein Ding verändert sich. Berühre es.",
		"uk": "Роздивися всі речі, тоді відвернися. Одна з них зміниться. Торкнися саме її.",
	},
	"rz_lab_keypad": {
		"en": "Three rooms, three digits. The order of the rooms is the order of the code.",
		"de": "Drei Räume, drei Ziffern. Die Reihenfolge der Räume ist die Reihenfolge des Codes.",
		"uk": "Три кімнати, три цифри. Порядок кімнат і є порядком коду.",
	},
	"rz_lab_boss": {
		"en": "Do not shoot while the glass is alive. People sleep behind it. Cut the power first.",
		"de": "Schieß nicht, solange das Glas lebt. Dahinter schlafen Menschen. Kappe zuerst den Strom.",
		"uk": "Не стріляй, поки скло живе. За ним сплять люди. Спершу знеструм капсули.",
	},
	"teach39_1": {
		"en": "Quiet, the children are writing a dictation. You can put the gun on the shelf.",
		"de": "Leise, die Kinder schreiben ein Diktat. Die Waffe können Sie ins Regal legen.",
		"uk": "Тихіше, діти пишуть диктант. Зброю можна покласти на полицю.",
	},
	"teach39_2": {
		"en": "They have never seen the sky. I draw it for them every morning.",
		"de": "Sie haben nie den Himmel gesehen. Ich zeichne ihn jeden Morgen für sie.",
		"uk": "Вони ніколи не бачили неба. Я малюю його для них щоранку.",
	},
	"teach39_3": {
		"en": "If you meet him, ask why he voted for everyone. I voted against.",
		"de": "Wenn Sie ihn treffen, fragen Sie, warum er für alle abgestimmt hat. Ich war dagegen.",
		"uk": "Якщо зустрінете його, спитайте, чому він проголосував за всіх. Я була проти.",
	},
	"vox37_books": {
		"en": "Every book that survived is here. We did not only save ourselves.",
		"de": "Hier ist jedes Buch, das überlebt hat. Wir haben nicht nur uns gerettet.",
		"uk": "Тут кожна книжка, що вціліла. Ми рятували не тільки себе.",
	},
	"vox37_dark": {
		"en": "The archivist does not like light. Do not take it personally.",
		"de": "Der Archivar mag kein Licht. Nehmen Sie es nicht persönlich.",
		"uk": "Архіваріус не любить світла. Не беріть цього на свій рахунок.",
	},
	"vox37_names": {
		"en": "These drawers hold the names of all who died upstairs. I read ten every evening. The first is always Lena.",
		"de": "In diesen Schubladen liegen die Namen aller, die oben starben. Jeden Abend lese ich zehn. Der erste ist immer Lena.",
		"uk": "У цих шухлядах імена всіх, хто загинув нагорі. Щовечора я читаю десять. Перша завжди Лена.",
	},
	"vox37_wave": {
		"en": "You did not burn a single page. Thank you. That matters to me.",
		"de": "Sie haben keine einzige Seite verbrannt. Danke. Das bedeutet mir etwas.",
		"uk": "Ви не спалили жодної сторінки. Дякую. Для мене це важить.",
	},
	"vox38_earth": {
		"en": "This is how the Earth looked. This is how it will look again, with us.",
		"de": "So sah die Erde aus. So wird sie wieder aussehen, mit uns.",
		"uk": "Такою була Земля. Такою вона буде знову, з нами.",
	},
	"vox38_step": {
		"en": "Trust the light. We learned to walk on it when there was nothing else left.",
		"de": "Vertrauen Sie dem Licht. Wir lernten darauf zu gehen, als nichts anderes mehr blieb.",
		"uk": "Довіртеся світлу. Ми навчилися ходити по ньому, коли іншого не лишилося.",
	},
	"vox38_mirror": {
		"en": "I would like you to meet somebody. He is as stubborn as you are.",
		"de": "Ich möchte Ihnen jemanden vorstellen. Er ist so stur wie Sie.",
		"uk": "Хочу вас декому відрекомендувати. Він такий самий упертий.",
	},
	"vox38_after": {
		"en": "You have just defeated the man you were. The next one will be better.",
		"de": "Sie haben gerade den Menschen besiegt, der Sie waren. Der nächste wird besser.",
		"uk": "Ви щойно перемогли того, ким були. Наступний буде кращим.",
	},
	"vox38_wave": {
		"en": "Only the living quarters lie ahead. Please wipe your boots.",
		"de": "Vor Ihnen liegen nur noch die Wohnräume. Bitte Schuhe abtreten.",
		"uk": "Далі лише житлові кімнати. Витріть, будь ласка, ноги.",
	},
	"vox39_home": {
		"en": "Everyone has gone down to the shelter. I asked them to. There are only things here.",
		"de": "Alle sind in den Schutzraum gegangen. Ich bat sie darum. Hier sind nur Dinge.",
		"uk": "Усі зійшли в укриття. Я попросив. Тут лишилися самі речі.",
	},
	"vox39_table": {
		"en": "A place is laid for you as well. Only leave me the empty chair beside mine.",
		"de": "Auch für Sie ist gedeckt. Nur der leere Stuhl neben meinem bleibt bitte frei.",
		"uk": "Вам теж накрито. Тільки порожній стілець біля мого, прошу, не займайте.",
	},
	"vox39_kids": {
		"en": "They ask what people upstairs are like. What should I tell them about you?",
		"de": "Sie fragen, wie die Menschen oben sind. Was soll ich ihnen über Sie erzählen?",
		"uk": "Вони питають, які вони, люди нагорі. Що мені розповісти їм про вас?",
	},
	"vox39_sorry": {
		"en": "The robots act on an old order. I could cancel it. Forgive me, I will not.",
		"de": "Die Roboter folgen einem alten Befehl. Ich könnte ihn aufheben. Verzeihen Sie, ich tue es nicht.",
		"uk": "Роботи виконують старий наказ. Я міг би його скасувати. Пробачте, не скасую.",
	},
	"vox39_wave": {
		"en": "Come in. The door is open. It was never locked from my side.",
		"de": "Kommen Sie herein. Die Tür ist offen. Von meiner Seite war sie nie verschlossen.",
		"uk": "Заходьте. Двері відчинено. З мого боку їх ніколи не замикали.",
	},
	"vox40_hello": {
		"en": "At last. I have wanted to talk without loudspeakers for a long time.",
		"de": "Endlich. Ich wollte schon lange ohne Lautsprecher mit Ihnen reden.",
		"uk": "Нарешті. Я давно хотів поговорити без гучномовців.",
	},
	"vox40_offer": {
		"en": "One injection. You will never be ill again. You will run like a wolf and remember every book.",
		"de": "Eine Spritze. Sie werden nie wieder krank. Sie laufen wie ein Wolf und behalten jedes Buch.",
		"uk": "Один укол. Ви більше не хворітимете. Бігатимете, мов вовк, і пам'ятатимете кожну книжку.",
	},
	"vox40_choice": {
		"en": "The people upstairs are dying one by one. I can stop it. Are you really going to stop me?",
		"de": "Oben sterben die Menschen, einer nach dem anderen. Ich kann es beenden. Wollen Sie mich wirklich aufhalten?",
		"uk": "Люди нагорі вмирають одне за одним. Я можу це спинити. Невже ви спините мене?",
	},
	"vox40_provoked": {
		"en": "I understand. That is also an answer.",
		"de": "Ich verstehe. Auch das ist eine Antwort.",
		"uk": "Розумію. Це теж відповідь.",
	},
	"vox40_second": {
		"en": "You are good. Do you see how much better you could be?",
		"de": "Sie sind gut. Sehen Sie, wie viel besser Sie sein könnten?",
		"uk": "Ви добре б'єтеся. Бачите, наскільки кращим ви могли б бути?",
	},
	"vox40_third": {
		"en": "Then look at what you are afraid of.",
		"de": "Dann sehen Sie, wovor Sie Angst haben.",
		"uk": "Тоді подивіться на те, чого боїтеся.",
	},
	"vox40_end1": {
		"en": "Enough. I hear my own heart. It has been a long time.",
		"de": "Genug. Ich höre mein eigenes Herz. Das ist lange her.",
		"uk": "Досить. Я чую власне серце. Давно такого не було.",
	},
	"vox40_end2": {
		"en": "I cured everyone who asked. And then I stopped asking.",
		"de": "Ich heilte jeden, der mich darum bat. Und dann hörte ich auf zu fragen.",
		"uk": "Я лікував кожного, хто просив. А потім перестав питати.",
	},
	"vox40_end3": {
		"en": "The formula is on the table. Now you decide whom to ask.",
		"de": "Die Formel liegt auf dem Tisch. Jetzt entscheiden Sie, wen Sie fragen.",
		"uk": "Формула на столі. Тепер вам вирішувати, кого питати.",
	},
	"vox40_saved": {
		"en": "You left all six alive. So it can be done that way too.",
		"de": "Sie haben alle sechs am Leben gelassen. Also geht es auch so.",
		"uk": "Ви лишили живими всіх шістьох. Отже, можна й так.",
	},
	"vox40_broken": {
		"en": "Those behind the glass had names. Look them up in the library.",
		"de": "Die hinter dem Glas hatten Namen. Schlagen Sie sie in der Bibliothek nach.",
		"uk": "Ті, що за склом, мали імена. Знайдіть їх у бібліотеці.",
	},
	"log37_a": {
		"en": "Reading list for the new arrivals: anatomy, gardening, fairy tales. In that order.",
		"de": "Leseliste für Neue: Anatomie, Gartenbau, Märchen. In dieser Reihenfolge.",
		"uk": "Список для новеньких: анатомія, городництво, казки. Саме в такому порядку.",
	},
	"log37_b": {
		"en": "The archivist reads in the dark now. He says letters glow. I believe him.",
		"de": "Der Archivar liest jetzt im Dunkeln. Er sagt, die Buchstaben leuchten. Ich glaube ihm.",
		"uk": "Архіваріус тепер читає в темряві. Каже, літери світяться. Я йому вірю.",
	},
	"log37_c": {
		"en": "Page torn out of the Caretaker's diary: today I forgot my wife's voice.",
		"de": "Herausgerissene Seite aus dem Tagebuch des Aufsehers: Heute habe ich die Stimme meiner Frau vergessen.",
		"uk": "Вирвана сторінка зі щоденника Доглядача: сьогодні я забув голос дружини.",
	},
	"log38_a": {
		"en": "The atrium shows the sky of the last evening before the lockdown. Nobody asks to change it.",
		"de": "Das Atrium zeigt den Himmel des letzten Abends vor der Abriegelung. Niemand will ihn ändern.",
		"uk": "Атріум показує небо останнього вечора перед блокуванням. Ніхто не просить його змінити.",
	},
	"log38_b": {
		"en": "Guest profile ready. Height, gait, reaction. He never reloads behind cover.",
		"de": "Gastprofil fertig. Größe, Gang, Reaktion. Er lädt nie in Deckung nach.",
		"uk": "Профіль гостя готовий. Зріст, хода, реакція. Ніколи не перезаряджає в укритті.",
	},
	"log38_c": {
		"en": "Test 14. The hologram of my brother smiled first. I switched it off.",
		"de": "Test 14. Das Hologramm meines Bruders lächelte zuerst. Ich schaltete es ab.",
		"uk": "Проба 14. Голограма мого брата усміхнулася першою. Я її вимкнув.",
	},
	"log39_a": {
		"en": "House rules: shoes by the door, no running on the walls, dinner at seven.",
		"de": "Hausregeln: Schuhe an die Tür, nicht auf den Wänden rennen, Abendessen um sieben.",
		"uk": "Правила дому: взуття біля дверей, по стінах не бігати, вечеря о сьомій.",
	},
	"log39_b": {
		"en": "Menu: mushroom soup, tomatoes, bread. Extra plate for the guest.",
		"de": "Menü: Pilzsuppe, Tomaten, Brot. Ein Teller mehr für den Gast.",
		"uk": "Меню: грибний суп, помідори, хліб. Ще одна тарілка для гостя.",
	},
	"log39_c": {
		"en": "Homework: draw what the sun feels like. Do not write that you do not know.",
		"de": "Hausaufgabe: Zeichne, wie sich die Sonne anfühlt. Schreib nicht, dass du es nicht weißt.",
		"uk": "Домашнє завдання: намалюй, яке сонце на дотик. Не пиши, що не знаєш.",
	},
	"labz_readroom": {
		"en": "Reading room",
		"de": "Lesesaal",
		"uk": "Читальна зала",
	},
	"labz_readroom_line": {
		"en": "It smells of paper and tea.",
		"de": "Es riecht nach Papier und Tee.",
		"uk": "Пахне папером і чаєм.",
	},
	"labz_stacks": {
		"en": "Book stacks",
		"de": "Büchermagazin",
		"uk": "Книгосховище",
	},
	"labz_stacks_line": {
		"en": "Somebody reads here without a lamp.",
		"de": "Hier liest jemand ohne Lampe.",
		"uk": "Хтось тут читає без лампи.",
	},
	"labz_archive": {
		"en": "Archive of names",
		"de": "Archiv der Namen",
		"uk": "Архів імен",
	},
	"labz_archive_line": {
		"en": "One drawer for every family.",
		"de": "Eine Schublade für jede Familie.",
		"uk": "По шухляді на кожну родину.",
	},
	"labz_vault": {
		"en": "Vault",
		"de": "Tresorraum",
		"uk": "Сховище",
	},
	"labz_vault_line": {
		"en": "The most valuable thing here is seeds and fairy tales.",
		"de": "Das Wertvollste hier sind Samen und Märchen.",
		"uk": "Найцінніше тут — насіння й казки.",
	},
	"labz_holohall": {
		"en": "Holographic atrium",
		"de": "Holografisches Atrium",
		"uk": "Голографічний атріум",
	},
	"labz_holohall_line": {
		"en": "A sky you can switch off.",
		"de": "Ein Himmel, den man abschalten kann.",
		"uk": "Небо, яке можна вимкнути.",
	},
	"labz_bridges": {
		"en": "Bridges of light",
		"de": "Lichtbrücken",
		"uk": "Мости світла",
	},
	"labz_bridges_line": {
		"en": "They hold you as long as they glow.",
		"de": "Sie tragen dich, solange sie leuchten.",
		"uk": "Тримають, доки світяться.",
	},
	"labz_mirrors": {
		"en": "Hall of mirrors",
		"de": "Spiegelsaal",
		"uk": "Дзеркальна зала",
	},
	"labz_mirrors_line": {
		"en": "One reflection is late.",
		"de": "Ein Spiegelbild kommt zu spät.",
		"uk": "Одне відображення запізнюється.",
	},
	"labz_orbit": {
		"en": "Orbit",
		"de": "Orbit",
		"uk": "Орбіта",
	},
	"labz_orbit_line": {
		"en": "Not every guard is real.",
		"de": "Nicht jeder Wächter ist echt.",
		"uk": "Не кожен вартовий справжній.",
	},
	"labz_flat": {
		"en": "Living room",
		"de": "Wohnzimmer",
		"uk": "Вітальня",
	},
	"labz_flat_line": {
		"en": "The tea is still warm.",
		"de": "Der Tee ist noch warm.",
		"uk": "Чай іще теплий.",
	},
	"labz_dining": {
		"en": "Dining room",
		"de": "Speisesaal",
		"uk": "Їдальня",
	},
	"labz_dining_line": {
		"en": "The table is laid. One plate too many.",
		"de": "Der Tisch ist gedeckt. Ein Teller zu viel.",
		"uk": "Стіл накрито. На одну тарілку більше.",
	},
	"labz_classroom": {
		"en": "Classroom",
		"de": "Klassenzimmer",
		"uk": "Клас",
	},
	"labz_classroom_line": {
		"en": "On the board is a sun nobody has seen.",
		"de": "An der Tafel eine Sonne, die niemand gesehen hat.",
		"uk": "На дошці сонце, якого ніхто не бачив.",
	},
	"labz_hallway": {
		"en": "Staff corridor",
		"de": "Personalflur",
		"uk": "Коридор персоналу",
	},
	"labz_hallway_line": {
		"en": "The cleaners have stopped cleaning.",
		"de": "Die Putzroboter putzen nicht mehr.",
		"uk": "Прибиральники більше не прибирають.",
	},
	"labz_heart": {
		"en": "Sterile core",
		"de": "Steriler Kern",
		"uk": "Стерильне ядро",
	},
	"labz_heart_line": {
		"en": "He has been waiting.",
		"de": "Er hat gewartet.",
		"uk": "Він чекав.",
	},

	# --- Finale ---
	"fin_core": {
		"en": "It was over. The room was so quiet that I could hear the lamps.",
		"de": "Es war vorbei. Der Raum war so still, dass ich die Lampen hörte.",
		"uk": "Усе скінчилося. У залі стало так тихо, що я чув лампи.",
	},
	"fin_core_ally": {
		"en": "It was over. Mykyta lowered his gun too. It was so quiet that I could hear the lamps.",
		"de": "Es war vorbei. Auch Mykyta senkte die Waffe. Es war so still, dass ich die Lampen hörte.",
		"uk": "Усе скінчилося. Микита теж опустив зброю. Стало так тихо, що я чув лампи.",
	},
	"fin_keeper": {
		"en": "\"Batch seven. I wrote it for my wife. She did not live to see it.\"",
		"de": "\"Charge sieben. Ich schrieb sie für meine Frau. Sie hat es nicht mehr erlebt.\"",
		"uk": "«Склад номер сім. Я писав його для дружини. Вона не дочекалася».",
	},
	"fin_table": {
		"en": "One ampoule and one sheet of paper. Everything he had kept behind those doors for fifty years.",
		"de": "Eine Ampulle und ein Blatt Papier. Alles, was er fünfzig Jahre hinter diesen Türen hütete.",
		"uk": "Одна ампула й один аркуш. Усе, що він півстоліття тримав за тими дверима.",
	},
	"fin_price": {
		"en": "It takes death away. And it takes away the person you were.",
		"de": "Es nimmt den Tod. Und es nimmt den Menschen, der man war.",
		"uk": "Вона забирає смерть. І забирає того, ким ти був.",
	},
	"fin_question": {
		"en": "What will you do with the formula?",
		"de": "Was tust du mit der Formel?",
		"uk": "Що ти зробиш із формулою?",
	},
	"fin_keys": {
		"en": "[A] / [D] choose   [Enter] confirm",
		"de": "[A] / [D] wählen   [Enter] bestätigen",
		"uk": "[A] / [D] вибрати   [Enter] підтвердити",
	},
	"fin_destroy": {
		"en": "DESTROY IT",
		"de": "VERNICHTEN",
		"uk": "ЗНИЩИТИ",
	},
	"fin_destroy_line": {
		"en": "People will stay people. Some of them will die of what this ampoule could have cured.",
		"de": "Menschen bleiben Menschen. Manche werden an dem sterben, was diese Ampulle heilen könnte.",
		"uk": "Люди лишаться людьми. Хтось із них помре від того, що ця ампула могла вилікувати.",
	},
	"fin_offer": {
		"en": "CARRY IT UP",
		"de": "NACH OBEN BRINGEN",
		"uk": "ЗАБРАТИ НАГОРУ",
	},
	"fin_offer_line": {
		"en": "You will ask everyone and force nobody. The world will no longer be the one you were saving.",
		"de": "Du wirst jeden fragen und niemanden zwingen. Die Welt wird nicht mehr die sein, die du retten wolltest.",
		"uk": "Ти питатимеш кожного й не змусиш нікого. Світ уже не буде тим, який ти рятував.",
	},
	"fin_smash": {
		"en": "I did not want to be the next man who decides for everyone.",
		"de": "Ich wollte nicht der Nächste sein, der für alle entscheidet.",
		"uk": "Я не хотів стати наступним, хто вирішує за всіх.",
	},
	"fin_burn": {
		"en": "The sheet burned longer than I expected.",
		"de": "Das Blatt brannte länger, als ich dachte.",
		"uk": "Аркуш горів довше, ніж я думав.",
	},
	"fin_farewell": {
		"en": "They did not beg and they did not thank me. They simply made way.",
		"de": "Sie baten nicht und dankten nicht. Sie machten einfach Platz.",
		"uk": "Вони не просили й не дякували. Просто розступилися.",
	},
	"fin_door": {
		"en": "I left the door open. Everyone before me had locked it.",
		"de": "Ich ließ die Tür offen. Alle vor mir hatten sie verriegelt.",
		"uk": "Двері я лишив відчиненими. Усі до мене їх замикали.",
	},
	"fin_door_ally": {
		"en": "Mykyta was waiting outside. I left the door open. Everyone before us had locked it.",
		"de": "Mykyta wartete draußen. Ich ließ die Tür offen. Alle vor uns hatten sie verriegelt.",
		"uk": "Микита чекав надворі. Двері я лишив відчиненими. Усі до нас їх замикали.",
	},
	"fin_radio": {
		"en": "In Four Levels, Lina heard it first: someone in the laboratory said good day.",
		"de": "In den Vier Ebenen hörte Lina es zuerst: Jemand im Labor sagte guten Tag.",
		"uk": "У «Чотирьох ярусах» Ліна почула це першою: з лабораторії хтось сказав «доброго дня».",
	},
	"fin_dawn": {
		"en": "Up there people still fall ill. But everyone stays who he is.",
		"de": "Oben werden die Menschen noch immer krank. Aber jeder bleibt, wer er ist.",
		"uk": "Нагорі люди й далі хворіють. Але кожен лишається собою.",
	},
	"fin_sky": {
		"en": "Someone followed me out. She had only ever seen the sun in a drawing.",
		"de": "Jemand folgte mir hinaus. Sie kannte die Sonne nur von einer Zeichnung.",
		"uk": "Хтось вийшов слідом. Вона бачила сонце лише на малюнку.",
	},
	"fin_title_a": {
		"en": "HUMAN",
		"de": "MENSCH",
		"uk": "ЛЮДИНА",
	},
	"fin_title_a_sub": {
		"en": "Ending 1 of 2. The formula is gone",
		"de": "Ende 1 von 2. Die Formel ist vernichtet",
		"uk": "Кінцівка 1 з 2. Формули більше немає",
	},
	"fin_case": {
		"en": "I took the ampoule and all the papers. And one rule: ask first.",
		"de": "Ich nahm die Ampulle und alle Papiere. Und eine Regel: zuerst fragen.",
		"uk": "Я забрав ампулу й усі папери. І одне правило: спершу питати.",
	},
	"fin_ask": {
		"en": "I told Four Levels everything, about the eyes too. Then I asked who wanted it.",
		"de": "Ich erzählte den Vier Ebenen alles, auch von den Augen. Dann fragte ich, wer es will.",
		"uk": "Я розповів «Чотирьом ярусам» усе, і про очі теж. Тоді спитав, хто хоче.",
	},
	"fin_answer": {
		"en": "Those who said no went home. Only then did Oksana reach for the ampoules.",
		"de": "Wer nein sagte, ging nach Hause. Erst dann griff Oksana zu den Ampullen.",
		"uk": "Хто сказав «ні», той пішов додому. Лише тоді Оксана взяла ампули.",
	},
	"fin_answer_ally": {
		"en": "Those who said no went home. Mykyta said no and stayed with me. Only then did Oksana reach for the ampoules.",
		"de": "Wer nein sagte, ging nach Hause. Mykyta sagte nein und blieb bei mir. Erst dann griff Oksana zu den Ampullen.",
		"uk": "Хто сказав «ні», той пішов додому. Микита сказав «ні» й лишився зі мною. Лише тоді Оксана взяла ампули.",
	},
	"fin_roof": {
		"en": "The wolves keep away from us now.",
		"de": "Die Wölfe machen jetzt einen Bogen um uns.",
		"uk": "Вовки тепер обходять нас стороною.",
	},
	"fin_same": {
		"en": "Her eyes are different. She still laughs the same way.",
		"de": "Ihre Augen sind anders. Sie lacht noch immer genauso.",
		"uk": "Очі в неї інші. А сміється вона так само.",
	},
	"fin_title_b": {
		"en": "CHOICE",
		"de": "WAHL",
		"uk": "ВИБІР",
	},
	"fin_title_b_sub": {
		"en": "Ending 2 of 2. Everyone was asked",
		"de": "Ende 2 von 2. Jeder wurde gefragt",
		"uk": "Кінцівка 2 з 2. Спитали кожного",
	},
	"fin_thanks": {
		"en": "Thank you for playing. Sector 40 remembers one more answer.",
		"de": "Danke fürs Spielen. Sektor 40 kennt noch eine zweite Antwort.",
		"uk": "Дякуємо за гру. Сектор 40 знає ще одну відповідь.",
	},

	# --- Secret New Year Level ---
	"secret_coins": {"en": "COINS: %d", "de": "MÜNZEN: %d", "uk": "КОЇНИ: %d"},
	"secret_prompt": {
		"en": "Help a friend? - 100 coins, press [E]",
		"de": "Einem Freund helfen? - 100 Münzen, drücke [E]",
		"uk": "Допомогти другові? - 100 коїнів, натисни [E]",
	},
	"secret_no_coins": {
		"en": "Not enough coins (need 100)! Exit left beacon or [ESC]",
		"de": "Zu wenig Münzen (100 nötig)! Links raus oder [ESC]",
		"uk": "Недостатньо коїнів (потрібно 100)! Повернись через маяк ліворуч або [ESC]",
	},
	"secret_helped": {
		"en": "You helped your friend! Teleporting to Sector 9 start...",
		"de": "Du hast geholfen! Teleport zum Start von Sektor 9...",
		"uk": "Ти допоміг другові! Телепортація на початок Сектора 9...",
	},

	# --- Biome 2 Transition Cutscene (After Sector 10 Boss) ---

	# --- Endless Mode Independent Shop ---
	"endless_shop_btn": {
		"en": "Arena Shop [B]",
		"de": "Arena-Shop [B]",
		"uk": "Магазин арени [B]",
	},
	"endless_shop_close": {
		"en": "Resume Fight [B / ESC]",
		"de": "Weiterkämpfen [B / ESC]",
		"uk": "Повернутися в бій [B / ESC]",
	},
	"endless_shop_maxed": {
		"en": "MAXED",
		"de": "MAX",
		"uk": "МАКС",
	},
	"endless_shop_bought": {
		"en": "UPGRADE ACQUIRED: %s",
		"de": "UPGRADE ERHALTEN: %s",
		"uk": "ПРИДБАНО АПГРЕЙД: %s",
	},
	"endless_shop_no_coins": {
		"en": "Not enough Endless coins!",
		"de": "Nicht genug Endlos-Münzen!",
		"uk": "Недостатньо коїнів забігу!",
	},
	"endless_hint_controls": {
		"en": "A/D Move | Space x2 | S+Space Drop | LMB Shoot | E Time-Freeze | C Dash | B Shop | ESC",
		"de": "A/D Laufen | Space x2 | S+Space Runter | LMT Feuer | E Zeitstopp | C Dash | B Shop | ESC",
		"uk": "A/D Біг | Space ×2 | S+Space Вниз | ЛКМ Вогонь | E Зупинка часу | C Ривок | B Магазин | ESC",
	},
	"upg_timestop_name": {"en": "TIME-STOP [E]", "de": "ZEITSTOPP [E]", "uk": "СТОП ЧАСУ [E]"},
	"upg_timestop_0": {"en": "Freeze foes 3s, CD 14s", "de": "Gegner 3s stoppen, CD 14s", "uk": "Стоп ворогів 3с, КД 14с"},
	"upg_timestop_1": {"en": "Unlocked (3s / CD 14s)", "de": "Frei (3s / CD 14s)", "uk": "Відкрито (3с / КД 14с)"},
	"tag_timestop": {"en": "Time-Stop", "de": "Zeitstopp", "uk": "Стоп часу"},
	"hud_stop_ready": {"en": "[E] STOP: READY", "de": "[E] STOPP: BEREIT", "uk": "[E] СТОП: ГОТОВО"},
	"hud_stop_active": {"en": "[E] STOP: %d%%", "de": "[E] STOPP: %d%%", "uk": "[E] СТОП: %d%%"},
	"hud_regen": {"en": "REGEN %d%%", "de": "REGEN %d%%", "uk": "РЕГЕН %d%%"},
	"hud_drop_hint": {"en": "[S] Drop down", "de": "[S] Runter", "uk": "[S] Злізти"},
	"endless_shop_title": {"en": "ENDLESS SHOP  [B] close", "de": "ENDLOS-SHOP  [B] zu", "uk": "КРАМНИЦЯ  [B] закрити"},
	"endless_shop_heal": {"en": "Heal +1 (25)", "de": "Heilung +1 (25)", "uk": "Ліки +1 (25)"},
	"endless_shop_hp": {"en": "Max HP +1 (80)", "de": "Max LP +1 (80)", "uk": "Макс HP +1 (80)"},
	"endless_shop_dmg": {"en": "Damage +12% (60)", "de": "Schaden +12% (60)", "uk": "Урон +12% (60)"},
	"endless_shop_rate": {"en": "Fire rate +10% (55)", "de": "Feuerrate +10% (55)", "uk": "Скоростр. +10% (55)"},
	"endless_shop_carbine2": {"en": "UV Carbine Mk.II (%d)", "de": "UV-Karabiner Mk.II (%d)", "uk": "UV-карабін Mk.II (%d)"},
	"endless_shop_carbine3": {"en": "UV Carbine Mk.III (%d)", "de": "UV-Karabiner Mk.III (%d)", "uk": "UV-карабін Mk.III (%d)"},
	"endless_shop_shotgun": {"en": "Bio-Shotgun (%d)", "de": "Bio-Schrotflinte (%d)", "uk": "Біо-дробовик (%d)"},
	"endless_shop_rail": {"en": "Rail-Pulse Mk.%d (%d)", "de": "Rail-Pulse Mk.%d (%d)", "uk": "Rail-Pulse Mk.%d (%d)"},
	"endless_coins": {"en": "E-COINS: %d + %d", "de": "E-MÜNZEN: %d + %d", "uk": "E-КОЇНИ: %d + %d"},

	# --- Sector 15 landmark ---
	"sector15_lyceum": {
		"en": "Lyceum No. 31",
		"de": "Lyzeum Nr. 31",
		"uk": "Ліцей № 31",
	},

	# --- City to metro cutscene after Sector 20 ---
	"cutscene_skip": {
		"en": "[Space] next   [Esc] skip",
		"de": "[Leertaste] weiter   [Esc] überspringen",
		"uk": "[Пробіл] далі   [Esc] пропустити",
	},
	"cs21_wreck": {
		"en": "The armor has gone silent. The city has not.",
		"de": "Der Panzer schweigt. Die Stadt nicht.",
		"uk": "Броньовик замовк. А місто ще ні.",
	},
	"cs21_door": {
		"en": "The last door that still stands leads down.",
		"de": "Die letzte Tür, die noch steht, führt nach unten.",
		"uk": "Єдиний уцілілий вхід веде вниз.",
	},
	"cs21_poster_title": {
		"en": "ALL ANSWERS ARE BELOW",
		"de": "ALLE ANTWORTEN SIND UNTEN",
		"uk": "УСІ ВІДПОВІДІ ВНИЗУ",
	},
	"cs21_poster_warn": {
		"en": "DO NOT GO",
		"de": "GEH NICHT",
		"uk": "НЕ ЙДИ ТУДИ",
	},
	"cs21_poster": {
		"en": "Someone knew the way to the laboratory. And someone tried hard to stop the others.",
		"de": "Jemand kannte den Weg zum Labor. Und jemand wollte die anderen aufhalten.",
		"uk": "Хтось знав дорогу до лабораторії. І хтось дуже хотів зупинити інших.",
	},
	"cs21_howl": {
		"en": "The whole quarter came to the sound of the shots.",
		"de": "Die Schüsse haben das ganze Viertel gerufen.",
		"uk": "На постріли збігся весь квартал.",
	},
	"cs21_decide": {
		"en": "One grenade. One door. Down it is.",
		"de": "Eine Granate. Eine Tür. Also nach unten.",
		"uk": "Одна граната. Одні двері. Отже, вниз.",
	},
	"cs21_sealed": {
		"en": "The city stayed on the other side.",
		"de": "Die Stadt blieb auf der anderen Seite.",
		"uk": "Місто лишилося по той бік.",
	},
	"cs21_down": {
		"en": "The escalator stopped long ago. The lamps on it did not.",
		"de": "Die Rolltreppe steht seit Langem. Ihre Lampen nicht.",
		"uk": "Ескалатор давно стоїть. А лампи на ньому горять.",
	},
	"cs21_steps": {
		"en": "He hears only his own steps. For now.",
		"de": "Er hört nur seine eigenen Schritte. Noch.",
		"uk": "Він чує лише власні кроки. Поки що.",
	},
	"cs21_steps_ally": {
		"en": "Mykyta walks behind him. Neither of them says a word.",
		"de": "Mykyta geht hinter ihm. Keiner sagt ein Wort.",
		"uk": "Микита іде позаду. Обидва мовчать.",
	},
	"cs21_lamps": {
		"en": "The light comes on by itself. There is power here. And there is somebody.",
		"de": "Das Licht geht von selbst an. Hier gibt es Strom. Und hier ist jemand.",
		"uk": "Світло вмикається саме. Тут є струм. І тут хтось є.",
	},
	"cs21_title": {
		"en": "BIOME 3",
		"de": "BIOM 3",
		"uk": "БІОМ 3",
	},
	"cs21_title_sub": {
		"en": "The metro no one came back from",
		"de": "Die Metro, aus der niemand zurückkam",
		"uk": "Метро, з якого ніхто не повернувся",
	},

	# --- Lab prototype prompts and ending ---
	"lab_push_cabinet": {
		"en": "[E] Push cabinet",
		"de": "[E] Schrank schieben",
		"uk": "[E] Посунути шафу",
	},
}

## Short sector button names for Shop (1..20) in all 3 languages
const SECTOR_SHORT_NAMES: Dictionary = {
	"en": [
		"1: Exit", "2: Rat", "3: Meds", "4: Virus2", "5: Wolf",
		"6: Meds II", "7: Rat II", "8: Wolf II", "9: Both", "10: BOSS",
		"11: Ave", "12: Bat", "13: Meds III", "14: Guns", "15: Clear",
		"16: House", "17: SBU", "18: Meds IV", "19: Cordon", "20: BOSS 2",
		"21: Mouth", "22: Holes", "23: Train", "24: Flood", "25: Pumps",
		"26: Web Gate", "27: Rails", "28: Convoy", "29: Last", "30: BOSS 3",
		"31: Reception", "32: Morgue", "33: Boilers",
		"34: Greenhouse", "35: Airlocks", "36: Clones",
		"37: Library", "38: Atrium", "39: Quarters", "40: CARETAKER",
	],
	"de": [
		"1: Ausgang", "2: Ratte", "3: Arznei", "4: Virus2", "5: Wolf",
		"6: Arznei II", "7: Ratte II", "8: Wolf II", "9: Beide", "10: BOSS",
		"11: Straße", "12: Schläger", "13: Arznei III", "14: Schützen", "15: Kreuzung",
		"16: Haus", "17: SBU", "18: Arznei IV", "19: Grenze", "20: BOSS 2",
		"21: Mund", "22: Löcher", "23: Zug", "24: Flut", "25: Pumpen",
		"26: Netztor", "27: Schienen", "28: Konvoi", "29: Letzte", "30: BOSS 3",
		"31: Empfang", "32: Leichen", "33: Kessel",
		"34: Treibhaus", "35: Schleusen", "36: Klone",
		"37: Bibliothek", "38: Atrium", "39: Wohnblock", "40: AUFSEHER",
	],
	"uk": [
		"1: Вихід", "2: Щур", "3: Ліки", "4: Virus2", "5: Вовк",
		"6: Ліки II", "7: Щур II", "8: Вовк II", "9: Обидва", "10: БОС",
		"11: Проспект", "12: Бита", "13: Ліки III", "14: Стрільці", "15: Зачистка",
		"16: Будинок", "17: СБУ", "18: Ліки IV", "19: Кордон", "20: БОС 2",
		"21: Вхід", "22: Нори", "23: Потяг", "24: Повінь", "25: Насосна",
		"26: Брама", "27: Рейки", "28: Конвой", "29: Остання", "30: БОС 3",
		"31: Приймальня", "32: Морг", "33: Котельня",
		"34: Теплиці", "35: Шлюзи", "36: Клони",
		"37: Бібліотека", "38: Атріум", "39: Житло", "40: ДОГЛЯДАЧ",
	],
}

## Full HUD sector titles for Sectors 1..40 in all 3 languages
const SECTOR_TITLES: Dictionary = {
	"en": [
		"Sector 1 — Infected Outskirts", "Sector 2 — Proto Rat Den", "Sector 3 — Medicine Run",
		"Sector 4 — Acid Spore Grove", "Sector 5 — Wolf Territory", "Sector 6 — Spore Fog Delivery",
		"Sector 7 — Rotten Ravines", "Sector 8 — Wolf Ambush", "Sector 9 — Hive Gate",
		"Sector 10 — BOSS 1: Inter Virus",
		"Sector 11 — Infected City: Avenue", "Sector 12 — Barricade & Bats", "Sector 13 — Hospital Convoy",
		"Sector 14 — Firing Positions", "Sector 15 — Infected Crossroads", "Sector 16 — Residential Block",
		"Sector 17 — Military Avenue (SBU)", "Sector 18 — Besieged Bridge", "Sector 19 — Last Cordon",
		"Sector 20 — BOSS 2: Armored APC",
		"Sector 21 — Metro: Tunnel Mouth", "Sector 22 — Ambush Holes", "Sector 23 — Stuck Train",
		"Sector 24 — Flooded Stretch", "Sector 25 — Flooded Pump Station", "Sector 26 — Web Gate",
		"Sector 27 — Wolf Rails", "Sector 28 — Dump Convoy", "Sector 29 — Last Platform",
		"Sector 30 — BOSS 3: Broodmother",
		"Sector 31 — Lab: Reception", "Sector 32 — Morgue and Old Labs", "Sector 33 — Boilers and Vents",
		"Sector 34 — Greenhouses", "Sector 35 — Disinfection Belt", "Sector 36 — Genetic Labs",
		"Sector 37 — Library Archive", "Sector 38 — Holographic Atrium", "Sector 39 — Staff Quarters", "Sector 40 — Sterile Core",
	],
	"de": [
		"Sektor 1 — Infizierter Waldrand", "Sektor 2 — Rattenbau", "Sektor 3 — Arznei-Lieferung",
		"Sektor 4 — Säuresporen-Hain", "Sektor 5 — Wolfsrevier", "Sektor 6 — Sporennebel-Konvoi",
		"Sektor 7 — Verrottete Schlucht", "Sektor 8 — Wolf-Hinterhalt", "Sektor 9 — Tor zum Nest",
		"Sektor 10 — BOSS 1: Inter Virus",
		"Sektor 11 — Infizierte Stadt: Allee", "Sektor 12 — Barrikade & Schläger", "Sektor 13 — Klinik-Konvoi",
		"Sektor 14 — Feuerstellungen", "Sektor 15 — Infizierte Kreuzung", "Sektor 16 — Wohnviertel",
		"Sektor 17 — Militärallee (SBU)", "Sektor 18 — Belagerte Brücke", "Sektor 19 — Letzte Sperre",
		"Sektor 20 — BOSS 2: Panzerwagen",
		"Sektor 21 — Metro: Tunneleingang", "Sektor 22 — Hinterhalt-Löcher", "Sektor 23 — Festgefahrener Zug",
		"Sektor 24 — Überflutete Strecke", "Sektor 25 — Geflutetes Pumpwerk", "Sektor 26 — Netztor",
		"Sektor 27 — Wolfsschienen", "Sektor 28 — Müllkonvoi", "Sektor 29 — Letzter Bahnsteig",
		"Sektor 30 — BOSS 3: Brutmutter",
		"Sektor 31 — Labor: Empfang", "Sektor 32 — Leichenhalle und Altlabore", "Sektor 33 — Kessel und Schächte",
		"Sektor 34 — Gewächshäuser", "Sektor 35 — Desinfektionsgürtel", "Sektor 36 — Genlabore",
		"Sektor 37 — Bibliotheksarchiv", "Sektor 38 — Holografisches Atrium", "Sektor 39 — Wohnblock", "Sektor 40 — Steriler Kern",
	],
	"uk": [
		"Сектор 1 — Заражена околиця", "Сектор 2 — Лігво Щура", "Сектор 3 — Доставка ліків",
		"Сектор 4 — Кислотна хаща", "Сектор 5 — Вовча територія", "Сектор 6 — Спорова доставка",
		"Сектор 7 — Гнилі урвища", "Сектор 8 — Вовча засідка", "Сектор 9 — Брама Вулика",
		"Сектор 10 — БОС 1: Inter Virus",
		"Сектор 11 — Заражене місто: Проспект", "Сектор 12 — Блокпост і Бити", "Сектор 13 — Шпитальний конвой",
		"Сектор 14 — Вогневі позиції", "Сектор 15 — Перехрестя заражених", "Сектор 16 — Житловий квартал",
		"Сектор 17 — Військовий проспект (СБУ)", "Сектор 18 — Обложений міст", "Сектор 19 — Останній кордон",
		"Сектор 20 — БОС 2: Військова бронемашина",
		"Сектор 21 — Метро: Вхід у тунель", "Сектор 22 — Нори засідки", "Сектор 23 — Застряглий потяг",
		"Сектор 24 — Затоплена ділянка", "Сектор 25 — Затоплена насосна", "Сектор 26 — Павутинна брама",
		"Сектор 27 — Вовчі рейки", "Сектор 28 — Конвой звалища", "Сектор 29 — Остання платформа",
		"Сектор 30 — БОС 3: Матка",
		"Сектор 31 — Лабораторія: приймальне відділення", "Сектор 32 — Морг і старі лабораторії", "Сектор 33 — Котельня й вентиляція",
		"Сектор 34 — Теплиці", "Сектор 35 — Дезінфекційний пояс", "Сектор 36 — Генетичні лабораторії",
		"Сектор 37 — Бібліотека-архів", "Сектор 38 — Голографічний атріум", "Сектор 39 — Житловий блок", "Сектор 40 — Стерильне ядро",
	],
}

## Bottom HUD control/tactical hints per level category
const HINTS: Dictionary = {
	"default_b1": {
		"en": "A/D Move | Space x2 | S+Space Drop | LMB 360° | E Time-Freeze | C Dash | Shift Jetpack | ESC",
		"de": "A/D Laufen | Space x2 | S+Space Runter | LMT 360° | E Zeitstopp | C Dash | Shift Jetpack | ESC",
		"uk": "A/D Біг | Space ×2 | S+Space Вниз | ЛКМ 360° | E Зупинка часу | C Ривок | Shift Джетпак | ESC",
	},
	"default_b2": {
		"en": "A/D Move | Space x2 | S+Space Drop | LMB 360° | E Time-Freeze | C Dash | Shift Jetpack | ESC",
		"de": "A/D Laufen | Space x2 | S+Space Runter | LMT 360° | E Zeitstopp | C Dash | Shift Jetpack | ESC",
		"uk": "A/D Біг | Space ×2 | S+Space Вниз | ЛКМ 360° | E Зупинка часу | C Ривок | Shift Джетпак | ESC",
	},
	"delivery": {
		"en": "MEDICINE FOR SURVIVORS: CARRY IT TO THE BEACON! [E] Drop/Pick up | 2 Delivery Chances | ESC Pause",
		"de": "ARZNEI FÜR ÜBERLEBENDE: BRING SIE ZUM ZIEL! [E] Ablegen | 2 Versuche | ESC Pause",
		"uk": "ЛІКИ ДЛЯ ВЦІЛІЛИХ: ДОНЕСИ ЇХ ДО МАЯКА! [E] Поставити | 2 спроби доставки | ESC Пауза",
	},
	"s16": {
		"en": "GOAL: REACH THE LIT SAFEHOUSE AT THE END! Watch out for Infected Soldiers (AK-47)!",
		"de": "ZIEL: ERREICHE DAS BELEUCHTETE HAUS! Vorsicht vor infizierten Soldaten (AK-47)!",
		"uk": "МЕТА: ПРОРВАТИСЬ ДО БУДИНКУ ЗІ СВІТЛОМ! Увага: заражені військові з АК-47!",
	},
	"s17": {
		"en": "TIP: Infected SBU has a front ballistic shield (0.5x) — flank with [C] Dash or shoot from above!",
		"de": "TIPP: Infizierte SBU haben Frontschild (0.5x) — mit [C] Dash flankieren oder von oben schießen!",
		"uk": "ПОРАДА: У СБУ спереду щит (0.5×) — обходь Ривком [C] або стріляй згори!",
	},
	"boss1": {
		"en": "BOSS 1: Aim at the 2 pink cores inside the maw (100% dmg) — avoid armored back (35%)!",
		"de": "BOSS 1: Ziele auf die 2 rosa Kerne im Maul (100% Schaden) — meide den Panzer (35%)!",
		"uk": "БОС 1: Бий у 2 рожеві ядра в пащі (100% урону) — броня на спині поглинає 65%!",
	},
	"boss2": {
		"en": "BOSS 2: Hide behind blocks from 50 minigun rounds, dodge lobbed grenades, shoot TOP TURRET!",
		"de": "BOSS 2: Deckung vor 50 Minigun-Schüssen, weiche Granaten aus, triff den OBEREN TURM!",
		"uk": "БОС 2: Ховайся за блоки від 50 куль мінігану, ухиляйся від гранат, бий у ВЕРХНЮ БАШТУ!",
	},
	"default_b3": {
		"en": "Low roof: jetpack still works | Shoot webs | Trains are cover | ESC",
		"de": "Niedrige Decke: Jetpack bleibt | Netze schießen | Wagen = Deckung | ESC",
		"uk": "Низька стеля: джетпак лишається | Стріляй у сіті | Вагони = укриття | ESC",
	},
	"s22": {
		"en": "Watch the floor holes — dump fauna bursts out when you step over them!",
		"de": "Achte auf Bodenlöcher — Ungeziefer bricht hervor, wenn du darüber läufst!",
		"uk": "Дивись на нори в підлозі — звалищна живність вискакує, щойно наступиш!",
	},
	"s23": {
		"en": "Trains block the tunnel: find a fuse, power the winch, read the breaker diagram!",
		"de": "Züge blockieren den Tunnel: Sicherung finden, Winde speisen, Schaltplan lesen!",
		"uk": "Потяги заклинили тунель: знайди запобіжник, запусти лебідку, читай схему автоматів!",
	},
	"s25": {
		"en": "Ride the water up, cut the live cable by the diagram, then drain the lock!",
		"de": "Fahr mit dem Wasser hoch, schalte das Kabel nach Plan ab, leere die Schleuse!",
		"uk": "Піднімись на воді, знеструм кабель за схемою, тоді осуши шлюз!",
	},
	"s24": {
		"en": "DELIVER THE MEDICINE! Flood slows you | Wall spitters shoot from the masonry!",
		"de": "LIEFERE DIE ARZNEI AB! Flut bremst | Wandspeier schießen aus dem Mauerwerk!",
		"uk": "ДОСТАВ ЛІКИ! Повінь гальмує | Стінові плюваки б'ють із кладки!",
	},
	"s26": {
		"en": "Exit web: destroy every anchor, then kill the small spiders that spill out!",
		"de": "Ausgangsnetz: jeden Anker zerstören, dann die kleinen Spinnen töten!",
		"uk": "Сіть на виході: знищ кожен якір, тоді вбий малих павуків, що вилізли!",
	},
	"s29": {
		"en": "Clear every enemy on the platform!",
		"de": "Räume alle Gegner vom Bahnsteig!",
		"uk": "Зачисти всю платформу від ворогів!",
	},
	"s31": {
		"en": "Beams blink before they burn | [E] push the cabinet into the sensor | Papers tell the story",
		"de": "Strahlen blinken, bevor sie brennen | [E] Schrank in den Sensor schieben | Papiere erzählen",
		"uk": "Промені блимають перед ударом | [E] засунь шафу в датчик | Папери розкажуть, що сталося",
	},
	"s32": {
		"en": "Drawers rattle before they open | Ice keeps you sliding | Do not shoot the capsules",
		"de": "Fächer klappern vor dem Öffnen | Eis lässt dich rutschen | Schieß nicht auf die Kapseln",
		"uk": "Шухляди торохтять, перш ніж відчинитися | На льоду заносить | Не стріляй у капсули",
	},
	"s33": {
		"en": "Steam hisses before it bursts | Close valves from high to low | Crawl under the duct",
		"de": "Dampf zischt vor dem Ausbruch | Ventile von hoch nach niedrig | Unter dem Schacht durch",
		"uk": "Пара шипить перед ударом | Закривай вентилі від високого тиску до низького | Лізь під коробом",
	},
	"s34": {
		"en": "Put on the suit | Violet lamps open the vines | Plants open up before they bite",
		"de": "Anzug anziehen | Violette Lampen öffnen die Ranken | Pflanzen öffnen sich vor dem Biss",
		"uk": "Одягни костюм | Фітолампи відкривають завіси | Рослина розкривається перед укусом",
	},
	"s35": {
		"en": "Hide in the niches | Consoles open the next airlock | Shoot robots when their vents glow",
		"de": "In Nischen verstecken | Konsolen öffnen die nächste Schleuse | Roboter bei offenen Lüftern treffen",
		"uk": "Ховайся в нішах | Пульт відчиняє наступний шлюз | Бий робота, коли світяться решітки",
	},
	"s36": {
		"en": "Read the formula | Ride the crates over the solvent | Switch the vats off quickly",
		"de": "Formel lesen | Auf Kisten über das Lösungsmittel | Tanks schnell abschalten",
		"uk": "Прочитай формулу | Їдь на ящиках над розчинником | Швидше вимикай чани",
	},
	"s37": {
		"en": "Roll the ladder to the top shelves | Books fall after a rattle | Violet eyes show the archivist in the dark",
		"de": "Leiter zu den oberen Regalen rollen | Bücher fallen nach dem Rattern | Violette Augen verraten den Archivar",
		"uk": "Коти драбину до верхніх полиць | Книжки падають після деренчання | Фіолетові очі видають архіваріуса",
	},
	"s38": {
		"en": "Bridges blink before they vanish | Shoot projectors, not ghosts | Shoot your double, then jump",
		"de": "Brücken blinken vor dem Verschwinden | Projektoren treffen, nicht Geister | Doppelgänger treffen, dann springen",
		"uk": "Мости блимають перед зникненням | Бий проєктор, а не привида | Вистрілив у двійника — стрибай",
	},
	"s39": {
		"en": "Look, turn away, find the change | Remember the digits in order | Red lamp: jump over the robot",
		"de": "Hinsehen, wegdrehen, Veränderung finden | Ziffern in Reihenfolge merken | Rote Lampe: über den Roboter springen",
		"uk": "Глянь, відвернися, знайди зміну | Запам'ятай цифри по порядку | Червона лампа: перестрибни робота",
	},
	"s40": {
		"en": "Cut the power, spare the glass | Jump over dashes and floor waves | Hit him when he is tired",
		"de": "Strom kappen, Glas schonen | Über Sturmläufe und Bodenwellen springen | Triff ihn, wenn er müde ist",
		"uk": "Знеструм капсули, бережи скло | Перестрибуй ривки й хвилі | Бий, коли він видихся",
	},
	"boss3": {
		"en": "BOSS 3: Shoot the abdomen weakspot, dodge web volleys, clear spawned insects!",
		"de": "BOSS 3: Triff den Hinterleib, weiche Netzsalven aus, räume Insekten!",
		"uk": "БОС 3: Бий у черевце, ухиляйся від сітей, зачищай комах!",
	},
}


func _ready() -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and "language" in gs:
		var saved_lang: String = str(gs.get("language"))
		if saved_lang in SUPPORTED_LANGUAGES:
			current_language = saved_lang


## Change active game language, optionally saving immediately to GameState.
func set_language(lang: String, save_now: bool = true) -> void:
	var clean: String = lang.to_lower()
	if not (clean in SUPPORTED_LANGUAGES):
		clean = DEFAULT_LANGUAGE
	current_language = clean
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("language", clean)
		if save_now:
			gs.call("save_settings")
	language_changed.emit(clean)


## Texts that need a different sentence on a touch screen.
const TOUCH_KEYS: Dictionary = {
	"btn_retry": "touch_retry",
	"cutscene_skip": "touch_cutscene",
	"cs16_opt_accept": "touch_cs16_accept",
	"cs16_opt_refuse": "touch_cs16_refuse",
	"fin_keys": "touch_finale",
	"settle_next": "touch_cutscene",
}
const KEY_HINT_PATTERN: String = "( \\| | or | oder | або )?(\\[(Q|C|S|ESC|Esc|B|B / ESC|Space|Leertaste|Пробіл|1-4|1 / 2 / 3|Shift/[^\\]]+)\\] ?|\\bESC\\b( Pause| Пауза)?)"

var touch_hints: bool = false
var _key_hint: RegEx = null


## Translate a key into the active language (falling back cleanly to English).
func t(key: String) -> String:
	if not STRINGS.has(key):
		return key
	if touch_hints and TOUCH_KEYS.has(key):
		key = TOUCH_KEYS[key]
	var entry: Dictionary = STRINGS[key]
	return _for_touch(str(entry.get(current_language, entry.get("en", key))))


## Phones have no keys: [E] becomes the name of the touch button, all other key hints go away.
func _for_touch(text: String) -> String:
	if not touch_hints or not ("[" in text or "ESC" in text or text.begins_with("A/D")):
		return text
	if text.begins_with("A/D"):
		return ""
	var act: String = str(STRINGS["touch_tag_use"][current_language])
	text = text.replace("[E]", "[%s]" % act).replace("[E:", "[%s:" % act)
	return _key_hint.sub(text, "", true).strip_edges()


func set_touch_hints(on: bool) -> void:
	if touch_hints == on:
		return
	touch_hints = on
	if _key_hint == null:
		_key_hint = RegEx.create_from_string(KEY_HINT_PATTERN)
	language_changed.emit(current_language)


## Translate a format string key with % arguments.
func tf(key: String, args: Array) -> String:
	return t(key) % args


## Return localized short button label for Sector 1..40.
func get_sector_short_name(level_idx: int) -> String:
	var arr: Array = SECTOR_SHORT_NAMES.get(current_language, SECTOR_SHORT_NAMES["en"])
	if level_idx >= 1 and level_idx <= arr.size():
		return str(arr[level_idx - 1])
	return "%d" % level_idx


## Return localized full HUD title for Sector 1..40.
func get_sector_title(level_idx: int, fallback: String = "") -> String:
	var arr: Array = SECTOR_TITLES.get(current_language, SECTOR_TITLES["en"])
	if level_idx >= 1 and level_idx <= arr.size():
		return str(arr[level_idx - 1])
	return fallback if not fallback.is_empty() else "Sector %d" % level_idx


## Return localized bottom control/tactical hint for any sector and objective type.
func get_level_hint(level_idx: int, objective_type: int) -> String:
	var key: String = "default_b1"
	if level_idx == 10:
		key = "boss1"
	elif level_idx == 20:
		key = "boss2"
	elif level_idx == 30:
		key = "boss3"
	elif level_idx == 16:
		key = "s16"
	elif level_idx == 17:
		key = "s17"
	elif level_idx == 22:
		key = "s22"
	elif level_idx == 23:
		key = "s23"
	elif level_idx == 24:
		key = "s24"
	elif level_idx == 25:
		key = "s25"
	elif level_idx == 26:
		key = "s26"
	elif level_idx == 29:
		key = "s29"
	elif level_idx >= 31:
		key = "s%d" % level_idx
	elif objective_type == 2:
		key = "delivery"
	elif level_idx >= 21:
		key = "default_b3"
	elif level_idx >= 11:
		key = "default_b2"
	var entry: Dictionary = HINTS.get(key, HINTS["default_b1"])
	return _for_touch(str(entry.get(current_language, entry["en"])))


## Return localized HUD title for secret stages ("hell_1".."hell_3", etc.).
func get_secret_title(stage_id: String) -> String:
	match stage_id:
		"hell_1": return t("hell_title_1")
		"hell_2": return t("hell_title_2")
		"hell_3": return t("hell_title_3")
		"goblin_lair": return t("goblin_lair_title")
		"horseman_arena": return t("horseman_arena_title")
	return stage_id


## Return localized bottom tactical hint for secret stages.
func get_secret_hint(stage_id: String) -> String:
	match stage_id:
		"hell_1": return t("hell_hint_1")
		"hell_2": return t("hell_hint_2")
		"hell_3": return t("hell_hint_3")
		"goblin_lair": return t("goblin_lair_hint")
		"horseman_arena": return t("horseman_arena_hint")
	return t("default_b2")

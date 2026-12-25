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
		"en": "Post-Virus Pixel Action Platformer (Biomes 1-3 | Sectors 1-30)",
		"de": "Post-Virus Pixel-Action-Plattformer (Biome 1-3 | Sektoren 1-30)",
		"uk": "Поствірусний піксельний екшн-платформер (Біоми 1-3 | Сектори 1-30)",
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
		"en": "Intro Comic",
		"de": "Intro-Comic",
		"uk": "Комікс-історія",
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
	"endless_biome_hell": {"en": "Hell", "de": "Hölle", "uk": "Ад"},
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
	"boss_lab_name": {"en": "PATIENT ZERO", "de": "PATIENT NULL", "uk": "ПАЦІЄНТ НУЛЬ"},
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
		"en": "Sectors 1-30 (Biome 1: Infected Wilds + Biome 2: Infected City + Biome 3: Dump Metro)",
		"de": "Sektoren 1-30 (Biom 1: Infizierte Wildnis + Biom 2: Infizierte Stadt + Biom 3: Müll-Metro)",
		"uk": "Сектори 1-30 (Біом 1: Природа + Біом 2: Заражене місто + Біом 3: Метро-звалище)",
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
	"tab_b2": {"en": "BIOME 2: Infected City (11-20)", "de": "BIOM 2: Infizierte Stadt (11-20)", "uk": "БІОМ 2: Заражене місто (11-20)"},
	"tab_b2_active": {"en": "BIOME 2: Infected City (11-20)", "de": "BIOM 2: Infizierte Stadt (11-20)", "uk": "БІОМ 2: Заражене місто (11-20)"},
	"tab_b2_locked": {
		"en": "BIOME 2: City (Beat Boss 1 on Sector 10)",
		"de": "BIOM 2: Stadt (Besiege Boss 1 in Sektor 10)",
		"uk": "БІОМ 2: Місто (пройди Боса 1 на Секторі 10)",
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
		"en": "BIOME 3: Metro (Beat Boss 2 on Sector 20)",
		"de": "BIOM 3: Metro (Besiege Boss 2 in Sektor 20)",
		"uk": "БІОМ 3: Метро (пройди Боса 2 на Секторі 20)",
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
		"uk": "ПЕКЛО III — Трон Черепів (ЛОРД АДА)",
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
		"uk": "ЛОРД АДА: Перестрибуй хвилі меча, ухиляйся від магми й лавових гейзерів!",
	},
	"obj_hell_boss": {
		"en": "HELL BOSS: DEFEAT THE HELL LORD",
		"de": "HÖLLENBOSS: BESIEGE DEN HÖLLENLORD",
		"uk": "БОС ПЕКЛА: ПЕРЕМОГТИ ЛОРДА АДА",
	},
	"win_hell_boss": {
		"en": "HELL LORD DEFEATED! HALLOWEEN ROOM UNLOCKED!",
		"de": "HÖLLENLORD BESIEGT! HALLOWEEN-RAUM FREIGESCHALTET!",
		"uk": "ЛОРДА АДА ПЕРЕМОЖЕНО! ВІДКРИТО ГЕЛЛОВІН-КІМНАТУ!",
	},
	"boss_hell_name": {
		"en": "HELL LORD",
		"de": "HÖLLENLORD",
		"uk": "ЛОРД АДА",
	},
	"hell_warn_cleave": {
		"en": "[!] FLAMING GREATSWORD CLEAVE!",
		"de": "[!] FLAMMENSCHWERT-HIEB!",
		"uk": "[!] ВОГНЯНИЙ РОЗМАХ МЕЧА!",
	},
	"hell_warn_hover": {
		"en": "[!] HELL LORD TAKES FLIGHT — MAGMA RAIN!",
		"de": "[!] HÖLLENLORD FLIEGT — MAGMAREGEN!",
		"uk": "[!] ЛОРД АДА ЗЛІТАЄ — ДОЩ ІЗ МАГМИ!",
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
	"obj_delivery": {"en": "GOAL: DELIVER CURE TO BEACON", "de": "ZIEL: HEILMITTEL ABLIEFERN", "uk": "МЕТА: ДОСТАВИТИ ЛІКИ ДО МАЯКА"},
	"obj_boss1": {"en": "BIOME 1 BOSS: DESTROY INTER VIRUS", "de": "BIOM 1 BOSS: INTER VIRUS BESIEGEN", "uk": "БОС БІОМУ 1: ЗНИЩИТИ INTER VIRUS"},
	"obj_boss2": {"en": "BIOME 2 BOSS: DESTROY ARMORED APC", "de": "BIOM 2 BOSS: PANZERWAGEN ZERSTÖREN", "uk": "БОС БІОМУ 2: ЗНИЩИТИ БРОНЕМАШИНУ"},
	"obj_boss3": {"en": "BIOME 3 BOSS: DESTROY THE BROODMOTHER", "de": "BIOM 3 BOSS: BRUTMUTTER ZERSTOEREN", "uk": "БОС БІОМУ 3: ЗНИЩИТИ МАТКУ"},
	"win_sector": {"en": "SECTOR CLEARED", "de": "SEKTOR GESCHAFFT", "uk": "СЕКТОР ПРОЙДЕНО"},
	"win_boss1": {"en": "BIOME 1 CLEARED! INTER VIRUS DEFEATED!", "de": "BIOM 1 GESCHAFFT! INTER VIRUS BESIEGT!", "uk": "БІОМ 1 ЗАВЕРШЕНО! БОС INTER VIRUS ЗНИЩЕНИЙ!"},
	"win_boss2": {"en": "BIOME 2 CLEARED! ARMORED APC DESTROYED!", "de": "BIOM 2 GESCHAFFT! PANZERWAGEN ZERSTÖRT!", "uk": "БІОМ 2 ЗАВЕРШЕНО! ВІЙСЬКОВУ БРОНЕМАШИНУ ЗНИЩЕНО!"},
	"win_boss3": {"en": "BIOME 3 CLEARED! BROODMOTHER DESTROYED!", "de": "BIOM 3 GESCHAFFT! BRUTMUTTER ZERSTOERT!", "uk": "БІОМ 3 ЗАВЕРШЕНО! МАТКУ ЗНИЩЕНО!"},
	"gameover_title": {"en": "FATAL INFECTION", "de": "TÖDLICHE INFEKTION", "uk": "ЗАРАЖЕННЯ ФАТАЛЬНЕ"},
	"gameover_delivery": {
		"en": "CURE DESTROYED TWICE — MISSION FAILED",
		"de": "HEILMITTEL 2x ZERSTÖRT — FEHLGESCHLAGEN",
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
		"en": "CURE ON BACK (%d/%d HP | Tries: %d)  %s BEACON (%dm) [E: drop]",
		"de": "HEILMITTEL (%d/%d HP | Versuche: %d)  %s ZIEL (%dm) [E: ablegen]",
		"uk": "ЛІКИ НА СПИНІ (%d/%d HP | Спроб: %d)  %s ДО МАЯКА (%dм) [E: поставити]",
	},
	"deliv_ground": {
		"en": "CURE ON GROUND (%d/%d HP | Tries: %d)  %s CARGO (%dm)",
		"de": "HEILMITTEL AM BODEN (%d/%d HP | Versuche: %d)  %s KISTE (%dm)",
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
		"en": "LOG #01: 'Bunker sealed 50 yrs ago. Zero bodies inside. Where did everyone go?' (+25 coins)",
		"de": "LOG #01: 'Bunker vor 50 J. versiegelt. Keine Leichen drin. Wo sind alle?' (+25 Münzen)",
		"uk": "ЗАПИС #01: «Бункер закрили 50 р. тому. Всередині жодного тіла. Куди всі зникли?» (+25 коїнів)",
	},
	"field_log_2": {
		"en": "LOG #02: 'Operative Lena felt a tiny prick on her sleeve. Suit scan showed 0% breach...' (+25 coins)",
		"de": "LOG #02: 'Soldatin Lena spürte einen winzigen Stich am Ärmel. Scan zeigte 0% Leck...' (+25 Münzen)",
		"uk": "ЗАПИС #02: «Боєць відчула ледь помітний укол на рукаві. Сканер показав цілісність...» (+25 коїнів)",
	},
	"field_log_3": {
		"en": "LOG #03 (Zaporizhzhia): 'DniproHES cordon failed. Immune survivors regrouping near the bridge.' (+25 coins)",
		"de": "LOG #03 (Saporischschja): 'DniproHES-Sperre fiel. Immune sammeln sich an der Brücke.' (+25 Münzen)",
		"uk": "ЗАПИС #03 (Запоріжжя): «Кордон біля ДніпроГЕС прорвано. Імунні тримаються біля мосту.» (+25 коїнів)",
	},
	"field_log_4": {
		"en": "LOG #04: 'Lab immunity formula still active inside Vault-0. Keep pushing past the APC!' (+25 coins)",
		"de": "LOG #04: 'Immunitätsformel noch aktiv in Sektor 0. Durchbrich den Panzerwagen!' (+25 Münzen)",
		"uk": "ЗАПИС #04: «Секрет імунітету досі в Сховищі-0. Пробивайся повз Бронемашину!» (+25 коїнів)",
	},
	"prompt_radio": {
		"en": "[E] Field Log",
		"de": "[E] Funklog",
		"uk": "[E] Запис",
	},
	"toast_need_cargo": {
		"en": "PICK UP THE CURE CONTAINER FIRST!",
		"de": "HEBE ZUERST DAS HEILMITTEL AUF!",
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
	"boss2_name": {"en": "ARMORED APC (BIOME 2)", "de": "PANZERWAGEN APC (BIOM 2)", "uk": "ARMORED APC (БІОМ 2)"},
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
		"de": "ZIEL: Finde den Kommandanten auf dem Markt, unterste Ebene",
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
		"en": "28 — Convoy\ncarry the cure",
		"de": "28 — Konvoi\nHeilmittel tragen",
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
		"de": "Kommandant Taras hat dich herausgeschnitten. Er ist unten auf dem Markt. Dank ihm.",
		"uk": "Витягнув тебе командир Тарас. Він унизу, на ринку. Подякуй йому.",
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
		"de": "Soja, Händlerin",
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
	"lab_died": {
		"en": "The lab won this round. Back to the last door.",
		"de": "Diese Runde ging an das Labor. Zurück zur letzten Tür.",
		"uk": "Цього разу перемогла лабораторія. Назад до останніх дверей.",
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
	"labz_atrium": {
		"en": "Hologram atrium",
		"de": "Holo-Atrium",
		"uk": "Голографічний атріум",
	},
	"labz_atrium_line": {
		"en": "The map of the infection is updated every night.",
		"de": "Die Karte der Seuche wird jede Nacht erneuert.",
		"uk": "Карту зараження оновлюють щоночі.",
	},
	"labz_library": {
		"en": "Archive library",
		"de": "Archivbibliothek",
		"uk": "Бібліотека-архів",
	},
	"labz_library_line": {
		"en": "Not a speck of dust on the names of the dead.",
		"de": "Kein Staubkorn auf den Namen der Toten.",
		"uk": "На іменах загиблих жодної порошинки.",
	},
	"labz_core": {
		"en": "Sterile core",
		"de": "Steriler Kern",
		"uk": "Стерильне ядро",
	},
	"labz_core_line": {
		"en": "It was expecting you. The floor is still wet.",
		"de": "Man hat dich erwartet. Der Boden ist noch nass.",
		"uk": "На тебе чекали. Підлога ще мокра.",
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
		"uk": "\"Ми тебе витягли. Відпочинь. Тунелі ще потребують тебе.\"",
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
		"uk": "«Привіт, друже! Треба допомога у врятуванні світу.»",
	},
	"cs16_prompt": {"en": "Choose your reply:", "de": "Wähle deine Antwort:", "uk": "Обери відповідь героя:"},
	"cs16_opt_accept": {
		"en": "1) Yes, I don't mind a friend — press [E]",
		"de": "1) Ja, ein Freund hilft mir — drücke [E]",
		"uk": "1) Так, я не проти друга — натисніть [E]",
	},
	"cs16_opt_refuse": {
		"en": "2) No, I want to go alone — press [Q]",
		"de": "2) Nein, ich bleibe allein — drücke [Q]",
		"uk": "2) Ні, я не хочу ні з ким бути — натисніть [Q]",
	},
	"cs16_hero_accept": {
		"en": "\"Yes, I'd be glad to have a friend's help!\"",
		"de": "\"Ja, gegen einen Freund als Hilfe habe ich nichts!\"",
		"uk": "«Так, я не проти друга в допомогу!»",
	},
	"cs16_hero_refuse": {
		"en": "\"No, I don't trust strangers.\"",
		"de": "\"Nein, Fremden vertraue ich nicht.\"",
		"uk": "«Ні, я незнайомим не довіряю.»",
	},
	"cs16_ally_deal": {
		"en": "\"Deal! I've got your back.\"",
		"de": "\"Abgemacht! Ich gebe dir Rückendeckung.\"",
		"uk": "«Домовились! Прикрию твою спину.»",
	},
	"cs16_done_title": {"en": "SECTOR 16 CLEARED!", "de": "SEKTOR 16 GESCHAFFT!", "uk": "СЕКТОР 16 ПРОЙДЕНО!"},
	"cs16_done_accept": {
		"en": "Your new ally joined the squad and will fight alongside you!\n(Coin Bank: %d)",
		"de": "Dein neuer Gefährte kämpft ab jetzt an deiner Seite!\n(Münzbank: %d)",
		"uk": "Напарник приєднався! Він допомагатиме тобі у наступних секторах.\n(Банк коїнів: %d)",
	},
	"cs16_done_refuse": {
		"en": "You left alone — the stranger stayed in the house.\n(Replay Sector 16 anytime to change your choice | Bank: %d)",
		"de": "Du bist allein gegangen — der Fremde blieb im Haus.\n(Wiederhole Sektor 16 für eine neue Wahl | Bank: %d)",
		"uk": "Ти пішов сам — напарник лишився в будинку.\n(Вибір можна змінити при перепроходженні Сектора 16 | Банк: %d)",
	},
	"cs16_btn_next": {"en": "Sector 17", "de": "Sektor 17", "uk": "Сектор 17"},

	# --- Intro Story Comic Cutscene (7 Panels, v1.5.1) ---
	"intro_header": {
		"en": "CLASSIFIED ARCHIVE // ORIGIN OF THE OUTBREAK",
		"de": "GEHEIMARCHIV // URSPRUNG DES AUSBRUCHS",
		"uk": "СЕКРЕТНИЙ АРХІВ // ПОЧАТОК ЕПІДЕМІЇ",
	},
	"intro_skip": {
		"en": "Skip [ESC]",
		"de": "Überspringen [ESC]",
		"uk": "Пропустити [ESC]",
	},
	"intro_next": {
		"en": "Next [Space]",
		"de": "Weiter [Space]",
		"uk": "Далі [Space]",
	},
	"intro_prev": {
		"en": "Back",
		"de": "Zurück",
		"uk": "Назад",
	},
	"intro_finish": {
		"en": "Begin Mission",
		"de": "Mission starten",
		"uk": "Почати місію",
	},
	"intro_return": {
		"en": "Back to Menu",
		"de": "Zum Menü",
		"uk": "До меню",
	},
	"intro_p1_tag": {
		"en": "50 YEARS AGO — SECRET LABORATORY",
		"de": "VOR 50 JAHREN — GEHEIMLABOR",
		"uk": "50 РОКІВ ТОМУ — СЕКРЕТНА ЛАБОРАТОРІЯ",
	},
	"intro_p1_text": {
		"en": "Fifty years ago, an accidental leak of an experimental virus inside a secret laboratory sparked a deadly outbreak. The facility was sealed off in time, and almost everyone inside perished.",
		"de": "Vor fünfzig Jahren löste ein versehentliches Leck eines Testvirus in einem Geheimlabor eine Epidemie aus. Das Labor wurde rechtzeitig isoliert, und fast alle darin starben.",
		"uk": "50 років тому в секретній лабораторії через випадковий витік тестового вірусу почалася епідемія. Лабораторію встигли ізолювати, і майже всі люди всередині загинули.",
	},
	"intro_p2_tag": {
		"en": "DECADES LATER — THE SEALED BUNKER",
		"de": "JAHRZEHNTE SPÄTER — DER VERSIEGELTE BUNKER",
		"uk": "ЧЕРЕЗ РОКИ — ЗАКОНСЕРВОВАНИЙ БУНКЕР",
	},
	"intro_p2_text": {
		"en": "For long years the laboratory stayed sealed and conserved. Eventually, a state secret service needed rare materials that could only have survived inside that forgotten vault.",
		"de": "Jahrelang blieb das Labor versiegelt und konserviert. Doch eines Tages brauchte ein staatlicher Geheimdienst seltene Materialien, die nur dort überdauert hatten.",
		"uk": "Довгі роки лабораторія була опечатана та законсервована. Та державній секретній службі знадобилися матеріали, які могли зберегтися лише в цьому бункері.",
	},
	"intro_p3_tag": {
		"en": "OPERATION RETRIEVAL — HAZMAT SPEC-OPS",
		"de": "OPERATION BERGUNG — SPEZIALEINHEIT",
		"uk": "СПЕЦОПЕРАЦІЯ — ЗАГІН У ЗАХИСНИХ КОСТЮМАХ",
	},
	"intro_p3_text": {
		"en": "A special forces squad was deployed in full protective suits with specialized gear against every known threat to enter the sealed complex and extract the classified materials.",
		"de": "Eine Spezialeinheit in Vollschutzanzügen und Spezialausrüstung wurde entsandt, um trotz aller Gefahren in den Bunker einzudringen und die geheimen Materialien zu bergen.",
		"uk": "Туди направили загін спецпризначенців у захисних костюмах і зі спеціальним спорядженням від усіх загроз, щоб дістати секретні матеріали.",
	},
	"intro_p4_tag": {
		"en": "THE UNNOTICED PRICK",
		"de": "DER UNBEMERKTE STICH",
		"uk": "НЕПОМІТНИЙ УКОЛ",
	},
	"intro_p4_text": {
		"en": "The mission succeeded — they reached the bunker and secured everything. Yet a female operative brushed a strange needle: barely a pinhole on her suit, no visible mark on skin. In the heat of the mission, she never even noticed.",
		"de": "Die Mission gelang — alle Materialien wurden gesichert. Doch eine Soldatin stach sich leicht an einer seltsamen Nadel: kaum sichtbar am Anzug oder der Haut. Im Eifer des Einsatzes bemerkte sie es nicht einmal.",
		"uk": "Місія пройшла вдало — вони дісталися бункера й узяли все потрібне. Та боєць-дівчина ледь укололася якоюсь голкою — непомітно на костюмі й без сліду на шкірі. Через напругу місії вона навіть не зрозуміла, чи поранилася.",
	},
	"intro_p5_tag": {
		"en": "THE CHILLING ANOMALY",
		"de": "DIE UNHEIMLICHE ENTDECKUNG",
		"uk": "ЗАГАДКА ПОРОЖНЬОЇ ЛАБОРАТОРІЇ",
	},
	"intro_p5_text": {
		"en": "Only afterward did an unsettling truth surface: inside the entire sealed laboratory, the squad had not found a single living person — nor a single human remain.",
		"de": "Erst später kam die schockierende Wahrheit ans Licht: Im gesamten versiegelten Labor fanden sie weder einen einzigen Menschen noch irgendwelche menschlichen Überreste.",
		"uk": "Згодом виявилося страшне: в усій опечатаній лабораторії загін не знайшов жодної людини — і жодних людських останків.",
	},
	"intro_p6_tag": {
		"en": "PATIENT ZERO — THE FALL",
		"de": "PATIENT NULL — DER UNTERGANG",
		"uk": "НУЛЬОВИЙ ПАЦІЄНТ — ПАНДЕМІЯ",
	},
	"intro_p6_text": {
		"en": "She became Patient Zero of a catastrophic epidemic that wiped out or mutated nearly all complex life on Earth. Only a handful of humans and a few animal species proved naturally immune.",
		"de": "Sie wurde Patient Null einer katastrophalen Pandemie, die fast alles komplexe Leben auslöschte oder mutieren ließ. Nur wenige Menschen und einige Tierarten erwiesen sich als immun.",
		"uk": "Боєць-дівчина стала нульовим пацієнтом страшної епідемії, що знищила або змусила мутувати майже всі складні організми планети. Імунітет зберегли лише одиниці людей і деяких тварин.",
	},
	"intro_p7_tag": {
		"en": "PRESENT DAY — YOUR MISSION",
		"de": "HEUTE — DEINE MISSION",
		"uk": "СЬОГОДНІ — ТВОЯ МІСІЯ",
	},
	"intro_p7_text": {
		"en": "The mystery of humanity's survival still lies buried inside that very same laboratory. Fight through the infected wilds and ruined city — and reach the truth.",
		"de": "Das Rätsel um das Überleben der Menschheit liegt noch immer in jenem Labor verborgen. Kämpfe dich durch Wildnis und Ruinenstadt — bis zur Wahrheit.",
		"uk": "Загадка виживання людства досі лежить у тій самій лабораторії. Пробийся крізь заражену природу й зруйноване місто — і дістанься істини.",
	},

	# --- Secret New Year Level ---
	"secret_coins": {"en": "COINS: %d", "de": "MÜNZEN: %d", "uk": "КОЇНИ: %d"},
	"secret_prompt": {
		"en": "Help a friend? - 100 coins, press [E]",
		"de": "Einem Freund helfen? - 100 Münzen, drücke [E]",
		"uk": "Допомогти другові? - 100 коінів нажміть E",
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
	"b2_comic_header": {
		"en": "CHAPTER II // CITY APPROACH",
		"de": "KAPITEL II // STADTGRENZE",
		"uk": "РОЗДІЛ II // ДОРОГА ДО МІСТА",
	},
	"b2_comic_finish": {
		"en": "Enter Sector 11 [Space]",
		"de": "Sektor 11 betreten [Space]",
		"uk": "Увійти в Сектор 11 [Space]",
	},
	"b2_comic_p1_tag": {
		"en": "FAREWELL TO THE INFECTED FOREST",
		"de": "ABSCHIED VOM INFIZIERTEN WALD",
		"uk": "ПРОЩАННЯ ІЗ ЗАРАЖЕНИМ ЛІСОМ",
	},
	"b2_comic_p1_text": {
		"en": "With Inter Virus defeated, the toxic spores over the forest begin to fade. Looking back one last time, the lone survivor leaves the mutated woods behind.",
		"de": "Nach dem Sieg über Inter Virus lichten sich die giftigen Sporen über dem Wald. Ein letzter Blick zurück — die infizierte Wildnis liegt hinter dir.",
		"uk": "Після перемоги над Inter Virus отруйні спори над лісом поволі розсіюються. Востаннє озирнувшись, герой залишає заражену природу позаду.",
	},
	"b2_comic_p2_tag": {
		"en": "RUINED CITY ON THE HORIZON",
		"de": "RUINENSTADT AM HORIZONT",
		"uk": "ЗРУЙНОВАНЕ МІСТО НА ГОРИЗОНТІ",
	},
	"b2_comic_p2_text": {
		"en": "Ahead rises the skyline of the fallen city under a crimson smog sunset. Searchlights sweep shattered avenues where civilization made its final stand.",
		"de": "Vor dir erhebt sich die Skyline der gefallenen Stadt im roten Smog. Scheinwerfer tasten zerstörte Alleen ab, in denen die Zivilisation zuletzt kämpfte.",
		"uk": "Попереду на горизонті височіють силуети зруйнованого міста під багряним небом. Прожектори нишпорять по розбитих проспектах нового біому.",
	},
	"b2_comic_p3_tag": {
		"en": "NEW CHALLENGES AHEAD",
		"de": "NEUE GEFAHREN VORAUS",
		"uk": "НОВІ ВИКЛИКИ ПОПЕРЕДУ",
	},
	"b2_comic_p3_text": {
		"en": "Armed infected patrols, ballistic-shield SBU units, and armored convoys guard every street. Survival here will demand sharper reflexes and stronger gear.",
		"de": "Bewaffnete Infizierte, SBU-Einheiten mit Schutzschilden und gepanzerte Konvois blockieren jede Straße. Hier zählt jeder Reflex und jedes Upgrade.",
		"uk": "Озброєні патрулі, бійці СБУ зі щитами та броньовані заслони перекривають кожну вулицю. Попереду набагато жорсткіші випробування.",
	},
	"b2_comic_p4_tag": {
		"en": "CLOSER TO THE CURE",
		"de": "NÄHER AN DER HEILUNG",
		"uk": "БЛИЖЧЕ ДО РОЗГАДКИ ТА ЛІКІВ",
	},
	"b2_comic_p4_text": {
		"en": "Deep inside the city, the original research spire still broadcasts a faint signal. Every step brings you closer to the origin of the virus — and a possible cure.",
		"de": "Tief in der Stadt sendet der alte Forschungsturm noch ein schwaches Signal. Jeder Schritt bringt dich näher zum Ursprung des Virus — und einer möglichen Heilung.",
		"uk": "У глибині міста дослідницька вежа досі подає слабкий сигнал. Кожен крок наближає до розгадки появи вірусу — та можливого його лікування.",
	},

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
	"b2c_header": {"en": "BIOME TRANSIT", "de": "BIOM-ÜBERGANG", "uk": "ПЕРЕХІД БІОМУ"},
	"b2c_finish": {"en": "Enter the City", "de": "Stadt betreten", "uk": "Увійти в місто"},
	"b2c_p1_tag": {"en": "GOODBYE TO THE WILDS", "de": "ABSCHIED VOM WALD", "uk": "ПРОЩАННЯ З ДИКИМИ ЗЕМЛЯМИ"},
	"b2c_p1_text": {
		"en": "The infected wilds fall behind. The survivor leaves the trees, spores, and the first hive heart.",
		"de": "Die infizierte Wildnis bleibt zurück. Der Überlebende lässt Bäume, Sporen und das erste Nest hinter sich.",
		"uk": "Заражені дикі землі лишаються позаду. Герой полишає дерева, спори й перше серце вулика.",
	},
	"b2c_p2_tag": {"en": "CITY ON THE HORIZON", "de": "STADT AM HORIZONT", "uk": "МІСТО НА ОБРІЇ"},
	"b2c_p2_text": {
		"en": "A silent city waits beyond the overpass: brick blocks, dim lamps, and streets nobody cleaned.",
		"de": "Hinter der Brücke wartet eine stille Stadt: Ziegel, matte Lampen und Straßen, die niemand mehr reinigt.",
		"uk": "За естакадою чекає тихе місто: цегла, тьмяні ліхтарі й вулиці, яких ніхто вже не прибирає.",
	},
	"b2c_p3_tag": {"en": "NEW CHALLENGES", "de": "NEUE GEFAHREN", "uk": "НОВІ ВИПРОБУВАННЯ"},
	"b2c_p3_text": {
		"en": "Soldiers, shields, and tighter streets. The outbreak has learned to fight back.",
		"de": "Soldaten, Schilde und enge Straßen. Der Ausbruch hat gelernt zurückzuschlagen.",
		"uk": "Солдати, щити й тісні вулиці. Епідемія навчилася бити у відповідь.",
	},
	"b2c_p4_tag": {"en": "CLOSER TO THE CURE", "de": "NÄHER AM GEGENMITTEL", "uk": "БЛИЖЧЕ ДО ЛІКІВ"},
	"b2c_p4_text": {
		"en": "A cyan vial and a sealed lab door. The virus mystery may still hide a possible cure.",
		"de": "Ein cyanfarbenes Fläschchen und eine versiegelte Labortür. Im Virus-Rätsel kann noch ein Gegenmittel liegen.",
		"uk": "Бірюзова ампула й замкнені двері лабораторії. У таємниці вірусу ще може бути лік.",
	},

	# --- Sector 15 landmark ---
	"sector15_lyceum": {
		"en": "Lyceum No. 31",
		"de": "Lyzeum Nr. 31",
		"uk": "Ліцей № 31",
	},

	# --- City to metro cutscene after Sector 20 ---
	"cs21_skip": {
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

	# --- Lab arrival comic after Sector 30 ---
	"l4c_header": {"en": "UNKNOWN MAP", "de": "UNBEKANNTE KARTE", "uk": "НЕВІДОМА МАПА"},
	"l4c_finish": {"en": "Enter the Lab", "de": "Labor betreten", "uk": "Увійти в лабораторію"},
	"l4c_p1_tag": {"en": "A MAP WITH NO NAME", "de": "KARTE OHNE NAMEN", "uk": "МАПА БЕЗ НАЗВИ"},
	"l4c_p1_text": {
		"en": "After the metro queen falls, the survivor finds an unknown map. Its route ends at a sealed lab.",
		"de": "Nach dem Fall der Metro-Königin findet der Überlebende eine unbekannte Karte. Ihr Weg endet an einem versiegelten Labor.",
		"uk": "Після падіння матки метро герой знаходить невідому мапу. Її шлях закінчується біля замкненої лабораторії.",
	},
	"l4c_p2_tag": {"en": "ROCKET-TORN DOORS", "de": "VON RAKETEN ZERRISSENE TÜREN", "uk": "ДВЕРІ, РОЗБИТІ РАКЕТОЮ"},
	"l4c_p2_text": {
		"en": "The lab doors are bent and scorched, as if a rocket hit them and still failed to open the way cleanly.",
		"de": "Die Labortüren sind verbogen und versengt, als hätte eine Rakete sie getroffen und den Weg doch nicht sauber geöffnet.",
		"uk": "Двері лабораторії погнуті й обпалені, ніби в них влучила ракета і все одно не відкрила шлях чисто.",
	},
	"l4c_p3_tag": {"en": "DARK CORRIDORS", "de": "DUNKLE GÄNGE", "uk": "ТЕМНІ КОРИДОРИ"},
	"l4c_p3_text": {
		"en": "Inside, the halls split into a maze. Many rooms stay dark. The search continues on foot.",
		"de": "Drinnen teilen sich die Gänge zu einem Labyrinth. Viele Räume bleiben dunkel. Die Suche geht zu Fuß weiter.",
		"uk": "Всередині коридори розходяться в лабіринт. Багато кімнат лишаються темними. Пошук триває пішки.",
	},

	# --- Lab prototype prompts and ending ---
	"lab_hint": {
		"en": "Ground Zero lab. Read the boards, [E] uses things.",
		"de": "Labor Null. Lies die Tafeln, [E] benutzt Dinge.",
		"uk": "Лабораторія «Нуль». Читай таблички, [E] взаємодія.",
	},
	"lab_hint_tunnel": {
		"en": "A disinfection tunnel is open. Walk in.",
		"de": "Ein Desinfektionstunnel ist offen. Hineingehen.",
		"uk": "Відкрито дезінфекційний тунель. Зайди всередину.",
	},
	"lab_push_cabinet": {
		"en": "[E] Push cabinet",
		"de": "[E] Schrank schieben",
		"uk": "[E] Посунути шафу",
	},
	"lab_end_curiosity": {
		"en": "Curiosity pulls the survivor through the disinfection tunnel.",
		"de": "Neugier zieht den Überlebenden durch den Desinfektionstunnel.",
		"uk": "Цікавість тягне героя крізь дезінфекційний тунель.",
	},
	"lab_end_wander": {
		"en": "Time skip: about ten minutes of wandering through an unknown space.",
		"de": "Zeitsprung: etwa zehn Minuten durch einen unbekannten Raum.",
		"uk": "Стрибок у часі: близько десяти хвилин блукання невідомим простором.",
	},
	"lab_end_floor": {
		"en": "Doors underfoot open without warning.",
		"de": "Türen unter den Füßen öffnen sich ohne Warnung.",
		"uk": "Двері під ногами відчиняються без попередження.",
	},
	"lab_end_fall": {
		"en": "The survivor falls into a wide arena.",
		"de": "Der Überlebende fällt in eine weite Arena.",
		"uk": "Герой падає в широку арену.",
	},
	"lab_end_arena": {
		"en": "Behind the glass: lab staff and mutated animals held by the virus. The strongest fight is still ahead.",
		"de": "Hinter dem Glas: Laborpersonal und mutierte Tiere, vom Virus gehalten. Der schwerste Kampf steht noch bevor.",
		"uk": "За склом: персонал лабораторії та мутовані тварини, яких тримає вірус. Найважчий бій ще попереду.",
	},
	"lab_end_hold": {
		"en": "Lab prototype ends here. The boss fight comes next.",
		"de": "Labor-Prototyp endet hier. Der Bosskampf folgt später.",
		"uk": "Прототип лабораторії закінчується тут. Бій із босом буде далі.",
	},
	"lab_end_btn": {
		"en": "Return to Base",
		"de": "Zur Basis",
		"uk": "Повернутися на базу",
	},
}

## Short sector button names for Shop (1..20) in all 3 languages
const SECTOR_SHORT_NAMES: Dictionary = {
	"en": [
		"1: Exit", "2: Rat", "3: Cure", "4: Virus2", "5: Wolf",
		"6: Cure II", "7: Rat II", "8: Wolf II", "9: Both", "10: BOSS",
		"11: Ave", "12: Bat", "13: Cure III", "14: Guns", "15: Clear",
		"16: House", "17: SBU", "18: Cure IV", "19: Cordon", "20: BOSS 2",
		"21: Mouth", "22: Holes", "23: Train", "24: Flood", "25: Pumps",
		"26: Web Gate", "27: Cocoon", "28: Convoy", "29: Last", "30: BOSS 3",
	],
	"de": [
		"1: Ausgang", "2: Ratte", "3: Heilung", "4: Virus2", "5: Wolf",
		"6: Heil. II", "7: Ratte II", "8: Wolf II", "9: Beide", "10: BOSS",
		"11: Straße", "12: Schläger", "13: Heil. III", "14: Schützen", "15: Kreuzung",
		"16: Haus", "17: SBU", "18: Heil. IV", "19: Grenze", "20: BOSS 2",
		"21: Mund", "22: Löcher", "23: Zug", "24: Flut", "25: Pumpen",
		"26: Netztor", "27: Kokon", "28: Konvoi", "29: Letzte", "30: BOSS 3",
	],
	"uk": [
		"1: Вихід", "2: Щур", "3: Ліки", "4: Virus2", "5: Вовк",
		"6: Ліки II", "7: Щур II", "8: Вовк II", "9: Обидва", "10: БОС",
		"11: Проспект", "12: Бита", "13: Ліки III", "14: Стрільці", "15: Зачистка",
		"16: Будинок", "17: СБУ", "18: Ліки IV", "19: Кордон", "20: БОС 2",
		"21: Вхід", "22: Нори", "23: Потяг", "24: Повінь", "25: Насосна",
		"26: Брама", "27: Кокон", "28: Конвой", "29: Остання", "30: БОС 3",
	],
}

## Full HUD sector titles for Sectors 1..30 in all 3 languages
const SECTOR_TITLES: Dictionary = {
	"en": [
		"Sector 1 — Infected Outskirts", "Sector 2 — Proto Rat Den", "Sector 3 — Bio-Cure Run",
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
	],
	"de": [
		"Sektor 1 — Infizierter Waldrand", "Sektor 2 — Rattenbau", "Sektor 3 — Heilmittel-Lieferung",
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
		"en": "DELIVER THE CURE TO THE BEACON! [E] Drop/Pick up | 2 Delivery Chances | ESC Pause",
		"de": "LIEFERT DAS HEILMITTEL ZUM ZIEL! [E] Ablegen | 2 Versuche | ESC Pause",
		"uk": "ДОСТАВ КОНТЕЙНЕР ЛІКІВ ДО МАЯКА! [E] Поставити | 2 спроби доставки | ESC Пауза",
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
		"en": "DELIVER THE CURE! Flood slows you | Wall spitters shoot from the masonry!",
		"de": "LIEFERT DAS HEILMITTEL! Flut bremst | Wandspeier schießen aus dem Mauerwerk!",
		"uk": "ДОСТАВ ЛІКИ! Повінь гальмує | Стінові плюваки б'ють із кладки!",
	},
	"s26": {
		"en": "Exit web: destroy every anchor, then kill the small spiders that spill out!",
		"de": "Ausgangsnetz: jeden Anker zerstören, dann die kleinen Spinnen töten!",
		"uk": "Сіть на виході: знищ кожен якір, тоді вбий малих павуків, що вилізли!",
	},
	"s29": {
		"en": "Long farm platform: clear every enemy, then buy back the lost weapon!",
		"de": "Langer Farmbahnsteig: alle Gegner räumen, dann die verlorene Waffe kaufen!",
		"uk": "Довга платформа фарму: зачисти всіх ворогів і відкупи втрачену зброю!",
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
			gs.call("save_progress")
	language_changed.emit(clean)


## Translate a key into the active language (falling back cleanly to English).
func t(key: String) -> String:
	if not STRINGS.has(key):
		return key
	var entry: Dictionary = STRINGS[key]
	if entry.has(current_language):
		return str(entry[current_language])
	return str(entry.get("en", key))


## Translate a format string key with % arguments.
func tf(key: String, args: Array) -> String:
	return t(key) % args


## Return localized short button label for Sector 1..30.
func get_sector_short_name(level_idx: int) -> String:
	var arr: Array = SECTOR_SHORT_NAMES.get(current_language, SECTOR_SHORT_NAMES["en"])
	if level_idx >= 1 and level_idx <= arr.size():
		return str(arr[level_idx - 1])
	return "%d" % level_idx


## Return localized full HUD title for Sector 1..30.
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
	elif objective_type == 2:
		key = "delivery"
	elif level_idx >= 21:
		key = "default_b3"
	elif level_idx >= 11:
		key = "default_b2"
	var entry: Dictionary = HINTS.get(key, HINTS["default_b1"])
	return str(entry.get(current_language, entry["en"]))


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

# Technical Architecture (Godot 4.8)

> **Статус документа:** Living Document (синхронізовано з релізом `v1.9.0`)  
> **Проєкт:** `B.O.D. (Bads Own Dimension)`  
> **Рушій:** `Godot v4.8-stable` (`GL Compatibility`), запуск: [open_godot.bat](file:///c:/Users/PC/googleprojects/firstsimplegame/open_godot.bat) / [play_game.bat](file:///c:/Users/PC/googleprojects/firstsimplegame/play_game.bat), збірки ([export_presets.cfg](file:///c:/Users/PC/googleprojects/firstsimplegame/export_presets.cfg)): Windows `build/windows/B.O.D.exe` (`embed_pck=true`, версія файлу `1.7.0.0`, GitHub Release `v1.8.0`) та HTML5 Web `build/web/index.html` (Single-Threaded WebAssembly, GitHub Pages `https://zhitya.github.io/bod-game/`)

---

## 1. Конфігурація проєкту (`project.godot`) `[Implemented]`

- **В'юпорт:** `640×360` (`16×16` тайли, `1280×720` вікно `2×`, `stretch/mode="viewport"`, `Nearest`, pixel snap).
- **Стартова сцена (`run/main_scene`):** `res://scenes/main_menu.tscn` — Головне меню з відображенням збереженого профілю героя, кнопкою `Продовжити: Сектор N`, доступом до Бази/Магазину та 2-кліковим захищеним скиданням сейву.
- **Autoload `GameState` (`scripts/game_state.gd`):**
  - `LEVEL_SCENES`: 30 рівнів (`1..10` Біом 1 + `11..20` Біом 2 + `21..30` Біом 3 метро `scenes/levels/level_21..30_boss.tscn`).
  - `enum Difficulty { NORMAL, HARD, VETERAN }`: при старті `_ready()` завжди виставляється `NORMAL` (не перезаписується із сейву).
  - Масштабування: `get_enemy_hp_mult()`, `get_player_shot_damage_mult()`, `get_coin_mult()` (`0.5` на Normal/Hard/Veteran), `get_magnet_coin_mult()`, `scale_damage_to_player()`, `scale_coin_reward()` (повтор уже пройденого сектора ×`0.10`, прапорець знімається на старті забігу).
  - Окремий Endless-гаманець: `endless_banked_coins` / `endless_run_coins`. Смерть у Endless не додає коїни в кампанійний `banked_coins`.
  - Time-Stop: `time_stop_unlocked`, `time_stop_active`; під час стопу `enemy_time_scale = 0.0`, кулі героя стоять у `bullet.gd`.
  - **Атомарне автозбереження v2 (`user://save_bod.json` + бекап `user://save_bod.json.bak`):** запис через `.tmp` з автоматичним відновленням із `.bak` при пошкодженні, міграція v1→v2, збереження `completed_levels`, `total_kills`, `saved_at`, `hero_stats`-зліпка, всіх рівнів апгрейдів/зброї, обраного слота зброї, напарника, секретних кодів, рівнів гучності (`vol_master`, `vol_music`, `vol_sfx`, `vol_ambience`) + автосейв при закритті вікна (`NOTIFICATION_WM_CLOSE_REQUEST`).
- **Autoload `AudioManager` (`scripts/audio_manager.gd`) `[Implemented M5]`:**
  - 4 шини звуку (`Master` + `AudioEffectLimiter`, `Music` + `AudioEffectLowPassFilter`, `SFX`, `Ambience`).
  - 16-канальний пул SFX з `anti-spam` (`min_interval_ms`), `pitch`-рандомізацією та наростаючим тоном серії монет (`play_coin_pickup()`).
  - Безшовний 2-дековий кросфейд музики (`play_music`, підтримує `.wav` і користувацькі `.ogg`-заміни у `assets/audio/music/`), безперервний луп Джетпака (`set_jetpack_active`), динамічні фільтри `Bullet-Time` (LowPass + pitch `0.78×`) і `Pause` (LowPass).
  - **Універсальне меню паузи `[ESC]` (`hud.gd`):** працює на всіх 20 рівнях (`PROCESS_MODE_ALWAYS`) + слайдери гучності `Музика`/`SFX` + індикатор `💾 Прогрес збережено`.

---

## 2. Матриця фізичних шарів (2D Physics Layers 1–6) `[Implemented]`

| Номер | Бітова маска | Назва | Використання |
|---:|---:|---|---|
| **1** | `1` | `World` | `TileMapLayer` (`tiles_infected_nature.tres` / `tiles_infected_city.tres` / `tiles_metro.tres`) |
| **2** | `2` | `Player` | `Player`, `Player/Hurtbox`, `DeliveryItem/Hurtbox` |
| **3** | `4` | `Enemies` | Усі вороги Біому 1–2 (`Man 1/2/3`, включно з `Man 2/BatHitbox`) + `BossInterVirus` |
| **4** | `8` | `PlayerBullets` | `Bullet` (`bullet.tscn`, підтримує `pierce_count`), `SlipperProjectile` |
| **5** | `16` | `EnemyBullets` | `EnemyBullet`, `EnemyCityBullet`, `Boss1Bullet`, `Boss1TentacleSlash` |
| **6** | `32` | `Pickups` | `Coin/PickupArea`, `DeliveryItem/PickupArea` |
| **7** | `64` | `Grates` | `world_grate_catwalk`: тримає лише героя (`player.collision_mask = 65`), кулі пролітають |

- **`World/KillZone` (`Area2D`):** `collision_layer = 0`, `collision_mask = 6` (`Player + Enemies`). Вбиває ворогів у прірвах із прямим зарахуванням коїнів у `run_coins`.

---

## 3. Нові вузли та контракти Milestone 3

1. **Зональний урон (`bullet.gd` → `boss_inter_virus.gd`):**
   - `bullet.gd::_on_area_entered` перевіряє `area.has_meta("damage_multiplier")` і викликає `parent.take_zone_damage(damage, pos, mult, is_armor)`.
   - Сірі іскри броні для `is_armor == true` (`ArmorHurtbox`, `0.35×`), яскраві бірюзові іскри й білий flash для `UpperCoreHurtbox`/`LowerCoreHurtbox` (`1.0×`).
2. **Float HP на всіх ворогах і босі:**
   - `enemy_virus.gd`, `enemy_virus2.gd`, `enemy_proto_rat.gd`, `enemy_wulf_infected.gd` і `boss_inter_virus.gd` використовують `hp: float` із масштабуванням `GameState.get_enemy_hp_mult()` та `GameState.get_player_shot_damage_mult()` (`0.75×` у Ветерані), що унеможливлює округлення до `0`.
3. **Джетпак та Енергощит (`player.tscn` + `player.gd`):**
   - `JetpackSprite` (`z_index = -1`, `jetpack.png`, 2 кадри) + кастомний `_draw()` вертикальної червоної лінії палива (`6.5 с` польоту, вичерпання → падіння, `2.0 с` зарядки на землі).
   - `ShieldSprite` (`z_index = 2`, `shield_ring.png`), сигнал `shield_changed(ready, ratio, lvl)` у `hud.gd`, повне поглинання 1 удару + регенерація (`14с` / `10с`).
4. **Бос-менеджмент у `level.gd` + `hud.gd`:**
   - `ObjectiveType.BOSS_FIGHT`, експортовані `boss_objective_text` / `boss_victory_text`, підключення `boss_health_changed`, `minion_spawn_requested` (`MAX_BOSS_MINIONS = 2`), `HUD/BossBarContainer`, динамічні `festive_hat_offset` / `festive_hat_scale` на скриптах ворогів.

---

## 4. Нові вузли та контракти Milestone 4.1 (Біом 2: «Заражене місто»)

1. **Пробивні постріли (`weapon_data.gd` + `bullet.gd`):**
   - `WeaponData.pierce_count: int` (`rail_rifle_lv1..3.tres`: `1 / 2 / 3`); `bullet.gd` відстежує `_hit_targets: Array[Node]` і пробиває до `pierce_count` ворогів, але завжди зупиняється на `World`-стінах та броні боса.
2. **Активні здібності Біому 2 (`player.gd` + `hud.gd`):**
   - **Bullet-Time (`activate_bullet_time()`, `[Q]`/`[F]`):** виставляє `GameState.enemy_time_scale = 0.35`, скидає на `1.0` у `_exit_tree()` і при смерті; динамічні HUD-вузли `BulletTimeVignette` та `AbilityLabel` створюються в `hud.gd::_ready()` автоматично для всіх рівнів (1–15).
   - **Time-Stop (`activate_time_stop()`, `[E]` якщо немає interact/cargo):** магазин `500` коїнів, `3.0 с` / КД `14 с`. Вороги, ворожі кулі, боси й кулі героя стоять; рух героя лишається в реальному часі. Вимкнено на Секторі 16 і в секретних сценах.
   - **Тактичний ривок + Спринт (`trigger_dash()`, `[C]`/`[Ctrl]`):** горизонтальний імпульс `260 px/s` на `0.32 с` (~`83 px`) + `i-frames` `dash_duration + 0.08`, множник бігу `1.18× / 1.30×`.
   - **Реген:** `+1 HP` після `40 с` без отримання урону, не вище `max_hp`.
   - **One-way drop:** `[S]`/`[Down]` зриває героя з колапсних містків і даху трамвая. Повторний playtest: герой, virus, virus2 і lab drone б'ються об низ тонкого slab і не проходять угору (`level_02` клітинка `(16,14)`, atlas `(0,2)`). One-way пропускає героя і бактерій угору; герой сходить через `[S]`, літаючі — через `FlyerOneWay`. Тонкі тайли лишаються slab `(-8,-8)(8,-8)(8,2)(-8,2)`.
   - **Ground standoff:** `EnemyStandoff.hold_before_world()` зупиняє наземних ворогів за `10 px` до World.
   - **Джетпак `Mk.II`:** `jetpack_max_fuel = 10.0`, `jetpack_recharge_duration = 1.1`, `jetpack_fly_speed = -138.0`, золотисто-помаранчева лінія палива.
   - **Біо-Магніт (`coin.gd`):** динамічний радіус `GameState.get_magnet_radius()` (`72 / 160 / 240 px`).
3. **Нові міські вороги (`enemy_infected_man1..3.gd`) та стаціонарна стрільба:**
   - `enemy_infected_man2.gd`: окремий `BatHitbox` (`Area2D`, активний лише у фазі `SWING`, база `2` dmg, досяжність `~38 px`).
   - `enemy_infected_man3.gd`: `SightRay` (`RayCast2D`, `mask=1`) для перевірки прямої видимості на 360°; у станах `AIM_STAND`, `FIRE_BURST`, `RECOVER` жорстко блокує `velocity.x = 0.0` і `knockback_x = 0.0` (`is_shooting_stance() == true`).
4. **Вкладки Магазину (`shop_screen.tscn/.gd`):**
   - Перемикач `Biome1TabBtn` / `Biome2TabBtn` (`ShopGrid` ↔ `ShopGridB2`), динамічна генерація 10 кнопок секторів на біом (усі 20 секторів Біому 1–2 розблоковуються послідовно).
5. **Контракти Milestone 4.2 (Катсцена, Напарник, СБУ-щит, Бос 2 БТР):**
   - `cutscene_sector16_house.tscn/.gd`: ізольована інтерактивна сцена-інтер'єр без бойового вводу (нульовий конфлікт `[Q]` з Bullet-Time), запис `GameState.ally_companion_recruited`.
   - `companion_ally.tscn/.gd`: автоматично спавниться в `level.gd` за умови `ally_companion_recruited`, використовує `follow_offset_x = 38.0` при активному `mamamimi` (інакше `24.0`), перевіряє `SightRay` (`mask=1`) і стріляє `ally_bullet.tscn`.
   - `enemy_infected_sbu.gd`: двозональна модель влучання (`FrontShieldHurtbox` `0.50×` / `is_armor=true`, тіло `collision_layer = 0`, тож кулі влучають у зони, vs `BodyWeakHurtbox` `1.0×` / `is_armor=false`), динамічне віддзеркалення зон за `facing`.
   - `boss_military_apc.gd` + `boss2_grenade.gd` + параметризований `level.gd` (`boss_minion_scene`, `max_boss_minions = 4`, `max_boss_minion_coin_drops = 10`, сигнал `boss_warning`): зональна броня (`0.35×` корпус / `1.0×` башта / `1.25×` перегрів), цикл мінігану 50 куль / 12 с, десант `enemy_infected_soldier.tscn` (`is_boss_minion = true`) та параболічний гранатомет (`setup_parabolic()`, `arc_gravity = 560.0`, `0.30 с` запал на землі, `34 px` AoE, заборонений під час `SPINUP`/`MINIGUN_FIRE`).

---

## 5. Локалізація та стандарт коду (`Milestone 5.1`)

1. **Autoload `Loc` (`scripts/loc.gd`):**
   - Зареєстрований у `project.godot` одразу після `GameState`; зберігає `STRINGS` (154+ ключів), `SECTOR_SHORT_NAMES` (1..20), `SECTOR_TITLES` (1..20) і `HINTS` для трьох мов (`en`, `de`, `uk`; за замовчуванням `en`).
   - Сигнал `language_changed(new_lang: String)` оновлює на льоту `main_menu.gd`, `shop_screen.gd`, `hud.gd` (включно з меню паузи `[ESC]`), `level.gd`, `boss_inter_virus.gd` та `boss_military_apc.gd`.
   - Поле `"language"` персиститься в `user://save_bod.json` (`GameState.save_progress()` / `load_progress()`); старі сейви без поля автоматично встановлюють `"en"`.
2. **Англомовні коментарі у коді (`.agents/skills/code-comments-and-localization/SKILL.md`):**
   - Усі 47 скриптів у `scripts/*.gd` містять стислі англійські doc-коментарі (`##`) та пояснення складної логіки (`0` кириличних коментарів у коді; український текст ізольовано виключно у `scripts/loc.gd`).

---

## 6. Контракти Milestone 5.2A–v1.5 (`kirieshki`: Пекло → Гелловін → Гоблін → Мініган → Вершник без голови)

- **Прогресія в `game_state.gd`:** `enum KirieshkiStage { LOCKED, ACTIVE, HELL_UNLOCKED, HALLOWEEN_UNLOCKED, GOBLIN_UNLOCKED, MINIGUN_OWNED, HORSEMAN_UNLOCKED, HORSEMAN_DEFEATED }`, `veteran_completed_levels`, `minigun_tier` (`1..3`), `horseman_defeated` (плюс авто-міграція сейвів `v1.4` із `minigun_tier >= 3`).
- **Рівні та актори:** `level.gd` підтримує `secret_stage_id` (`"hell_1".."hell_3"`, `"goblin_lair"`, `"horseman_arena"`). Супербос: `boss_headless_horseman.gd` (`fixed_max_hp = 960`, стрибки `JUMP_LEAP`, `horseman_hoof_wave.tscn`, `horseman_pumpkin_bomb.tscn`, трек `bgm_boss_horseman.wav`). Нагороди Чемпіона застосовуються в `player.gd` (`+2` Max HP та `2.2 s` reload Мінігана).
- **Механіка магазину, руту та перезарядки (`weapon_data.gd` + `player.gd` + `hud.gd`):** нові поля `mag_size`, `reload_duration`, `root_while_firing`, `root_while_reloading`; `player.gd` відстежує `weapon_mag_ammo[weapon_id]`, `is_reloading`, `is_rooted_by_weapon`, малює над героєм шкалу перезарядки, забороняє ходьбу/стрибки/ривок/джетпак під час стрільби та 5-секундної перезарядки, а при перемиканні зброї зберігає `0/20` до повного завершення перезарядки; сигнал `weapon_ammo_changed` оновлює `hud.gd`.
- **Web-безпечні піксельні UI-іконки (`scripts/ui_icons.gd` + `assets/sprites/ui_icons/`):** 13 спрайтів `10×10 px` (`32bpp RGBA`) замінюють 100% Unicode-емодзі у `loc.gd`, `main_menu.gd`, `shop_screen.gd`, `hud.gd`, `level.gd` і `.tscn`, повністю усуваючи «квадратики» у WebAssembly-збірках.
- **Вертикальний багатоповерховий рушій (`v1.5.1`):**
  - `project.godot`: додано дії `climb_up` (`W`/`↑`) та `climb_down` (`S`/`↓`); `player.gd` реалізує пріоритетну машину станів `is_dead > is_rooted_by_weapon > is_dashing > jetpack_flying > is_climbing`, приглушення стрибка `W`/`↑` на драбині (`Space` зістрибує), `slime_overlap_count`, `unsafe_ground_count` (захист `last_safe_position`), пріоритет `[E]` для `"interactable"` і `revive_at_checkpoint()`.
  - `level.gd` + `delivery_item.gd`: використання `level_bounds.end.y`, динамічне вирівнювання високих `540 px` `Parallax2D`-шарів (`_align_tall_parallax()`), 2D-компас доставки й останніх `≤ 3` ворогів (`_format_2d_arrow`), та чекпоінти (`activate_checkpoint()`).
  - Модульні сцени: `scenes/hazards/` (`hazard_lichen`, `hazard_longleaf`, `hazard_thorny_vine`, `hazard_slime`, `hazard_city_drip`), `scenes/world/` (`world_ladder`, `world_gate`, `world_lever`, `world_lock_node`, `checkpoint_beacon`, `world_tram_wreck`, `world_explosive_prop`, `world_collapse_bridge`, `micro_weather`, `dark_subroom`, `field_log_terminal`), `scenes/ambient/` (`ambient_dark_eyes`, `ambient_fireflies`, `ambient_cat`, `ambient_insects`), `scenes/cutscene_intro.tscn`, `scenes/cutscene_city_road.tscn` (6 кадрів перед Сектором 11, `biome2_comic_seen`), `scenes/cutscene_metro_descent.tscn` (8 анімованих кадрів перед Сектором 21, `metro_comic_seen`), `scenes/cutscene_lab_arrival.tscn` (8 кадрів, після Сектора 30, `lab_comic_seen`).
- **Безкінечний режим та ребаланс (`v1.6`):**
  - `bullet.gd`: паузо-безпечний лічильник `_age` у `_physics_process`, плавне згасання/звуження в останні 22% дальності (`_dissipate_at_range`) та метод `apply_run_modifiers(...)` для roguelike-бафів.
  - `player.gd`: тимчасові модифікатори забігу (`run_damage_mult`, `run_fire_rate_mult`, `run_range_mult`, `run_extra_pellets`, `run_extra_pierce`, `run_explosive_radius`, `run_vampiric_step`, `run_shield_regen_override`).
  - `scenes/endless_menu.tscn` + `scripts/endless/endless_menu.gd` та `scenes/endless_arena.tscn` + `scripts/endless/endless_arena.gd` + 5 біомних акторів (`enemy_hell_hound`, `enemy_lab_drone`, `enemy_skeleton`, `boss_lab_mutant`, `boss_bone_warden`, `endless_medkit`) + постійні поля рекордів `endless_biome_records` і гаманця `endless_banked_coins` у `game_state.gd`. Старт Mk.I, крамниця між хвилями на endless-коїни (лікування, стат-апгрейди і драбина зброї `Mk.II → Mk.III → Shotgun → Rail Mk.I–III`, без запису в кампанійний гаманець), великий драфт кожні 10 хвиль, спавн ≥ `50 px`. Хвильовий бюджет: загроза `12 × (1+(хвиля-1)×0.035)`, урон `1.25`, бос `340 HP`. `FlyerOneWay` дозволяє літаючим ворогам зійти з one-way містка/даху, коли `velocity.y > 8`.
- **Візуальна архітектура, темні зони, стельові перешкоди та тактична броня (`v1.6.1`):**
  - `level.gd::_align_tall_parallax()`: фіксує `SkyLayer` у 1:1 піксельній сітці (`scroll_scale.y = 0.0`, `scale = Vector2.ONE`, без вертикального розтягування) і вирівнює `640×540` `FarLayer`/`MidLayer` (`scroll_scale.y = 0.22 / 0.44`).
  - `level.gd::_connect_enemy()`: підтримує метадані `optional_ambush = true` для ворогів-засідок у темних зонах (підключає `_on_optional_enemy_died` із видачею коїнів і записом `record_enemy_kill()`, не збільшуючи обов'язковий лічильник `total_enemies` для `ELIMINATE_ALL`).
  - `dark_subroom.gd`: двошаровий GL-Compatibility шейдер — внутрішня стіна гроту/бункера (`BACKWALL_SHADER_CODE`, `z_index = -2`) + зовнішня завіса темряви з м'яким супереліптичним рваним краєм і UV-променем героя (`SHROUD_SHADER_CODE`, `z_index = 8`).
  - `dark_zone_pickup.tscn/.gd` + `player.gd` + `hud.gd`: тактичні бонуси сектора (`BIO_HEART` → `apply_dark_heart_bonus()`, `NANO_ARMOR` → `grant_tactical_armor(2)` / сигнал `armor_changed(charges)` / золоті поділки в `HPBar`, `COIN_CACHE` → залп 5 магнітних монет).
  - `ambient_dark_eyes.gd` (`ambient_hollow.png`, авто-визначення біому по `level_index`), `hazard_thorny_vine.gd` (3-кадрове стебло + хвильове маятникове хитання `_apply_sway_pose` із поворотом хітбокса) та новий міський стельовий актор `scenes/hazards/hazard_live_wire.tscn` (`scripts/hazards/hazard_live_wire.gd`, `collision_layer = 16`, `collision_mask = 2`, маятникове хитання + періодична електрична дуга).
- **Наскрізні драбини, дробове HP (`float`) та біомні пастки ям (`v1.6.2`):**
  - `resources/tiles_infected_{nature,city}.tres` та `resources/tiles_hell.tres`: тайли тонких платформ `0:2..3:2` мають `one_way = true`; `player.gd` підтримує безперешкодний підйом знизу вгору з авто-виходом на верхній сходинці (`ladder_top_y`) та спуск згори вниз крізь `one_way` платформу (`global_position.y += 2.5` при `ladder_extends_below`).
  - `player.gd`, `game_state.gd`, `enemy_bullet.gd`, `enemy_infected_sbu.gd`, `hud.gd`, `endless_arena.gd`: сигнал `health_changed(current_hp: float, max_hp: int)` і `take_damage(amount: float, ...)` працюють із точністю до десятих (`snappedf(..., 0.01)`), забезпечуючи чесні `+30%` урону куль СБУ (`1.3` Normal / `2.6` Hard & Veteran) і часткове заповнення активної поділки `HPBar`.
  - `scenes/hazards/hazard_pit_fill.tscn` (`scripts/hazards/hazard_pit_fill.gd`) + `level.gd::trigger_pit_fall()`: закриті знизу ями з киплячою кислотою (`pit_style = 0`, 30 ям Біому 1) та уламками бетону з арматурою (`pit_style = 1`, 30 ям Біому 2) зі збереженням відкритої секретної ями #0 на `level_11.tscn` (`X: 608..656`, `platonluchuyfr`).
  - `export_presets.cfg` + `build/.gdignore`: захист від сканування скомпільованих Web/Windows артефактів редактором Godot під час пакування `.pck`.
- **Біом 3 метро (кампанія 21–30):**
  - Тайлсет `resources/tiles_metro.tres` + `assets/sprites/tiles_metro.png` (`64×48`, one-way ряд `y=2`). Паралакс `bg_metro_{sky,far,mid}.png`. Настрої `resources/moods/mood_21..30_metro.tres`.
  - Актори: `scripts/metro/enemy_metro_spider.gd` (будь-яка поверхня через `SurfaceCrawler`, **не літає**, `spider_web_shot.tscn`), `enemy_metro_crawler.gd` (тарган/жук), `enemy_metro_flyer.gd` (муха/оса/міль + `FlyerOneWay`), `enemy_metro_lurker.gd`, `enemy_metro_spitter.gd` + `spitter_glob.tscn`, `enemy_metro_spiderling.gd`, `boss_broodmother.gd`. Павутиння: `hazard_web_sheet.gd` (`collision_layer = 4`, `take_damage`, сповільнення через `enter_slime`).
  - Перешкоди: `metro_ambush_hole.gd` (Сектор 22), `metro_generator.gd` + `dark_subroom.gd::set_light_radius` + `world_gate` `metro_dark_gate` (Сектор 23), `metro_flood_zone.gd` → `player.enter_water()` / `exit_water()` (Сектор 24, не слиз). Сектор 26: `web_exit_gate.gd` + 4× `web_anchor.gd`; завіса шар 1 висотою `192 px`; `ExitZone.monitoring = false` доки якорі й випущені павуки не зникнуть. `level.gd::register_spawned_enemy()` підключає runtime-спавн. Сектори 28–29 ставлять `checkpoint_beacon.tscn`.
  - **Зони:** `tiles_metro_{station,flood,nest}.tres` і паралакс `metro/bg_metro_{station,flood,nest}_*.png` для Секторів 21–23 / 24–26 / 27–30 (мідшар Сектора 30 — `nest_arena`). У 21–23 і 27–29 вузол `World/TunnelBack` (`WallN` + портали, `z_index = -2`) закриває паралакс у межах низького тунелю.
  - **`boss_broodmother`:** позиція задана відстанню `path_s` уздовж прямокутника `arena` із заокругленими кутами. Тіло шар `0`, `ContactHitbox` шар `16`, `BiteHitbox` вмикає шар `16` лише в стані `BITE`; влучання через `ArmorHurtbox` / `AbdomenHurtbox` (шар `4`).
  - **Загадки (`scripts/metro/puzzle/`):** база `MetroInteractable` (`[E]`, підказка, `target_paths`); `metro_fuse_item` + `metro_fuse_box`, `metro_breaker_panel` + `metro_order_hint`, `metro_valve`, `metro_water_chamber`, `metro_live_water`, `metro_bulkhead`, `metro_stuck_wagon`, `metro_solid_prop`. Ціль отримує `activate()` або `open_gate()`.
  - **Групи для павуків:** `crawl_roof` (дах вагона), `crawl_ignore` (підлога кабіни).
  - **Зациклення звуку:** `AudioManager._load_looping_stream()` вмикає `LOOP_FORWARD` для музики, ембієнту й джетпака незалежно від `.import`.
  - Довжини метро: `1792, 1984, 2176, 2368, 2560, 2752, 2944, 3136, 3584, 800`. Кількість розставлених ворогів: `5, 6, 7, 8, 9, 10, 11, 13, 22` + бос.
  - Вагони: `world_metro_car.tscn` (цілий) і `world_metro_train.tscn` (розбитий). Базари — лише `Sprite2D`.
  - Сюжет Сектора 27: `SpiderAmbush` → `level.gd::finish_sector27_by_ambush()` → `_win_level` викликає `GameState.begin_metro_cocoon_story()`. Стадії `metro_story_stage` `1` кокон / `2` поселення / `3` готово зберігаються в сейві; `go_to_level()` відновлює незавершену катсцену. Поселення дає `metro_settlement_hp = 2` і один раз знімає найсильнішу наявну зброю (`metro_help_applied`): Мініган → Festive RPG → Rail Mk.III..I → Bio-Shotgun → UV Carbine Mk.III..II. `UV Carbine Mk.I` завжди лишається. Festive RPG знімається через `festive_rpg_unlocked`, скін Санти лишається на `kolomoychyk_bought`.
  - Аудіо: `bgm_biome3_metro`, `bgm_boss3_broodmother`, `amb_metro`, `spider_web`, `insect_die`, `web_cut`. Магазин: вкладка Біом 3 показує сітку апгрейдів Біому 2 і сектори `21–30`. `kirieshki` лишається на босах `10` і `20`.
- **Повторне введення секретних кодів (`[Implemented]`):** `sguvno`, `mamamimi`, `grid`, `platonluchuyfr` і `kirieshki`/`kirieshka` перемикають свій прапорець. Вимкнений `platonluchuyfr` більше не телепортує з ями (`level.gd` перевіряє `platon_code_active`). Вимкнений `kirieshki` ховає лічильник Ветерана, зірки і кнопку-портал; `kirieshki_stage` і Мініган не скидаються. `ShopScreen._on_secret_portal_pressed()` ігнорує натискання, доки код вимкнений.
- **Код `grid` (`[Implemented]`):** `ShopScreen` → `GameState.redeem_code("grid")` перемикає `grid_overlay_active` (зберігається в сейві). `level.gd`, `secret_new_year.gd` і `endless_arena.gd` викликають `GridOverlay.attach_to(host, bounds)` (`scripts/world/grid_overlay.gd`). Оверлей `Node2D` `GridOverlay`, `z_index = 30`: лінії тайлів `16 px`, major/підписи кожні `64 px` у світових пікселях, origin `(0,0)`, `+X` вправо, `+Y` вниз. Повторне введення `grid` вимикає сітку.
- **Місто й метро-перехід:**
  - `bg_city_mid.png` лишається спільним `640×540` шаром Біому 2; вікна перемальовані як розбиті або забиті дошками.
  - Сектор 15: `LyceumLandmark` у `level_15.tscn`, скрипт `scripts/sector15_lyceum.gd`, спрайт `bg_lyceum_31.png`, підпис через `Loc`. Шар не повторюється і не змінює `tile_map_data`.
  - `level.gd::_on_next_level_requested`: Сектор 20 → `GameState.go_to_metro_transition()`; Сектор 30 → `GameState.go_to_lab_story()`. `go_to_level(21)` також показує цю катсцену (`cutscene_metro_descent.tscn`), доки `metro_comic_seen` хибний. Після Сектора 40 `has_next_level()` повертає `false`.

## 7. Контракти `v1.8`: `FoeBrain`, `PuzzleDirector`, лабораторія `[Implemented]`
- **`scripts/foe_brain.gd` (`FoeBrain`, `RefCounted`):** створює ворог у `_ready()` до `apply_sguvno_if_active()`. `drive(dt, target, travel, speed)` повертає `true`, доки керує тілом (стрибок, драбина, спуск); тоді скрипт ворога робить `return`. Пози: `pose_move/windup/attack/recover/hurt/crouch/air`, `play_death()`. Драбини в групі `ladders`. `PIT_Y = 336`: нижче не приземляються.
- **`scripts/world/puzzle/`:** `PuzzleDirector.install(level)` викликає `level.gd::_ready()`. Дані лише в `puzzle_data.gd`. Ключ `gate` додає замок наявним воротам (`required_unlocks + 1`), `new_gate` створює ворота `riddle_<x>`. Базовий клас `PuzzlePiece`: сигнали `solved`, `failed`, `lifted`.
- **`HeavyCargo`:** використовує `player.carried_cargo`; `player.gd` перевіряє тип для швидкості, стрибка, ривка й джетпака. Доставка (`DELIVERY`) зараховує тільки `active_cargo`.
- **`dark_subroom.gd`:** `resize(center, size)`, `light_up()`, `flicker`.
- **`scripts/lab/`:** `LabGasZone`, `LabDisinfection`, `LabFormula` (Сектори 34–36), `LabCode` (Сектор 37), `LabDoor`.
- Ефекти ворогів додаються поруч із контейнером `Entities/Enemies`, у ньому лежать тільки вороги.

## 8. Анімовані катсцени: `cutscene_stage.gd` `[Implemented]`
- `CutsceneStage` — спільна основа для `cutscene_intro.gd`, `cutscene_city_road.gd`, `cutscene_metro_descent.gd` і `cutscene_lab_arrival.gd`: кадри, титри, затемнення, рух, світло, частинки. Сцена перевизначає `_art_dir()`, `_shots()`, `_leave()` і за потреби `_glow_tex()`.
- Кадри — окремі методи `_shot_*`, їх по черзі викликає `_run()`. `_clear()` зупиняє всі `Tween` кадру й очищує `Stage`.
- Пропуск кадру: `_next = true`; `_wait()`, `_fade_to()` і `_sfx()` це перевіряють, тож звуки пропущеного кадру не грають.
- Усі виходи йдуть через `_finish()`: захист від повторного входу, далі `_leave()` пише прапорець (`intro_seen`, `biome2_comic_seen`, `metro_comic_seen`, `lab_comic_seen`) і відкладено міняє сцену. Імена прапорців не змінено, щоб збереження гравців лишилися чинними.

## 9. Сектори Біому 4 `[Implemented]`
- Сцени `level_31..39.tscn`, `level_40_boss.tscn` містять лише корінь `level.gd`, героя, вихід і HUD. Решту будує `LabSector.install()` (`scripts/lab/lab_sector.gd`) за даними `LabSectorData`: кімнати, стіни, двері, пастки, загадки, вороги, папери, репліки.
- Новий сектор = новий запис у `LabSectorData.SECTORS`, сцена та рядок у `GameState.LEVEL_SCENES`. `LabZones` малює кімнати, світло й підписи ; спільні дрібниці лежать у `LabKit`.
- Вигляд персоналу: `set_meta("skin", ...)` до додавання в дерево, `FoeBrain` бере аркуш за цим ім'ям.
- Ключі даних Секторів 34–36: `suit`, `vines`, `weeds`, `spray`, `gas`, `clean`, `sweep`, `airlocks`, `energy`, `pools`, `claws`, `vats`, `npc`. Класи: `LabVine`, `LabWeeds`, `LabSweep`, `LabAirlocks`, `LabClaw`, `LabPool`, `LabVats`, `LabSeed`.
- Нові вороги `EnemyLabPlant` і `EnemyLabRobot` створюються зі скрипта без сцени: у `CAST` стоїть `script` замість `scene`.
- Сектори 37–40: `LabLadder`, `LabRecords`, `LabBooks`, `LabHoloBridge`, `LabHologram`, `LabAnomaly`, `LabKeypad`, `LabMissile`; вороги успадковують `EnemyLabFoe`. Бій: `LabArena` веде сцену й капсули, `BossCaretaker` лише рухається й атакує.
- `LabPool` щокадру перевіряє дотик і сам переносить героя на берег; сам пам'ятає сухий берег, бо `last_safe_position` героя може вказувати на рухомий ящик.
- `AudioManager.play_music()` за відсутнього треку пише попередження й грає `FALLBACK_TRACK`.
- Лід: `LabIce` змінює `player.ice_overlap_count`.
- Маршрут: Сектор 30 → `cutscene_lab_arrival` (раз) → 31 → … → 40 → `cutscene_finale` (щоразу) → магазин. `CutsceneFinale` перевизначає `_run()`: гілку кадрів обирає `_ending`, а не `_shots()`. Старі збереження з пройденим Сектором 30 відкривають Сектор 31 під час завантаження.
- Вкладки магазину для Біомів 3 і 4 створює `_ensure_late_tab()`.

## 10. Android і сенсорне керування `[Implemented]`
- **Autoload `TouchControls`** (`scripts/touch/touch_controls.gd`, `CanvasLayer 60`). Кнопки надсилають ті самі події клавіш, що й клавіатура (`Input.parse_input_event`), тому сцени мають один шлях вводу. Виняток — приціл: `player.gd` питає `aim_for()` і `fire_held`.
- **Контекст** (`PLAY`, `WALK`, `CUTSCENE`, `NONE`) визначається щокадру. Екран поверх гри без паузи додає себе до групи `touch_modal` і має `is_touch_modal()`. Сцена без `Player` повертає контекст із `touch_context()`.
- Godot робить із дотику клік лівою кнопкою. У грі `TouchControls` гасить цей клік, а `player.gd` не читає мишу, поки `is_playing()`.
- **Нова здібність:** запис в `ELEMENTS`, умова в `is_shown()`, рядок `touch_el_*` у `loc.gd`, іконка `assets/sprites/touch/touch_*.png` (`16×16`).
- **Підказки клавіш:** `Loc._for_touch()` замінює `[E]` на назву кнопки й прибирає решту клавіш. Окремі речення — у `TOUCH_KEYS`.
- **Android:** «Назад» = `Esc` (`go_back()`), у головному меню вихід зі збереженням. Згортання зберігає прогрес і ставить паузу. Режим `auto` іде за пристроєм: справжній дотик показує накладку, ігрова клавіша або клік миші ховає. Рух миші не враховується, бо браузери повідомляють про палець як про рух. Клавіші накладки мають номер пристрою `77`.
- **Експорт:** пресети `Android` і `Android Play`, пакет `com.zhitya.bod`, дозвіл лише `VIBRATE`.

## 11. Реклама: autoload `Ads` `[Implemented: код]`
- `scripts/ads/ads.gd` підключає `addons/AdmobPlugin/Admob.gd` динамічно, лише якщо є синглтон `AdmobPlugin`. Без плагіна `is_ready()` завжди `false`, і гра не показує нічого.
- Порядок: згода (UMP) → `initialize` → завантаження відео → `availability_changed`. `hud.gd` показує кнопку, `reward_earned` викликає `GameState.add_ad_reward()` з негайним збереженням.
- Порожній `REWARDED_AD_UNIT_ID` = тестова реклама Google. Установлення: [ANDROID_RELEASE.md](ANDROID_RELEASE.md), фаза A.

## 12. Контракти від 30.12.2026 `[Implemented]`
- **`StoryBeat`** (`scripts/story_beat.gd`): сюжетний момент у рівні. Зупиняє дерево, має власну камеру, ховає HUD. `first_time()` дає показ один раз за сеанс, `muted` вимикає сцени для тестів. `scripts/level_opening.gd` — поява босів і назви секторів.
- **HUD:** нижні елементи пересувають лише `_apply_touch_layout()` і `set_arena_layout(on)`; смуга голосу питає `voice_bottom()`.
- **`TouchFit.fit(root, height)`** збільшує кнопки для пальця й повертає розмір для миші. Викликати після створення кнопок.
- **Сцени** можуть мати `touch_context()` і `touch_escape_exits()`.
- **Файли:** `user://settings_bod.json` — гучність і мова, `user://touch_controls.json` — сенсорне керування. «Нова гра» їх не стирає.
- **`GameState.story_key(key)`** повертає `<key>_ally`, якщо напарник є і такий ключ існує.
- **Сектор 29:** `scripts/metro/gate_guard.gd`, `GameState.buy_back_metro_weapon()`, поле `metro_weapon_returned`, `Player.reload_campaign_weapons()`.
- **`AudioManager`:** `MUSIC_TRIM_DB` вирівнює гучність; новий трек робити близько `-20 LUFS`. `play_sfx` один раз попереджає про відсутній файл.

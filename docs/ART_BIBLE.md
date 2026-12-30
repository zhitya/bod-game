# Art Bible & Pixel-Art Standards

> **Статус документа:** Living Document (синхронізовано з релізом `v1.9.0`)  
> **Проєкт:** `B.O.D. (Bads Own Dimension)`  
> **Стиль:** Стилізований **dark-arcade (~12+)**, в'юпорт **`640×360`**, тайли **`16×16`**, формат **`32bpp RGBA`**.  
> **Сітка координат (`grid`):** світові лінії кожні `16 px`, підписи світових пікселів кожні `64 px`, origin `(0,0)`, `+X` вправо, `+Y` вниз.

---

## Реєстр усіх ігрових асетів (`assets/sprites/`) `[All 32bpp RGBA]`

| Файл | Розмір | Кадри | Статус | Опис |
|---|---|---:|---|---|
| `player.png` | `96×16` (`16×16`/к) | `6` | `[Implemented]` | Виживальник (`idle, run1-2, jump, fall, hurt`) |
| `jetpack.png` | `32×16` (`16×16`/к) | `2` | `[Implemented M3]` | Джетпак позаду героя (`0=спокій`, `1=полум'я польоту`) |
| `shield_ring.png` | `24×24` | `1` | `[Implemented M3]` | Напівпрозоре бірюзове кільце Енергощита |
| `bullet.png`, `bullet_uv_mk2.png`, `bullet_shotgun.png` | `8×4`, `10×5`, `6×4` | `1` | `[Implemented]` | Снаряди `UV Carbine Mk.I/II/III` та `Bio-Shotgun` |
| `reticle.png`, `coin.png`, `delivery_cure.png` | `9×9`, `32×8`, `48×16` | `1/4/3` | `[Implemented]` | Приціл, Bio-Coin, контейнер ліків |
| `enemy_virus.png`, `enemy_virus2.png`, `enemy_virus2_bullet.png` | `144×24`, `168×24`, `20×6` | `6/6/2` | `[Implemented]` | `Virus 1`, `Virus 2` (біо-лайм), кислотна куля |
| `enemy_proto_rat.png`, `enemy_wulf_infected.png` | `192×24`, `216×24` | `6/6` | `[Implemented]` | Наземні мутовані тварини Біому 1 |
| `boss_inter_virus.png` | `384×96` (`96×96`/к) | `4` | `[Implemented M3]` | Бос 1 **`Inter Virus`** (`0..2` панцир/ядра/щупальця, `3` розрив смерті) |
| `boss1_bullet.png` | `28×8` (`14×8`/к) | `2` | `[Implemented M3]` | Далека атака `Inter Virus` за референсом `temp/boss1-virus bullet.jpg` |
| `boss1_tentacle_slash.png` | `252×64` (`84×64`/к) | `3` | `[Implemented M3]` | Збільшена ближня атака щупальцями за референсом `temp/boss1-tantacle slash.jpg` |
| `ambient_bird.png`, `ambient_spider.png`, `ambient_cocoon.png` | `32×8`, `16×8`, `24×16` | `2/2/2` | `[Implemented]` | Фонова живність Біому 1 без колізій |
| `bg_nature_{sky,far,mid}.png` | `640×360` | `1` | `[Implemented]` | 3 безшовні `Parallax2D` шари Біому 1 (+ 10 профілів `LevelMoodData`) |
| `world/secret_shaft.png` | `80×48` | — | `[Implemented]` | Тло секретної шахти Сектора 9: ґрунтові стіни, обірване коріння |
| `touch/touch_*.png` | `16×16` | — | `[Implemented]` | Іконки сенсорних кнопок |
| `tiles_infected_nature.png`, `prop_*.png` | `64×48`, `16×16`–`32×32` | — | `[Implemented]` | Тайлсет та пропси зараженої природи |
| `enemy_sguvno.png` | `64×32` (`32×32`/к) | `2` | `[Implemented]` | Секретний код `Sguvno` — заміна спрайтів усіх ворогів і боса |
| `player_santa.png` | `96×16` (`16×16`/к) | `6` | `[Implemented]` | Скін Новорічного Санти (після покупки `Коломойчика`) |
| `bullet_xmas_tree.png` | `12×8` | `1` | `[Implemented]` | Снаряд-ялинка для `Новорічного РПГ` |
| `secret_big_tree.png`, `npc_friend.png` | `64×96`, `32×16` | `1/2` | `[Implemented]` | Секретний рівень (`platonluchuyfr`): велика ялинка та піксельний друг |
| `companion_mama.png`, `projectile_slipper.png` | `64×16`, `12×8` | `4/1` | `[Implemented]` | Код `mamamimi`: компаньйон Мама та надпотужний Тапок (`25` dmg / 10с) |
| `festive_hat_small.png`, `prop_mini_xmas_tree.png`, `festive_garland.png` | `12×8`, `24×36`, `128×10` | `1/1/2` | `[Implemented]` | Сезонний Новорічний івент (`10.12–05.01`): шапки, міні-ялинки, миготлива гірлянда |
| `tiles_infected_city.png` | `64×48` (`4×3` × `16×16`) | — | `[Implemented M4.1]` | Тайлсет Біому 2: тріснутий асфальт, решітка зливостоку, бетон, стара цегла/плющ, іржаві балкони та естакади |
| `bg_city_{sky,far,mid}.png` | `640×360` | `1` | `[Implemented M4.1]` | 3 безшовні `Parallax2D` шари Біому 2 (без фіолетового на фоні — цегляні будинки, сітки, стовпи/дроти, тусклі бурштинові ліхтарі) |
| `prop_city_{lamp,trashbin,sign,car,fence}.png` | `32×48`..`48×24` | `2/1/1/1/1` | `[Implemented M4.1]` | Пропси зараженого міста (миготливий ліхтар, контейнер, знак карантину, іржаве авто, сітка) |
| `ambient_crow.png`, `ambient_sewer_rat.png` | `32×8`, `24×8` | `2/2` | `[Implemented M4.1]` | Фонова міська живність без колізій (ворони в небі, нейтрально-сірі щури 8px на тротуарі) |
| `enemy_infected_man1.png` | `120×24` (`20×24`/к) | `6` | `[Implemented M4.1]` | Заражений чоловік 1 (синє худі, рюкзак, фіолетове око/рука, ближній бій голіруч; за `temp/infected man 1.jpeg`) |
| `enemy_infected_man2.png` | `224×28` (`32×28`/к) | `7` | `[Implemented M4.1]` | Заражений чоловік 2 (оливкова куртка, масивна фіолетова рука, бейсбольна бита; за `temp/infected man 2.jpeg`) |
| `enemy_infected_man3.png` | `144×24` (`24×24`/к) | `6` | `[Implemented M4.1]` | Заражений чоловік 3 (тактична куртка, карго, мутована рука, пістолет, фіксована стійка стрільби; за `temp/infected man 3.jpeg`) |
| `enemy_city_bullet.png`, `bullet_rail_mk{1,3}.png` | `20×4`, `14×4`, `16×5` | `2/1/1` | `[Implemented M4.1]` | Трасер пістолета `Man 3` та пробивні заряди `Rail-Pulse Rifle Mk.I–III` |
| `companion_ally.png`, `ally_bullet.png` | `100×20`, `8×4` | `5/1` | `[Implemented M4.2]` | Сюжетний Напарник-виживальник (коричнева шкіряна куртка, борода, пістолет, без фіолетового) та його куля |
| `enemy_infected_soldier.png`, `enemy_ak_bullet.png` | `168×26`, `24×4` | `6/2` | `[Implemented M4.2]` | Заражений військовий із камуфляжем та АК-47 (дерев'яний приклад, фіолетова рука) + оранжево-червоний трасер |
| `enemy_infected_sbu.png`, `enemy_sbu_bullet.png` | `192×26`, `28×4` | `6/2` | `[Implemented M4.2]` | Заражений спецпризначенець СБУ в чорному шоломі з окулярами, антеною, фронтальним балістичним щитом і гвинтівкою |
| `boss_military_apc.png`, `boss2_minigun_bullet.png`, `boss2_grenade.png` | `640×64`, `24×4`, `20×10` | `5/2/2` | `[Implemented M4.2/M5.1]` | Бос 2 — Військова бронемашина (`ARMORED APC`), трасер мінігану та параболічна військова граната з миготливим червоним/бурштиновим діодом |
| `prop_safehouse_door.png`, `bg_safehouse_interior.png` | `48×56`, `640×360` | `1/1` | `[Implemented M4.2]` | Вхід до будинку на Секторі 16 та теплий інтер'єр укриття для катсцени вибору Напарника |
| `tiles_hell.png`, `bg_hell_{sky,far,mid}.png`, `prop_hell_*.png` | `64×48`, `640×360`, `24×16..64` | `—/1/1-2` | `[Implemented M5.2A]` | Міні-біом Пекло: холодний обсидіан/базальт + лавові ями, темно-вугільний паралакс із магмою в нижніх 25%, жаровні, черепи, колони |
| `enemy_imp.png`, `enemy_winged_demon.png`, `boss_hell_lord.png` | `120×22`, `192×30`, `576×96` | `6/6/6` | `[Implemented M5.2A]` | Демони Пекла: малий демон із ножем, сильний крилатий демон та Бос Лорд Ада з вогняним дворучним мечем |
| `hell_fire_orb.png`, `hell_sword_wave.png`, `hell_lava_geyser.png` | `20×10`, `48×36`, `48×64` | `2/2/3` | `[Implemented M5.2A]` | Сірчана вогняна куля, хвиля меча Лорда Ада та телеграфований лавовий гейзер |
| `bg_halloween_room.png`, `prop_minigun_frame.png`, `goblin_thief.png` | `640×360`, `56×36`, `120×24` | `1/1/6` | `[Implemented M5.2B]` | Гелловін-кімната (гарбузи, прожектор), Мініган у золотій рамці та Гоблін-злодій |
| `bg_goblin_lair.png`, `boss_goblin_lord.png`, `bullet_minigun.png` | `640×360`, `384×56`, `14×4` | `1/6/1` | `[Implemented M5.2B]` | Лігво Гобліна зі скарбами, Бос Лорд Великий Гоблін із Мініганом та трасер Мінігана |
| `boss_headless_horseman.png`, `bg_horseman_arena.png`, `horseman_{pumpkin_bomb,hoof_wave}.png` | `576×88`, `640×360`, `24×12`, `40×24` | `6/1/2/2` | `[Implemented v1.5]` | Супербос Вершник без голови (чорний кінь, червоні очі, вогняні копита, гарбуз, шабля), місячна Гелловін-арена, гарбузова бомба й вогняна хвиля копит |
| `temp/*` | `1024×1024` / `1728×2304` `24bpp` | — | `[Reference Only]` | Концепт-референси користувача |
| `assets/sprites/ui_icons/*.png` (13 шт.) | `10×10` `32bpp RGBA` | 1 | `[Web-Safe UI]` | Піксельні UI-іконки (Play, Warn, Save, Star, Snowflake, Pumpkin, Crown, Fire, Lock, Goblin, Check, Santa, Book) замість Unicode-емодзі |
| `assets/sprites/intro/*.png` | кадри `640×360`; `capsule` `150×262`/3, `virus` `120×120`/4, `scientist` `80×110`/7, `soldier` `90×130`/9, `helmet` і `spread` `380×340`/4, `vein` `640×360`/5, `growth_0..3`, `win_0..3` | 1–9 | `[Overhauled Cutscene]` | Вступ: витік у БІО-04, сховище, спуск, укол, порожня зала, нульовий пацієнт, падіння міст, герой над долиною. Герой береться з `metro/cs21/hero.png` |
| `assets/sprites/city_road/*.png` | кадри `640×360`; `husk` `330×200`/3, `trooper` `170×270`/4, `hero_back` `96×112`/5, `fox` `76×64`/3, `vial` `230×300`, `bridge` `700×190` | 1–5 | `[Overhauled Cutscene]` | Дорога до міста перед Сектором 11. Тло з `zones/bg_canyon_*`, `bg_forest_*`, `bg_avenue_*`, `bg_blocks_*` |
| `assets/sprites/hazards/hazard_pit_{acid,rebar}.png` | `48×28` (`16×28`/к) `32bpp RGBA` | `3/3` | `[Implemented v1.6.2]` | Заповнення закритих ям: 3-кадрова кипляча токсична кислота з бульбашками для Біому 1 (`hazard_pit_acid.png`) та 3 варіанти бетонного сміття, цегли й гострої іржавої арматури зі сталевими вістрями для Біому 2 (`hazard_pit_rebar.png`) |
| `assets/sprites/bg_city_{sky,far,mid}.png` | `640×360` / `640×540` `32bpp RGBA` | 1 | `[Overhauled v1.6.1]` | Деталізовані паралакси Запоріжжя з дизерингом Bayer 4×4: смогові хмари, гребля ДніпроГЕС із водозливами й кранами, арковий міст, скелі Хортиці, градирня й димарі Запоріжсталі, високі 4-поверхові сталінки просп. Соборного з арками й балконами, 9-поверхові панельки та руїни в плющі. Середній шар: розбиті вікна з уламками скла і вікна, забиті дошками |
| `bg_lyceum_31.png` | `208×168` `32bpp RGBA` | 1 | `[Sector 15]` | Фасад Запорізького академічного ліцею № 31 лише на Секторі 15; підпис окремим `Label`, не запечений у PNG |
| `assets/sprites/metro/cs21/*.png` | кадри `640×360`; `hero` `96×104`/14, `hero_run` `170×220`/6, `wreck` `330×150`, `flame` `72×96`/4, `escalator` `832×456` (період `192×96`) | 1–14 | `[Overhauled Cutscene]` | Анімована сцена місто → метро. Тло вулиці й станції береться із `zones/bg_front_*` та `metro/bg_metro_station_*`, зграя з `foes/` |
| `assets/sprites/lab_arrival/*.png` | кадри `640×360`; `gallery` `1280×360`, `cocoon` `210×190`/2, `camera` `74×56`/3, `feed` `110×78`/5, `seat` `180×220`/2, `soldier_back` `96×112`/6, `figure` `24×44`/4, `dark_0..5` | 1–5 | `[Overhauled Cutscene]` | Прибуття в лабораторію після Сектора 30. Тло гнізда з `metro/bg_metro_nest_*` |
| `prop_lab_{cabinet,tunnel,door,map}.png`, `bg_lab_arena.png` | `28×36`, `48×56`, `64×72`, `20×16`, `640×360` | 1 | `[Lab prototype]` | Шафа, дезінфекційний тунель, пошкоджені двері, мапа, арена з персоналом і клітками |
| `assets/sprites/bg_nature_{sky,far,mid}.png` | `640×360` / `640×540` `32bpp RGBA` | 1 | `[Overhauled v1.6.1]` | Деталізовані лісові паралакси: нічне небо з кратерним місяцем і туманом, багатопланові хребти ялин із карантинною вежею, покручені стовбури з кореневищами, фактурною корою, органічним мохом, грибами-трутовиками й багатошаровим листям крон |
| `assets/sprites/{hazards,world,props,ambient}/*` | `8×10`..`96×44` `32bpp RGBA` | 1–4 | `[M6.2–v1.6.1]` | Органічна 3-сегментна шипаста ліана (`hazard_thorny_vine.png` `48×16` + цибулина `16×16`), іскристий високовольтний дріт (`hazard_live_wire.png` `48×16`), приземлені ніші з очима (`ambient_hollow.png` `64×20`, нора / цегляна решітка), приземлені скелети/рештки (`prop_city_window_skel.png` `64×28`, `prop_skull_mutated.png` `24×18`, `prop_ribcage.png` `32×20`), тактичні бонуси темних зон (`pickup_dark_bonus.png` `48×16`: Серце, Броня, Схованка), трамвай Tatra T3, драбини, ворота, краплі, рудий кіт |
| `assets/sprites/endless/*` & `ui_icons/icon_{infinity,trophy,leaf,flask,skull,gear,dice}.png` | `10×10`..`640×360` `32bpp RGBA` | 1–4 | `[v1.6 Endless]` | 7 нових UI-іконок, 4 фони й 3 тайлсети (Джунглі/Лабораторія/Данжеон/Завод), 3 вороги (`Hell Hound`, `Lab Drone`, `Skeleton`), 2 нові боси (`Patient Zero`, `Bone Warden`) та `Bio-Medkit` |
| `tiles_metro.png`, `bg_metro_{sky,far,mid}.png` | `64×48`, `640×360` / `640×540` | 1 | `[Legacy, unused since 2026-12-25]` | Тайлсет тунелю (підлога/стіна-стеля/one-way) і 3 паралакс-шари низької насиченості |
| `metro/bg_metro_station_{sky,far,mid}.png` | `640×360` / `640×540` / `640×540` | 1 | `[Biome 3 Station, Sector 21]` | Безшовні шари станції: склепіння в серпанку → дальня платформа з мертвим потягом → мармурові пілони з арками (крок `160 px`), лампи з дизерним світлом (альфа `24/32/44`), мапа, плакат, годинник |
| `metro/bg_metro_tunnel_wall.png`, `metro/prop_metro_portal.png` | `192×192`, `24×192` | 1 | `[Biome 3 Station, Sector 21]` | Непрозора стіна низького тунелю у світових координатах (`World/TunnelBack`, `z = -2`, повтор по X) і портал зі смугами |
| `tiles_metro_station.png` | `64×48` | — | `[Biome 3 Station, Sector 21]` | Атлас `4×3`: граніт із жовтою смугою (`2:0`/`3:0` — краї ями), труби під стелею (`0:1`, `3:1` з хомутом), чверть-панель `1:1` (через `flip` дає кесон `32×32`), цегла `2:1`, one-way ряд `y=2` |
| `metro/bg_metro_flood_{sky,far,mid}.png`, `tiles_metro_flood.png` | `640×360` / `640×540`, `64×48` | 1 | `[Biome 3 Flooded, 24–26]` | Кільця тунелю в серпанку → вода, семафори й затоплена дрезина → бетонні опори з лінією води й тьмяним мохом. Холодне аварійне світло |
| `metro/bg_metro_nest_{sky,far,mid}.png`, `metro/bg_metro_nest_arena_mid.png`, `tiles_metro_nest.png` | `640×360` / `640×540`, `64×48` | 1 | `[Biome 3 Nest, 27–30]` | Станція в іржаво-червоному тоні: павутиння, кокони, кладки яєць без неонового фіолетового. `nest_arena` має нижчі арки під стелю `128 px` Сектора 30 |
| `metro/bg_metro_nest_wall.png`, `metro/prop_metro_portal_nest.png` | `192×192`, `24×192` | 1 | `[Biome 3 Nest, 27–29]` | Стіна низького тунелю й портал для гнізда |
| `metro/enemy_metro_{roach,beetle,fly,wasp,moth,lurker,spitter}.png` | `26×16`, `30×20`, `24×20`, `26×24`, `28×24`, `30×29`, `26×22`/к | 6 | `[Overhauled v1.8]` | Комахи, тунельний мутант і стіновий плювак, обличчям праворуч; фізичні форми не змінювались |
| `spitter_glob.png` (плювак, мутант і павучок описані окремо) | `10×6` | /1 | `[Biome 3 Metro]` | Тунельний мутант, стіновий плювак, малий павук без броні, вологий плювок |
| `prop_metro_{generator,ambush_hole,flood}.png`, `prop_web_{anchor,curtain}.png` | `48×28`, `32×14`, `64×18`, `16×16`, `20×96` | 2/1/1/1/1 | `[Biome 3 Metro]` | Генератор (вимк/увімк), нора засідки, вода затоплення, якір сіті, завіса виходу |
| `boss_broodmother.png`, `spider_web_shot.png`, `hazard_web_sheet.png`, `hazard_pit_dump.png` | `3870×115` (`215×115`/к), `32×8`, `48×32`, `48×28` | 18/2/1/3 | `[Biome 3 Metro]` | Бос Матка, шовковий снаряд, статична сіть, яма звалища |
| `metro/enemy_metro_spider.png`, `metro/enemy_metro_spiderling.png` | `1152×34`, `702×20` | 18 | `[Overhauled 2026-12-25]` | За референсом `temp/extra spider.jpg`. Кадри спільні з Маткою: `0–7` хода, `8–9` замах, `10` плювок, `11–13` укус, `14` біль, `15–17` смерть |
| `metro/cs27/*`, `metro/settlement/*` | до `1536×496` | 1–5 | `[Sector 27 finale]` | Кадри катсцени; зала поселення, 10 мешканців (`22×28`/к, 4 кадри), 5 кіосків, баки, гідропоніка, акумулятори, велогенератор, вентилятор, шлюз |
| `metro/world_wagon_{big,cut}.png`, `metro/prop_{fuse,fuse_box,breaker,valve,float_trolley,order_hint,water_surface,metro_rubble,hanging_beam,hanging_beam_end}.png` | `176×62` та менші | 1–6 | `[Biome 3 puzzles]` | Застряглі вагони (зовні / розріз) і прилади загадок |
| `shop/*.png` | `92×50` | 1 | `[Shop cards]` | 13 ілюстрацій апгрейдів для `ShopCard` |
| `world_metro_{car,train}.png`, `prop_{bazaar_stall,dump_pile,tunnel_lamp,hero_cocoon}.png` | `128×48`, `48×36`..`32×40` | 1 | `[Biome 3 Metro]` | Цілий вагон, розбитий потяг, декоративний базар, купа сміття, ліхтар, кокон героя |
| `bg_metro_cocoon.png`, `bg_settlement_{clinic,bunk,mess,workshop}.png` | `640×360` | 1 | `[Biome 3 Metro]` | Фон катсцени кокона і 4 кімнати поселення вцілілих |
| `foes/{virus,virus2,proto_rat,wulf_infected,infected_man1..3,infected_soldier,infected_sbu}_{0,1,2}.png` | `30×30`…`48×32`/к | 18 | `[Overhauled v1.8]` | По 3 зовнішності. Кадри: рух 0–5, замах 6–7, атака 8–10, відновлення 11, біль 12, смерть 13–15, присід 16, політ 17. Старі `enemy_*.png` лишились як текстура сцени й розмітка редактора |
| `foes/foe_fx.png` | `24×24`/к | 13 | `[v1.8]` | Знак оклику, пил, кігті, хвиля удару |
| `zones/bg_{forest,swamp,canyon}_{sky,far,mid}.png` | `640×360` / `640×540` | 1 | `[v1.8]` | Біом 1: Сектори 1–3, 4–6, 7–10 |
| `zones/bg_{blocks,avenue,front}_{sky,far,mid}.png` | `640×360` / `640×540` | 1 | `[v1.8]` | Біом 2: Сектори 11–13, 14–16, 17–20. `bg_nature_*`/`bg_city_*` лишились у меню й тестовій арені |
| `puzzle/*.png`, `player_hazmat.png` | `14×16`…`640×264` | 1–9 | `[v1.8]` | Реквізит загадок і лабораторії; герой у захисному костюмі |
| `lab/{wall,floor}_{corridor,wetlab,tech,greenhouse,lock,modern}.png` | `250…710×264`, `×60` | 1 | `[v1.8 Lab]` | Кімнати лабораторії в натуральну ширину. Світлі кімнати приглушені до `~0.74`, щоб герой і кулі читалися |
| `lab/caretaker_bot.png` | `26×18`/к | 4 | `[v1.8 Lab]` | Робот-доглядач |
| `assets/sprites/lab/wall_{reception,ward,xray,morgue,cryo,specimens,boiler,pumps,vents,control}.png`, `floor_*` | висота `264` / `60`, ширина кімнати | 1 | `[Biome 4, 31-33]` | Кожна кімната намальована цілком. Приглушені фіолетові прожилки на стінах позначають вакцинованих; яскравий фіолетовий лишається ворогам |
| `assets/sprites/foes/lab_{orderly,porter,specimen,worker,drone}_0..2.png` | сітка `foes`, 18 кадрів | 18 | `[Biome 4, 31-33]` | Бліда шкіра, фіолетові вени й очі; дрон — жовтий, сірий або червоний корпус |
| `assets/sprites/lab/prop_{emitter,drawer,capsule,nozzle,gauge,intercom,clipboard}.png`, `head_caretaker.png`, `block_*.png`, `ledge.png`, `ice.png` | див. файли | 1–6 | `[Biome 4, 31-33]` | Пастки, папери, Головний Доглядач `26×34`/6, плитки блоків `32×32` |
| `assets/sprites/lab/wall_{potting,tropics,desert,fungus,uvhall,scan,guard,arms,clones,gene}.png`, `floor_*` | висота `264` / `60`, ширина кімнати | 1 | `[Biome 4, 34-36]` | Теплиці теплі й зелені, далі холодні чисті панелі; фіолетовий лишається за вакцинованими |
| `assets/sprites/foes/lab_{clone,clone_guard}_0..2.png` | сітка `foes`, 18 кадрів | 18 | `[Biome 4, 34-36]` | Однакові обличчя, фіолетові вени |
| `assets/sprites/lab/foe_{snapper,mortar,robot}.png` | `60×56`, `48×52`, `64×50`/к | 11 | `[Biome 4, 34-36]` | Кадр підготовки виразно відрізняється від спокою |
| `assets/sprites/lab/prop_{vine,weed,niche,claw,crate,vat,growlamp}.png`, `gardener.png`, `seed_shot.png` | див. файли | 1–4 | `[Biome 4, 34-36]` | Завіса, перекотиполе, ніша, маніпулятор, чан, садівниця |
| `assets/sprites/lab/wall_{readroom,stacks,archive,vault,holohall,bridges,mirrors,orbit,flat,dining,classroom,hallway,heart}.png`, `floor_*` | висота `264` / `60` | 1 | `[Biome 4, 37-40]` | Дерево й лампи, далі темне скло атріуму, домашні кімнати, ядро |
| `assets/sprites/lab/boss_{caretaker,mutant}.png` | `64×60`, `112×92`/к | 14, 13 | `[Biome 4, 40]` | Людина в халаті й звір у подертому халаті; ті самі фіолетові очі |
| `assets/sprites/lab/foe_{archivist,bot}.png`, `teacher.png`, `prop_{home,projector,holobridge,book,syringe,shock}.png` | див. файли | 1–12 | `[Biome 4, 37-40]` | `prop_home`: 6 речей по 2 стани |
| `assets/sprites/hazards/{hazard_thorn_lasher,world_hover_platform,hazard_spout,hazard_outfall,hazard_flow}.png` | `168×76`, `72×26`, `36×96`, `44×44`, `14×24`/к | 1–8 | `[Biomes 1-3]` | Нові перешкоди від 26.12.2026 |
| `assets/sprites/finale/*.png` | кадри `640×360`, люди `56×96`/к | 1–10 | `[Finale]` | Холодна лабораторія проти теплого світанку; фіолетові очі лише у вакцинованих |

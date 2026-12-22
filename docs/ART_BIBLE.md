# Art Bible & Pixel-Art Standards

> **Статус документа:** Living Document (синхронізовано з Milestone 4.2)  
> **Проєкт:** `B.O.D. (Bads Own Dimension)`  
> **Стиль:** Стилізований **dark-arcade (~12+)**, в'юпорт **`640×360`**, тайли **`16×16`**, формат **`32bpp RGBA`**.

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
| `assets/sprites/intro_comic/panel_1..7.png` | `280×110` `32bpp RGBA` | 1 | `[Cutscene]` | 7-кадровий комікс-інтро (витік 50 років тому → бункер → спецпризначенці → укол голкою → порожня лабораторія → Нульовий пацієнт → Герой) |
| `assets/sprites/biome2_comic/panel_1..4.png` | `280×110` `32bpp RGBA` | 1 | `[Cutscene]` | 4-кадровий перехід у Біом 2 (прощання з дикими землями → місто на обрії → нові загрози → ампула й двері лабораторії) |
| `assets/sprites/bg_city_{far,mid}.png` | `640×540` `32bpp RGBA` | 1 | `[Biome 2: Zaporizhzhia]` | Високі паралакси Запоріжжя: ДніпроГЕС, Преображенський/Арковий мости, Хортиця, труби Запоріжсталі, сталінки просп. Соборного з арками, 9-поверхові панельки |
| `assets/sprites/bg_nature_{far,mid}.png` | `640×540` `32bpp RGBA` | 1 | `[Biome 1 Tall]` | Високі 4-поверхові лісові паралакси з мохом, грибами на стовбурах, дуплами й очима в темряві |
| `assets/sprites/{hazards,world,props,ambient}/*` | `8×10`..`96×44` `32bpp RGBA` | 1–4 | `[M6.2–M6.3]` | Лішай, хижий довголист, шипаста ліана, слиз, краплі, 4 типи драбин, ворота/важелі/замки, чекпоінт, трамвай Tatra T3, звалище ЗАЗ/Жигулі, скелет у вікні, зупинка, квіти/мох/гриби, рудий імунний кіт |
| `assets/sprites/endless/*` & `ui_icons/icon_{infinity,trophy,leaf,flask,skull,gear,dice}.png` | `10×10`..`640×360` `32bpp RGBA` | 1–4 | `[v1.6 Endless]` | 7 нових UI-іконок, 4 фони й 3 тайлсети (Джунглі/Лабораторія/Данжеон/Завод), 3 вороги (`Hell Hound`, `Lab Drone`, `Skeleton`), 2 нові боси (`Patient Zero`, `Bone Warden`) та `Bio-Medkit` |

# Handover

**Updated:** 28 Dec 2026: **0.25.3 released** (`main` @ `911b516`), with all that was on `dev`; Mario chose the number. Before it, on 27 Dec, second round: **the Magitechian as the ultimate class** (DEC-075): 211 upgrades, 199 synergies, three upgrades from each class, 18 found by winning, and no more upgrades that weaken. The maps' cards say only how the map works, last 9 s and close at a tap; the difficulty buttons say no more than their names. On `dev`. Before it, the same day: **harder nights** (DEC-071 to DEC-074): enemies come for you on every map, the crowd climbs evenly, nowhere is out of reach, a card for each map, the difficulty on the map screen, a slow dawn and an ending sound for each map. On `dev`. Before it, 26 Dec, fourth round: Mario played Tornada and found it plain, its beasts ridiculous. **City and beasts are made again** (DEC-070, `docs/TORNADA.md`): trees everywhere and the Mother Fig, a canal one can walk out of, nothing on the rails, eleven sculpted beasts that hunt in packs, fewer soldiers of ours. On `dev`; 0.25.2 is what is released.

## State
- `main`: see `docs/PROJECT_STATE.md`, "Production".
- **The crash at the eighth minute is gone, confirmed by Mario on his phone** (LL-110: 3D MSAA on Android with Godot 4.7). MSAA stays off there on 4.8 until a phone has tried it (DEC-049).
- **Gelmar and Alhora are whole and playable.** Mario has looked at Gelmar once; his list of 23 Dec is done, and nothing of it seen on a phone yet. Tests, LAN tests, simulated players, three bots through each to its end, and software renders only. Nothing of them is measured on a phone.
- Balance: `docs/GELMAR.md` and `docs/ALHORA.md`, "Balance". Three bots hold Gelmar, and beat the Queen at 13:30.
- **Valencian** is the default. `tools/lang.py` keeps the book whole and CI checks it.
- **Rodamón and Endins are whole and playable**, seen only in tests, bots' matches and software renders.
- Latest decision DEC-075. Latest lesson LL-177.

## Immediate next task
0. **Mario plays the Magitechian again**: does every weapon and form feel worth choosing, do more shots feel like more, are the new upgrades fun and readable on a phone, is he now too strong or too weak (`tests/dps.tscn`; `HARD_PAST`, `FAST_PAST`, `BOSS_LESS`)? Is a hidden upgrade found often enough (`Magitech.FIND`), and should any class find them, as now, or only the Magitechian? Nobody has played any of the 73.
0. **Mario plays any map on Normal and on Hard**: is it hard enough, or too much (`START`, `EACH_MORE`, `PATIENCE`, `DRIFTS` in `night_pressure.gd`; `Game.max_live_zombies`)? Does the phone keep up with 32 alive on Hard, and 42 with four? Are the cards clear and long enough (`MapBrief.TIME`)? Is sliding off a roof fair? Nobody has heard the ending sounds: they were only measured.
0. **Mario plays Tornada again** on a development build: do the beasts frighten now, are they too many or too hard (numbers: `FERRALS`, `MARCH_*` in `tornada_war.gd`; health in `ZombieDefs`; `_my_turn` in `ferral_mind.gd`), is the city like no other, does the phone keep up with trees and a full pack? And as before: is the way home worth its 31 seconds, does he see where they march and get there in time, is the train clear, how long is a battle and is the Marshal too long with four (bots only so far)? Its frame rate aboard the ship and in the squares, and its first loading. Everyone needs the same build (`Net.PROTOCOL` 112). Not to be released until he says so.
0. **He looks at the castle at dawn in the Village again** (0.25.2): it was wrong twice.
0. **He looks at the new pictures, the game room, the Armory and the dawn on his phone:** do the four figures in the room run smoothly, does the haze on the castle look right, is the Magitechian about right now (`Magitech.FRAMES`, `BOSS_LESS`, `MINIBOSS_LESS`)?
0. **Mario plays the Puppeteer** (Play Together, host, Game: The Puppeteer, with friends or three bots) on a development build: is flying easy with a thumb (Fly, then JUMP in the air), are the five buttons too many, is eight minutes long, who wins? Its frame rate and its first loading on a phone. Numbers to turn: `docs/TITELLA.md`, "Balance". Everyone needs the same build (`Net.PROTOCOL` 109 in 0.25.2, 112 on `dev`).
0. **Mario tries 0.25.2 on an iPhone:** walk and attack for several seconds, aim while attacking, lift.
0. **Mario plays Endins again:** is he held anywhere (his places: walls, the foot and head of a stair)? Does what is said of the hour agree with what he sees, also as the line passes over him? Do statues last as he wanted (`EndinsMind.STONE_TAKES`, 0.7)? Does it run smoothly in the Sunflowers, where most is drawn, and how long does it take to load the first time after an update? Numbers to turn: `HOSTS` in `endins_war.gd`, `InnerSun.ROUND`, and `ALONE_*` in `astra_war.gd` (Astravale's too).
0. **Mario plays the Magitechian again** (he found DEC-062 too much; DEC-064 lowers what an attack draws by a third): does the Mist last as it should (`Magitech.DRY`, `mist` in `FRAMES`), and is he strong enough? Then **the big shots and the eighteen forms** (DEC-065): are they fun, does he find the second button, is a big shot worth its 40 Mist (`GREAT_COST`, `GREAT_CD`), does a form hide too much of the view? Two more ideas wait for his word: a way of moving for each family, and wagers. And any class on Normal: is the night full enough now, or too full (`Director.THIN`, `GAP`)?
0. **Mario plays Rodamón** on the development build: does the road go past smoothly, do the two beasts and the crowd at the end slow the phone, is it clear that legs, gong and fodder are what to look after, and does a fork feel like a choice?
1. **Mario looks at the last two rounds on his phone:**
   - *Buttons:* a skill he cannot use is dark and says what it lacks; one that waits is dark and counts. Is any dark when it should not be?
   - *Effects bar:* no "1" that stands still; what a place gives stands on a ring of light with "Here".
   - *Look:* the round medals of the professions, the old weapons forged again, the horse, the three charts, the marks of places on every map.
   - *Classes:* the Cartographer, the Ascendant, the Iron Mountain and the Trapper changed most (`docs/BALANCE_REVIEW.md`, last section). Measured with bots only.
   - *Speed:* loading, and whether Selvaria and Campanara still slow down where the fight is thick; walls (is the grain too strong? `GRAIN_DEPTH` in `still.gdshaderinc`); Campanara's solid ramparts; plants at a distance. The fifteen class upgrades have been played by nobody.
1. **He plays both maps** on the development build and says how they look, run and feel: on Gelmar the riders, the ships and whether anything still flickers behind the guns; on any map the scorched ground after a blast (decals, new in 4.8 on phones: a hitch at the first one, or a slower picture, means `GroundMarks` goes off on Medium); then the turn of Alhora's clock (a hitch?), the living city's frame rate, the ice breaking on Gelmar and its third and fourth armies.
2. He judges Times of Conquest as a whole, now released.
3. Open ideas in graphics, if he asks: 120 pictures a second as an option; 3D MSAA on Android. **Redrawing the zombies is off the list for good** (he said no three times on 24 Dec), and so are the five gameplay ideas he was given that day.
4. Then, if he wants it, 3D MSAA on Android tried again on 4.8, on his phone, before it is switched on for anyone.

## Files to read first for Tornada
`docs/TORNADA.md`; `scripts/tornada_war.gd`, `tornada_land.gd`, `tornada_faces.gd`, `ferral_mind.gd`, `beast_rig.gd`, `beast_moves.gd`; `tools/beasts/`; `tests/tornada_checks.gd`. A thing put on a district belongs to its houses (both faces) or to one face (`MapTornada._ours`, `_theirs`).

## Files to read first for Titella
`docs/TITELLA.md` ("Where things are"). After moving anything, `tools/bake_light.py titella`. To see bots play one whole: host with three bots and set `PuppetNight._wanted` to whoever is to be it.

## Files to read first for Endins
`docs/ENDINS.md` ("Where things are"); `scripts/endins_war.gd`, `endins_plan.gd`, `endins_land.gd`, `inner_sun.gd`; `scripts/astra_war.gd`, which it extends; `tests/endins_checks.gd`. What serves both conquests is in `ConquestLand`: change it there and run `ONLY=lands` and LAN `astravale` and `endins`. After moving anything, `tools/bake_light.py endins`.

## Files to read first for Rodamón
`docs/RODAMON.md` ("Where things are"); `scripts/rodamon_walk.gd`, `rodamon_land.gd`; `tests/rodamon_checks.gd`; `tests/arrive.gd` (LL-138). In a probe, set `walk.road.gone` and `walk.road.picks` to begin at any stretch.

## Files to read first for Gelmar and Alhora
`docs/GELMAR.md`, `docs/ALHORA.md` ("Where things are"); `scripts/land_rule.gd`; `tests/two_lands_checks.gd` (`ONLY=lands` runs only it in `tests/dev_features.tscn`); `MAP=alhora ... tests/bot_watch.tscn -- coop 3 900` to see bots play one whole; `tests/sim.tscn -- map=gelmar mode=fort class=...`.

## Files to read first for Astravale work
`docs/ASTRAVALE.md`; `scripts/astra_land.gd` (the layout), `astra_war.gd`, `astra_mind.gd`, `map/map_astra.gd`, `light_bridge.gd`, `title_fleet.gd`. After moving anything, `tools/bake_light.py astravale`.

## Files to read first for Campanara work
`docs/CAMPANARA.md`; `scripts/campana_war.gd`, `airship.gd`, `far_battle.gd`, `campana_mind.gd`, `campana_gear.gd`, `campana_models.gd`; `scripts/map/campana_builder.gd`, `campana_city.gd`, `map_campana.gd`; `tools/make_campanara_map.py`, `tools/make_campanara_audio.py`; tests `tests/dev_features.gd` `_campanara`, `_campanara_mountain`, `_campanara_lift`, `_campanara_third_look`, `_campanara_fourth_look`, `_campanara_fifth_look`, `_campanara_polish`, `tests/net_test.gd` mode `campanara`; `scripts/navy_look.gd`, `class_gear.gd`.

## Files to read first for Selvaria work
`docs/SELVARIA.md`; `tools/make_selvaria_map.py` (the map is generated: never edit `maps/selvaria.tscn`); `scripts/selva_hunt.gd`, `selva_mind.gd`, `selva_wild_mind.gd`, `selva_hall.gd`, `selva_gear.gd`; `scripts/map_panel.gd` and `scripts/hud.gd` for the map, minimap and touch buttons.

## Warnings
- **The sculpted beasts:** `tools/sculpt_beasts.py` needs numpy, scikit-image and fast-simplification; after a change run `tools/beast_icons.py` too. A state a mind gives must be in `Net.ANIMS` and have its move in `BeastMoves`, or the body stands still (LL-167).
- **Titella's land has a height every 2 m:** a floor laid over it (`MapTitella._floor`) begins and ends on even numbers, or the ground comes through it at a fold.
- What the Puppeteer asks of the host goes through `Puppeteer._ask`: `LandRule.ask` speaks as this phone's player, and the Puppeteer may be a bot.
- What a body puts on after it is carved must not be among its first pieces (`PuppetModels.dress`): `RigFuse` keeps those.
- **Endins's land:** a new surface goes into `EndinsLand.tier` and `tier_height`, both; `tier_height` is also asked a little outside its surface (the corner of a square). A stair is level at both ends (`LANDING`). Then `tests/endins_walk.tscn`, `crawl`, `arrive`, `bake_light`. Wheels and what else turns go to `EndinsLife`, plain in grain (`LowPoly.new()`): a grain laid by the world swims over what moves.
- The number 0.24.0 is never used again: its Git tag, of 1 Dec, points at an old commit.
- A solid put on a map with `collider_turned` or `add_collider_xf` is unknown to the grid of ways: shut its cells, then run `tests/arrive.tscn` (LL-138).
- Two matches on one machine share the LAN port: a bots' night beside `gameplay --group recent` fails it, unless one runs under `unshare -rn` (bring `lo` up inside).
- After changing a map or its land, rebake its light (`tools/bake_light.py`), or `_graphics_round` fails and shadows stand where nothing does.
- A piece of a map that a script will move, hide or recolour must be held in a script variable or given a name, or `StaticBatch` merges it (LL-079). A piece of a creature handled by itself must stay out of `RigFuse`.
- Never write `volume_db` on a sound that is playing (LL-105): `Sfx.level(channel, db)`.
- The title is Astravale in `Mode.MENU`: what `World` builds only for a match must not be asked for there.
- A new number in a Magitechian text goes in its `v`, and the code reads it from there: never write it twice.
- `Player.rig` is null for every other class; `chosen` keeps its upgrades by order, so points and the Sandbox count as for a tree.
- Campanara's tuning (warband sizes, `RETAKE_EVERY`, `SILENT_MIGHT`, the elites) is untested against real players; bots do not climb, hold ropes or ring.
- Campanara is verified only by tests, probes and software renders. Frame rate with the mountain's ramparts (lofted shells in 40 m chunks), some 53 houses, seven ships, the far battle and the Armada is unmeasured on a phone. The temple's rock over its hall is solid: the land's height there reads 9 m though you walk at 50 (enemies route round it).
- Campanara's sounds must never take an existing name: `make_campanara_audio.py` once overwrote `shell_burst.ogg` (LL-047); its shell is `campana_shell`.
- Everything in 0.23.4 since 0.23.3 is verified only by tests and software renders, not on a phone.
- Bots now take ring attacks on every map (LL-042); they may fall more in god fights.
- Static bodies join the scene after a map is built (LL-048). Anything that looks for walls during the build would break.
- A map painting runs on a worker thread; its owner must wait for it when leaving the tree (LL-055).
- Never add Selvaria to `Game.VERSUS_MAPS` (DEC-022). `Net.SOUNDS`, `Sfx.NAMES` and `Net.ANIMS` are append-only (`Net.ANIMS` has 61 of 63: two places left; a pose it does not know never reaches the other phones).
- Not run here on 23 Dec: LAN modes other than coop, fort, gelmar, alhora, astravale, campanara, magitechian, bots, thalys and selvaria (CI runs them).
- `maps/campanara.tscn` holds 54 `fills` (raised points of land) that `tools/make_campanara_map.py` carries over but does not make.
- A list longer than what fits is likelier in Valencian: look at a new screen in both languages.

## Open problems
- Network mode `bots`, "a defeated bot falls on this phone", failed once in CI (`8bc753e`) and then passed there and five times here: the bot's class is drawn at random, and some can live through one blow (a dodge, a Tinkerer's Guardian Disc or Phoenix Cell). Give that bot a fixed class if it comes back.
- `creatures` `_shapeshifter` ("as the Beast it moves at its own pace") failed once in four local runs: a timing check, sensitive to load.
- In a headless night with an idle player (no bell rung by hand) the Armada was gone by 7:00 and every bell silent to dawn: expected without players, worth watching on Hard with few of them.
- `dev_features` `_selva_kept` ("builds in well under half the time") failed once in three local runs (2.9 s against 4.1 s): a timing check, sensitive to load.
- Network mode `selvaria`, "both phones see the Bloodtick", failed once in CI (`327c32e`): the test now waits for a late guest.
- LL-015 rework shrine-walk flake (cured 25 Dec in 20 loaded runs; its cause partly inferred); intermittent network checks; Epic shutdown memory corruption at exit; host sleep stops the match. See `docs/PROJECT_STATE.md` "Known bugs".
- Still unchecked on phones from before Selvaria: pickup text and colours, class-aware arrow loot, the Gunner's Breach Round, the Thief Imp's choices.

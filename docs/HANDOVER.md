# Handover

**Updated:** 23 Dec 2026: on `dev`, Mario's third round of that day, **Times of Conquest** (DEC-044 to DEC-048): the title over Astravale with its fleet, icon, splash and theme; Conquest winnable alone; the Magitechian with only its own weapon; the Navy's soldiers, ships and standard; a Map Upgrade for each island; and what could be done about the crash at the eighth minute (LL-105 to LL-107). `main` is 0.23.5.

## State
- `main` is **0.23.5** (`45cc05d`), Release complete. Nothing on `dev` since then is released.
- **The crash (critical, not closed).** Mario's phone closes the game about eight minutes into a match: Dormant Court, Village, Fort, as the Magitechian. A crash of the same kind was caught once here in the engine's sound thread, and what set it off is gone, but it is not proved to be his. `CrashReport` now reads on the next start why Android closed the game, **for runs of older builds too**, and the title offers to copy it.
- **Everything of 23 Dec is verified by tests, simulated players and software renders only, not on a phone.** `CrashReport` above all: its Android half has never run.
- **Alone on Astravale**, simulated players now win or stand before the Astrarch (`docs/ASTRAVALE.md`). The Magitechian wins in under ten minutes: it may be too strong.
- **Valencian** is the default. `tools/lang.py` keeps the book whole and CI checks it.
- Latest decision DEC-048. Latest lesson LL-107.

## Immediate next task
1. **Mario opens the new `dev` build and copies the crash report the title offers** (also: tap the version five times, "Copy crash report"). A native crash there names `libgodot_android.so` and addresses: find them with Godot's `Godot_native_debug_symbols.4.7.2.stable.template_release.android.zip` and `llvm-addr2line`. If it says low memory, not responding or a signal, the log of the last minutes under it says more.
2. If he plays past eight minutes without a crash on two maps, LL-105 was it: say so there and close it.
3. He judges Times of Conquest: the title, the soldiers, the standard, Conquest alone, the four upgrades and their price.
4. He gives the release its number.

## Files to read first for Astravale work
`docs/ASTRAVALE.md`; `scripts/astra_land.gd` (the layout), `astra_war.gd`, `astra_mind.gd`, `map/map_astra.gd`, `light_bridge.gd`, `title_fleet.gd`. After moving anything, `tools/bake_light.py astravale`.

## Files to read first for Campanara work
`docs/CAMPANARA.md`; `scripts/campana_war.gd`, `airship.gd`, `far_battle.gd`, `campana_mind.gd`, `campana_gear.gd`, `campana_models.gd`; `scripts/map/campana_builder.gd`, `campana_city.gd`, `map_campana.gd`; `tools/make_campanara_map.py`, `tools/make_campanara_audio.py`; tests `tests/dev_features.gd` `_campanara`, `_campanara_mountain`, `_campanara_lift`, `_campanara_third_look`, `_campanara_fourth_look`, `_campanara_fifth_look`, `_campanara_polish`, `tests/net_test.gd` mode `campanara`; `scripts/navy_look.gd`, `class_gear.gd`.

## Files to read first for Selvaria work
`docs/SELVARIA.md`; `tools/make_selvaria_map.py` (the map is generated: never edit `maps/selvaria.tscn`); `scripts/selva_hunt.gd`, `selva_mind.gd`, `selva_wild_mind.gd`, `selva_hall.gd`, `selva_gear.gd`; `scripts/map_panel.gd` and `scripts/hud.gd` for the map, minimap and touch buttons.

## Warnings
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
- Never add Selvaria to `Game.VERSUS_MAPS` (DEC-022). `Net.SOUNDS`, `Sfx.NAMES` and `Net.ANIMS` are append-only (`Net.ANIMS` has 59 of 63).
- Not run here on 23 Dec: LAN modes other than coop, astravale, campanara, magitechian and selvaria (CI runs them).
- `maps/campanara.tscn` holds 54 `fills` (raised points of land) that `tools/make_campanara_map.py` carries over but does not make.
- A list longer than what fits is likelier in Valencian: look at a new screen in both languages.

## Open problems
- Network mode `bots`, "a defeated bot falls on this phone", failed once in CI (`8bc753e`) and then passed there and five times here: the bot's class is drawn at random, and some can live through one blow (a dodge, a Tinkerer's Guardian Disc or Phoenix Cell). Give that bot a fixed class if it comes back.
- `creatures` `_shapeshifter` ("as the Beast it moves at its own pace") failed once in four local runs: a timing check, sensitive to load.
- In a headless night with an idle player (no bell rung by hand) the Armada was gone by 7:00 and every bell silent to dawn: expected without players, worth watching on Hard with few of them.
- `dev_features` `_selva_kept` ("builds in well under half the time") failed once in three local runs (2.9 s against 4.1 s): a timing check, sensitive to load.
- Network mode `selvaria`, "both phones see the Bloodtick", failed once in CI (`327c32e`): the test now waits for a late guest.
- LL-015 rework shrine-walk flake (unresolved); intermittent network checks; Epic shutdown memory corruption at exit; host sleep stops the match. See `docs/PROJECT_STATE.md` "Known bugs".
- Still unchecked on phones from before Selvaria: pickup text and colours, class-aware arrow loot, the Gunner's Breach Round, the Thief Imp's choices.

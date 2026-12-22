# Handover

**Updated:** 22 Dec 2026: on `dev`, the second graphics round (DEC-035), path-finding fixes, the Magitechian (DEC-036) with its Ringbearer look (DEC-037), and the brief of the next expansion, Astravale (DEC-038). `main` is 0.23.5.

## State
- `main` is **0.23.5** (`45cc05d`), Release complete. `dev` is ahead by both graphics rounds, the path-finding fixes and the Magitechian; nothing is uncommitted and nothing is released.
- **Mario's benchmark** (Pixel 9, `e7b7877`, before DEC-035): 60 fps on all ten maps at Low, Medium and High. Slowest 1% mostly 30 to 42 fps; low ones the Fort (12 to 15 at every level, LL-083), Campanara High 15 (LL-086), Village High 19 and Bastion Low 8 (once each: the first time each was drawn, not explained further).
- **The Magitechian**: `docs/ARCHITECTURE.md` "The Magitechian", DEC-036. Checks `tests/magitech_checks.gd` (run by `rework`), network mode `magitechian`. Sounds `tools/make_magitech_audio.py`. Its icons are SVG, drawn by hand.
- Its redeem code is Mario's, given in chat on 22 Dec; only the hash is in `Game.CODES`.
- Latest decision DEC-038. Latest lessons LL-083 to LL-090.

## Immediate next task
0. **Astravale** (`docs/ASTRAVALE.md`, DEC-038): Mario reads the brief and says go; then its build order from step 1. Nothing of it is built. Map id `astravale` (`Game.note_game_finished` and `earn_text` already use it).
1. Mario plays the Magitechian on `dev` (only his code opens it until Astravale exists) and says what is too strong, too weak, too dear or unclear. Numbers: `Magitech.CARDS`, `FRAMES`, `COST`, `KIT_COST`, `WIN_POINTS`, `MagitechianKit.RIVAL_MOST`.
2. He runs the benchmark again and compares with the numbers above: lamplight and wet ground are new costs, path-finding a saving.
4. Campanara's phone questions still stand, then "Not built yet" in `docs/CAMPANARA.md`.

## Files to read first for Campanara work
`docs/CAMPANARA.md`; `scripts/campana_war.gd`, `airship.gd`, `far_battle.gd`, `campana_mind.gd`, `campana_gear.gd`, `campana_models.gd`; `scripts/map/campana_builder.gd`, `campana_city.gd`, `map_campana.gd`; `tools/make_campanara_map.py`, `tools/make_campanara_audio.py`; tests `tests/dev_features.gd` `_campanara`, `_campanara_mountain`, `_campanara_lift`, `_campanara_third_look`, `_campanara_fourth_look`, `_campanara_fifth_look`, `_campanara_polish`, `tests/net_test.gd` mode `campanara`; `scripts/armada_arms.gd`, `class_gear.gd` (`_armada_*`).

## Files to read first for Selvaria work
`docs/SELVARIA.md`; `tools/make_selvaria_map.py` (the map is generated: never edit `maps/selvaria.tscn`); `scripts/selva_hunt.gd`, `selva_mind.gd`, `selva_wild_mind.gd`, `selva_hall.gd`, `selva_gear.gd`; `scripts/map_panel.gd` and `scripts/hud.gd` for the map, minimap and touch buttons.

## Warnings
- After changing a map or its land, rebake its light (`tools/bake_light.py`), or `_graphics_round` fails and shadows stand where nothing does.
- A piece of a map that a script will move, hide or recolour must be held in a script variable or given a name, or `StaticBatch` merges it (LL-079). A piece of a creature handled by itself must stay out of `RigFuse`.
- A new number in a Magitechian text goes in its `v`, and the code reads it from there: never write it twice.
- `Player.rig` is null for every other class; `chosen` keeps its upgrades by order, so points and the Sandbox count as for a tree.
- Campanara's tuning (warband sizes, `RETAKE_EVERY`, `SILENT_MIGHT`, the elites) is untested against real players; bots do not climb, hold ropes or ring.
- Campanara is verified only by tests, probes and software renders. Frame rate with the mountain's ramparts (lofted shells in 40 m chunks), some 53 houses, seven ships, the far battle and the Armada is unmeasured on a phone, and so is the title screen over it. The temple's rock over its hall is solid: the land's height there reads 9 m though you walk at 50 (enemies route round it).
- Campanara's sounds must never take an existing name: `make_campanara_audio.py` once overwrote `shell_burst.ogg` (LL-047); its shell is `campana_shell`.
- Everything in 0.23.4 since 0.23.3 is verified only by tests and software renders, not on a phone.
- Bots now take ring attacks on every map (LL-042); they may fall more in god fights.
- Static bodies join the scene after a map is built (LL-048). Anything that looks for walls during the build would break.
- A map painting runs on a worker thread; its owner must wait for it when leaving the tree (LL-055).
- Never add Selvaria to `Game.VERSUS_MAPS` (DEC-022). `Net.SOUNDS`, `Sfx.NAMES` and `Net.ANIMS` are append-only (`Net.ANIMS` has 59 of 63).
- Not run this session: LAN modes botsffa, ffa, teams, bastion and the class modes (CI runs them).

## Open problems
- `creatures` `_shapeshifter` ("as the Beast it moves at its own pace") failed once in four local runs: a timing check, sensitive to load.
- In a headless night with an idle player (no bell rung by hand) the Armada was gone by 7:00 and every bell silent to dawn: expected without players, worth watching on Hard with few of them.
- `dev_features` `_selva_kept` ("builds in well under half the time") failed once in three local runs (2.9 s against 4.1 s): a timing check, sensitive to load.
- LL-015 rework shrine-walk flake (unresolved); intermittent network checks; Epic shutdown memory corruption at exit; host sleep stops the match. See `docs/PROJECT_STATE.md` "Known bugs".
- Still unchecked on phones from before Selvaria: pickup text and colours, class-aware arrow loot, the Gunner's Breach Round, the Thief Imp's choices.

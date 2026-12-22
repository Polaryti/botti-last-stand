# Handover

**Updated:** 22 Dec 2026: on `dev`, the whole of **Astravale and its Conquest** (DEC-039), after the two graphics rounds (DEC-034, DEC-035), the path-finding fixes and the Magitechian (DEC-036, DEC-037). `main` is 0.23.5.

## State
- `main` is **0.23.5** (`45cc05d`), Release complete. Nothing on `dev` since then is released, and nothing is uncommitted.
- **Astravale**: `docs/ASTRAVALE.md` "Build state" (what is built, where, its pace and its levers). Checks: `dev_features` `_astravale`, network mode `astravale`. Verified by tests, simulated matches and software renders only: **nobody has played it, and it has not been on a phone**.
- **The expansion's name is not decided** (Mario, 22 Dec: "the name will be decided later"). Put none anywhere; a release needs it (DEC-016: the CHANGELOG headline).
- **Mario's benchmark** (Pixel 9, `e7b7877`, before DEC-035): 60 fps on all ten maps then there, at Low, Medium and High. Astravale draws fewer pieces and faces than Campanara or Selvaria (216 calls, 233k faces at Medium against 368 and 464k).
- **The Magitechian**: `docs/ARCHITECTURE.md` "The Magitechian", DEC-036. It now opens by finishing a match in Astravale. Its redeem code is Mario's, given in chat; only the hash is in `Game.CODES`.
- Latest decision DEC-039. Latest lessons LL-091 to LL-097.

## Immediate next task
1. Mario plays Astravale on `dev`, alone and with friends, and says how it feels: length, difficulty of the first landing, the strikes, the Astrarch, falling off, and the frame rate.
2. He names the expansion, and says whether versus modes should come to Astravale.
3. He plays the Magitechian and says what is too strong, too weak, too dear or unclear. Numbers: `Magitech.CARDS`, `FRAMES`, `COST`, `KIT_COST`, `WIN_POINTS`, `MagitechianKit.RIVAL_MOST`.
4. He runs the benchmark again (it has Astravale now).
5. Campanara's phone questions still stand, then "Not built yet" in `docs/CAMPANARA.md`.

## Files to read first for Astravale work
`docs/ASTRAVALE.md`; `scripts/astra_land.gd` (the layout), `astra_war.gd`, `astra_mind.gd`, `map/map_astra.gd`, `light_bridge.gd`. After moving anything, `tools/bake_light.py astravale`.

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

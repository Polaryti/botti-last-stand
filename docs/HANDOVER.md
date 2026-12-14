# Handover

**Updated:** 14 Dec 2026: Campanara, the expansion's final island, designed with Mario (DEC-030, `docs/CAMPANARA.md`). Before it, 0.23.4 was released (`main` `8891650`, from `dev` `2cf272b`).

## State
- `main` and `dev` hold the same game code (0.23.4). `dev` has docs-only commits on top. Nothing is uncommitted, and no local-only work exists.
- 0.23.4 is published (APK, `.sha256`, `.ipa`) and offered by the in-game updater. Contents: `CHANGELOG.md` top entry. Selvaria's full design and build record: `docs/SELVARIA.md` (latest: "Mario's second note").
- **Campanara** (DEC-030): the expansion's final island, designed but not built. Mario's brief: traditional and steampunk, bells and bell towers, a 10-minute Survive the Night with no boss, the islands' tribes against an allied steampunk Armada in GW2-like airships you can board in flight, and battle music with bells. Claude's concept and Mario's answers (name, arrival by merchant ship, all four battle additions, nothing permanent for winning) are in `docs/CAMPANARA.md`.
- Latest decisions: DEC-030 (Campanara), DEC-027 (Selvaria rebuild), DEC-028 (Archer, seven trophies, terraced Hall, no marks, map and minimap, Selvaria title screen), DEC-029 (taps on release, hiding line, no trophies once the Hall opens). Latest lessons: LL-053 to LL-057.

## Immediate next task
Wait for Mario's report on 0.23.4 from his phones, then act on it. What he should judge, most important first:
1. Selvaria's darkness (`SelvaNight.SHADE_AMBIENT`, `EYES_LIGHT`) and frame rate at Auto quality.
2. The minimap: size, place, frame cost (`MapPanel.MINI_FPS` 30, `Hud.MINI_SIDE`), and a tap opening the map.
3. Taps on release: whether menus still feel quick, and slide-off to cancel. Combat buttons still act on touch (DEC-029); he may want others moved.
4. The Archer of the Hunt: can its draw be seen and dodged at night (13 damage, a shot every 3.4 to 4.4 s, at most 4).
5. Seven trophies at a one-in-three share: too many or too few.
6. The hiding line under the clock, the terraced Hall, kindling, hounds, owls, Venadora, and the music and sounds (no one has heard them on a phone, DEC-017).

If Mario names no task, ask him: tune Selvaria, or start building Campanara. Build Campanara only on his go, following `docs/CAMPANARA.md` "Build order" from step 1 (the blockout). Riding a moving deck (the merchant ship's Arrival and *Vespers*) is the biggest technical risk, so step 2 builds it early. The brief's Claude defaults stand until Mario says otherwise: towers are no loss condition, broadsides never hurt players, the drop-canopy, and the Armada is the island's own fleet. Its music needs the VSCO 2 CE samples back in the workspace (never in Git).

## Files to read first for Selvaria work
`docs/SELVARIA.md`; `tools/make_selvaria_map.py` (the map is generated: never edit `maps/selvaria.tscn`); `scripts/selva_hunt.gd`, `selva_mind.gd`, `selva_wild_mind.gd`, `selva_hall.gd`, `selva_gear.gd`; `scripts/map_panel.gd` and `scripts/hud.gd` for the map, minimap and touch buttons.

## Warnings
- Everything in 0.23.4 since 0.23.3 is verified only by tests and software renders, not on a phone.
- Bots now take ring attacks on every map (LL-042); they may fall more in god fights.
- Static bodies join the scene after a map is built (LL-048). Anything that looks for walls during the build would break.
- A map painting runs on a worker thread; its owner must wait for it when leaving the tree (LL-055).
- Never add Selvaria to `Game.VERSUS_MAPS` (DEC-022). `Net.SOUNDS`, `Sfx.NAMES` and `Net.ANIMS` are append-only (`Net.ANIMS` has 59 of 63).
- Not run this session: LAN modes mesenlla, vael, thalys, fort and botsffa.

## Open problems
- LL-015 rework shrine-walk flake (unresolved); intermittent network checks; Epic shutdown memory corruption at exit; host sleep stops the match. See `docs/PROJECT_STATE.md` "Known bugs".
- Still unchecked on phones from before Selvaria: pickup text and colours, class-aware arrow loot, the Gunner's Breach Round, the Thief Imp's choices.

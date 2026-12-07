# Project state

**Verified on:** 3 Dec 2026 with Godot 4.7.2 (phone checks 4 Dec, below). Thalys solo passed 103 checks. LAN co-op passed 46 host and 52 client checks, including White Fire and Scorch damage as a guest, and LAN Thalys passed 33 host and 27 client checks. The graphics case passed 29 checks, regressions passed 83, features passed 2028, and Python and production packaging checks passed.
**Production:** `main` @ `c212101`, version **0.23.3**, Android and iOS build code 39. [Stable release](https://github.com/Polaryti/botti-last-stand/releases/tag/v0.23.3) and [validation](https://github.com/Polaryti/botti-last-stand/actions/runs/47179448524).
**Development:** Pickup text and class-aware loot, increased arrow stock for Ranger, Bandit and Plague Doctor, usefulness checks for Thief Imp delivery, and the Gunner's Breach Round. Verified with Godot 4.7.2 on 4 Dec 2026, from development base `b6a44ee`. Features passed 2,032 checks, rework 1,090, regressions 83, item and power gameplay cases 88 combined, and LAN co-op and Commander passed on both peers. Python and production packaging checks passed. Phone acceptance is pending. Selvaria's White Hart (step 6b, 7 Dec; 6b complete) followed: features 2,279, regressions 83, creatures 491, gameplay world 409, core 225, legacy 838, recent 650 and classes 709, rework 1,090, board 69, LAN Selvaria 44/52 (six runs in a row clean), co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; `Net.PROTOCOL` 88. Before it, Selvaria's Bloodtick (step 6b, 7 Dec): features 2,263, regressions 83, creatures 494, gameplay world 407, core 223, legacy 837, recent 650 and classes 709, rework 1,090, board 69, LAN Selvaria 41/48 (nine runs in a row clean after LL-036), co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; `Net.PROTOCOL` 88. Before it, Selvaria's Bristle Sow and Tusklings (step 6b, 7 Dec): features 2,241, regressions 83, creatures 494, gameplay world 406, core 223, legacy 836, recent 650 and classes 709, rework 1,090, board 69, LAN Selvaria 39/44, co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; `Net.PROTOCOL` 88. Before it, Selvaria's first roamer, the Trophy Thrall (step 6b, 7 Dec): features 2,214, regressions 83, creatures 491 (the same on the commit before it), gameplay world 404, core 223, legacy 834, recent 650 and classes 709, rework 1,090, board 69, LAN Selvaria 37/39, co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; `Net.PROTOCOL` 88. Before it, Selvaria's Venadora (step 6, 7 Dec): features 2,201, regressions 83, creatures 497, gameplay world 403, core 223, legacy 833, recent 649 and classes 709, rework 1,090, board 69, LAN Selvaria 35/36, co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; `Net.PROTOCOL` 87. Before it, Selvaria's Master of the Horn (step 5, 7 Dec): features 2,170, regressions 83, creatures 494, gameplay world 401, core 223, legacy 832, recent 649 and classes 709, LAN Selvaria 31/32, co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; `Net.PROTOCOL` 86. Before it, Selvaria's Glowcap and the Hunted (step 4, 7 Dec): features 2,149, regressions 83, creatures 492, gameplay world 400, core 223, legacy 831, recent 648 and classes 709, LAN Selvaria 28/28, co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; `Net.PROTOCOL` 85. Before them, Selvaria's Springbough (step 3b, 5 Dec, on top of `23641ea`): features 2,117, regressions 83, creatures 491, gameplay world 398, core 223, legacy 829, recent 648 and classes 709, LAN Selvaria 22/22, co-op 46/52, bots 25/21 and Fontanova 25/24, Python and packaging passed; the pose grew a byte, so `Net.PROTOCOL` is 83. Before it, Selvaria's Beaters (step 3a): features 2,088, regressions 83, creatures 490, gameplay world 397 and core 223, LAN Selvaria 18/18, Fontanova 25/24 and co-op 46/52, Python and packaging passed. Before them, Selvaria's hunt (step 2, not offered): features 2,077, regressions 83, gameplay world 396 and core 223, LAN co-op 46/52 and the new LAN Selvaria mode 17/16 (three runs), Python and packaging passed; `Net.PROTOCOL` 82. Before it, Selvaria's blockout on top of `6f38c58`: features passed 2,048 checks with its new `_selvaria` block, regressions 83 and gameplay world 396, Python and production packaging checks passed, and probes walked a body and a bot over every route (deleted afterwards). App version 0.23.3.

## Version history
0.23.0 (27 Nov), 0.23.1 (1 Dec, Thalys; first published as v0.24.0 and superseded 24 min later; Mario deleted the v0.24.0 GitHub release on 4 Dec, and its Git tag remains), 0.23.2 (3 Dec, professions and pacing), 0.23.3 (3 Dec, combat controls, co-op and performance fixes). Its one-off `release-correction` job in `validate.yml` is keyed to the 0.24.0 → 0.23.1 push only and stays inert.

## Verified working (tests or Mario on phones)
- Modes: solo night, Defend the Fort, Sandbox, co-op, All vs All, Teams, Spectator Mode; LAN and Epic online (Mario on phones, Nov). iOS sideload works.
- Maps: village, fort, mists, mesenlla, bastion, vael, fontanova, thalys, plus the atlas with two charts and Random place.
- Classes: Infantry, Ranger, Heavy Infantry, Chivalry, Magician, Revenant, Artificer, Monk, Plague Doctor, Adept, Commander, Bandit, Cartographer, Tidecaller, Ascendant. Store, Armory, Class and Map Upgrades, cosmetics.
- Leaderboard: dev and production boards, admin page, weekly prizes.
- Mario confirmed the level-10 ability controls and Rain of Arrows phone checks on Android dev build `dev-155-4f9516a`.
- 4 Dec: Mario reported that every open 0.23.3 phone check passed: Pelagros interruption as guest and host, the late four-player Mist Bastion run, the Armory emblems and the Rat King Fetch.
- CI: every suite and network mode passed on `dev` build `e3217e2` before the patch bump. Godot regressions (83), Python tests and production packaging also passed with version 0.23.3.

## Implemented but not confirmed on a phone (tests and renders only)
- Shared class descriptions, effect colours and revised map warnings. The HUD now colours conditions to match the Codex, shows pulls and control recovery, and gives maintained aura buffs an icon without a flickering countdown.
- Everything since 0.23.0: Thalys (siege, Pelagros, Adorer of Pelagros), level-10 profession finales (44 professions), the shared level curve, co-op support credit, difficulty healing, combat pacing, encounter tuning, scenery optimisation. Done in sessions without Project notes: Claude has not reviewed their design. (Level-5 fighting styles and weapon trials were added on 2 Dec and removed the same day in 6972049; they are not in the game.)
- The Pixel 8 Wi-Fi binding (0.9) was never confirmed by Mario.

## Partial or disabled
- Selvaria (DEC-022, `docs/SELVARIA.md`): map blockout, the hunt (thickets, lodges, horn, quarry), the Beaters, the Springbough, the Glowcap, the Hunted and the Master of the Horn, not offered; no god, profession or map weapons yet.
- Harpooner and Ferryman (`"disabled": true`); Last Light / `lantern_road` (built, not offered).
- Epic: the peer's reliability quirk is worked around; online lag under poor connections is untested.
- The rest of the Archipelago: "uncharted" islands on the chart, with professions planned from slaying their gods.

## Known bugs and technical debt
- LL-015: the rework Mists shrine-walk check fails on some CI runs (unresolved).
- Flaky two-phone network checks occasionally need a rerun (mists storm island, chariot "null texture", spectate leak at exit).
- On quit, the Epic plugin can corrupt memory during shutdown (valgrind; exit only).
- Rotation and brightness controls are Android-only.
- If the host's phone sleeps, the match stops for everyone.
- Old CI note: one "axe is thrown" regression timing flake.

## Unrecoverable or unverified
- The design reasoning of the sessions from 28 Nov to 3 Dec (no Project notes; only commit messages and code).
- Why 0.24.0 was renamed to 0.23.1.
- The original Port Vael pitch text (lost to compaction in Nov).

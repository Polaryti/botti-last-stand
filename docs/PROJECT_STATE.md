# Project state

**Verified on:** 3 Dec 2026 with Godot 4.7.2. The 52-check ability-button test and all 827 legacy checks passed after anchoring Rain of Arrows to its displayed target. Also verified the class (703), recent gameplay (647), features (2002), rework (1076) and regression (72) suites, LAN ability modes, pytest and production packaging.
**Production:** `main` @ `06684d8`, release **v0.23.2** with APK, checksum and iOS IPA. Android and iOS build code 38.
**Development:** This revision adds Armory emblems, shared food and ammo delivery rules for Fetch, and fixes for cancelled touches and malformed update metadata. Godot 4.7.2 passed Armory (212 checks, including all 45 enabled professions), features (2026), regressions (80), class gameplay (709), recent gameplay (647), the ability-button case (57), and LAN co-op (42 host and 49 client). Pytest and production packaging passed locally. The app version is 0.23.2 and `Net.PROTOCOL` is 81.

## Version history
0.23.0 (27 Nov), 0.23.1 (1 Dec, Thalys; first published as v0.24.0 and superseded 24 min later), 0.23.2 (3 Dec, professions and pacing). `dev` now contains main's f73010a. Its one-off `release-correction` job in `validate.yml` is keyed to the 0.24.0 → 0.23.1 push only and stays inert.

## Verified working (tests or Mario on phones)
- Modes: solo night, Defend the Fort, Sandbox, co-op, All vs All, Teams, Spectator Mode; LAN and Epic online (Mario on phones, Nov). iOS sideload works.
- Maps: village, fort, mists, mesenlla, bastion, vael, fontanova, thalys, plus the atlas with two charts and Random place.
- Classes: Infantry, Ranger, Heavy Infantry, Chivalry, Magician, Revenant, Artificer, Monk, Plague Doctor, Adept, Commander, Bandit, Cartographer, Tidecaller, Ascendant. Store, Armory, Class and Map Upgrades, cosmetics.
- Leaderboard: dev and production boards, admin page, weekly prizes.
- Mario confirmed the level-10 ability controls and Rain of Arrows phone checks on Android dev build `dev-155-4f9516a`.
- CI: every suite and network mode green on `dev` @ `0cb343d`.

## Implemented but not confirmed on a phone (tests and renders only)
- Shared class descriptions, effect colours and revised map warnings. The HUD now colours conditions to match the Codex, shows pulls and control recovery, and gives maintained aura buffs an icon without a flickering countdown.
- Everything since 0.23.0: Thalys (siege, Pelagros, Adorer of Pelagros), level-10 profession finales (44 professions), the shared level curve, co-op support credit, difficulty healing, combat pacing, encounter tuning, scenery optimisation. Done in sessions without Project notes: Claude has not reviewed their design. (Level-5 fighting styles and weapon trials were added on 2 Dec and removed the same day in 6972049; they are not in the game.)
- The Pixel 8 Wi-Fi binding (0.9) was never confirmed by Mario.

## Partial or disabled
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

# Project state

**Verified on:** 3 Dec 2026, by reading the repository, CI and releases (no tests were run for this record).
**Development branch:** `dev` @ `0cb343d` ("Keep the title flyover within its existing foliage budget"). Validate and Android dev release green (prerelease `dev-149-0cb343d`).
**Production:** `main` @ `f73010a`, Release **v0.23.1** "Archipelagos of the Forgotten Gods" (1 Dec, Android code 37, PROTOCOL 75; Thalys). v0.24.0 was published 24 min earlier with the same content and superseded.

## Versions in play (inconsistent, see HANDOVER)
- `main`: `project.godot` 0.23.1, code 37.
- `dev`: `project.godot` still **0.23.0**, code 35, `Net.PROTOCOL` **81**. `dev` does not contain main's f73010a (the version swap and a one-off `release-correction` job in `validate.yml`).

## Verified working (tests or Mario on phones)
- Modes: solo night, Defend the Fort, Sandbox, co-op, All vs All, Teams, Spectator Mode; LAN and Epic online (Mario on phones, Nov). iOS sideload works.
- Maps: village, fort, mists, mesenlla, bastion, vael, fontanova, thalys, plus the atlas with two charts and Random place.
- Classes: Infantry, Ranger, Heavy Infantry, Chivalry, Magician, Revenant, Artificer, Monk, Plague Doctor, Adept, Commander, Bandit, Cartographer, Tidecaller, Ascendant. Store, Armory, Class and Map Upgrades, cosmetics.
- Leaderboard: dev and production boards, admin page, weekly prizes.
- CI: every suite and network mode green on `dev` @ `0cb343d`.

## Implemented but not confirmed on a phone (tests and renders only)
- Everything since 0.23.0: Thalys (siege, Pelagros, Adorer of Pelagros), level-10 profession mastery and capstones (44 professions), level-5 styles, weapon trials, co-op support credit, encounter tuning, scenery optimisation. Done in sessions without Project notes: Claude has not reviewed their design.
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
- `dev` CHANGELOG lists post-release work under the released `0.23.0` heading (LL-021).
- Old CI note: one "axe is thrown" regression timing flake.

## Unrecoverable or unverified
- The design reasoning of the sessions from 28 Nov to 3 Dec (no Project notes; only commit messages and code).
- Why 0.24.0 was renamed to 0.23.1.
- The original Port Vael pitch text (lost to compaction in Nov).

# Project state

**Verified on:** 14 Dec 2026, Godot 4.7.2, on `dev` `2cf272b` (= `main` `8891650`, 0.23.4): features 2,454, creatures 492, regressions 83, gameplay core 230, world 416, legacy 852, recent 653 and classes 716, rework 1,124, board 69; LAN Selvaria 53/61, bots 28/21, co-op 46/52, Fontanova 25/24, Mists 27/26; Python tests and production packaging passed. CI on `main`: Validate, Android release, iOS build and Leaderboard succeeded; the v0.23.4 Release has the APK, `.sha256` and `.ipa`. Not run this session: LAN modes mesenlla, vael, thalys, fort, botsffa, and renders other than probes. No phone has run 0.23.4 yet.
**Production:** `main` @ `8891650`, version **0.23.4** (14 Dec 2026, merged from `dev` `2cf272b`), Android and iOS build code 40. [Release](https://github.com/Polaryti/botti-last-stand/releases/tag/v0.23.4). Before it 0.23.3 (`c212101`).
**Development:** `dev` = 0.23.4 plus **Campanara** (DEC-030), rebuilt as the Bell-Mountain and revised after Mario's second to fifth looks (DEC-031, DEC-032, `docs/CAMPANARA.md`). `Net.PROTOCOL` 95. Verified 21 Dec (night) on `dev` `977b043` (CI Validate and Android dev release passed): features 2,539 (one run of three hit the Selvaria build-time check, `_selva_kept`, a timing flake), creatures 493, regressions 83, rework 1,124, board 69, gameplay core 230, world 419, recent 654, network campanara 15/16, co-op 46/52, pytest 15, production check; renders of the deck, cove, lift, drop, ladder and title screen looked at. Legacy and classes groups and other network modes not rerun locally (CI runs them). Not yet on a phone.

## Version history
0.23.0 (27 Nov), 0.23.1 (1 Dec, Thalys; first published as v0.24.0 and superseded 24 min later; Mario deleted the v0.24.0 GitHub release on 4 Dec, and its Git tag remains), 0.23.2 (3 Dec, professions and pacing), 0.23.3 (3 Dec, combat controls, co-op and performance fixes), 0.23.4 (14 Dec, Selvaria and the minimap). Its one-off `release-correction` job in `validate.yml` is keyed to the 0.24.0 → 0.23.1 push only and stays inert.

## Verified working (tests or Mario on phones)
- Modes: solo night, Defend the Fort, Sandbox, co-op, All vs All, Teams, Spectator Mode; LAN and Epic online (Mario on phones, Nov). iOS sideload works.
- Maps: village, fort, mists, mesenlla, bastion, vael, fontanova, thalys, plus the atlas with two charts and Random place.
- Classes: Infantry, Ranger, Heavy Infantry, Chivalry, Magician, Revenant, Artificer, Monk, Plague Doctor, Adept, Commander, Bandit, Cartographer, Tidecaller, Ascendant. Store, Armory, Class and Map Upgrades, cosmetics.
- Leaderboard: dev and production boards, admin page, weekly prizes.
- Mario confirmed the level-10 ability controls and Rain of Arrows phone checks on Android dev build `dev-155-4f9516a`.
- 4 Dec: Mario reported that every open 0.23.3 phone check passed: Pelagros interruption as guest and host, the late four-player Mist Bastion run, the Armory emblems and the Rat King Fetch.
- CI: 0.23.4 passed every workflow on `main` (14 Dec); the suites listed under "Verified on" passed locally.

## Implemented but not confirmed on a phone (tests and renders only)
- 0.23.4 as a whole: Selvaria, the minimap on every map and the redrawn map screen (DEC-028), taps on release and the hiding line under the clock (DEC-029).
- Shared class descriptions, effect colours and revised map warnings. The HUD now colours conditions to match the Codex, shows pulls and control recovery, and gives maintained aura buffs an icon without a flickering countdown.
- Everything since 0.23.0: Thalys (siege, Pelagros, Adorer of Pelagros), level-10 profession finales (44 professions), the shared level curve, co-op support credit, difficulty healing, combat pacing, encounter tuning, scenery optimisation. Done in sessions without Project notes: Claude has not reviewed their design. (Level-5 fighting styles and weapon trials were added on 2 Dec and removed the same day in 6972049; they are not in the game.)
- The Pixel 8 Wi-Fi binding (0.9) was never confirmed by Mario.

## Partial or disabled
- Selvaria (DEC-022 to DEC-029, `docs/SELVARIA.md`): released in 0.23.4, complete by its build order, but judged only in tests and software renders. Untuned for a player: darkness, frame rate on phones, the Archer and trophy numbers, hiding and kindling.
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
- Android builds can fail on Maven Central rate limits (HTTP 429); rerun once after reading the log (LL-057).

## Unrecoverable or unverified
- The design reasoning of the sessions from 28 Nov to 3 Dec (no Project notes; only commit messages and code).
- Why 0.24.0 was renamed to 0.23.1.
- The original Port Vael pitch text (lost to compaction in Nov).

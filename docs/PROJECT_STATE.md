# Project state

**Verified on:** 25 Dec 2026, Godot 4.8 (DEC-049), on `dev` with Endins mended (DEC-066): features 3,141, fit 1,242, rework 1,687, creatures 498, regressions 83, gameplay core 245, recent 658, legacy 927, classes 718 and world 484, no failures; LAN endins, astravale, coop and magitechian; pytest 18; production check; on Endins the walker (205 ways, 2 held), the crawl (no trap), the march (nobody held). Board and the other LAN modes run in CI.
**Production:** `main` @ `4461f88`, version **0.25.2 — Times of Conquest** (26 Dec 2026, merged from `dev` `e35cd09`), Android and iOS build code 44, `Net.PROTOCOL` 109. [Release](https://github.com/Polaryti/botti-last-stand/releases/tag/v0.25.2) with the APK, `.sha256` and `.ipa`; Validate, Android and iOS succeeded. Before it 0.25.1 (`ebe097a`).
**Development:** `dev` = 0.25.2, **Tornada** (DEC-069, DEC-070), **harder nights** (DEC-071 to DEC-074) and **the Magitechian as the ultimate class** (DEC-075; `Net.PROTOCOL` 112). On 27 Dec, second round: features 3,328, fit 1,638, rework 1,973, creatures 503, regressions 86, board 69, monkey 127, gameplay core 246, recent 658, legacy 958, classes 718 and world 505, LAN magitechian, coop and ffa, pytest 18, no failures. Not run since the first round of the day: LAN tornada, vael, alhora.

## Version history
0.23.0 (27 Nov), 0.23.1 (1 Dec, Thalys; first published as v0.24.0 and superseded 24 min later; Mario deleted the v0.24.0 GitHub release on 4 Dec, and its Git tag remains), 0.23.2 (3 Dec, professions and pacing), 0.23.3 (3 Dec, combat controls, co-op and performance fixes), 0.23.4 (14 Dec, Selvaria and the minimap), 0.23.5 (21 Dec, Campanara), 0.25.0 (25 Dec, Times of Conquest: DEC-034 to DEC-066), 0.25.1 (25 Dec, the iPhone's held stick and ATTACK), 0.25.2 (26 Dec, the Puppeteer on Titella, DEC-067 and DEC-068). The number 0.24.0 is skipped for its old tag. 0.23.1's one-off `release-correction` job in `validate.yml` is keyed to the 0.24.0 → 0.23.1 push only and stays inert.

## Verified working (tests or Mario on phones)
- Modes: solo night, Defend the Fort, Sandbox, co-op, All vs All, Teams, Spectator Mode; LAN and Epic online (Mario on phones, Nov). iOS sideload works.
- Maps: village, fort, mists, mesenlla, bastion, vael, fontanova, thalys, plus the atlas with two charts and Random place.
- Classes: Infantry, Ranger, Heavy Infantry, Chivalry, Magician, Revenant, Artificer, Monk, Plague Doctor, Adept, Commander, Bandit, Cartographer, Tidecaller, Ascendant, Magitechian (tests only). Store, Armory, Class and Map Upgrades, cosmetics.
- Leaderboard: dev and production boards, admin page, weekly prizes.
- Mario confirmed the level-10 ability controls and Rain of Arrows phone checks on Android dev build `dev-155-4f9516a`.
- 4 Dec: Mario reported that every open 0.23.3 phone check passed: Pelagros interruption as guest and host, the late four-player Mist Bastion run, the Armory emblems and the Rat King Fetch.
- CI: 0.23.4 passed every workflow on `main` (14 Dec); the suites listed under "Verified on" passed locally.

## Implemented but not confirmed on a phone (tests and renders only)
- 26 Dec: **Tornada** as made again: its trees and beasts, and the frame rate with a full pack (at eye level on Medium 139 draws and 234,000 triangles in the middle case, less than Endins and Campanara; a beast's bones cost some 75 µs a frame here), first loading, length, difficulty, and whether the front is remembered as he expects (DEC-069).
- 27 Dec: the Magitechian's 73 new upgrades, 117 new synergies and mended weapons and forms (DEC-075): how they feel, read and run on a phone, and whether he is too strong; the turning over of a found upgrade; closing the map's card with a tap.
- 26 Dec: the castle and the belfry at dawn after the second fix (`e35cd09`, LL-160).
- 26 Dec: **the game room** with four figures, the paintings and their drifting motes, the **dawn** and the haze on the great stone walls (frame rate and look), the Magitechian's new numbers (DEC-068).
- 26 Dec: **the Puppeteer on Titella**: flying and the five buttons with a thumb, balance between people, its look, frame rate and loading. Endins's fields to the horizon (a little more is drawn).
- 25 Dec: the iPhone's stick and ATTACK let go (LL-153): proved with the events the engine's source says an iPhone sends, not on one.
- 25 Dec: the Magitechian's nine big shots and eighteen weapon forms (DEC-065): how they feel and read on a phone, and their cost in frames.
- 25 Dec: **Endins** as mended (DEC-066): its look, frame rate, first loading, length and difficulty (bots only); the Sun Sickle, the Eyelid, the Lamplighters; the key beside the map on every map.
- 25 Dec: the Magitechian's new numbers and his Mist (DEC-062); nights that refill (LL-140).
- 24 Dec, night: **Rodamón** whole: its look, frame rate, memory and difficulty; friends seeing every clothed enemy walk and strike (LL-137).
- 24 Dec, last rounds: the balance (bots only, DEC-059); dark buttons and the effects bar (DEC-057); medals, weapons, horse, charts and marks (DEC-058); the frame's work and loading (DEC-056).
- 24 Dec, second round: the grain of walls (look, and speed: 5 to 10% of a frame in software), Campanara's solid ramparts, the embers of Hot Soles.
- 24 Dec: how far plants and props are seen and that they leave one by one; Campanara without its stutters (worst frame of the script's work 25 ms before, 5 to 11 now, here); the first sight of new enemies; fifteen class upgrades (nobody has played them); two allies on Astravale; the horn call.
- 23 Dec: scorch marks (decals), streaks behind shots, the redrawn fireball, `apart.gdshaderinc` on every map (DEC-053, LL-116).
- 23 Dec: Gelmar and Alhora whole: their looks, frame rate, memory (Alhora holds two cities and two lights) and difficulty.
- 23 Dec, Times of Conquest: the title and its fleet (frame rate unmeasured on a phone), Conquest alone, the four island upgrades, the Navy's new look, `CrashReport`.
- 23 Dec: Astravale by day and its difficulty, the title screen and Conquest chart, every minimap, 53 new upgrades, attunements, and the game in Valencian (4,099 texts, not read by anyone else yet).
- Astravale, Conquest, its seven guardians, the Astrarch, two weapons and three pieces of music (DEC-039): never played by a person.
- The Magitechian (DEC-036): balance, prices, reading three cards mid-fight, the weapons in the hand.
- DEC-035's lamplight, rain, falls and mist, and the path-finding fixes: the benchmark has not been run since them.
- The graphics and speed round (DEC-034). Its speed is confirmed: Mario's Pixel 9 ran `e7b7877` at 60 fps on all ten maps at every level (22 Dec); its look is not yet judged.
- 0.23.5: Campanara.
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
- The game closed about eight minutes into a match on Mario's phone (dev builds of 22 and 23 Dec): Godot 4.7's MSAA leak on Android (LL-110), switched off, and confirmed by Mario on his phone. The engine is now 4.8, where it is mended; still off on Android until tried there.
- LL-015: the rework Mists shrine-walk check failed on some CI runs; cured 25 Dec, to be watched.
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

# Architecture

Verified against `dev` @ `0cb343d` (3 Dec 2026). Names are exact identifiers. Scripts added after 27 Nov 2026 (other sessions) are listed but not described where unverified.

## Game
First-person survival at night, medieval with fog. Modes: **Survive the Night** (solo), **Defend the Fort**, **Sandbox**, and through *Play Together*: Co-op Night, Defend the Fort, **All vs All** (closing fog, three lives), **Teams**, plus Spectator Mode. Classes with a 10-level ability tree per match (3 shared picks, 1 of 3 specializations, either/or picks, a finale; level-10 "profession mastery" since Dec). Kills give XP. Doubloons buy classes and Class/Map Upgrades in the Store, and the Armory equips them. Bots play like players. Weather, familiars, the Codex, a Leaderboard and a Changelog screen round it out.

**Maps** (`maps/*.tscn`, the only source of each map; see `docs/EDITING_MAPS.md`): `village`, `fort`, `mists` (islands, portals), `mesenlla` (Valleys of Mesenlla), `bastion` (Mist Bastion, a lane fort), `vael` (Port Vael, Mist Tide, Kraken), `lantern_road` (Last Light mode, not offered), `fontanova` (Archipelago island, cult, god Al'quimelea), `thalys` (Archipelago Fort map, god Pelagros), `selvaria` (Archipelago island being built, not offered; DEC-022), `sandbox`. Lists: `Game.MAPS`, `Game.FORT_MAPS`, `Game.VERSUS_MAPS`, `Game.ARCHIPELAGO_MAPS`. Place texts: `scripts/places.gd` (`Places.ALL/ORDER`).

## Project layout
- `project.godot`: main scene `res://scenes/main.tscn`. **Autoloads:** `Game` (`scripts/game.gd`: save, settings, progression, unlocks, codes, map lists, `night_length`, `roll_map`), `Sfx` (audio, music sets), `Net` (all multiplayer: lobby, RPCs, `PROTOCOL`, `ANIMS`, snapshots), `Board` (leaderboard client, names).
- `scripts/`: about 150 scripts. `scripts/map/`: map node types (`MapRoot`, `MapSpot`, `MapTree`, `MapVael`, `MapFonta`, `MapFeast`, `MapSelva` …) and builders (`MapBuilder`, `VaelBuilder`, `FontaBuilder`, `FontaFlora`, `SelvaFlora`, `MesenllaBuilder`, `BastionBuilder`, `VaelDressing`).
- `assets/` (models, sounds, music, icons, shaders, ui), `tests/` (GDScript suites, review renders, Python tests), `tools/` (generators and CI helpers), `server/leaderboard` (Cloudflare Worker + D1), `.github/workflows/`.

## Runtime structure
`Main` (`scripts/main.gd`, the UI and flow: menus, atlas, lobby, Store, Armory, loading screen, end screen) creates a `World` (`scripts/world.gd`) per match and for the title screen's menu world (`MapBuilder.walkless`).
- **World** builds the map (`MapBuilder` + map-specific builders), the `Terrain` heightfield (`scripts/terrain.gd`; `LAYER`, `WINDOW`, `BARRIER` collision layers), the `PathGrid` (`scripts/path_grid.gd`: A*, `line_is_open`, `route`, `block_steep`, `block_off_decks`, `reach_from`), pickups, projectiles, fires, glow batching (`add_glow`, `add_scenery`), FX, `damage_numbers`, and `World.director`.
- **Director** (`scripts/director.gd`) runs the clock, spawning, bosses and boss cards (`BOSS_CARDS`), per-map timings (e.g. `ALQ_AT`), dawn (`requires_regent`), the cult (`_tick_cult`) and storms. Spawn tables: `Game.*_POOLS`, `ZombieDefs.pick_roamer`, `scripts/spawn_rules.gd`.
- **Player** (`scripts/player.gd`): the local player and every bot's pawn. Classes, abilities (`AbilityData`, `AbilityNumbers`), powers and relics (`PowerDefs`), status effects (`StatusCatalog`), weapons (`WeaponDefs`, `WeaponVisual`, `WeaponAnim`). Class kits: `bandit_kit`, `cartographer_kit`, `commander_kit`, `harpooner_kit`, `tidecaller_kit`, `ferryman_kit`, `ascendant_kit`, `heavy_arts`, `upgrade_kit`, `path_upgrades`, `crown_upgrades`, `profession_mastery`, `profession_capstone`. `Avatar` (`avatar.gd`) is how a remote player looks. `BotPlayer` (`bot_player.gd`) steers a hidden `Player` on the host.
- **Zombie** (`scripts/zombie.gd`): every enemy, pooled (`release()` returns it to the pool; `spawn` resets state). Definitions: `ZombieDefs.ALL` (hp, speed, damage, `maps`, `weapons`/`weapon_odds`, `blow`, `cult`, `god_boss` …). Behaviour plug-ins ("minds", `mesenlla_mind` field): `MistMind`, `MesenllaMind` (→ `VaelMind` → `GodMind`; `CultMind`), `SelvaMind` (Selvaria's hunt: Beaters and their `Drive`, the Springbough's snare), `FontaMind`, `FeastMind`, `HarvestMind`, `VaelSkyMind`. Gear on the shared bodies: `CultGear`, `SelvaGear`. Models: `EnemyModels`, `MesenllaModels`, `MistModels`, `VaelModels`, `KrakenModels`, `FontaModels`, `GodModels`, `CultGear`, `FeastModels`, `HarvestModels`, `SelvaModels`, `BirdRig`, `WyvernRig`. Animation: `BodyAnim` (poses → Animation; `mob_attack`, `Thrust`, `Sweep`, `Overhead` …). Ground telegraphs: `MistSeal` (styles, `LIMIT` 40).
- **Map systems:** `MistPortals`, `MistStorm`, `MistTide` (Port Vael), `IsleSea` (open-sea depth/drowning), `SelvaHunt` (Selvaria: thickets, lit lodge, horn, quarry), `Fort` (gates, lanes, merlons), `Garrison`, `CampSiege`, `TrappersGuild`, `FontaRites` (braziers, altars, tides, blooms), `LastLight`, `Weather`, `Ambience`, `WorldLight`.
- **UI:** `UiTheme`, `UiScreen`, `Hud`, `TreePanel`, `CodexPanel`, `ChangelogPanel` (parses `CHANGELOG.md`), `MapPanel`, `WorldAtlas` (views `WORLD`/`ARCHIPELAGO`, `SPOTS`, `SEA_SPOTS`, signals `picked`, `viewed`), `PlaceVista` (loading-screen paintings), `ModelView`, `UpgradeShowcase`/`PathScenes` (Store scenes), `SpectatorView`, `DragScroll`, `AutoQuality`. `ClassPresentation` supplies shared class copy and `EffectText` colours descriptions, loading tips, HUD and spectator messages at render time. `StatusCatalog` supplies the HUD and Codex with the same condition definitions.

## Multiplayer
Host-authoritative. ENet on LAN (same Wi-Fi or a hotspot; `PhoneNet` binds to Wi-Fi), or Epic Online Services relay through `EpicNet` (`scripts/epic_net.gd`; plugin under git-ignored `addons/`, keys from `tools/setup_epic.py`). Lobby codes, public/private rooms, LAN beacon. `Net.PROTOCOL` must match (83 on dev, 81 in 0.23.3). Effects on host-owned enemies from clients go through `Net.effect_zombie` / `Zombie.Effect`. Poses/snapshots are unreliable with sequence numbers (`Net.next_seq`, `Net.fresh`). Animations sync as indices into `Net.ANIMS`: **append only**.

## Data and generated content
- Generated by tools (rerun, don't hand-edit the outputs): maps `tools/make_vael_map.py`, `make_fontanova_map.py`, `make_selvaria_map.py`, `make_lantern_map.py`; icons `make_icons.py` (rsvg-convert); app icons and splash `make_launcher.py` (THEMES/EDITION); music `make_music.py` (VSCO 2 CE samples, not in the repo); sounds `make_*_audio.py`; boss bells `make_boss_bells.py`.
- Save: `user://` via `Game` (progress, settings, `killed_kinds`, `changelog_seen`, unlocks).
- Leaderboard: `server/leaderboard` (Workers `botti-board-dev` / `botti-board`), endpoints in `docs/LEADERBOARD.md`. Builds get the URL from `tools/set_leaderboard_url.py`.

## CI (`.github/workflows/`)
- `validate.yml`: matrix of suites, network modes and renders on `ubuntu`, Godot 4.7.2. The `regressions` job also checks packaging (rework + features).
- `android-dev.yml`: `dev` → prerelease `dev-<run>-<sha>`, app `com.botti.laststand.dev`, keeps the 5 newest. Waits for Validate.
- `android.yml`: `main` → signed APK + Release `v<version>`, notes from the top CHANGELOG entry. Checks the certificate SHA-256.
- `ios.yml`: unsigned `.ipa` for `main` (Mario sideloads it).
- `leaderboard.yml`: deploys the Worker (`dev` → dev board, `main` → production).
App IDs: `com.botti.laststand` (signing key outside the repo), `com.botti.laststand.dev`.

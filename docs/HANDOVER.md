# Handover

**Updated:** 4 Dec 2026.

## Last completed work

- Nearby pickups, pickup notices and Codex entries share exact effects and the combat palette. This includes Honey and Royal Jelly, arrow potions, familiars and the actual Mysterious Flask result.
- Ranger, Bandit and Plague Doctor each add two bundles to the opening arrow stock and restock target. Weapon permissions determine who can take arrow ammo and arrow potions. The Thief Imp checks usefulness before fetch and on arrival.
- Gunner's Breach Round replaces Grapeshot under the same ownership key. Every fourth shot deals 50% more damage and pierces two extra enemies at normal reach. Both normal and charged musket balls take Fire and Bouncing Arrows effects.
- Stable stays at [0.23.3](https://github.com/Polaryti/botti-last-stand/releases/tag/v0.23.3), main commit `c212101`. Mario reported on 4 Dec that its open phone checks passed (Pelagros interruption as guest and host, late four-player Mist Bastion, Armory emblems, Rat King Fetch).
- Mario deleted the stale v0.24.0 GitHub release. Its Git tag (`ab38376`) remains; the updater reads releases, not tags.
- Selvaria step 3a (DEC-022): the Beaters (`SelvaGear`, `SelvaMind`, `Director.raise_drive`, `MistSeal.Style.DRIVE`, `tools/make_selvaria_audio.py`). Selvaria's pool is its own now (`Game.SELVA_POOLS`).
- Selvaria step 2 (DEC-022): hiding in thickets, the lit lodge and Venadora's horn on the clock, and the quarry with personal and shared notices (`scripts/selva_hunt.gd`, `Net.selva_hunt`, `Net.PROTOCOL` 82). New LAN mode `selvaria` in `tools/run_checks.py` and the CI matrix.
- Selvaria step 1 (DEC-022): the map blockout, not offered to players. `tools/make_selvaria_map.py` writes `maps/selvaria.tscn`; `MapSelva` and `SelvaFlora` are new. `PathGrid.block_off_decks` now keeps every way over a rope bridge on its planks, on Fontanova too (LL-029). Features gained a `_selvaria` block. See the brief's Progress section for the stand-ins left for the art pass.

## Immediate next task

On phones, check the nearest pickup text in the field and the notice after collection. Honey should show 25 healing and 30% faster movement for 6 s. The Flask notice should name the actual buff or poison. In LAN co-op, have a Bo Master walk over an arrow potion, then a Gunner take it and fire at a row of undead. Check the fourth-shot indicator, piercing and potion effects. With a full-health melee player, verify the Thief Imp passes over Bread and unusable ammo or potion to bring Speed.

Next feature step: Selvaria step 3b (`docs/SELVARIA.md`): the Springbough, to the DEC-012 checklist (own model on a custom rig like `HarvestModels`, tells, death rendered to the end, sounds in `tools/make_selvaria_audio.py`, icon). It needs a "Hoisted" player state in `StatusCatalog`, hoisting through a `MistSeal` style so each phone lifts its own player, and a cut-down by allies that works for guests (the host owns the creature). Load the map in a probe with `Game.night_map = "selvaria"` and `Game.mode = Game.Mode.NIGHT`; dawn never comes there until Venadora exists (`Director.requires_regent`). Until Selvaria has its own creatures it falls back to Fontanova's pool (`Game.zombie_pool_plan`).

## Files to inspect first

`scripts/world.gd` for pickup checks and imp delivery, `scripts/director.gd` for stock, `scripts/player.gd` for weapon permissions and musket firing, `scripts/power_defs.gd` for item effects, and `scripts/hud.gd` for formatted item feedback. See DEC-020 and LL-025.

## Warnings

- `maps/selvaria.tscn` is generated: change `tools/make_selvaria_map.py` and rerun it, never the scene.
- Selvaria is in `SpawnRules.ARCHIPELAGO` but not in `Game.MAPS`, `Game.ARCHIPELAGO_MAPS` or `Game.VERSUS_MAPS`; add it to the first two only when it is ready to offer, and never to versus (DEC-022).

## Pending tests and open problems

Device layout, frame rates and Epic relay behaviour remain unmeasured on this revision. LL-015 and intermittent network checks remain open. Read the failure log before rerunning a known flake.

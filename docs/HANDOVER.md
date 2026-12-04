# Handover

**Updated:** 4 Dec 2026.

## Last completed work

- Nearby pickups, pickup notices and Codex entries share exact effects and the combat palette. This includes Honey and Royal Jelly, arrow potions, familiars and the actual Mysterious Flask result.
- Ranger, Bandit and Plague Doctor each add two bundles to the opening arrow stock and restock target. Weapon permissions determine who can take arrow ammo and arrow potions. The Thief Imp checks usefulness before fetch and on arrival.
- Gunner's Breach Round replaces Grapeshot under the same ownership key. Every fourth shot deals 50% more damage and pierces two extra enemies at normal reach. Both normal and charged musket balls take Fire and Bouncing Arrows effects.
- Stable stays at [0.23.3](https://github.com/Polaryti/botti-last-stand/releases/tag/v0.23.3), main commit `c212101`. Mario reported on 4 Dec that its open phone checks passed (Pelagros interruption as guest and host, late four-player Mist Bastion, Armory emblems, Rat King Fetch).
- Mario deleted the stale v0.24.0 GitHub release. Its Git tag (`ab38376`) remains; the updater reads releases, not tags.

## Immediate next task

On phones, check the nearest pickup text in the field and the notice after collection. Honey should show 25 healing and 30% faster movement for 6 s. The Flask notice should name the actual buff or poison. In LAN co-op, have a Bo Master walk over an arrow potion, then a Gunner take it and fire at a row of undead. Check the fourth-shot indicator, piercing and potion effects. With a full-health melee player, verify the Thief Imp passes over Bread and unusable ammo or potion to bring Speed.

Next feature: Selvaria (DEC-022). The brief is `docs/SELVARIA.md`; follow its build order on `dev`, starting with the map blockout. Before building the profession and map weapons, get Mario's answers to its open questions. Relevant code: `scripts/world_atlas.gd` (`UNCHARTED`, `SEA_SPOTS`, `LINKS`), `scripts/places.gd`, `scripts/ascendant_kit.gd`, `scripts/god_mind.gd`, `scripts/feast_mind.gd`.

## Files to inspect first

`scripts/world.gd` for pickup checks and imp delivery, `scripts/director.gd` for stock, `scripts/player.gd` for weapon permissions and musket firing, `scripts/power_defs.gd` for item effects, and `scripts/hud.gd` for formatted item feedback. See DEC-020 and LL-025.

## Pending tests and open problems

Device layout, frame rates and Epic relay behaviour remain unmeasured on this revision. LL-015 and intermittent network checks remain open. Read the failure log before rerunning a known flake.

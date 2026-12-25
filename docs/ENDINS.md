# Endins: design and build state

**Status:** built 25 Dec 2026 (DEC-063); Mario played it the same day, and it was mended after what he found (DEC-066). Not seen on a phone since. The fifth map of Times of Conquest (DEC-060), **Conquest**, alone or in co-op, with bots, never versus.

## The pitch
*Endins*: Valencian for "inwards". A piece of the star fell through the ground and lit a hollow inside the world. A people lived there with fields over their heads; that sun never sets, so they built it an eyelid of iron. They are gone. Their guardians, fired out of clay, are not.

## You conquer with the light
Astravale's rules (three stones, a standard, resolve, four of six, the capital; one can walk from any region to any other) and one more: the Eyelid turns once in 4 minutes (`InnerSun.ROUND`), so each region has 2 of day and 2 of night.
- **Day:** its guardians are statues on plinths and take 30% less damage (`EndinsMind.STONE_TAKES`), but stand still for it; only Lampbearers are awake; sun-stones are open.
- **Night:** sun-stones are shut, and every statue left standing in a region somebody is in gets up, the nearest first (`EndinsWar._give_bodies`).
- **The choice each day:** sun-stones and standard, or statues smashed so that fewer wake.
- Alone, what is taken stays taken (DEC-045); in company they come at night for what you hold.
- **The hour is that of a place, not of a region** (DEC-066): the line of the day takes most of a minute to cross one. A statue and a sun-stone keep the hour of where they stand; what a region does as one (`EndinsWar.light`) goes by where you are in it.
- The landing cards, the chips, the arrow (`next_step`) and the map's dark half all say the hour.

| Region | What it gives |
|---|---|
| The Sunflowers | You heal 1.5% a second in daylight |
| The White Town | You come back here; supplies |
| The Rice Mirrors | Call a beam of day where you look (10 s): guardians to stone |
| The Olive Stairs | Everyone hits 15% harder |
| The Lavender Springs | Mist and abilities 25% faster |
| The Winch | Holds the Eyelid 30 s, every 2 minutes |
| The Tower of the Sun | The capital |

**Guardians** (clay, tile, brass; they break, they do not fall): Sleeper (the line), Lampbearer (awake by day; its lamp wakes statues within 9 m), Reaper, Roof Runner, Rice Heron (falls if the day catches it flying), Millstone, and the Sun-Stone.
**The Lidkeeper** goes round the tower with the dark. In the light it is stone and nothing passes either way; caught there it shuts the lid after 5 s to get out. At 66% it wakes the square's statues; at 33% it shuts the lid whole for 7 s at a time and comes down lines it has marked. When it falls the Eyelid opens for good.
**Rewards:** the Sun Sickle (burns; what it kills turns to stone and bursts), the Magitechian's Eyelid (what you keep in your sights turns to stone; feat Lights Out), the Map Upgrade the Lamplighters. It earns the Magitechian. **Music:** one melody, guitar by day, clay drums by night, changing as the line passes you.

## Where things are
| What | Where |
|---|---|
| Layout: which surface a place lies on (`tier`) and how high that is there (`tier_height`): terraces, levels, stairs, flights, roads; wards, standards | `scripts/endins_land.gd`; as a war asks it, `scripts/endins_plan.gd` (`ConquestLand`) |
| How the land is cut along the borders of its surfaces, and its walls, its shapes to be struck and the cells nobody walks from the same line | `scripts/land_cut.gd` (`LandCut`), asked by `Terrain` when it has a `tier` |
| What runs, turns, drifts and hangs: channels, falls, the mill, gears, smoke, birds, fireflies, cloth, what lies about, the stones of the roads | `scripts/map/endins_works.gd`; what turns, by the clock: `scripts/endins_life.gd`; shaders `endins_stream`, `endins_spill`, `endins_air`, `endins_flock`, `endins_cloth` |
| The land's walls, stairs, houses, what is seen only from near (`_fine`, `_lay_details`) | `scripts/map/endins_ground.gd` |
| The square, the tower, the six regions, plinths, loot | `scripts/map/map_endins.gd`; plants `endins_grown.gd` |
| The sun, the lid, the land overhead, the hour (`day_at`, `day_for`, `until`) | `scripts/inner_sun.gd` (`World.inner_sun`, `World.day_here`) |
| Day and night by place, in every shader | `day_at`, `by_day`, `lamps_by`, `SHUT_OFF` in `light_bake.gdshaderinc`; the global `eyelid` (way open, pace, height, state), written only by `InnerSun.turn_to` through `SharedLook` |
| The war | `scripts/endins_war.gd` (extends `AstraWar`); statues `endins_statues.gd` |
| Guardians | `endins_mind.gd` (`rest()` is their day), `endins_models.gd`; stone is `Zombie.stone` |
| Sounds, music | `tools/make_endins_audio.py`, `tools/make_music.py` (`endins_*`) |

The lid is not a node the rules read: `EndinsWar.lid_at(elapsed)` is the hour, on every phone, from four numbers the host sends (`lid_from`, `lid_since`, `lid_held`, `lid_pace`). The shaders turn it by themselves from `TIME`; the edge drawn is within 2.5 degrees of the rule's after 160 s and a pause.

Checks: `tests/endins_checks.gd` (in `ONLY=lands`), LAN mode `endins`, `MAP=endins FOE=sleeper AT=0,26 SECS=100 tests/arrive.tscn`, `MAP=endins X=0 Z=25 tests/crawl.tscn` (no traps). And `tests/endins_walk.tscn`: the player's own body goes by the planned ways to every stone, standard, stair and flight (205 ways, at most two held). After moving anything: `tools/bake_light.py endins`.

## Balance (bots only, 25 Dec)
Three bots and a player who only leads them win in 12:30 and 14:37; one bot, in 18:11. Resolve stays at 82 to 100. The first region takes 2 to 4 minutes, for the bots are at level 1 and learn the hour late.

## Not done
Nothing is measured on a phone. Drawn on Medium, in software: up to some 246 draws and 445 thousand triangles, 271 on average (221 before DEC-066); the worst view is from the terrace over the farm in the Sunflowers. The land is worked out once for each version of the game (0.9 s here) and kept (`MapStore`). The war's own work is Astravale's (2.6 ms a step here, against 2.0). The size of each garrison (`EndinsWar.HOSTS`) and `AstraWar.ALONE_*` (Astravale's too) wait for Mario.

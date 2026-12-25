# Rodamón: design and build state

**Status:** built on `dev` (24 Dec 2026, DEC-061), never played by a person. The third map of Times of Conquest after Astravale's own (DEC-044, DEC-060), **Defend the Fort**, alone or in co-op, with bots, never versus.

## The pitch
*Rodamón*: Valencian for one who wanders the world. The Navy must carry a splinter of the star across a land where every ship that tries it burns. The last free walker takes it, a town on its back. The Drovers have chained all the others and want this one.

## A night is a road
Five stretches, told by the metres walked, not by a clock (`RodamonRoad.STRETCHES`; `keeps_time`, "First light: 1,240 m"). About 10 minutes to first light, then until the other beast is free. At each fork everyone stands to the left or the right of the prow's stage, and the horn turns it; with nobody there it chooses for itself.

| Stretch | How they come | New enemies | Captain |
|---|---|---|---|
| The Pine Sea | Down ropes from the treetops, inside the walls | Drover, Hookclimber, Bough Raider | |
| The Gorge (short) | Leaps from ledges level with the wall | Ram Rider | The Ibex King |
| or the Salt Road (long, supplies) | Bridges from wagons under sail; stand by one to throw it off | | The Salt Baron |
| The Ford | Out of the water, up its legs | Mudback | |
| The Boneyard (short) | It stops by its dead, and kneels | Marrow Hound | The Bonepicker |
| or the Storm Steppe (long, supplies) | Lightning in rings; herds against its legs | Thunder Bull | The Herdmistress |
| The Chained One | Its deck comes alongside, two planks down | | The Great Drover |

- **The legs.** Each side has strength (`LEG` 100). Hookclimbers hack at the leg by a gallery; a side with none left kneels (`KNEEL` 25 s) and they come over the edge. The **gong** on the prow shakes them off (`GONG` 60 s between strokes); **fodder** from a stack to the trough mends both sides (`FEED`).
- **The end.** Three chains, a few seconds' work each, and the Great Drover, held up by every chain still whole. Then the beast is freed, not killed (Mario's yes to the design), and the two walk into the dawn. First light mends the splinter (`LIGHT_MENDS`): without it a company that came to the end hurt lost its heart while it was across.
- **Over the edge** a rope of the harness swings you back, hurt (`FALL`).

**Rewards:** the Drover's Crook (throws an enemy over your shoulder), Rodamón's Tread for the Magitechian (feat Free Range), the Map Upgrade the Carriers. It earns the Magitechian. **Music** in 6/8, its footfalls on the beat.

## Where things are
| What | Where |
|---|---|
| Layout: ledge, gates, galleries, stage, planks, chains; `holds`, `past_rail` | `scripts/rodamon_land.gd` |
| The town | `scripts/map/map_rodamon.gd`, `maps/rodamon.tscn` |
| The beasts, legs, gait, kneeling (`rival` dresses the other) | `scripts/rodamon_beast.gd` |
| The road going past, its kinds, forks | `scripts/rodamon_road.gd`, `passing.gdshader`, `ford.gdshader` |
| The night: rules, `say`/`said`, `state`/`follow`, bots' errands, minimap | `scripts/rodamon_walk.gd` (a `LandRule`), its numbers at the top |
| The other's deck, planks, chains, solids | `scripts/rodamon_fort.gd` |
| Wagons, herds | `rodamon_wagon.gd`, `rodamon_herd.gd` |
| Enemies | `rodamon_mind.gd`; clothes `rodamon_gear.gd`; bodies `rodamon_models.gd` on `QuadRig` and `BigRig` |
| Sounds, music | `tools/make_rodamon_audio.py`, `tools/make_music.py` (`rodamon_*`) |

**The fort does not move**: the land goes past below it. Nothing on the road is solid. A creature on its way up is *held* (`RodamonMind.held`): it follows a line (`take_way`, `line_at`), cannot be stunned or dragged, and falls if struck down there. The land is told every 2 m, so it is level 2.5 m past the shell one sees (`FOOTING`); `holds()` says where there is really something underfoot, and whoever steps past it slides off.

Checks: `tests/rodamon_checks.gd` (in `ONLY=lands`), LAN mode `rodamon`, `MAP=rodamon tests/arrive.tscn` (nobody is held on the way in, LL-138). After moving anything: `tools/bake_light.py rodamon`.

## Balance (simulated players only, 24 Dec)
One player, the eight simulated ones of Gelmar's table: they last 160 to 606 s, 301 on average, where Gelmar gives them 241 to 600, 333 on average. Most fall in the Gorge or on the Salt Road. Three bots hold it 586 and 692 s (Gelmar: 428), once as far as the other deck; they have not freed it yet, and only the checks and the LAN test see the whole end. Everything read before the ledge's rail was mended (LL-138) is void.

## Not done
Nothing here is measured on a phone: the road and both beasts at once, the wagons, the crowd on two decks. The drawn cost on Medium, in software: 89 to 177 draws and 43 to 164 thousand triangles (Gelmar 121 to 160 and 66 to 93).

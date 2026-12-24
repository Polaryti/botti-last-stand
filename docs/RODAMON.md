# Rodamón: design (not built)

**Status:** designed and prototyped on 24 Dec 2026 (DEC-060). Mario chose it from four ideas; he reads the design in the Claude Doc "Rodamón and Endins: map designs" and says yes before it is built. The fourth map of Times of Conquest, **Defend the Fort**, alone or in co-op, with bots, never versus.

## The pitch
*Rodamón*: Valencian for one who wanders the world. The Navy must carry a piece of the star across a land where every ship that tries it burns. The last free walker takes it, a town on its back. The Drovers have chained all the others and want this one.

## A night is a road
Five stretches, 9 to 12 minutes. At each fork everyone stands to the left or the right of the prow, and the horn turns it.

| Stretch | Time | How they come | New enemies | Captain |
|---|---|---|---|---|
| The Pine Sea | 2:00 | Down ropes from the treetops on to the wall | Drover, Hookclimber, Bough Raider | |
| The Gorge (short, harder) | 1:30 | Leaps from ledges level with the wall | Ram Rider | Ibex King |
| or the Salt Road (long, supplies) | 2:30 | Wagons with sails alongside: ladders, crossbows | Sail Wagon | Salt Baron |
| The Ford | 2:00 | Water to its belly, climbers from below | Mudback | |
| The Boneyard (short, harder) | 1:30 | It stops to mourn, and kneels | Marrow Hound | Bonepicker |
| or the Storm Steppe (long, supplies) | 2:30 | Herds charge its legs; lightning on the masts | Thunder Bull | Herdmistress |
| The Chained One | to the end | A second walker rams alongside, planks down | | The Great Drover |

**The beast fights too.** Each side's legs have strength: broken, it kneels 25 s and the army on the ground walks in. The gong makes it stamp (climbers fall). Fodder carried to the trough mends its legs. Galleries hung at the rim, beside the legs, are where climbers are met. Three gates, mended with wood. Lost when the splinter breaks.

**The end:** on the Chained One's deck, the Great Drover, and three chains to break. The beast is freed, not killed, and the two walk into the dawn.

**Rewards:** the Drover's Crook (pulls an enemy to you); Magitechian upgrade Long Stride (feat: hold Rodamón); Map Upgrade the Carriers; it earns the Magitechian. **Music:** shawm and drum in 6/8, its footfalls (every 2.2 s) on the beat.

## How it is made (tried in `docs/prototypes/rodamon`)
- **The fort does not move.** Its back is an ordinary map 36 x 66 m, `RodamonLand` its layout. The land goes past: `RodamonRoad`, lengths of 72 m, each kind made once and used again (noise that repeats every length, so they meet), not solid. The sway is the road's (0.3 m, 0.35°), never the fort's.
- `Rodamon` is the beast: legs by `AstraModels.stride` and two-bone reach, neck, head, tail. `speed()` ties the road to the stride, so no foot slides. `rival` dresses the other.
- To kneel, the road rises and the legs fold. To stamp, one pair of legs. To turn, the road bends beyond the head.
- Cost, Medium, turning round at one spot, no enemies: 79 to 139 draws, 66 to 151 thousand triangles (Gelmar 121 to 160 and 66 to 93; Campanara to 286 and 365).
- The engine needs: `Terrain.patch_mesh` to leave out cells below -30 for a `shape` land, no skirt, `Player.camera.far` 480, `MapBuilder.stairs` in wood (`engine.diff.txt`).

## Build order
1. The back: town, walls, gates, galleries as hung decks outside the rim (the land is one height at each place: nothing under the shell), prow, bake, `tests/crawl.tscn`, faults.
2. The beast and six kinds of road, with the changes between them.
3. `RodamonWalk`, a `LandRule`: stretches, forks, gong, trough, legs, kneeling; `state` and `follow`.
4. The ways up: ropes (as `GelmarShip`), leaps, climbing a moving leg, wagons, planks.
5. Enemies and captains to DEC-012. `Net.ANIMS` has two places left: reuse poses.
6. The Chained One: a second deck in the same land (x = +62), its planks opening cells of the grid (as `LightBridge`).
7. Bots, HUD, map, chart, Codex, Store, sounds, music, Valencian, balance, tests and a LAN mode.

**Risks:** climbers on a leg that moves; a ram that throws nobody off; two decks and a crowd on a phone.

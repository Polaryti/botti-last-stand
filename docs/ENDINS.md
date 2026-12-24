# Endins: design (not built)

**Status:** designed and prototyped on 24 Dec 2026 (DEC-060), waiting for Mario's yes on the Claude Doc "Rodamón and Endins: map designs". The fifth map of Times of Conquest, **Conquest**, alone or in co-op, with bots, never versus.

## The pitch
*Endins*: Valencian for "inwards". A piece of the star fell through the ground and lit a hollow inside the world. A people lived there with fields over their heads; that sun never sets, so they built it an eyelid of iron. They are gone. Their guardians, the Sleepers, are not.

## You conquer with the light
Astravale's rules (ward-stones, standard, resolve, four of six, the capital) and one more: the Eyelid turns once in 4 minutes, so each region has 2 of day and 2 of night.
- **Day:** Sleepers are stone, only lamp guards are awake, ward-stones are open.
- **Night:** ward-stones shut, and every Sleeper left standing wakes.
- **The choice each day:** ward-stones and standard, or statues smashed so that fewer wake.
- Alone, what is taken stays taken (DEC-045); in company they come at night for what you hold.

| Region | What it gives |
|---|---|
| The Sunflowers (follow the sun, shut at night, hide you) | You heal while you stand in daylight |
| The White Town (roofs) | You come back here; supplies |
| The Rice Mirrors | Call a beam of day where you look: guardians to stone |
| The Olive Stairs | Weapons hit 15% harder |
| The Lavender Springs | Abilities 25% faster |
| The Winch | Holds the Eyelid 30 s, every 2 minutes |
| The Tower of the Sun | The capital |

**Arrival:** the ship comes out of the ceiling and rolls over; votes for one of three regions, as in Astravale.
**Sleepers** (fired clay, tile, brass): Sleeper, Lampbearer (awake by day; its lamp wakes statues), Reaper, Roof Runner, Rice Heron, Millstone.
**The Lidkeeper:** on a ring round the sun, half of it lit and turning. In the light he is stone and nothing passes either way; he is fought in the dark. When he falls the Eyelid opens for good.
**Rewards:** the Sun Sickle (burns; what it kills turns to stone); Magitechian upgrade Eyelid (feat: take Endins); Map Upgrade the Lamplighters. **Music:** one melody, guitar by day, clay drums by night, changing as the line passes you.

## How it is made (tried in `docs/prototypes/endins`)
- The floor is a bowl (`EndinsLand`, RADIUS 292, played on to 152), terraced, with six ways up. Its slope stays under `Terrain.STEEP`. Regions need level ground cut into it.
- `InnerWorld` is all the rest: one mesh up the sides and overhead, one of windows, the sun and its lid. No sky. Seen, never reached.
- **Day and night by place:** a global shader value `eyelid` (way open, height, on) and `day_at(place)` in `light_bake.gdshaderinc`, used by `ground`, `still`, plants and the inner world. In the game it goes through `SharedLook` (LL-108), and `body` needs it too.
- Fog and ambient light follow the camera's own day. Fog must stay thin (0.0005) or the dark half greys: better, fog by place in the shaders.
- Cost, Medium, one spot, no enemies: 68 to 198 draws, 135 to 298 thousand triangles (Astravale to 383 and 363). The inner world is 71 thousand of them and can lose half.

## Build order
1. **Conquest for any land:** `AstraWar` (1,776 lines) reads `AstraLand` directly. Give it the land's layout instead, with Astravale's tests unchanged. Nothing else starts before this.
2. The land, six regions, the tower, the inner world; the day by place in every shader; bake.
3. The Eyelid in the rules: waking, ward-stones, the clock on the HUD and the lit half on the map.
4. The Sleepers and the Lidkeeper, to DEC-012; stone and waking.
5. Gifts, arrival, bots, sounds, music, menus, Valencian, balance, tests and a LAN mode.

**Risks:** the change to `AstraWar`; day and night by place on creatures, plants and weapons at 60 frames; reading distances in a land with no horizon.

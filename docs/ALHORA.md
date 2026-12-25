# Alhora: design and build state

**Status:** built on `dev` (23 Dec 2026, DEC-051), never played by a person. The third map of Times of Conquest (DEC-044), **Survive the Night**, with a final boss.

## The pitch
*Alhora*: an old southern city, and in Valencian "at the same time". A fleet came to conquer it; on the last night its Queen stopped the great water clock so that it would never fall. The desert buried it. Inside the clock that night goes on, and the Navy, looking for more of the broken star, has wound it up again.

## The clock
The same streets twice: **now**, ruins under the sand, and **then**, the last living night. The clock turns for everyone together: a look at the living city for `INTRO` seconds, then `NOW_TIME` 90 and `THEN_TIME` 60, six turns before `FINALE` (8:30). For the last `WARN` seconds the other time shows as pale outlines, and the HUD warns whoever stands where a wall is coming. Nobody is left in a wall: whoever is, steps out (`_out_of_the_wall`). The dead of one time go with it; only the Hour-Eater (5:20) is in both, with its wounds.

## What is done then stays done
| Deed, then | How | Now | The Queen loses |
|---|---|---|---|
| The sluices, in the House of Water | Stand by each of the two, `SLUICE_TIME` | Fountains heal, in both times | Her sandstorm (act 2) |
| The crypts, in the south | Stand by the door, `CRYPT_TIME` | Fewer come | Her guard |
| The caravan's chest | Carry it to the well, and dig it up now | The Queen's Scimitar, a rare weapon, two potions | Her shield |
| The great mirror | Stand by it, `MIRROR_TIME` | A beam burns round the square | The dark; in her fight the beam is on her |

Work needs peace: nobody nearer than `DEED_QUIET`. Two at it go twice as fast.

## The Last Queen
At 8:12 the clock calls to the Palace; at 8:30 she comes. Act 1, then: a swordswoman. Act 2, now: a colossus of sand and tile. Act 3: both times at once, parted along the clock's hand, which goes round the hall knee high: jump it. There is no dawn while she stands; when she falls it comes in nine seconds.

## Where things are
Layout `scripts/alhora_land.gd`; both cities `scripts/map/map_alhora.gd` (`AlhoraTimes.part` builds each); the two times, their solids, cells of the grid, light and the look of a turn `scripts/alhora_times.gd` (`World.times`), with `turning.gdshader`, `still.gdshaderinc` and `time_ghost.gdshader`; the night, deeds and Queen's acts `scripts/alhora_night.gd` (a `LandRule`), its numbers the constants at the top; enemies `alhora_mind.gd`, `alhora_gear.gd`, `alhora_models.gd`. Checks: `tests/two_lands_checks.gd`, LAN mode `alhora`.

**Two baked lights:** `tools/bake_light.py alhora` makes `alhora.res` and `alhora_then.res`; `LightBake.prepare` readies both and `wear` swaps them during the turn. Traps: `tests/crawl.tscn` with `TIME=0` and `TIME=1`.

## Rules learnt in building it
- What is solid changes at once when the clock turns; what is seen changes as the ring passes.
- The mirror's beam came at the player's eyes in the finale: it is thrown down from the clock's face, over their heads.
- Only she is in the finale: everything else is released (`_summon`).

## Balance (simulated players only, 23 Dec)
One player, Easy and Normal, ten matches: eight reached the Queen, four of those her second act or later, one beat her (at 15:28). Her health is 6,200 before scaling (Venadora's 7,200, but she has three acts). Tile Scorpions were the first killer: none come on the clock's first turn, and no more than one above the number of players at once. From the call to the Palace nobody new comes, and the hall has something to eat.

## Not done
Unmeasured on a phone: the frame at a turn, both cities' memory, the frame rate in the living city.

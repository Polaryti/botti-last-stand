# The next two maps of Times of Conquest: proposal

**Status:** proposed to Mario on 23 Dec 2026, **nothing approved, nothing built**. He asked: "Think about the next two maps in the expansion: there should be a 'Survive the Night' (with a final boss) and a 'Defend the Fort'." Do not build before he chooses. When he does, each map gets a brief of its own (as `docs/ASTRAVALE.md`) and a DEC entry, and this file goes.

## The line through the expansion
Take, live through, hold. **Astravale** is taken (Conquest). **Alhora** is where somebody else's conquest never ended (Survive the Night). **Gelmar** is what must now be held (Defend the Fort). Noon, a lamp-lit warm night, a white cold night: three places no other map looks like (there is no desert and no snow in the game).

---

## Recommended 1: Alhora, the city in two times (Survive the Night, boss)
**Alhora** sounds like an old southern city, and in Valencian it means "at the same time", which is what the city is.

**Story.** Long ago a fleet came to conquer Alhora. On the last night its Queen stopped the great water clock so that the city would never fall. The desert buried it, and inside the clock that night still goes on. The Navy, looking for more of the broken star, wakes it.

**The idea.** The same streets exist twice. **Now:** dunes under the moon, broken arches, blue tiles in the sand. **Then:** the city whole, with lamps, running water, orange trees and its guard. The clock turns for everyone together: 90 s now, 60 s then, four times in ten minutes. A wall that stands then is a gap now, and the other way round, so ways open and close and each time has enemies of its own.

**What makes it a game and not a trick: what you do then stays done.** Each time the city lives there is time for one deed, two for a good party, of four:

| Deed, then | Now | And the Queen loses |
|---|---|---|
| Open the sluices of the House of Water | The fountains run and heal | Her sandstorm |
| Bar the crypts | Far fewer come from the south | Her guard, called up from below |
| Hide the caravan's chest | It is there, with rare arms | Her shield |
| Light the great mirror | Its beam burns what crosses the square | The dark she fights in |

Order matters, and the end of the night is what you made of it.

**Enemies.** Now: the *Sandbound* (gathers itself again unless its tile mask is broken), the *Tile Scorpion* (hunts under the sand, seen by its ripple), the *Mirage* (strikes from where it is not). Then: the *Lamp Guard* (sees what its lantern lights, so stay out of the light), the *Astrologer* (a ring in which you are slow). In both: the *Hour-Eater*, a miniboss that keeps in one time the wounds given in the other.

**The boss, the Last Queen,** at 8:30 in the palace of the water clock. Act 1, then: a living swordswoman and her court. Act 2, now: a colossus of sand and tile with her inside, whose cracks are where you wounded her in act 1. Act 3: the clock breaks and both times come at once, half of the hall in each, moving. When she falls the clock runs, and the city sees its first dawn before it fades.

**Against confusion** (a rule from Campanara and Astravale): one thing to know on screen, a clock with how long this time lasts; ten seconds before the turn, the outlines of what is about to be there; nobody is ever left inside a wall.

**Unlike** Port Vael, where the tide takes ground away: here the ground stays and the city, its enemies and its past change.

**How it can be built.** One land, two sets of buildings merged apart, only one drawn; both solid on separate physics layers, so the turn is a change of mask and not of bodies; two `PathGrid`s; two light bakes swapped once at the turn (`SharedLook.set_now`, LL-108). Risks: memory of two bakes, the hitch at the turn, bots' paths across it. First step: a grey street that turns, measured on the phone.

---

## Recommended 2: Gelmar, the fort on the ice (Defend the Fort)
**Gelmar**: *gel* and *mar*, ice and sea.

**Story.** The Navy has carried a piece of Astravale's star to its winter harbour, a star-shaped fort in the middle of a frozen sea. Others tried to conquer that sea before, and every one of their armies is still under the ice. The star's warmth is waking them, in the order they came.

**The idea: you decide where they come from.** The fort has three gates and ice on every side. Its three great guns can break the ice before a gate: whatever stands there goes under, and nobody walks that way for a minute, until it freezes again. The siege turns to the other gates. Break it early to buy time to mend a gate, or late, with a whole warband on it.

**Four armies, four sieges** of about two and a half minutes, each closed by its captain:

| Army | How it attacks | What beats it |
|---|---|---|
| The Bronze Legion | A slow wall of shields to one gate | Guns, blasts, or a sally by the small doors, from behind |
| The Horse Lords | Riders circling, shooting whoever is on the walls | Break the ice in their path |
| The Longships | Boats dragged over the ice; ropes up the walls, no gate needed | Cut the ropes, fight on the walls |
| The Winter King | Mammoths as rams, giants that throw ice, and borers that come up inside | Everything you have left |

No final boss, as asked: the Winter King is a captain like the others, and dawn ends it.

**Unlike the three forts there are.** The Fort is four gates and wood; Mist Bastion three climbs and three soldiers' posts; Thalys a god who comes for the horn. Here the ways in are yours to open and close, and the siege is a different one every few minutes.

**How it can be built.** `Fort` as it is (gates, wood, heart, doors); the ice as cells that open and shut (`LightBridge` does it on Astravale); climbing as the Bell-Silencers climb; the Navy's soldiers on the walls. White at night is bright: snow by the moon, an orange fort, blizzards that shorten sight for half a minute. Easier than Alhora, and could come first.

---

## Others, for the Night
- **The Island that Breathes:** the island is alive, and wakes as the night goes on: the ground tilts, geysers are its breath, its parasites hunt you. The boss is the island itself, fought on its head.
- **The Theatre of Masks:** a drowned opera house whose stage changes every two minutes: a wood, a storm at sea, a battle. Its Playwright writes you into each scene, and comes on at the end.

## Others, for the Fort
- **The Walking Fort:** a fortress on the back of a colossus crossing a wasteland to the sea; they board it while it walks. The most spectacular, and near two ideas already passed over: the flagship as a moving base (DEC-038) and Last Light's barge.
- **The Chain Bridge:** a fortress-bridge over an abyss, attacked from both ends and from below; sections of it can be dropped with whoever is on them.

## Claude's defaults unless Mario says otherwise
Alone, co-op and bots; never versus. Each with music of its own, a weapon to find, a Map Upgrade like the other islands', and its place in the lists of the Night and of the Fort, on a chart of the expansion. Both earn the Magitechian (`Game` unlock by the expansion's maps).

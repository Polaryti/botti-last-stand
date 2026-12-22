# Astravale: design and build state

**Status:** built on `dev` (22 Dec 2026), not released, never tried on a phone. Mario chose the territory, the mode (Conquest) and the story from four options each, and approved the defaults: matches of 12 to 16 minutes, and losing by the shared resolve. **The expansion's name is his and not decided: no text in the game, the changelog or the README may give it one** ("Astravale" is the land's name, and is fine).

## Build state
- **Built:** the land (steps 1 to 5 below) and step 6: music (three stems), 48 sounds, two weapons (Warden's Glaive, Lumen's Hoop), the Magitech upgrade Falling Star (feat: take Astravale), Codex, end screens, atlas, loading view, map screen, minimap, bots, co-op, Spectator, baked light.
- **Where:** layout `scripts/astra_land.gd` (all of it, as data); land and buildings `scripts/map/map_astra.gd`; what moves `astra_sights.gd`; bridges `light_bridge.gd`; the war `astra_war.gd`; its numbers are the constants at the top; hazards `astra_hazards.gd`; HUD `astra_hud.gd`; guardians `astra_models.gd`, `astrarch_model.gd` (looks), `astra_mind.gd` (behaviour), `astra_beam.gd`. Sounds `tools/make_astravale_audio.py`. Icons are SVG, drawn by hand.
- **Differs from the brief:** a region lost comes back with **one** ward-stone, not three; the flight is 48 to 78 s (a choice from second 14, made by second 64); the garrison is three soldiers dropped as a strike lands.
- **Pace, by a simulated middling player** (`LL-092`; it aims late, dodges by chance and walks the war's own routes), alone: six final matches, five of them on Normal, of 13 to 23 minutes; four won, two lost to the Astrarch, 5 to 11 falls each. With three bots, 9 min. A person should be quicker; nobody has played it yet. Levers, in order: `GARRISONS`, `STRIKE_EVERY`, `HOLD_TIME`, `DEATH_COST` (`AstraWar`), the Astrarch's `hp`.
- **Not built:** versus modes here (not asked for).

## The pitch
The Brass Armada has held Campanara and now flies on, past the edge of the chart, to a continent nobody has sailed to because it does not touch the sea. Long ago a star fell on Astravale and never finished falling: it hangs broken over the land, and the land broke with it into pieces that float. The people who lived there learned to build with its light. They are gone; what they built still obeys its last order, and lets nobody land. The Armada means to take the continent. So do you.

It is where the Magitechian's craft comes from: finishing a match there, won or lost, opens the class.

## The land
A ring of six floating regions round a seventh, about 360 m across, over a sea of cloud. Bridges of light join them, and light only when both ends are awake. Violet and gold twilight from the broken star, so it is the brightest map so far; no other place in the game has that light. Falling costs you: you are caught by an Armada canopy and set down at the nearest region that is yours, hurt.

| Region | What it is | What it gives while it is yours |
|---|---|---|
| **The Sky Quay** | Docks for ships that sailed the air, cranes still turning | A mooring: you come back here, not at the ship, and supplies land every minute |
| **The Singing Orchard** | Rows of crystal trees that ring when struck; a struck tree bursts | Mist and abilities come back 25% faster |
| **The Rune Foundry** | A forge of moving floors and hammers of light | Everyone's weapons hit 15% harder |
| **The Mirror Lake** | Still water that shows a sky that is not there; you jump three times as high over it | Counterattacks are shown on the map 20 s sooner |
| **The Sleeping Court** | Rows of statues, some of which are guardians | Four of them wake and fight for you |
| **The Observatory** | A tower climbed by wells that lift you | A gunship: call a broadside where you look, every 60 s |
| **The Orrery** | The capital: a palace inside a turning model of the heavens | Opens when four of the six are yours. Take it and Astravale is taken |

## Conquest, the mode
Alone with an Armada squad, or in co-op. 12 to 16 minutes.

1. **The flight (90 s).** Aboard the flagship with the crew. Glasswings and a sky-ray attack: man the deck guns or fight at the rail. The captain unrolls the map; you choose one of three regions to drop on (in co-op, a vote).
2. **Taking a region.** Break its three ward-stones, each in a place of its own, then raise the Armada's standard and hold it for 30 s. Its guardians fight differently in every region, using what is there.
3. **The war map.** From a region you own you may cross to any neighbour. Which order, is the strategy: the Foundry early hits harder, the Lake early keeps what you take.
4. **They strike back.** From the second region on, an attack falls on one you own about every two minutes. A garrison holds it for a while; go back and help, or lose it and what it gave.
5. **Resolve.** The Armada's will to fight, 100 at the start. A fallen player costs 10, a lost region 15; taking one gives back 10. At 0 it withdraws and the match is lost. There is no clock to sit out, but the star grows brighter each minute, and so do they.
6. **The Orrery.** Four regions open it. Inside is the Astrarch.

## Who holds it
Porcelain, gold and light, never undead and never clockwork, each to the DEC-012 checklist.
- **Warden:** the line infantry. A tower shield of light in front; strike it from behind or break the shield.
- **Lumen:** an archer whose beam is drawn a second before it burns. Step out of the line, or put a pillar in it.
- **Glasswing:** flocks of cut-glass birds that dive in turns and shatter.
- **Prism:** steps apart into three images; only one casts a shadow.
- **Cantor:** never fights. While it sings, broken guardians rise again: silence it first.
- **Colossus** (miniboss): climbs together out of the pieces of the region itself; its joints are what you hit.
- **The Astrarch** (boss): the last ruler, who became the thing that keeps the order. Three acts as the orrery turns round the fight: planets to shelter behind, then a sky that tilts which way is down, then the star itself.

## With you
The Armada's four soldiers from Campanara, its ships and canopies, and a captain on the flagship who speaks once at each turn of the battle.

## Build order (each step playable on `dev`)
1. The land: seven regions, light bridges, twilight, the fall and the canopy. Baked light, map screen, benchmark entry.
2. Conquest: ward-stones, standards, benefits, counterattacks, resolve, its place in the menus, bots, co-op.
3. The flight and the drop.
4. Warden, Lumen, Glasswing. Then Prism, Cantor, Colossus.
5. The Orrery and the Astrarch.
6. Music and voices, two weapons found there, rewards, Codex, end screens, balance, the full checks.

## Known risks
- Floating regions and pathfinding: The Mists already does this (`MapIslands`, `MistPortals`); light bridges must open and shut cells cheaply (`PathGrid`, LL-083).
- "Which way is down" in the last fight must be a trick of force and camera, not of physics.
- The brightest map with the farthest sight: merge and measure from step 1.

## Still Mario's to say
The expansion's name; whether versus modes come here; everything about how it feels on a phone.

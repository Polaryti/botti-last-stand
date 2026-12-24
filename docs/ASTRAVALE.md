# Astravale: design and build state

**Status:** built on `dev` (22 Dec 2026), rebuilt in its look, music, difficulty and landing after Mario's first match (23 Dec, DEC-040), not released. Mario chose the territory, the mode (Conquest) and the story from four options each. The expansion is **Times of Conquest** (DEC-044); "Astravale" is the land's name, and "Conquests of the Magitechian Navy" his title for the screen where a land to conquer is chosen.

## Build state
- **Built:** the land, the war, the flight, seven guardians, the Astrarch, music (three stems), 48 sounds, two weapons (Warden's Glaive, Lumen's Hoop), the Magitech upgrade Falling Star (feat: take Astravale), Codex, end screens, its own chart (`WorldAtlas.CONQUESTS`), loading view, map screen, minimap, bots, co-op, Spectator, baked light.
- **Where:** layout `scripts/astra_land.gd` (all of it, as data: `rim` cuts the plates, `relief` raises the hills, `off_the_ways` keeps the bridges' mouths level); land and buildings `scripts/map/map_astra.gd` (groves `grown`, ruins, thirteen falls); what moves `astra_sights.gd`; bridges `light_bridge.gd` with `slab_bridge.gdshader`; the war `astra_war.gd`, its numbers the constants at the top; hazards `astra_hazards.gd`; HUD `astra_hud.gd`; guardians `astra_models.gd`, `astrarch_model.gd` (looks), `astra_mind.gd` (behaviour), `astra_beam.gd`. Daylight: `World.daylight`, `_astra_look`, the `astra` branch of `sky.gdshader`, `cloud_sea.gdshader`. Sounds `tools/make_astravale_audio.py`; music `tools/make_music.py` (`astra_score`, 132 BPM). Icons are SVG, drawn by hand.
- **The landing:** the choice opens at second 2 and is made as soon as everyone has voted (from second 3), by second 15 at the latest; 8 s to turn in; the leap within 3 s; the canopy drops at 11 m/s and brakes near the ground. A test phone that voted at second 4 stood on the ground at 15.4 s; it used to be past 50.
- **Difficulty** (Mario: "far too easy"): each region taken gives the rest `MIGHT_HP` and `MIGHT_DAMAGE`; larger garrisons; guardians come in pushes at `PUSHES` of a standard's raising; two answer each ward-stone broken, and a Colossus the last one from the third region on; strikes sooner, larger, and with a Colossus or a Skyray. **By simulated players** (LL-092), alone on Normal: with the numbers as they are, players of skill 0.9 took two to four regions and fell 7 to 12 times; one in four reached the Astrarch and none won inside 24 minutes (the version before: four in six won). They have no friends, never call the broadside well and walk into the same strike twice, so a good person does better, but how much better nobody knows yet. **Since then, alone only** (DEC-045): no strikes at what is taken, weaker and fewer guardians, cheaper falls. Again by simulated players on Normal: skill 0.9 won once in 16:28 as a Ranger and stood before the Astrarch at 24:00 as Infantry with 48 of resolve; at 0.7 both classes reached the Astrarch; a Monk of 0.8 ran out after three regions; the Magitechian won in under 10 minutes. Levers, in order: `GARRISONS`, `MIGHT_*`, the strikes' `many`, `STRIKE_EVERY`, `HOLD_TIME`, `DEATH_COST`, the Astrarch's `hp`.
- **Not built:** versus modes here (not asked for).

## The pitch
The Magitechian Navy (the Brass Armada of Campanara) flies on, past the edge of the chart, to a continent nobody has sailed to because it does not touch the sea. Long ago a star fell on Astravale and never finished falling: it hangs broken over the land, and the land broke with it into pieces that float. The people who lived there learned to build with its light. They are gone; what they built still obeys its last order, and lets nobody land. The Armada means to take the continent. So do you.

It is where the Magitechian's craft comes from: finishing a match there, won or lost, opens the class.

## The land
One continent, broken: six plates round a seventh, about 380 m across, their torn faces set close over a rift, on a sea of cloud. It is noon, the only day in the game: blue sky combed with cirrus, green hills, pale stone, pink and gold groves, water falling off the edges into the cloud, and the broken star burning overhead. That is what keeps it from looking like The Mists (dark islands, violet, bridges of light): **do not bring violet, night or glowing bridges back here**. Bridges are stone slabs that hang loose under the rift until the regions they join are taken, then rise and lock. Falling costs you: a canopy catches you and sets you down at the nearest region that is yours, hurt.

| Region | What it is | What it gives while it is yours |
|---|---|---|
| **The Sky Quay** | Docks for ships that sailed the air, cranes still turning | A mooring: you come back here, not at the ship, and supplies land every minute |
| **The Singing Orchard** | Rows of crystal trees that ring when struck; a struck tree bursts | Mist and abilities come back 25% faster |
| **The Rune Foundry** | A forge of moving floors and hammers of light | Everyone's weapons hit 15% harder |
| **The Mirror Lake** | Still water that shows a sky that is not there; you jump three times as high over it | Counterattacks are shown on the map 20 s sooner |
| **The Sleeping Court** | Rows of statues, some of which are guardians | Two of them wake and fight for you |
| **The Observatory** | A tower climbed by wells that lift you | A gunship: call a broadside where you look, every 60 s |
| **The Orrery** | The capital: a palace inside a turning model of the heavens | Opens when four of the six are yours. Take it and Astravale is taken |

## Conquest, the mode
Alone with two soldiers of the Navy beside you, or in co-op, with the same two however many you are (`SQUAD`; Mario, 24 Dec: "less allies at Astravale"; before, four alone, more in company, four of the Court and three dropped at each strike). `ALONE_FEWER` came down with them, 0.75 to 0.65, and simulated players do as they did.

1. **The flight (about 15 s).** Aboard the flagship with the crew, Glasswings at the rail. You choose one of three regions to drop on (in co-op, a vote).
2. **Taking a region.** Break its three ward-stones, each in a place of its own, then raise the standard and hold it for 40 s. Its guardians fight differently in every region, using what is there.
3. **The war map.** From a region you own you may cross to any neighbour. Which order, is the strategy: the Foundry early hits harder, the Lake early keeps what you take.
4. **They strike back**, with two or more players only (DEC-045). From the second region on, an attack falls on one you own every two minutes or so. A garrison holds it for a while; go back and help, or lose it and what it gave.
5. **Resolve.** The Armada's will to fight, 100 at the start. A fallen player costs 10, a lost region 20; taking one gives back 15. At 0 it withdraws and the match is lost. There is no clock to sit out, but every region taken makes the others stronger.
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

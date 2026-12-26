# Tornada: design proposal

**Status:** a proposal of 26 Dec 2026. Nothing is built and nothing starts until Mario says so (questions at the end). His words: "It should be the capital of the Magitechnian Empire, where the characters are returning from a conquest in their airships and a portal opens up from the Mist, from which emerges a civilisation of beasts (like the Chaars from GW2) with a high level of (non-magical) technology; they shoot down the airship you're in, it crashes, and the game begins. It will be a campaign, but some districts will already have been conquered by the Chaars, whilst others remain under Imperial control."

*Tornada*: Valencian for coming home. The five conquests were theirs; this one is yours to undo. It is a **Conquest** turned about: the ground was ours this morning.

## The city
White stone, broken-tile mosaic, iron and coloured glass, after Valencia's own markets and stations of 1910, with crystal and gold for its magic. It climbs a hill in three rings, cut by a canal, with a tram that runs on light. Seven districts, each told from afar by its skyline and its colour:

| District | As the match begins | What it gives whoever holds it |
|---|---|---|
| **Avenue of Triumph** (the crash) | Nobody's | Where you begin. The wreck gives weapons and shelter |
| **The Arsenal** | Empire | Musketeers go with you; a walking engine every two minutes |
| **The Academy** | Empire, under siege | One power more for everyone |
| **The Glass Market** | The front runs through it | Food, potions and arrows |
| **The Crystal Works** | Beasts | Magic burns brighter: abilities ready sooner. The tram runs again |
| **The Air Docks** | Beasts | A gunship you call down on a place |
| **Crown Hill** | Empire, the last | If it falls, you lose |

The city shows who holds it. Theirs: scaffolds of iron, coal smoke, red lamps, bells taken down. Yours: windows lit, the tram moving, bells. Taking one back changes it before your eyes.

## The enemy: the Ferrals
From *ferro* (iron) and *feral*. Our own people, not the Charr: no horned cats, no four ears, no legions. A nation of many beasts, each with its trade, who have never had magic and are proud of it. They have coal, steam, springs and black powder, and everything they build is loud. They come for a reason: every conquest of the Navy opened the Mist a little more, and it was their home it opened under.

- **Hyena grenadiers:** throw in threes, laughing before each.
- **Boar bulwarks:** a riveted shield that vents steam; strike when it does.
- **Hare marksmen:** a glint and a red thread show the shot before it comes.
- **Badger engineers:** put up guns and pylons. Always the first to go for.
- **Weasel sappers:** run for your gates with a charge on their back.
- **Ox breachers:** walk through walls that can break.
- **Otter riders** on two-wheeled motors, along the avenues.
- **Minibosses:** the *Land-Crawler*, a tank with a crew you can drive out of it; the *Quartermistress*, a she-bear with a cannon for an arm.
- **Boss: Marshal Karrag,** an old rhinoceros in a suit of steam, on the *Overture*: a train as long as a street that comes out of the portal.

**Dampers:** iron pylons that ring like a struck pan and put out magic around them: Mist does not come back and abilities take longer. Break them, or fight by steel. It gives a reason to bring any class, not only casters.

## A match (about 14 minutes)
1. **Coming home (45 s, played).** You stand on the flagship's deck over the lit city; crowds wave, there are fireworks, and you can walk and wave back. The sky tears. The first shells hit the ships beside yours. Hooks land on your rail: fight the first boarders on a deck that begins to tilt. It goes down through the glass roof of the station and stops in the Avenue. After the first time, a button skips it.
2. **The front.** You choose which way to go, as on Astravale. A district is taken by breaking its two pylons and holding its square. The Ferrals attack too: every 100 seconds they march on a district beside theirs, and it is lost if nobody goes. The map shows the line moving.
3. **The Overture.** When you hold five districts, or at 10:00 whatever you hold, the train comes through and shells the city from its rails. Board it, put out its three boilers, face the Marshal on the engine, and send it back through the portal, which shuts behind it.

You win by shutting the portal; you lose if Crown Hill falls. What you hold at the end decides how hard the train is.

## The campaign
Proposed: **the front is remembered.** A battle won or lost leaves the line where it was, and the next match on Tornada begins from there. Freeing the whole city takes three or four battles, ends with the Overture, and gives a reward of its own; then it begins again, harder. In Co-op the host's front counts. A quick match with a front of its own stays on offer.

## What it brings, as every map does (DEC-068)
- **Magitechian upgrades,** one for freeing the city and one for the campaign: *Black Powder* (one attack in so many is a charge that sticks and goes off) and *Damper* (enemies near you cannot use their special attacks for a moment).
- **A Map Upgrade:** *The Tram Drivers*.
- Its painted picture, its chart, its music (brass and drums against bells), its own weapons to pick up: a hand mortar and a steam lance.

## How it would be built
On what Astravale and Endins share (`ConquestLand`, `AstraWar`): regions, holds, allies, the chart, voting where to land. New: districts that change hands both ways, a city drawn twice and mixed by who holds it (as Alhora's two faces are, in one shader), the deck and the fall (Campanara's ships), the train (Rodamón's moving ground). In four rounds, each playable: the city and its two faces; the Ferrals; the front and the campaign; the arrival, the train and the Marshal. Budget as Endins: no more drawn at once than its Sunflowers.

## Questions for Mario
1. The campaign: does the front carry over from one match to the next, or is each match whole?
2. The names: *Tornada* for the city, *Ferrals* for the beasts?
3. Can the Empire lose for good (Crown Hill falls and the campaign starts over), or is it only that match?

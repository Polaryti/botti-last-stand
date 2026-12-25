# Campanara: design brief

**Status:** playable on `dev` (DEC-030; built 14–20 Dec 2026 on Mario's go, "do all the steps"). What is built and what is not is in "Build state" at the end.  Mario's brief: the last map of the Archipelago expansion. It is an island where traditional craft meets steampunk, full of bells and bell towers, with a 10-minute Survive the Night and no final boss. Through the night, the tribes of the islands already seen fight a steampunk Armada that is on the players' side. Its airships fly round firing, as in Guild Wars 2, and players can board one in flight. The music is battle music dominated by bells. Mario said "be ambitious". Claude proposed the concept and Mario answered its questions the same day (end of this file). Points marked **(Claude default)** are Claude's, open to change. Building starts only on Mario's go. Numbers marked *start* are starting values for tuning, not commitments.

## The pitch

The merchant ship sails on from Selvaria into gunfire. Campanara is the island of the bell-founders. Their bells were cast to ring the old gods into silence, and every forgotten god of the Archipelago was forgotten under them. Now all those gods' followers have landed at once: the drowned of Port Vael, Fontanova's cult and mutants, the feast-folk of Thalys and Selvaria's hunt. They have come to silence the last bells and wake their gods. Against them come the bell-founders' own airships, the **Brass Armada**. Their hulls are built of oak and their engines are cast of bell-metal. The players' merchant ship sails into the middle of a pitched battle that is already lost on one side of the island and still holding on the other. No god comes. The enemy is everything the expansion has thrown at the party, all at once, for ten minutes. At dawn every bell on the island rings together.

- **Place:** the large north-east spot on the sea chart, kept for "a later island" (DEC-022; `WorldAtlas.UNCHARTED[0]` 0.78, 0.3). `LINKS` gains `["selvaria", "campanara", false]`. With it the chart has no uncharted islands left, except the small one at (0.62, 0.14), which stays on the horizon **(Claude default)**.
- **Modes:** Survive the Night and Co-op only, like Selvaria (`Game.ARCHIPELAGO_MAPS`; never `VERSUS_MAPS`).
- **Night:** 10 minutes (`Game.night_length` 600). **No final boss:** `Director.requires_regent` must not hold here, so dawn comes on the clock.
- **Theme:** traditional and steampunk blended, never one on its own. Whitewashed walls and terracotta roofs carry brass pipes. Stone campaniles hold clockwork. Halberds are carried beside steam rifles.

## The island

About 320 m across (Selvaria is 280 m), so the airship routes have room. Real elevation (DEC-012): the land climbs from both coasts to the Carillon's hill in the middle. North is -Z. The front runs from the Armada in the west to the tribes' beaches in the east.

- **Founders' Cove (west):** a sheltered beach under the Mooring Fields, where the merchant ship runs aground at the start, under the Armada's guns.
- **The Mooring Fields (west):** the Armada's camp. Three mooring masts stand on old stone bases, with lattice steel and brass winches above them. There are tents, field kitchens, powder crates and coal heaps. A barricade line of carts and boiler plates marks the Armada's last ground. The ferry moors here.
- **The Old Town (centre-west), the first front:** whitewashed houses, terracotta roofs, stepped lanes, laundry lines, a market square with a fountain and street barricades. In it stands the **Old Campanile**, the oldest tower, open-arched, with one great bronze bell.
- **The Carillon (centre, on the hill), the landmark:** a cathedral with a clock tower about 45 m tall, seen from everywhere, like the Heart Oak.
  - Its four **clock faces show the night's real time**: the hands are the HUD clock, so the tower is the clock.
  - Two bronze **jacquemarts** (clockwork bell-strikers, a real medieval tradition) step out and strike the minute bell **every minute**. That toll is the island's heartbeat.
  - Its open belfry holds a **carillon of many bells**, plus the Great Bell.
- **The Foundry (north):** the steampunk heart of the island. It has glowing casting pits, furnaces with sparking chimneys, gantry cranes, steam hammers, pipes and vents, and a half-cast giant bell in its mould. It also has its own tower, the **Foundry Belfry**. *Compline* falls here at 6:00 (below).
- **The Bell Ridge (north-east):** a ridge of old windmills hung with wind-bells, and the **Ridge Belfry**. From the ridge the whole battle can be seen.
- **The Harbour of the Tribes (east):** the beaches where the tribes landed. Their ships burn in the shallows: a drowned galleon of Port Vael, Fontanova's purple-sailed cult barges, a Thalys merchant cog and Selvaria's longboats. Each tribe has a war camp under its god's standard. The **Harbour Belfry** is a lighthouse with a bell. At the start the tribes hold it.
- **The Terraces (south):** vineyards on terraces down to sea cliffs, and the **Hermitage**, a clifftop chapel with a small bell.
- **The hidden place** (DEC-012 asks for one): the **Clock Room**, inside the Carillon behind its clock faces, among the turning gears of the great clock. It is locked by the island's own mechanic: it opens only while all five towers ring at once. Inside are a rare weapon and a relic for the match (below).

## How it plays: the battle for the bells

### 1. The front

The island is cut into **six sectors** from west to east. Each one is held by the Armada, held by the tribes, or **contested**. The host keeps that score (`CampanaFront`, new): each sector has a hold value from -1 to +1, moved by:

- the Armada's soldiers and the tribes' warbands fighting in it;
- the players' kills there;
- towers rung or silenced;
- gunship broadsides.

The front decides where the tribes come from and where the Armada musters. Enemies come at the contested sectors, not all round the players. Contested sectors are where the real bodies fight, near the players.

Phones cannot run hundreds of bodies (`Game.max_live_zombies` is 14 to 19). The pitched battle is therefore drawn in two layers:

- **The near battle:** real pooled `Zombie` and `Ally` bodies within about 40 m of the players, fighting each other and the players.
- **The far battle** (`FarBattle`, new): everything along the front beyond that. It is drawn cheaply:
  - two crowds of shapes in `MultiMesh`, marching, clashing and falling (brass lanterns and blue coats for the Armada; torches and the gods' coloured glows for the tribes);
  - musket flashes, cannon smoke, shell bursts and arcs of burning arrows;
  - a distant battle sound placed where the front actually is.
  
  It follows the hold values, so a sector that is falling *looks* like it is falling, from any hill.

### 2. The bell towers

There are **five towers** (Old Campanile, Foundry, Ridge, Harbour, Hermitage) and the Carillon. A tower is either **ringing** or **silent**.

- **Ringing a tower:** stand at its bell rope, with no enemy within *start* 6 m, for *start* 8 s. Each player speeds it, up to two, like kindling a lodge (`SelvaHunt.KINDLE_MOST`). It is not a button, so it works the same for bots.
- **A ringing tower:**
  - its peal **staggers enemies** within *start* 12 m, and again with every peal (every *start* 20 s);
  - it **rallies the Armada** in its sector (they hit harder);
  - it **draws the gunships**, which favour its sector;
  - it pushes its sector's hold towards the Armada.
- **Silencing a tower:** the tribes send **Bell-Silencers** (new enemy, below) to climb towers and muffle the bells. A tower they reach goes silent. Its sector starts to fall, and the far battle shows it falling.
- **The night's state** is the number of towers ringing. More ringing means fewer enemies come and the Armada pushes east. Fewer means the tribes press.
- **No loss condition (Claude default).** Survive the Night stays Survive the Night.
- **The minimap and map** show the six bells: gold for ringing, grey for silent, blinking while a Silencer climbs.

### 3. The airships of the Brass Armada

The Armada's airships are oak hulls under long gas envelopes, with side propellers and rudder fins, like Guild Wars 2's. They are named after the hours rung by bells:

- ***Vespers*, the ferry:** the airship players board.
- ***Matins* and *Compline*, the gunships.**
- ***Lauds*, the flagship:** it comes at dawn, as Lauds is the dawn prayer.

**Every route runs on the night's clock**, like Fontanova's tides (`FontaRites`). Every phone computes the same ship in the same place without a single network message. Only the gunships' targets and the moment *Compline* falls are sent by the host.

**The gunships** circle over the front.
- Every *start* 18 s a gunship picks the thickest knot of the tribes near the front.
- **Tell:** its gun ports open along its side, then smoke puffs from them. Brass-orange circles are marked on the ground (`MistSeal`, new style `BROADSIDE`).
- About 2 s later the shells land on the circles.
- The shells hurt only the tribes. A player under one is pushed but takes no harm **(Claude default)**.
- At night each gunship sweeps a **searchlight** (an emissive cone and one real light) over the battle.

***Vespers*, the ferry, runs a loop:**
- *start* 20 s moored at the west mast (a gangway down);
- 40 s east over the Old Town and **past the Carillon's belfry at bell height**;
- 15 s hovering low behind the tribes' lines at the Harbour, with its rope ladder down;
- 45 s back by the south, over the Terraces;
- 120 s for the whole loop, five loops in a night.

**Riding *Vespers*:**
- **Boarding in flight:** the rope ladder trails under the ship. On its low passes it drags just over marked meadows and roofs. Touch it and you grab it and climb to the deck (*start* 2.5 s, open to attack).
- **On deck** you walk in the ship's own frame, so a moving deck feels steady. You can fight, and you can man its **two swivel guns** (aim with the camera, explosive shells, they overheat).
- Flyers of the tribes attack the ship, and **Kite-Raiders** (below) land on the deck.
- **Leaving:** ride to either end, or jump off anywhere. An Armada **drop-canopy** opens and you float down, steering. You take no fall damage. This lets a party drop onto a tower behind the tribes' lines **(Claude default)**.

### 4. The night in acts: a toll every minute

The jacquemarts strike every minute, and every toll moves the battle on. The tribes arrive one warband at a time, each from its own beach under its own banner, with its own music layer and sounds. The tribes join; they do not replace each other. Every minute is different, and the last minutes have everyone.

| Toll | What happens |
|---|---|
| 0:00 | **The Arrival** (Mario: by merchant ship). The players start on the merchant ship's deck, sailing out of the dawnless sea into Founders' Cove under fire. Shells throw up water round the hull, Pepperwings and Kite-Raiders harass the deck, and the airships pass low overhead with their guns firing. The island fills the view, with the battle already raging and the bells ringing. The players can fight from the deck. At *start* 0:35 the ship runs aground, and they jump down into the shallows and wade ashore into the fighting. Anyone still aboard when it grounds is set down in the shallows. |
| 1:00 | **The Line.** Three towers ring (Campanile, Foundry, Hermitage); the Ridge and Harbour are the tribes'. The Old Town is contested. **Port Vael's drowned and the Press Gang** come up from the harbour. |
| 2:00 | **Selvaria's Hunt** comes down from the Ridge's woods: Thralls, Beaters, Archers of the Hunt and the hounds. |
| 3:00 | **The feast-folk of Thalys**: Pipbursts, Ovenbacks, and Pepperwings in the air, going for the airships. |
| 4:00 | **Fontanova's procession** climbs from the south cliffs towards the Carillon: the cult and the mutant swarms. |
| 5:00 | **The Kite-Raiders** take to the sky. *Compline* is hit, and it trails smoke and lists. |
| 6:00 | **The Fall of *Compline*.** It comes down in flames into the Foundry yard: a crash the whole island sees and hears. Its wreck becomes a burning strongpoint. Its deck cannon still works, and players can man it. |
| 7:00 | **The Breach.** The tribes' **Godsbreaker Ram** (below) rolls on the Armada's barricades and then the Carillon's gate. |
| 8:00 | **Every tribe at once.** The Armada falls back on the Carillon hill. |
| 9:00 | **The Last Peal.** *Lauds*, the flagship, comes out of the west, all searchlights, and its first broadside clears the cathedral square. For this last minute, every tower that rings makes the Carillon's peal stronger. |
| 10:00 | **Dawn.** Every bell on the island rings at once, and the jacquemarts strike. The sun comes up out of the sea behind the tribes' burning ships, and the tribes break and run for them. The airships fire a salute. |

**Champions** (Mario: yes). Each warband brings its old island's miniboss as its champion, one minute after the warband lands, with its boss card (`Director.BOSS_CARDS`). The champions are Port Vael's Harbourmaster, Selvaria's Master of the Horn, Thalys's Polemarch (who led the siege there) and Fontanova's Hierophant. They are not gods, so there is still no final boss. Their numbers are retuned for a battle with allies **(Claude default)**.

## The Brass Armada (allies)

New `Ally` kinds, appended to the end of `Ally.KINDS` (their index travels between phones). Each one musters and fights like Mist Bastion's garrison (`Garrison`), but along the front: it holds its sector's line, fights what comes within reach and falls back as the sector falls. Like the Mist Soldiers, they belong to nobody and nobody is credited with their kills. Each needs its own model, poses, death and sounds (DEC-012).

- **Armada Musketeer:** long steam-rifle, goggles and a brass cuirass over a blue coat. They kneel in a rank and fire volleys.
- **Armada Halberdier:** the traditional arm: halberd, morion helmet and quilted coat. They hold the line in front of the musketeers.
- **Steam Grenadier:** the heavy. Boiler-backed armour, a piston hammer, and small bronze bell-grenades lobbed in an arc that stagger what they hit.
- **Armada Bellringer:** an unarmed engineer who runs to a silent tower to ring it. Escorting one is the quickest way to take a tower back.

## The tribes (enemies)

The tribes are mostly enemies that already exist, each brought in its old island's band (`Game.*_POOLS`, a new `CAMPANA_POOLS`). Mario chose all three new battle enemies, following DEC-024's lesson that an island needs creatures of its own.

- **Bell-Silencer:** a tribal sapper with a bundle of tar-soaked wool. He goes for a ringing tower, climbs its ladder and muffles the bell.
  - **Tell:** a black smoke trail and the dull thuds of his mallet.
  - Shot off the ladder, he falls. This needs the first enemy that climbs.
- **Kite-Raider:** a tribesman under a war kite of bone and sailcloth. He launches from the Bell Ridge, glides onto the roofs, the towers or *Vespers*' deck, and fights there.
  - Knocked off the deck, he falls.
- **Godsbreaker Ram:** a siege log under a hide roof, carved with every god's face, pushed by eight warriors from all the tribes. It is a moving objective, not a boss: kill the pushers to stop it, or bring a broadside down on it (the Signal Rocket below).

## Map weapons and the Clock Room

Winning Campanara unlocks **nothing permanent** (Mario). The Clock Room's weapon and relic are its hidden place (DEC-012), for that match only, as on Fontanova and Selvaria.

These follow Fontanova's and Selvaria's (map weapons found on the island). The names avoid the Bell Hammer (Mists) and the Flare Pistol (Port Vael).

- **Bellmouth Blunderbuss:** its muzzle flares like a bell. A cone of shot that staggers what it hits, with a ringing report.
- **Armada Signal Rocket:** fired into the sky, it bursts where it lands, and the nearest gunship answers with a broadside there. Cooldown *start* 45 s.
- **In the Clock Room** (open only while all five towers ring):
  - **the Founder's Halberd**, a rare weapon whose blows resonate, so a second hit on the same enemy within *start* 2 s rings for extra damage;
  - **the Founder's Handbell**, a relic: when you fall, it rings and throws back everything around you. It is lost on death, like the Heart of the White Hart.

## The bells and the music

The brief is battle music dominated by bells.

**The bells:**
- Every bell in the world (towers, Carillon, jacquemarts, wind-bells) is **tuned to the night music's key**.
- Bells strike **on the music's beat**: `Sfx` knows the stems' playback position, and the stems play together (`Sfx.use_music`). The tolls on the island and the bells in the score are one instrument.
- **The bell sound:** VSCO 2 CE has only four tubular bells (`make_boss_bells.py` `TUBULAR`), too few and too small for tower bells. The tower bells are therefore **synthesized as real church bells**, from the partials of a cast bell (hum, prime, minor tierce, quint, nominal and above, each with its own decay). The tubular samples supply the strike, and the gong and bell tree supply the shimmer.
- **Change ringing:** the island's motif is the English bell-ringers' craft. Eight bells ring rounds, then a **Plain Bob** method, its order changing every pull. It is a real, mathematically exact pattern, used in the score as an ostinato and in the towers.

**The stems** (new set `campanara` in `Sfx.MUSIC_SETS`, *start* C minor, about 112 bpm, all the same length):
- **night:** the battle. Snare and timpani march, staccato brass, spiccato strings, and the change-ringing over everything.
- **hunted:** the same bars, heavier. Full brass, timpani rolls and the tenor bells clashing.
- **dawn:** **the Great Peal** in E-flat major. Every bell in rounds, then a brass chorale over them.

Two new cues need a small `Sfx` addition for one-shot music:
- **the Arrival** (sea wind and low strings, distant guns, the island's bells coming over the water, a brass fanfare as the ship enters the cove);
- **the Fall of *Compline*.**

## Technical notes and risks

- **Airship routes on the clock:** `Airship` (new) computes a transform from the night's time with no sync. Only the gunships' targets and *Compline*'s fall travel over the network (small reliable messages), raising `Net.PROTOCOL`. Lesson LL-040 applies: a guest's copy has no mind.
- **Riding a moving deck** is the biggest risk, so it is built first:
  - **The player:** aboard, the player moves in deck space (a walkable deck shape, rails, a few raised parts), and the world position is taken from the ship each frame. This is a ship version of `_tick_seat`, not physics on a moving body (Jolt on a fast-moving floor jitters, and guests would disagree).
  - **The network:** the pose gains a flag (`Net.pose_bytes`) saying "aboard ship *k*", with deck-space coordinates, so a friend aboard looks steady on every phone.
  - **Flyers and Kite-Raiders aboard** use the same deck space.
- **The merchant ship's deck uses the same deck space** for the Arrival: one system, built once, for both ships.
- **The drop-canopy** is a new player state: slow fall, steerable, no fall damage. The **ladder grab** is a touch zone that follows the ladder's lowest rung.
- **The first climbing enemy:** the Bell-Silencer's ladder climb is new movement for a `Zombie`. LL-033 applies: a creature with somewhere to be steers itself.
- **Frame rate:** the far battle, three airships, a 45 m tower and burning wrecks on Compatibility (`opengl3`). Budget it with the same eye-height measurements as Selvaria's step 9b (worst view 618k triangles in software). Big ships get LODs; the far crowds are flat shapes in one `MultiMesh` each.
- **Light:** searchlights are emissive cones with at most one real light per ship.
- **Bots** (DEC-009): they ring towers, escort Bellringers and stay on the ground. A bot follows its leader aboard only when that leader is a human who boards. **(Claude design, open to change)**
- **Texts:** every number in the tips and the Codex is tied in `tests/text_audit.gd` (DEC-011). Every new creature gets its Codex entry, icon and death (DEC-012).

## Build order on `dev` (proposed)

1. Blockout of the island (`tools/make_campanara_map.py`), the 10-minute night with no regent, the towers and the front's score. Not offered to players.
2. **The ships:** clock routes, stand-in hulls, gunship broadsides, riding a moving deck (alone and on LAN: the merchant ship's Arrival and *Vespers*), the ladder and the canopy.
3. The Brass Armada's four soldiers, and the front on the ground.
4. The tribes' warbands on the minute schedule, then the new enemies (Silencer, Kite-Raider, Ram).
5. The bells: ringing, silencing, the Carillon's clock and jacquemarts, and bells on the beat.
6. The set pieces: the Arrival, *Compline*'s fall, the Breach, *Lauds* and the Great Peal.
7. The far battle.
8. Art pass, map weapons and the Clock Room.
9. Music.
10. Offered on dev, then bots, frame rate and the tuning screen (`tests/sim.gd map=`).

## Answered questions (14 Dec)

- **Name:** Campanara. The airships are *Vespers*, *Matins*, *Compline* and *Lauds*.
- **Arrival:** by the merchant ship from Selvaria, sailing into the battle (not the airship descent Claude proposed).
- **New for the battle:** all of them: the Bell-Silencer, the Kite-Raider, the Godsbreaker Ram and the tribes' champions.
- **Reward:** nothing permanent for winning (not the Aeronaut class, a cosmetic or a profession).

Still open, Claude defaults until Mario says otherwise: no tower is a loss condition; broadsides push players but never hurt them; the drop-canopy; the Brass Armada is the island's own bell-founders' fleet; the small uncharted island stays on the chart.

## The Bell-Mountain (DEC-031, 20 Dec)

Mario's first look found the island small and unoriginal. It was rebuilt in the same footprint as a
mountain city. `tools/make_campanara_map.py` holds the layout and checks it (grades, roads crossing,
towers and lifts off the roads, the merchant's course clear of rocks).

- **Tiers:** the Lower Ring (16 m), the Founders' Quarter (33 m, the Foundry on its north side), the
  Ringers' Walk (50 m) and the Crown (64 m, the Carillon with its door to the east). Each is a mesa
  (`MapCampana` "tier") whose walls `CampanaCity.ramparts` faces with ashlar, parapets, buttresses and
  lit casemates. Houses (`CampanaCity.townhouse`) stand in rows with their backs to the next wall.
- **Ways up:** ramps from the plain on every side; the Town Ramp; the Processional Way, a spiral
  round three tiers to the Carillon (the Ram's road, `CampanaMind.RAM_PATH`); four bell-lifts
  (`CampanaCity.bell_lift`, cages moved by `CampanaWar`, a bell as counterweight).
- **The old gods:** the Great Face, the Ringers' Walk's south wall, 41 m over the sunk Temple Court.
  Four colossi of the archipelago's gods are carved at its foot, gagged and chained in brass with
  bells. The Temple Beneath is cut into the wall, and a fallen god lies in the court.
- **A bell for each god:** the Founders' Bell, and the Bells of Thaleon, Venadora, Pelagros and
  Al'quimelea. Each has its god's bronze, spire colour, sign and finial (`CampanaCity.GOD_BELLS`).
- **The Bell Bridge** to the Hermitage Crag in the south.
- **The arrival:** a curved course that grounds at 20 s; the ships move in the physics step; carried,
  the weapon does not sway as if walking. The airships' searchlights start at the lens, reach the
  ground and leave a pool of light there. The ships' lanterns hang where the hulls hold them.

## Mario's second look (20 Dec, evening)

- **Props floating or misplaced:** every prop now settles on the lowest ground under its footprint
  (`MapCampana.footprint`); a lift's pad no longer cuts into the wall it climbs (it had sunk a belfry
  7 m); houses keep clear of every higher tier's wall and of the roads' banks; supplies are placed by
  the generator on open ground; the Foundry's trestles stand on the ground under each of them.
- **The bells unclear:** a column of light over every belfry (red while silent, gold while ringing),
  a red bell over each silent tower on screen with its distance, the nearest one at the screen's edge
  when out of sight, a line naming it, two short banners on landing, and the bells, lifts, the
  Carillon and Vespers drawn on the map and minimap with a legend.
- **The music:** rewritten (`tools/make_music.py` `campana_score`): 104 BPM, 48 bars, the bells
  carrying the hook and the theme, change ringing throughout, the great bell on every phrase, over a
  full battle orchestra with choir. The cast bells are now the loudest part of every stem.
- **The ship:** the deck can be walked into the bow; the merchant grounds at 15 s.
- **The lifts on the map**, as above.
- **The ramp at the start:** a barricade lay across the Kings' Stair and a colossus across the Town
  Ramp. Solid props are now checked against the roads, and a test walks every ramp end to end.
- **Performance:** the ramparts in larger blocks (half the triangles), lighter houses, the city's
  streets bare of grass, no lights on the lift cages, a thinner far battle and narrower searchlights:
  about a third fewer triangles drawn (measured: 358k to 260k a frame in the views tested).

## Mario's third look (21 Dec)

- **The Carillon could be seen into but not entered:** the nave was one solid block and its west front
  had gaps either side of the tower. Now the tower is hollow (its courses drawn as four walls), the
  great door stands open with its bronze leaves swung back, an arch leads through to a furnished nave
  (pews, chandeliers, the founders' altar, a steam organ under the rose window), the stair arrives in
  full at the Clock Room (ten equal flights, LL-067) and a ladder climbs on to the belfry.
- **The Temple Beneath unfinished:** its hall is now the Founders' Sanctuary: coursed walls with
  lamp-lit niches, a coffered ceiling, a ringed floor round a bronze bell, two rows of fluted columns,
  the Wall of the Five (each god's sign round the old god's head) and braziers. Players in it heal
  (`SANCTUARY_HEAL`); it is on the map.
- **The Armada's looks and arms, steampunk** (Mario: "the enemies and weapons must be steampunk", the
  Armada being the allies): Rifleman (top hat, goggles, twin air tanks, steam rifle), Lancer (brass
  diving-helm, boiler pack, piston halberd), Steam Grenadier (gas-mask, boiler with funnels, steam
  hammer), Bell-Engineer (flying cap, ear-trumpets, clockwork pack, founder's wrench). Arms in
  `ArmadaArms`, gear in `ClassGear`.
- **The Armada followed the player:** soldiers now muster at a ringing tower's foot and are posted to
  guard it (round its rope, at it while a warband comes); those without a tower march on the silent
  tower nearest the front with the Bellringers; with every bell ringing they hold the line across the
  island. They follow planned routes up the tiers.
- **Too many messages, too long, no emphasis, under the minimap:** banners rewritten short, with a
  headline and a smaller second line; marked words (`[danger]…[/danger]`, `[objective]…`) drawn in
  their colour, bold in toasts (`EffectText.spans`); the Silencer's banner only the first time; the
  chips wrap into rows that stay clear of the minimap; a toast never lies across a banner.
- **Where to stand to ring a bell:** a glowing ring on the ground at every rope (red and pulsing while
  silent, gold while rung, flashing red while a warband cuts it) and "RING HERE" over it when near.
  On ringing: its beacon flares, the bell swings hard, a peal across the island.
- **A Silencer up a tower out of a melee fighter's reach:** every bell tower's ladder can be climbed
  (walk into it; forward climbs, back climbs down, jump lets go); the belfry can be stood in, a sill on
  three sides, within a blade's reach of where the Silencer works.
- **What a bell gives** (Mario's choices): its ringer earns `RING_DOUBLOONS` and `RING_XP`; a squad of
  the Armada musters at it; the nearest gunship shells the tribes round it; anyone within
  `BLESS_REACH` of a ringing bell heals and deals `BLESS_DAMAGE` more. Said in the chips, the map
  legend, the landing banner and the map's tips.
- **The airships' cannon and boarding:** broadsides now show their cannonballs flying from the muzzles
  with sparks and smoke; Vespers' two swivel guns fire on the tribes near it. A gold ring marks the
  Boarding Stage while Vespers is moored; a chip says when it boards or comes back, and when its
  ladder is down near you.
- **A challenge** (Mario's choices): every silent bell makes the tribes `SILENT_MIGHT` stronger
  (health and blows); from 2:30 a warband marches every `RETAKE_EVERY` on the ringing tower furthest
  from the players and cuts its rope in `RETAKE_TIME` if nobody stands by it; elite assaults at 4:30,
  6:30 and 9:30, warned `ELITE_WARN` before, of gilded champions (`ELITE_HP`, `ELITE_DAMAGE`).
  Warbands are never culled as "far away" (LL-066).

## Mario's fourth look (21 Dec, evening)

- **The Armada stood still and often did not fight:** there were only three to five of them, each
  posted at a bell and standing there; a guard ignored anything 25 m from its post; one mustered at
  Pelagros rose on the tier above and walked round half the mountain. Now `ARMADA_NEAR` 8/10/12 (at
  most `ARMADA_MOST` 14), one every `ARMADA_EVERY` 3.5 s; at most `GUARDS` 3 posted at a bell (each at
  its own spot found once on the bell's own ground); the rest march on the tribes nearest a ringing
  bell (`_raid_near_bells`), else on the silent tower nearest the front, else to the front; a marching
  soldier fights whatever it meets (only guards keep a leash); sight 28 m. Mustering is on the bell's
  tier.
- **Boarding the airships unclear:** an anchor over the Boarding Stage on screen, always, with its
  distance and "VESPERS BOARDS HERE in N s" or "BOARD VESPERS: N s left" (at the screen's edge while it
  is moored or about to be); "GRAB VESPERS' LADDER" on the hanging ladder; the anchor on the map and
  minimap ("Board Vespers") and in the legend; a landing banner, "You can board the airship Vespers".
  Only Vespers carries riders; the gunships do not.
- **The island empty of enemies:** Campanara's budget is `Director.CAMPANA_CROWD` (1.8) the usual and
  starts at 16; `RAID_SHARE` of the tribes that rise are raids sent at a ringing bell, where the Armada
  holds it (`raid_spot`, never within `TRIBE_NEAR` of a player); raids and anything fighting the
  Armada are never culled as far away. Larger pools (`Game.CAMPANA_POOLS`).
- **No artillery seen:** the gunships fired five small shells at knots of two or more tribes, never
  near a player, so rarely. Now each fires a barrage like the Gunner's Last Command (`CommandField`
  kind "gunship": the ground ringed with "ARTILLERY" counting down `BARRAGE_DELAY`, then
  `BARRAGE_TIME` of shells flown from the ship's guns, bursts and fires) every `BROADSIDE_EVERY` 22 s at
  the thickest knot in reach (any tribe at all), and on every bell rung; it hurts only the tribes, so it
  may fall by the players.

## Mario's fifth look (21 Dec, night)

- **The leap button overlapped the class's abilities, did not look like a parachute, and showed on the
  merchant ship:** a separate `leap` button (`Hud._can_leap`), a parachute icon
  (`assets/icons/parachute.png`, `tools/make_icons.py`), up and left of the minimap, clear of every
  other button (tested); never aboard the merchant ship, whose jump does nothing (it sets you ashore).
- **The hill up from the beach needed a jump; and the landing trapped players:** each road off the
  plain now begins at the plain's height (`PLAIN_FLOOR`, a `PLAIN_LEAD` lead-in in
  `tools/make_campanara_map.py`); ashore, players are set down at the cove's start spots facing the
  Kings' Stair (they were dropped beside the hull inside the deep-water barriers and could not move).
- **The airships' cadence:** three ferries, Vespers, Nones and Terce (`FERRIES`), share one loop of
  `FERRY_LOOP` 90 s, `FERRY_GAP` 30 s apart. Each hangs over the cove's beach with its ladder down
  (phase 0 to `FERRY_HOVER`), flies round the mountain, moors at the Boarding Stage (`FERRY_STAGE_AT`
  55, for `FERRY_MOORED`) and comes back; so at each stop a ferry boards every 30 s. The first hangs
  over the beach at `FERRY_START` 31 s, 16 s after the merchant grounds. The HUD marks both stops
  (`next_boarding`, `nearest_stop`), the map shows every ferry; a ring on the beach under the ladder.
- **Allies stood guard all the time, and were too many:** `ARMADA_NEAR` 4/5/6 (at most `ARMADA_MOST`
  8), `MUSTER_ON_RING` 2, `GUARDS` 1. The rest roam: a raid at a ringing bell if near, else any tribe
  within `ARMADA_HUNT` 60 m, else a patrol from tower to tower, the silent towers and the front among
  them (`_patrol_point`). Reinforcements come down from the nearest airship under canopies
  (`drop_from`, `DROP_FALL`, `Ally._tick_canopy`, drawn on every phone from height alone).
- **The organ-like drone in the music:** the bells were sine partials ringing on under each other and
  rang changes almost all through, with a synthesized choir. Now the bells are the real tubular bells
  (the gong under the great bell), shorter; changes only where the bells are alone; no synthesized
  choir. The airship's engine is noise, not sines. Measured: the stem's always-on tonal energy fell
  from 3.5% to 0.5% (night).
- **Twelve minutes:** `Game.night_length` 720; acts 1-4, 10 (`FALL_BACK_AT` 600) and 11;
  `LAUDS_AT` 630; `ELITE_AT` 4:30, 7:00, 9:30, 11:00; the Ram at 7:30 (`Director.RAM_AT`).
- **Other islands' bosses spoke on Campanara:** `Director.enemy_banner` and `boss_entrance` tell
  nothing there unless the type is one of `CampanaWar.NATIVE` (the Kite-Raider, the Bell-Silencer, the
  Ram); every other island's enemy banners and last words go through it.
- **Climbing a tower felt mechanical:** hand over hand, a pull per `LADDER_RUNG` (slow at each grip, a
  creak, a small sway of the view), onto the ladder with a short move, over the top with a step up and
  in, and a step back off the bottom (`ladder_move`).
- **Lifts:** the cage's sides are barred to the roof (`LIFT_BARS` 2.5 m) so nobody hops onto them; its
  ends are open always (no gates): walk or jump in while it moves; no auto-jump at or on a cage
  (`Player._on_lift`).
- **Walking under the Bell Bridge lifted you onto it:** the bridge is `suspended` (`Terrain.bridge`):
  it no longer raises the land under it; `Terrain.suspended_deck_y` and `World.ground_at` give its deck
  only to those on it.
- **The airship deck's stripes:** the deck lay flush with the hull's top, one slab over sections, and
  the two fought for every pixel. Now planks per section, a little proud of the hull.
- **The menu** (until Times of Conquest, DEC-044): the title screen was Campanara (four airships on rounds) with
  its own theme, `menu_campanara`. The atlas has no uncharted island.

## The polish pass (21 Dec, late)

Mario: "Improve the new map overall and refine the placement of the props (hill walls, ships...);
check there are no further bugs; optimise performance." Found by renders from the player's eye all
round the island and along every road, a placement audit, a whole night run headless, and profiles.

- **The hill walls:** a slab to every 2.5 m of the land, overlapping, each leaning its own way, with
  the ground's steep triangles or the sky in the slits between. Now each wall is one unbroken shell
  (`CampanaCity.ramparts`): its middle line is traced over the land (`_wall_lines`, marching
  squares), smoothed and stepped every `WALL_STEP` 1.3 m; `_wall_runs` finds the foot and rim at each
  step and `_set_out` pushes the face clear of the ground as drawn (`Terrain.mesh_height`, not its
  smooth sample); `_lay_wall` lofts the courses in bond between the shared steps, so they follow the
  ramps. Parapets, merlons and buttresses (`BUTTRESS_APART` 12 m, never on a road) are lofted from the
  same steps; parapets stay open where a road, the Bell Bridge or a lift comes over the rim
  (`_rim_openings`). 99% of the city's steep land is faced; tracing it takes about 0.15 s on the desktop.
- **The tribes' ships:** they stood level at their middle's height, one 2.7 m under the sea, one with
  its stern sunk and bow in the air, two sideways to the beach, and their hulls were six flat boxes.
  Now a lofted hull (planking flaring from the keel, rising ends, gunwales, a deck, stem and stern
  posts, oars, shields), pitched up the beach on the sand under bow and stern (or floating in the
  shallows), bow towards the mountain.
- **Placement:** a house stood on the casting pit and two on the Great Face's colossus on the Lower
  Ring, gas lamps and a broken column inside the colossi, a barricade across a tent (moved; the
  colossi and the pit in `keep_out`); grass and shrubs grew through the floors of the houses, the
  halls and the Temple Beneath (`MapCampana.plant_rooms`, read by `MapBuilder._reserve_plants`).
- **Draw calls:** the pieces' hundreds of small meshes are merged after the build per 48 m square
  and material (`World._batch_statics`, Campanara only, skipping anything a World property refers
  to, so the bells, hands and jacquemarts keep moving); small things in them get a sight range. With the new
  walls, about 21-33% fewer draw calls (the cove 1020 to 712, the Lower Ring 603 to 404, the harbour
  1140 to 871), and up to 11% fewer triangles.
- **Loading:** the land's bake weighed every pad and road stretch at every vertex: pads are now
  bucketed by 16 m square (`Terrain._pads_near`) and road stretches skip by their bounds; the same
  land (tested), 5.0 s to 1.0 s; a first world about 11 s to 6-7 s.
- **Processor:** far from every player, the tribes tick less often on Campanara even while they
  fight the Armada (by the nearest player, not the nearest foe); a far one's ground shadow moves with
  its ticks; the Armada work out where to go when they think, not every step. A busy stretch: about
  4 ms a frame on the desktop, of which the tribes about 1.8.
- **Bugs:** a Kite-Raider's kite looked for its meta with a null default, which Godot 4 reports as an
  error on every enemy each frame; a pooled body kept its kite showing as another kind (and three
  other null-default metas elsewhere). A whole night ran to dawn with no error. Three pockets
  the paths cannot reach were walked with the player's body: two closes on the tiers can be left, the
  third is the rock behind the Temple Beneath's back wall, which nobody can enter.

## Build state (20 Dec 2026)

**Built and tested** (features `_campanara`, `_campanara_mountain`, `_campanara_lift`; network `campanara`):
- The Bell-Mountain above, and the war on it: the five god-bells (ring at the rope, peal stagger, rally,
  the gunships' favour), the front, warbands by the minute and their champions, the Armada mustering,
  gunship broadsides, the Carillon's hands and jacquemarts, the Arrival, riding decks, Vespers' route
  round the mountain (ladder, canopy), Compline's fall on the Founders' Quarter, Lauds, the Great Peal
  at dawn, the far battle drawn on walkable ground only.
- Enemies: Bell-Silencer, Kite-Raider, Godsbreaker Ram (up the Processional Way from 6:15).
- Sounds, music, the painted vista (the mountain), Codex, boards.

**Not built yet** (next, in this order):
1. The Bellmouth Blunderbuss and the Armada Signal Rocket (map weapons; Compline's wreck already drops the Blunderbuss once it exists).
2. (done 21 Dec: Vespers' swivel guns fire on their own.)
3. The Clock Room's grille (opens while all five towers ring) and its rewards: the Founder's Halberd and the Founder's Handbell.
4. Bots: ringing towers, climbing ladders and holding ropes against warbands (today they fight as anywhere else and never board).
5. Tuning on phones: frame rate with the mountain's ramparts and houses, the far battle and the ships (not measured on a device), enemy counts, the front's drift, the music's balance (not listened to).


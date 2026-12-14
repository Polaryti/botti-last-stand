# Selvaria: design brief

**Status:** approved concept (DEC-022, 4 Dec 2026), not implemented. Numbers marked *start* are starting values for tuning, not commitments. Once a number ships in a text, `tests/text_audit.gd` must tie it to its constant.

## The pitch

The ship sails on from Thalys to a forest island. Venadora, the goddess of the hunt, was once honoured with the first kill of every season. Forgotten, she now hunts the people who forgot her. On Selvaria the party is the quarry. There are no walls to hold. Players move between sanctuaries through an old forest and hide in its undergrowth. At the end they turn the hunt on the goddess herself.

- **Place:** Selvaria. Sea chart: the south-east, where an uncharted island was (`WorldAtlas.SEA_SPOTS` 0.9, 0.79), linked from Thalys (`LINKS` gains `["thalys", "selvaria", false]`). The large north-east spot stays reserved for a later island.
- **Modes:** Survive the Night and Co-op (`Game.ARCHIPELAGO_MAPS`, `SpawnRules.ARCHIPELAGO`). Not in All vs All or Teams in this version (`Game.VERSUS_MAPS` unchanged; Mario, 4 Dec).
- **Night:** *start* 12 minutes (`Game.night_length`). Dawn waits for Venadora's fall (`Director.requires_regent` already covers `SpawnRules.ARCHIPELAGO`).
- **Release:** the next patch number after the current version (Mario, 4 Dec). Mario names the version when he asks for the release.
- **Naming:** the profession is "Adorer of Venadora". "Wild Hunt" is already the Horse Archer upgrade (`UpgradeKit`), so the island's mode and texts do not use that name.

## The island

Old forest of oak and beech, dense enough to hide in, on real elevation (DEC-012).

- **Landing beach:** the ship from Thalys. Players start here.
- **Five hunting lodges** in a ring round the island: the sanctuaries (below). Each has a different setting: a lakeside boathouse, a ruined tower in the beeches, a lodge over a gorge with a fallen-tree bridge, a charcoal-burners' clearing, and a hermit's cave.
- **The Heart Oak:** a vast hollow oak in a central glade. It is Venadora's arena and the end of her flight.
- **The Trophy Hall:** a sunken hunting palace, its hall hung with the antlered crowns of beasts the goddess has killed. It is a hidden reward (DEC-012), with a rare weapon and a relic for that match behind a lock that needs the island's mechanics to open: three Thrall trophies hung on its racks; Venadora's Recurve and the Mantle of Leaves inside (DEC-025). It follows the Oracle's sanctum on Fontanova and adds no permanent unlock: cosmetics are bought per class in the Store, and an earned cosmetic would be a new progression rule (Mario left the choice to Claude, 4 Dec).
- **A stream** crosses the island from the lake to the sea, with fords and one waterfall.
- **Thickets:** fern beds, bramble and hazel undergrowth, placed in clusters along every route between lodges.

## How it plays: the hunted night

1. **Hiding.** In a thicket, enemies see you as if you were much further away (`Target.sight_factor`). Firelight and burning still show you (`Player.is_lit`, `WorldLight.SEEN_IN_LIGHT`). Attacking from cover reveals you for a few seconds. Hiding slows the hunt down without stopping it: enemies already chasing you still follow you in.
2. **Sanctuaries.** One lodge is lit at a time. Inside it, players slowly heal and the forest's pressure on them drops. When Venadora's horn sounds (*start* every 2 min 30 s, with a warning), the lit lodge goes dark and another one lights elsewhere. The party has to cross the forest to reach it. The schedule follows the clock, the same on every phone, as Fontanova's tides do (`FontaRites`).
3. **The quarry.** At every horn, the hunt picks one player as its quarry. Hunters prefer the quarry and see them from further away. The quarry changes at the next horn. The quarry gets a personal notice and the others get a shared one. Send these as separate messages (LL-027). In solo play the player is always the quarry, and the pressure is tuned for that.
4. **Venadora arrives** (*start* 8:00) and hunts the party herself (boss section below).
5. **The turn.** At a third of her health she breaks off and flees for the Heart Oak, leaving a glowing trail. The party chases her. If she reaches the oak, she heals once (*start* a fifth of her health) and the fight resumes there. Catching her on the way is the reward for a fast party. Bots already prioritise gods in sight (`BotPlayer.GOD_SIGHT`); they also need to follow the trail.

## Venadora, the Huntress (god boss)

A tall huntress, antlered, in a cloak of leaves and pelts. Bow, spear and horn. Built to the boss pattern of `GodMind` and `FeastMind`. The host resolves everything, and every attack is warned before it lands (pose plus `MistSeal` ring).

- **Volley:** she draws and looses into the sky. Marked circles fall round each player.
- **Antler Charge:** she lowers her antlers and charges along a marked line. If she runs into a large tree trunk, she is stunned for a moment. Dodging in front of a tree is the counter.
- **Snare Ring:** a ring of roots marks the ground under one player. Whoever is still inside when it closes is rooted (`StatusCatalog` "Rooted").
- **The Horn Call (interruptible):** she raises the horn for a few seconds. Damage past a threshold breaks it (`Zombie.break_rite`), with credit and a personal notice to the player who broke it (LL-027). If it completes, every player is revealed for a while (thickets stop hiding them) and a Stampede (below) is sent across the glade.
- **Into the Green:** she vanishes into the undergrowth. Only moving ferns and a glint of eyes show where she is. She reappears with a pounce on the quarry. Light reveals her early (`Zombie.reveal`).
- **Flight:** at a third of her health (see The turn).

## New enemies

Each one serves the hunt and does something no current enemy does. Checked against `ZombieDefs.ALL` for overlaps with Brine Hound, Mist Wolf, Shapeshifter, Banshee, Scarecrow, Gargoyle, Mutant Spider, Lantern Wisp and Ember Moth. Each one needs its own model, tells, death animation rendered to the end, sounds and icon, judged from the game camera in game light (DEC-012).

### Beaters

Wicker-masked figures with clattering rattles. In real hunts, beaters drive game towards the waiting hunters.

- They arrive as a **line of four or five**, side by side, and walk forward together.
- The line is a **moving wall:** a player it reaches is shoved along in front of it, towards waiting hunters or out of cover.
- Killing one **opens a gap** in the line, and the others close ranks more slowly.
- Each one is weak on its own. Their only blow is a short rattle strike.
- **Tell:** they raise their rattles and the clatter quickens before the line lunges forward.

### Springbough

A creature of bent saplings and cord that lies flat and hidden across a path, like the spring-pole snare it grew from.

- When a player crosses its loop, it **springs up and hoists the player into the air**, hanging by one ankle. While hanging, the player can still aim and shoot but cannot move.
- **An ally cuts the player down** by striking the cord. Alone, the player struggles free after a few seconds. This needs a new player state, "Hoisted", in `StatusCatalog`.
- While someone hangs from it, it **lashes nearby players** with whipping branches.
- **Tell:** a loop of cord shows in the leaves, and the creak of bending wood sounds when someone is close.

### Glowcap

A shuffling mound of pale mushrooms on root-feet.

- When struck, or when it bursts at the end of its life, it releases a cloud of **luminous spores**.
- Anyone the spores coat **glows** for a while. They count as lit, so thickets stop hiding them and enemies see them from further away.
- **The spores work both ways:** enemies coated in them also glow, and can be seen through the undergrowth and from further away. Bursting a Glowcap among the hunters is a tactic.
- **Tell:** its caps swell and brighten before it bursts.

### The Hunted (stampede)

Spectral herds of the beasts Venadora has killed, running from the hunt for ever.

- They are **not on either side**. A herd runs across the island along a line and **tramples everything** in its way, enemies included.
- Luring a Beater line or a pack of hunters into their path is a tactic.
- **Tell:** a rumble first, then birds rising from the trees ahead of the herd, and a marked lane on the ground before the herd arrives. Bots treat the lane as shunned ground (`World.ground_shunned`).
- They cannot be killed. They are a hazard with an enemy's tells and sounds, so they appear in the Codex.

### The Master of the Horn (miniboss)

Venadora's huntsman: tall, in a mantle of pelts, carrying the great hunting horn.

- He arrives with the **second horn**. While he lives, lodges stay lit for a shorter time and every horn also sends a Stampede.
- **Attacks:**
  - a thrown boar spear along a marked line;
  - bolas that root a player inside a marked circle;
  - a horn blast in a cone that throws players back.
- **Killing him** silences the extra Stampedes and lengthens the time each lodge stays lit.

### Selvaria's roamers (DEC-024, chosen by Mario 7 Dec)

The creatures that roam the night on their own, in place of the plain undead.
- **Trophy Thrall** (the common one): hunters Venadora took as trophies, a deer's skull nailed to a trophy board for a head. They walk in bands of two or three. One that sees you from a distance bugles, and the others within earshot run to where it saw you. A blow in its tell chokes the call.
- **Bristle Sow and Tusklings:** a great sow with three or four piglets. The piglets root through thickets, tearing up cover for a while, and nip. Hurt or kill a piglet and the sow charges whoever did it.
- **Bloodtick:** ticks on the trunks drop onto whoever passes under. Latched, one drains slowly and leaves a scent trail the dead follow even into a thicket. A friend's blow or the lit lodge's hearth gets it off.
- **The White Hart:** Venadora's sacred stag, which roams and bolts and never attacks. Killed, it drops something rare, and its killer becomes the quarry at once.

## Ascendant profession: Adorer of Venadora

The Ascendant's first ally-support profession. It is earned by winning a night on Selvaria as the Ascendant, as with the Adorer of Al'quimelea (`Game.earn_spec`, `Game.spec_earn_text`; Mario, 4 Dec).

- **Button, Venadora's Horn:** the player sounds the horn. The player and nearby allies join the **Pack** for a few seconds and move faster.
- While the Pack lasts, every hit by a Pack member on an enemy adds a mark of **Harried**. Hits from different members add marks faster.
- At three marks the enemy is **Brought Down**: knocked to the ground for a moment and struck with a burst of damage. This rewards focusing on the same target together, and it still works alone.
- **This differs from the other three professions:**
  - Godslayer: Deicide marks a single target, which then takes more damage from everyone.
  - Adorer of Al'quimelea: a self-buff and a poison field.
  - Adorer of Pelagros: a heal and damage around the player.
- **Possible tree nodes** (names and values to be designed with the tree):
  - Long Call: a wider horn.
  - Swift Pack: more speed.
  - Blood Trail: Harried enemies can be seen through walls by the Pack.
  - Kill Sign: kills by the Pack while the horn lasts shorten its cooldown.
  - Quarry's Dread: Brought Down enemies hit more weakly for a while.
- **Level-10 finale, The Turned Hunt** (secondary control, DEC-021): the player names the enemy they face as the quarry. A spectral hunt of antlered riders made of light streams past it for a few seconds and damages it and everything along their path. The Ascendant's extra damage against bosses applies (`AscendantKit.BANE`).

## Map weapons (in this version, Mario 4 Dec; like Fontanova's)

- **Boar Spear:** a long spear with a crossbar. While braced, the first charging enemy that hits it is stopped and badly wounded. This counters the Antler Charge and the Beaters' shove.
- **Hunter's Bolas:** a thrown weapon that roots the first enemy hit for a moment.

## Technical notes

- **New code** follows existing patterns:
  - a map system like `FontaRites` for the lodges, horns, quarry and Stampedes;
  - a mind like `GodMind` / `FeastMind` for Venadora;
  - minds for the new enemies;
  - a builder and flora for the map like `FontaBuilder` / `FontaFlora`, with a generator script if the map is generated like Fontanova's.
- **Multiplayer:**
  - The lodge and horn schedule follows the clock on every phone.
  - The quarry, Stampede lanes, the Horn Call and the flight are host-resolved and sent.
  - Hoisting and its cut-down must work for guests (host-owned enemies, client-owned players).
  - Raise `Net.PROTOCOL` when messages change.
- **Performance:** the forest is the risk. Use batched foliage and the single-triangle leaves (see `docs/MOBILE_REVIEW.md`). Measure draw calls and triangles from the player's eye against Mesenlla's figures before adding density.
- **Bots** need these errands:
  - go to the lit lodge when the horn sounds;
  - break Beater lines;
  - cut a hoisted friend down;
  - avoid Stampede lanes;
  - follow Venadora's trail.
- **Tests:**
  - text-audit facts for every number in a text;
  - a Selvaria solo gameplay case: horn schedule, quarry, Venadora's phases and dawn;
  - a LAN case: personal versus shared notices, horn interruption credit on both sides, and hoist and cut-down for a guest;
  - creature checks for each new enemy;
  - renders from the player's camera.

## Answered questions (4 Dec)

All vs All and Teams excluded: yes. Map weapons: yes. Profession: earned by winning as the Ascendant. Trophy Hall: an in-match reward (see The island).

## Progress

**Step 1, the map blockout: done (4 Dec 2026).** `tools/make_selvaria_map.py` writes `maps/selvaria.tscn`. `MapSelva` draws the stream, lake, thickets, lodge hearths, Heart Oak, glade and clearings, and `SelvaFlora` draws the forest. The map loads only through `Game.night_map = "selvaria"` or the editor; no menu offers it. Every lodge, the Heart Oak, the Trophy Hall and both sides of the falls are reached on foot, by a body and a bot, and wading the stream works anywhere (features `_selvaria`, LL-029). Stand-ins for the art pass (step 8):
- the lodges are a plain house, tower, walls and huts;
- the Hermit's Cave is a stone hut by its crag;
- the Heart Oak is a giant oak, not yet hollow;
- the gorge's walls and the levelled ground use Fontanova's limestone cliff faces (`FontaBuilder.cliff_faces`), not a mossy northern rock;
- the falls are a steep run of water, not yet a waterfall;
- the far islands and sea stacks are Fontanova's;
- the music is the Village's.

**Step 2, hiding, the lodges, the horn and the quarry: done (4 Dec 2026).** `SelvaHunt` (`scripts/selva_hunt.gd`) holds every number:
- **Thickets:** enemies see you from 0.35 of their reach; firelight, burning or attacking (3 s) gives you away.
- **Lodges:** the lit lodge mends 2 health a second within 7 m, and nothing rises within 40 m. The horn sounds every 150 s with 20 s' warning, through the lodges in the order Charcoal Burners', Ruined Tower, Hermit's Cave, Lakeside Boathouse, Gorge Lodge: one lodge for each stretch of the 12-minute night, and each move crosses the island.
- **Quarry:** enemies weigh the quarry as if 0.6 of its distance away and see it from 1.4 of their reach. It is picked at the start and at each horn, never the same player twice running when there is a choice. The quarry hears it in its own words and the others hear its name, 4 s after the horn's notice, and only when it changes.
- **Status bar:** Hidden, Sanctuary and Quarry (not in the Codex while the island is unoffered).
- **Tests:** features `_selva_hunt` and the new LAN mode `network --mode selvaria` (notices both ways, a hidden guest hidden on the host). `Net.PROTOCOL` is 82.

Still to do for the lodges: a lit hearth worth the name (the column of light is a stand-in), a pointer to the lit lodge on the HUD, and bots that run for it (step 9).

**Step 3a, the Beaters: done (4 Dec 2026).** On the shared humanoid body (`normal_b`) in `SelvaGear`:
- **Look:** a woven wicker mask with a twig crown and pale eye-glints, a wool smock and pelt, a hide belt of knuckle-bones, bark-cloth shin wraps, a gourd rattle and a bone clapper.
- **The line:** `SelvaMind.Drive` (numbers in `SelvaMind`). Four Beaters (five on Hard) side by side 3 m apart walk at 2 m/s towards the hunt's quarry, turning after it. The line waits for stragglers, closes a gap 4 s after one falls, and breaks up 24 m past its quarry or after 75 s.
- **The shove:** lifting the rattle (0.6 s, pose "Raise") marks a `MistSeal.Style.DRIVE` circle. It drives whoever is in it on ahead of the line and out of cover.
- **Lines:** `Director.raise_drive` raises them 46 m from the quarry, no Beater within 36 m of anyone, never by the lit lodge. The first comes as the night begins, then one every 80 s, at most two at once.
- **Death:** the body's fall with the mask on, the eye-glints out, and the rattle and clapper dropping and bouncing (`SelvaGear.drop_on_death`).
- **Sounds:** `tools/make_selvaria_audio.py` (`beater_rattle`, `_clatter`, `_drive`, `_hurt`, `_death`). Icon: `selva_beater` in `tools/make_icons.py`, rendered alone so no other icon changed.
- **Pool:** `Game.SELVA_POOLS` holds Selvaria's own creatures (also brought into the Sandbox).
- **Tests:** features `_selva_beaters`; the LAN mode drives a hidden guest out of a thicket.

**Step 3b, the Springbough: done (5 Dec 2026).** A rig of its own in `SelvaModels`, dispatched through `MesenllaModels` like `HarvestModels`:
- **Look:** three green saplings grown from one mossy, cord-bound knot, crowned with leaves. Set, they arch over beside a trail with a pale noose laid on the path under their tips; sprung, they stand upright with the noose hanging from them.
- **The snare** (numbers in `SelvaMind`): it creaks when someone comes within 6 m. Whoever steps within 1.1 m of the noose (2.4 m in front of the knot) is hung by an ankle for 5 s (`MistSeal.Style.HOIST`, each phone lifting its own player; `Player.hoist`, status Hoisted). Hanging, you can look and fight but not walk. A blow on the snare from anyone but the snared cuts them down (`SelvaMind.on_hurt`, `Net.selva_unhoist` for a guest), and so does its death. While it holds someone it lashes about it (0.7 s coil, 3.4 m, `Style.LASH`), never at the one it holds. Let go, it stands spent for 12 s, then bends back down ("m_reset").
- **Others see** a hung player upside down with arms dangling (`Avatar.show_hoisted`, body pose "Hang"). The pose carries one more byte for it: `Net.POSE_BYTES` 42, `Net.PROTOCOL` 83.
- **Sites:** 11 along the trails, from the map ("springbough" kind; `World.springbough_spots`), each 2.4 m off the trail, facing it, and kept clear of lodges, the glade, the Landing and thickets. `Director.set_snares` sets one at each as the night begins; one that falls grows back after 120 s if nobody is within 25 m. The pool holds 12.
- **Death:** the knot splits and the saplings crash down flat in a fan, one after another, breaking at the middle; the cord goes slack; the knot sinks into the leaves.
- **Sounds:** `springbough_creak`, `_snap`, `_lash`, `_hurt`, `_death`. Icon: `springbough`, rendered alone.
- **Tests:** features `_selva_springbough`; the LAN mode hangs the guest, checks the host sees them upside down, and has the host cut them down.

**Step 4a, the Glowcap: done (7 Dec 2026).** On its own rig in `SelvaModels`:
- **Look:** a mound of dark earth and moss on five root-feet, crowded with pale flecked mushroom caps whose gills glow green; it shuffles, its caps nodding.
- **Behaviour** (numbers in `SelvaMind`): it roams Selvaria (weight 1, from 30 s, pool 8) and shuffles after the nearest player. Within 2.8 m it stops and swells for 1.3 s (caps swelling and brightening, "m_swell", a 5 m ring), then bursts in spores (`MistSeal.Style.SPORE`) and is gone, credited to nobody. Struck, it puffs a 2.6 m cloud (at most every 1.6 s); killed, it bursts all the same.
- **Spores** last 12 s. A coated player is lit (`Player.spore_coat`, `is_lit`): no thicket hides them, the dead see them from further away, a green light shines about them, status Spore-lit. Coated enemies, on every phone, wear a green rim (`Zombie.spore_look`) and a halo drawn through leaves (`Zombie.spore_halo`). Other phones see a coated player's light and halo (`Avatar.show_spores`, pose byte 41 bit 2).
- **Sounds:** `glowcap_shuffle`, `_swell`, `_puff`, `_burst`, `_hurt`, `_death`. Icon: `glowcap`. `Net.PROTOCOL` 84 (sounds added mid-list).
- **Tests:** features `_selva_glowcap`; the LAN mode bursts one by the guest and checks the guest's glow and a Beater's glow on both phones.

**Step 4b, the Hunted: done (7 Dec 2026).** `SelvaStampede` (`scripts/selva_stampede.gd`), numbers there:
- **The run:** the host picks a 96 m lane across walkable ground near the party (the quarry first), never through the lit lodge (`pick_lane`), and starts it on every phone (`Net.selva_stampede`); each phone runs its own herd from then. The night sends one every 150 s from 2:30 (`Director.raise_stampede`). The Master of the Horn and Venadora's Horn Call will send more.
- **Tells, for 4 s:** a rising rumble with far hooves, a 7 m lane of pale light on the ground with pulses running the herd's way, birds bursting up along it (1.2 s), and "The ground shakes: a stampede!" for anyone within 45 m.
- **The herd:** nine beasts of pale light on joints (`SelvaModels.beast`, `gallop`): a great stag leading, stags, hinds and boars, at 16 m/s, fading in and out at the lane's ends. It tramples each player once (25 damage, thrown aside; each phone its own player, the host its bots) and each of the dead once (120, credited to nobody; on the host). Bosses are spared.
- **Bots** keep out of the lane from its first moment (`World.ground_shunned`, `off_shunned` sends them out sideways).
- **Codex and Sandbox:** DEC-023. Sounds `hunted_rumble`, `_birds`, `_call`, `_gallop`, `_trample`, added at the end of the sound lists. Icon `selva_hunted`. `Net.PROTOCOL` 85 (a new network call).
- **Tests:** features `_selva_hunted`; the LAN mode runs one across the guest (trampled on its own phone) and a Beater (felled on both).

**Step 5, the Master of the Horn: done (7 Dec 2026).** On the `normal_a` body at scale 1.6, dressed by `SelvaGear.master`: a wolf-pelt hood (the wolf's head over his brow, his face in shadow but for two glints, a braided grey beard), a mantle of layered pelts, a jerkin and baldric with three spare boar spears on his back, bolas at his belt, a boar spear in his right hand and the bronze-bound horn in his left. New body pose "HornBlow".
- **Arrival:** with the second horn (`Director.bring_master`), 30 to 45 m from the quarry, never by the lit lodge, once a night; "The Master of the Horn joins the hunt".
- **Fighting** (numbers in `SelvaMind`): he keeps 7 to 14 m off. His spear is a line of rings from him out to 22 m, each landing as the spear flies by, the spear itself at the end (`Style.SPEAR`, `SPEAR_PATH`). His bolas land in a 2.2 m ring and root for 2.5 s (`Style.BOLAS`). Within reach, his horn blasts a 9 m cone that throws players back (`Style.HORN`; `MistSeal.sector_of` now gives cones to any style). Hard by him he fights with the spear in hand. A stun in his tell breaks what he was about to loose.
- **While he lives** (`SelvaHunt.master_alive`, sent with the quarry, so `Net.selva_hunt` takes two values): each lodge goes dark 90 s after its horn ("gone dark early"), and every horn also sends a stampede. Killed, both stop; after his last words, every phone is told ("has fallen", `SelvaHunt.FALLEN_TELL`).
- **Sounds:** `master_voice`, `_hurt`, `_death`, `_horn`, `_spear_draw`, `_spear_hit`, `_bolas_whirl`, `_bolas_wrap`, `_arrives`, at the end of the sound lists. Icon `selva_master`. `Net.PROTOCOL` 86.
- **Tests:** features `_selva_master`; the LAN mode checks the guest knows he is out, is thrown by his horn on its own phone, and learns of his fall.

**Step 6, Venadora: done (7 Dec 2026).** Her own rig in `VenaModels` (`scripts/vena_models.gd`, dispatched through `MesenllaModels`) at scale 1.35: a bone mask under great antlers tipped in gold, a leaf garland and braids, a bodice and torc, a leaf skirt and pelt cloak, a deer's legs to hooves, a bow in her left hand, a quiver and spear on her back and a horn at her hip. Her mind is `VenaMind` (`scripts/vena_mind.gd`, on `VaelMind`'s helpers); every number is there.
- **Arrival:** at 8:00 (`VenaMind.ARRIVAL`), 30 to 45 m from the quarry, once, with her boss card and bells (`Director._raise_venadora`). Dawn waits for her fall. 7,200 health.
- **Moves**, each with its pose and its ring first: a volley of three arrows falling round each player (`Style.VOLLEY`); the Antler Charge along a marked line past you, which throws aside whoever is in it (`Style.CHARGE`) and ends at a trunk standing in it, stunning her for 3 s (`VenaMind.tree_in_way`); a ring of roots under the quarry that roots for 2.5 s (`Style.SNARE`).
- **The Horn Call:** 4 s with the horn raised, first 15 s after she comes, then every 45 s. 260 damage in that time (35% more for each further player, `call_break`) or a stun breaks it, and whoever broke it is told on their own phone. Blown, every player is Hunted for 15 s (`Player.hunted_by_horn`, `Net.selva_called`: lit, no thicket hides them, new status "Hunted") and a stampede is sent.
- **Into the Green:** she sinks into the ferns for up to 5 s, only her glowing eyes and moving leaves showing, and steals toward the quarry; then, or when light finds her (a flare's reveal or spores), she pounces (`Style.POUNCE`, a short stun).
- **Her flight:** at a third of her health she breaks off for the Heart Oak (`World.heart_oak_at`, from the map) along a route round the trees (`PathGrid.route`, a leg at a time), leaving glowing hoofprints for 30 s (`World.selva_trail`). 8% of her health in damage on the way catches her (stunned 3 s); reaching the oak she heals a fifth of her health, once. From then her moves come quicker.
- **Death:** she sinks to her knees, bows under the antlers and comes apart into leaves and light.
- **Sounds:** synthesized in `tools/make_selvaria_audio.py` (her voice, bow, arrows, snort, charge, tree, roots, call, sink, pounce, flight, heal and her bells), at the end of the sound lists. Icon `venadora`. `Net.PROTOCOL` 87.
- **Tests:** features `_venadora` (each move, the trunk, the call broken and blown, the light flushing her, the flight caught, the full run from the Ruined Tower, the heal once, dawn); the LAN mode checks both phones see her, a blown call marks the guest, and a guest's blow breaks the call with credit.

Still for later steps: bots that follow her trail and break her call (step 9); her place in the Codex and the atlas (step 8).

**Step 6b, Selvaria's roamers (DEC-024): the Trophy Thrall done (7 Dec 2026).** On the `normal_b` body, dressed by `SelvaGear.thrall`: a moss hood over the head, its face a dark hollow; nailed over it a trophy board with a deer's skull, antlers spreading, glints in the sockets and the hunt's red mark; hunting leathers gone green, a baldric and three broken arrows in its back; a skinning knife.
- **Roaming:** from the start, the only roamer until the Glowcaps join at 0:30 (weight 3, pool 18), in bands of two or three (`Director._thrall_band`).
- **The bugle** (`SelvaWildMind`, a new mind for all four roamers): one that sees you from further than 6 m throws its head back (body pose "Bugle", 1.1 s, `thrall_inhale`) and bugles (`thrall_bugle`): every other Thrall within 45 m runs to where it saw you. At most every 20 s each, and none calls within 8 s of another's call nearby. A blow or stun in the tell chokes it. Close in, it fights with its knife like any of the dead.
- **Death:** moss torn from it; the body falls; the trophy tumbles off its head and lies on its back in the leaves, antlers spread, for 10 s (`SelvaGear._drop_trophy`).
- **Sounds:** `thrall_inhale`, `_bugle`, `_voice`, `_hurt`, `_death`, at the end of the lists. Icon `trophy_thrall`. `Net.PROTOCOL` 88 (new pose "Bugle").
- **Tests:** features `_trophy_thralls` (only roamer at the start, band, too close, the call and who hears it, the hush, the choke, the trophy at rest); the LAN mode checks the guest sees the bugle pose and the trophy fall.

**Step 6b, the Bristle Sow and her Tusklings: done (7 Dec 2026).** Rigs of their own in `SowModels` (`scripts/sow_models.gd`): a great grizzled sow, mud on her flanks, a long snout with a pale nose disc and short tusks, floppy ears, amber eyes, and a ridge of bristles down her spine that lies flat while she is calm; the piglets striped cream and brown.
- **The family** (`SelvaWildMind`, numbers there): a sow roams from 1:00 (weight 0.8), at most two families out at once, with three or four piglets (`Director._sow_family`). The piglets keep within 7 m of her; every 20 s or so one roots up a thicket near her for 4 s ("m_boar", earth flying). A torn thicket hides nobody for 45 s (`SelvaHunt.tear`, every phone told by `Net.selva_torn`): its plants lie flattened outwards (`flora_sway.gdshader` "flattened", up to 8 at once) among heaps of dug earth, then stand back up. A cornered piglet nips (`Style.NIP`).
- **The sow:** she grazes after her litter. Come within 7 m of the family and she bristles and paws (2 s, "m_paw"); still within 5 m at the end, and she charges. Hurt her or one of her litter and she charges whoever did it, again and again for 20 s, and for good once her litter is all dead. Her charge: a 0.9 s tell, then a line of rings past you (`Style.TUSK`, tossing whoever is in it); a trunk in her line ends it and dazes her for 2.5 s.
- **Rings along a line hit once:** a charge or spear path now hits each body once (`MistSeal.LINE_STYLES`, LL-035), for Venadora's charge and the Master's spear too.
- **Walking:** minds that move their bodies themselves follow the path grid and stride like the dead when far off (`SelvaWildMind._walk`, LL-034).
- **Deaths:** her forelegs buckle, she goes over onto her side, a last heave, and sinks; a piglet flops over, kicks and sinks.
- **Sounds:** `sow_grunt`, `_warn`, `_charge`, `_gore`, `_tree`, `_hurt`, `_death`; `tuskling_squeak`, `_root`, `_nip`, `_hurt`, `_death`; `thicket_torn`. Icons `bristle_sow`, `tuskling`. `Net.PROTOCOL` 88 (styles TUSK and NIP).
- **Tests:** features `_bristle_sow`; the LAN mode tears a thicket on the host and checks the guest in it is no longer hidden, and that her charge tosses the guest on its own phone.

**Step 6b, the Bloodtick: done (7 Dec 2026).** A rig of its own in `WildModels` (`scripts/wild_models.gd`): a fist-sized tick, a flat bark-grey body under a hard mottled shield, eight banded legs, a red beak and two red eye-spots, and a soft belly that swells dark red as it drinks. Its posture comes from its state alone, so every phone draws it the same.
- **On the trees** (`Director.set_ticks`): twelve trunks picked once a night, 20 m from the lodges, 30 m from the Landing, never the Heart Oak, 12 m apart; one that falls is replaced after 90 s on a site nobody is within 30 m of. Each tick sits on the bark, 2.1 m up, head down: trees now record their girth (`World.tree_girth`, `SelvaFlora.girth`).
- **Questing and the drop** (`SelvaWildMind`): within 6 m it reaches out, forelegs waving ("m_paw"); pass within 1.5 m under it and it drops (0.45 s). Caught, it clings to your back (`Player.latch_tick`, `Net.selva_latched`, status "Bloodtick"): it drinks 1.5 health a second, no thicket hides you, and every 4 s the dead within 32 m come to where you are. You cannot reach it: a friend's blow kills it (its body leaves the physics while it rides you), the lit lodge's fire burns it off. Gorged after 45 s, it lets go. Missed or let go, it crawls after whoever is near and climbs back on (0.5 s tell).
- **Death:** it flips onto its back, legs curling in; a full one bursts.
- **Sounds:** `tick_quest`, `_drop`, `_latch`, `_burn`, `_hurt`, `_death`. Icon `bloodtick`. `Net.PROTOCOL` 88.
- **Tests:** features `_bloodtick` (the set, the perch on the bark, quest, drop, drink, scent, no hiding, a friend's blow, the lodge's fire, gorged, climbing back on); the LAN mode drops one on the guest, checks it drinks and lights the guest on its own phone, and that the host's blow takes it off.

**Step 6b, the White Hart: done (7 Dec 2026).** On its own rig in `WildModels`: a tall white hart, its coat pale as frost, great silver antlers with many tines, dark eyes with a glint, a white flag of a tail, fireflies drifting about it.
- **One a night at most** (`Director.hart_slain`; never two at once): it roams from 2:00 (weight 0.25). It never harms anyone.
- **Behaviour** (`SelvaWildMind`): it grazes, head down, wandering a little. Whoever it sees within 20 m (less while hidden in a thicket) startles it (0.7 s: head high, ears forward, a forefoot stamping, its alarm bark); then it bolts away from everyone near, at 9.5 m/s, until nobody is within 36 m. Struck, it bolts at once.
- **Killed:** its heart, a relic (`PowerDefs.HART`, "Heart of the White Hart": 25% faster and 3 health a second, lost on death; Mario's choice, 7 Dec), lies where it fell; whoever killed it is made the hunt's quarry at once (`SelvaHunt.make_quarry`) and marked for 30 s (`Player.hunted_by_horn`, `Net.selva_marked` for a guest); every phone is told, the killer in its own words; far off, the goddess's horn sounds.
- **Death:** its legs fold, it lies down on its side, and it goes up in motes of light.
- **Sounds:** `hart_alarm`, `_flee`, `_voice`, `_hurt`, `_death`, `_slain`. Icons `white_hart`, `hart_heart`; the relic has its own pickup mesh.
- **Tests:** features `_white_hart`; the LAN mode has the guest kill it and checks the heart on both phones, the guest the quarry on both, and marked on its own.

Step 6b is complete: Selvaria's night is roamed by its own creatures (DEC-024).

**Step 7a, the Adorer of Venadora: done (7 Dec 2026).** The Ascendant's fourth profession (`AbilityData` spec `adorer_venadora`, colour `b4d46a`, icon `spec_adorer_venadora`: Venadora's face over a hunting horn), earned by winning a night on Selvaria as the Ascendant (`Game.note_beyond_win`). Numbers in `AscendantKit`.
- **Venadora's Horn** (the art, 16 s): you and allies within 10 m join the Pack for 8 s, 20% faster (status "Pack"). Membership and rules go to every phone (`World.join_pack`, `Net.pack_call`); marks are counted on the host from the hitter's id (`Zombie.take_damage` → `AscendantKit.harry`), so a guest's own blows count. Pets' and allies' blows do not.
- **Harried:** each Pack hit adds a mark, two when the last mark was another member's; marks fade after 5 s without one. Three pips over the enemy show the count, lit and hollow (`HarriedMarks`, `Net.Fx.HARRIED`). **Brought Down** at three: knocked down 1 s and struck for 45 (bosses and minibosses only struck), then no marks for 3 s.
- **The tree** (replacing the brief's placeholder nodes): Long Call (+4 m) / Swift Pack (+15%); Blood Scent (Harried enemies take 15% more) / Share of the Kill (Brought Down heals the Pack 8); Long Hunt (+3 s) / Rallying Horn (art cooldown −25%); Brought Low (+0.6 s down, +15) / Second Wind (the horn heals the Pack 10); the top node, the Turned Hunt, adds 20 to Brought Down.
- **The Turned Hunt** (DEC-021 finale, `ProfessionCapstone`): the horn readies it for 6 s; tapped again, Venadora's herd of light (`TurnedHunt`: a great stag, two stags and a hind, the `SelvaModels` beasts) runs 20 m through the enemy faced, striking it and everything in its path for 60, harder on bosses, minibosses and mutants. It starts ahead of and beside the Adorer, so it streams past their eyes.
- **Sounds:** `pack_horn`, `pack_brought_down`, `turned_hunt`. The leaderboard knows the profession (`server/leaderboard/src/classes.json`).
- **Tests:** rework `_adorer_venadora` (earning, the horn, marks, double marks, Brought Down, a miniboss only struck, fading, out of the Pack, the Turned Hunt); the LAN mode sounds the horn on the host and checks the guest runs with the Pack on its own phone and that its blows bring an enemy down on the host.
- **For step 8:** add Selvaria to `Game.ARCHIPELAGO_MAPS` with `Game.MAPS` (a finished match there then unlocks the Ascendant) and name it in the "archipelago" unlock text; the Codex and the Ascendant's class text should mention the new profession.

**Step 7b, the Trophy Hall's reward: done (7 Dec 2026, DEC-025).** `SelvaHall` (`scripts/selva_hall.gd`), placed by the map piece `MapSelva` "trophy_hall" at the gap in the Hall's wall (the way in is a trench, banks 13 to 15 m high either side).
- **Trophies:** while the gate is shut, a fallen Thrall's trophy, after it lands, gives way to a trophy to take up (`Pickup.Kind.TROPHY`, 150 s; `SelvaHall.leave_trophy`, `SelvaGear.TROPHY_RISE`). A player carries up to 3 (`Player.trophies`, shown on the status bar with a count) and leaves them where they fall.
- **The gate:** a timber gate in a frame of great posts, a crossbeam with three iron pegs each marked with the hunt's ochre slashes, and a lintel crowned with a stag's antlers. Within 4.5 m of it, carried trophies hang one every 0.6 s; the third swings the leaves in (2.6 s) and opens the way (`Net.selva_hang` from a guest, `Net.selva_hall` from the host). Sounds `trophy_take`, `trophy_hang`, `hall_open`.
- **The reward,** on a stone dais at the Hall's far end, lit green, until taken: **Venadora's Recurve** (`WeaponDefs.RECURVE`, never random loot: `"found"`, `WeaponDefs.random_find`; power 1.35, 48 m; each arrow marks the enemy hit, 25% more damage from everyone for 5 s, with the hunt's ochre sign over it on every phone, `QuarryMark`, `Net.Fx.QUARRY_MARK`; sound `recurve_shot`, `quarry_mark`) and the **Mantle of Leaves** (`PowerDefs.MANTLE`: stand still 1 s and you are hidden as in a thicket, anywhere, `SelvaHunt._tick_player`; lost on death; sound `mantle_hide`). Icons `thrall_trophy`, `venadora_recurve`, `mantle_of_leaves`. `Net.PROTOCOL` 89.
- **Tests:** features `_trophy_hall` (the trophy left and carried, at most 3, dropped on death; hung only at the gate; the third opens it, the way on foot into the Hall, the leaves; the reward; no trophies once open; the Recurve never random, its mark and the 25%; the Mantle); the LAN mode has the guest hang three trophies (open on both phones, the reward on both) and mark an enemy with a Recurve arrow (marked on the host, the sign on both).
- **For later:** the Codex should list the Thrall Trophy with Wood and Arrows (step 8); bots carrying trophies to the gate (step 9).

**Step 7c, the map weapons: done (7 Dec 2026).** Both lie about on Selvaria only (`"maps"`), appended to `WeaponDefs.ALL` after the Recurve.
- **Boar Spear** (`WeaponDefs.BOAR_SPEAR`): power 1.3, 4.2 m thrusts at one enemy. Held, it is braced (`BoarSpear.braced`, status icon `boar_spear+shield`): a charge ring (the sow's TUSK, Venadora's CHARGE, a Beater's DRIVE) striking you from within 60° of where you look runs onto it (`BoarSpear.meets`, called from `MistSeal.strike`): you take nothing, the charger takes 4 times a thrust, then 1 s before it can meet another. The charge is stopped on the host (`BoarSpear.stop`, `Net.charge_stopped` from a guest): its rings still to land fade (`MistSeal.break_from`), and its mind ends the run (`MesenllaMind.braced`: the sow dazed, Venadora stunned as by a trunk, with her banner); any other charger is stunned 2 s. Sound `spear_braced`.
- **Hunter's Bolas** (`WeaponDefs.HUNTER_BOLAS`): thrown, uses arrows; the first enemy hit is rooted 2 s (`Projectile.roots`, `BoarSpear.tangle`), and a charging one stopped (the host checks it is charging); bosses shrug them off. Their own hide-and-bone mesh and icon; in flight they fly as the Pathfinder's.
- **Tests:** features `_selva_weapons` (on Selvaria only, appended last, icons and sound; braced, the sow run onto the spear: unhurt, 4 times, her line gone, dazed; turned away she tosses you; another weapon, not braced; the bolas root and stop her; Venadora shrugs the bolas off but reels on the spear); the LAN mode braces the guest against a sow the host sets charging (unhurt on its phone, stopped on the host) and has its bolas stop her next charge.

Step 7 is complete. Still for later: bots that brace against charges or throw the bolas (step 9).

**Step 8a, the island offered: done (7 Dec 2026).** Selvaria is in `Game.MAPS` (Survive the Night and Co-op; never versus) and `Game.ARCHIPELAGO_MAPS` (a finished match there unlocks the Ascendant; the "archipelago" unlock text names it), on the boards (`Board.MAPS`, the server's `MAPS`), windy (`Weather.WINDY_MAPS`).
- **Its place** (`Places.ALL`): name, icon `map_selvaria` (a wooded island round a great oak, antlers in the sky), lore and three tips. **Its painted view** (`PlaceVista._selvaria`): pines closing in, the Heart Oak's crown over the treeline with a green light at its foot, a lodge's window far off, the White Hart in the glade, fireflies and a green mist. **Its spot on the sea chart** (`WorldAtlas.SEA_SPOTS` 0.9, 0.79, where an uncharted island was; sailed to from Thalys): a small dark forested island, the Heart Oak's glow and one lodge fire.
- **Its dawn:** `dawn_selvaria` (her horn once more, far off, then the dawn chorus waking).
- **Codex:** Selvaria's creatures have their own group, "Creatures of Selvaria" (`CodexPanel.enemy_group` 7; the cult is 8 and the bosses 9), and their own badge colours (`map_selvaria`); the Fontanova group is now "Creatures of Fontanova and Thalys", as Thalys's own creatures were in it. The Thrall Trophy is among the items.
- **Still for step 8:** Selvaria's own music (it plays the Village's; `tools/make_music.py` needs the VSCO 2 CE samples, DEC-017), and the art stand-ins listed under step 1 (the lodges, a hollow Heart Oak, mossy rock, a waterfall, the far islands, the birds).

**Step 8b, the art pass, first part: done (7 Dec 2026).** Judged from the player's camera by day and night.
- **The Heart Oak** (`SelvaFlora.heart_oak`): a trunk far broader than any other on nine buttress roots, gnarled and mossed; a hollow facing the glade, dark, with a green light deep inside (a glowing core, a glow and a light on the glade); five great limbs hung with pale moss; a crown wider and higher (about 27 m), a richer green than the forest.
- **The ground** (`Terrain._tint`, the island marked `forest` by `MapBuilder.ground`): Selvaria no longer wears Fontanova's burnt-gold grass and pale limestone; deep green moss and grass with drifts of brown leaf litter, dark mossy rock where steep. The ground shader's cliff rock takes `rock_tint` (Selvaria's darker and greener).
- **The cliffs** (`FontaBuilder.cliff_faces(b, r, mossy)`): dark grey-green northern rock with lichen bands, blocks leaning a little, moss thick on the ledges and trailing down the faces.
- **The lodges:** weathered dark timber under moss-grown roofs, a stag's antlered skull on its board over each door (`MapSelva` "lodge_antlers"), and at every hearth a ring of mossy stones round old ash and charred logs under an iron tripod and pot (`MapSelva._fire_ring`). The lit lodge's fire burns in its ring, sparks going up, a warm firelight beside Venadora's green (`SelvaHunt._show_lodge`); the beam stays as the sign seen across the forest. The fire is not a world fire (it does not light those near it, so hiding is unchanged).
- **Still to do:** a real waterfall at the falls, Selvaria's own far islands and sea stacks, birds of the night forest instead of crows, the Ruined Tower's ruin and the Hermit's cave mouth.

**Step 8c, the music: done (7 Dec 2026).** Selvaria's own three stems, `selva_night`, `selva_hunted` and `selva_dawn` (`tools/make_music.py`, rendered from the VSCO 2 CE samples with Mario's leave, 7 Dec; `Sfx.MUSIC_SETS["selvaria"]`). G minor, leaning on the hunt: the night opens with a hunting horn's call far off and its echo, the theme on the horn and then the violins, pizzicato footsteps creeping under it, an owl on the low flute and wind in a bowed cymbal; the hunted stem gallops (long, short, short in the strings and kettledrums) with the call blared every phrase; at dawn the call sounds once in the major and the theme turns to B flat major, birds waking in the piccolo. Like all the music, rendered, not heard by Claude (DEC-017): Mario's ears decide.

**Step 8d, the art pass, second part: done (7 Dec 2026).**
- **The falls** (`MapSelva` "falls", from the stream's lip to its foot): a sheet of white water over the stream's own (`falls_foam.gdshader`: ragged streaks racing down, each lane at its own pace, thick at the lip and the foot), soft foam at the foot, spray rising, and their roar (`falls_roar`, a seamless loop in an `AudioStreamPlayer3D`, heard from 45 m; not a network sound).
- **The Ruined Tower** (`MapSelva` "ruined_tower", in place of the plain round tower): a mossy stone core, its top broken into wall stubs of uneven height with a gap, slits for windows, ivy climbing it and blocks fallen round its foot; clear of the fog, a perch on its top.
- **Left for step 8e** (done, below): the Hermit's cave mouth, birds of the night forest, the near sea stacks. The far islands stay: they are the gods' other islands, seen from here too. Still for later steps: bots that keep clear of a sow's family, knock ticks off friends and leave the Hart alone (step 9); the roamers' weights and counts are tuned with the night (step 9).

The birds are wood pigeons (step 8e): pale undersides and white wing bars against the night sky. Under the trees the canopy hides them, so their clatter carries the tell there; from open ground they are seen.

**Step 8e, the art pass, third part: done (8 Dec 2026).** Step 8 is complete.
- **The stampede's birds** (`BirdRig` "woodpigeon"): wood pigeons in place of crows, smaller and quicker-winged, blue-grey with a pinkish breast, a pale belly and underwings, white bars across the wings and on the neck and a dark band at the tail's end. Seen from below at night those make them out against the sky; the sound (`hunted_birds`, a clatter of wings and alarm cries) was already theirs.
- **The near sea stacks** (`MapSelva` "sea_stack", in place of Fontanova's limestone pillars): two or three leaning columns of the island's dark rock in craggy courses, moss on their ledges trailing down, heather on top, two trees bent by the sea wind and a ring of surf at the foot (only over water). The stack that stood at the waterline is moved out to sea (130, 82).
- **The Hermit's cave** (`MapSelva` "cave_mouth", on the crag's south face at (74, 66.2), clear of the hut, facing the Hermit's trail): a spur of boulders in leaning courses framing a dark mouth under a heavy lintel, moss and ivy hanging over it, a deer's hide hung in strips half across it, herbs drying, firewood stacked and a chopping block with its axe. It stands proud of the face and clears the cliff rock just behind it (a planting clearing laid before the flora, which `FontaBuilder.cliff_faces` already honours); you can step 2 m inside.

**Step 9a, bots on Selvaria: done (8 Dec 2026).** `SelvaBot` (`scripts/selva_bot.gd`) holds the rules and numbers; `BotPlayer` asks it.
- **Left be:** the White Hart always; a calm Bristle Sow and her litter (never struck, kept `SOW_BERTH` clear of through `World.ground_shunned`, a bot inside backs out). Raging, the sow is fought; her litter never.
- **Rescue:** a friend hung from a Springbough or with a Bloodtick on their back, within `RESCUE_REACH`, is cut free before anything else in sight, unless something is at the bot's throat.
- **Trophies:** a bot fetches a Thrall's trophy and carries it to the gate (it hangs there like a person's).
- **The lit lodge:** with nobody to follow, a bot waits there; hurt below `HURT` or ticked, it goes to mend (within `LODGE_GO`), backing off a fight to it.
- **Venadora's flight:** bots run after her, seen or not.
- **The Boar Spear:** a charge's ring about to strike a bot that carries the spear: the spear in hand, facing the charger, standing (after its thinking time times `BRACE_AFTER`).
- **Bots and rings, on every map (LL-042):** no ring had ever struck a bot (its `Player` was never among the strike's targets). Now rings strike the host's bots, and bots step out of a ring about to land on them (`BotPlayer._out_of_ring`, into its eye when nearer), still fighting as they go. On Selvaria the hunt now ticks bots too: they hide in thickets, mend at the lodge, hang trophies, are revealed by Venadora's call, trampled by the Hunted, ticked and cut down. Fontanova's altar blessing and bloom poison reach bots too.
- Still for step 9: breaking a Beater line on purpose (they fight it as any enemy), bracing or throwing the bolas on purpose; load time and frame rate on phones; tuning.

**Step 9b, performance: done (8 Dec 2026).** Measured with a probe from the player's eye (20 views: the start, three lodges and the Heart Oak, four ways each, at night; Mesa llvmpipe, 1280 × 720, so counts compare and timings only relatively):
- **Far trees** (`SelvaFlora.TREE_NEAR`, `tree_mesh(key, far)`): each tree shape has a far version with about a quarter of its triangles (every other clump of leaves, 25% larger and plainer, from the same random draws so the crown keeps its shape; no root flares, small limbs or birch marks). Each 40 m square draws its trees in full near by and the far copy beyond (visibility ranges measured to the square's middle, 4 m margins), so draw calls do not change. Renders by night and dawn side by side with all trees in full: hard to tell apart.
- **The forest floor's reach** (`SelvaFlora.HERB_SIGHT`, 40 / 55 / 72 m by quality, Fontanova's is 55 / 78 / 130): under the trees and in the haze the far floor hardly shows.
- **Kept between worlds** (`SelvaFlora.plant_island`, as `FontaFlora`): the first world keeps its cliff faces, merged floor and grass; later worlds place them again, and thickets leave out plants the kept floor already has (planted after all if the land turns out to have changed).
- Medium quality: triangles from 541k average / 981k worst to 340k / 492k (Fontanova 283k / 511k), draw calls 264 / 467 to 257 / 457. Low: 225k / 346k (Fontanova 217k / 406k). High: 653k / 869k (Fontanova 493k / 858k). A world after the first builds in 1.3 s instead of 4.3 s (Fontanova 1.3 s); the first is still about 5 s at medium.
- Still to do on phones: Mario's frame rate and load time on his devices.

**Step 9c, a tuning screen: done (8 Dec 2026); numbers left for Mario's play.** `tests/sim.gd` takes `map=` now. Two fixes came out of it:
- **The opening crowd** (`Director.begin`): the night opened by calling for its starting number of roamers, but each Thrall brings its band, so Selvaria opened with about 14 Thralls instead of 6, and their bugles drew 11 onto the player within 5 s (the sim died at 46 s). The opening now fills by bodies (and tries again where a roamer finds no room), on every map (LL-043).
- **Bloodticks are fixtures**, like Springboughs: a tick waiting on its trunk no longer takes room from the night's crowd.
- After them, a sim player (skill "good", medium quality, seeds 731 and 732) survived Selvaria for 104, 559 (infantry) and 340, 313 s (ranger), mean 329 s, against Fontanova's 264, 599, 257, 272, mean 348 s, without using the thickets or the lodges. Trophy Thralls dealt most of the damage, and more enemies hunted at once (12 to 20, against 6 to 8). No number changed: four nights is too few to tune by, and the sim does not hide or shelter as the night is meant to be played.

**Step 10, after Mario's first play (8 Dec 2026).** His seven points were fixed in `2ae5033` (lobby, banners and messages, the Trophy Hall's walls, the water, the Thralls' voice, Venadora); for "easy, repetitive, few kinds of enemy" he chose new creatures (DEC-026):
- **The Hound of Venadora** (`WildModels` "venadora_hound", `SelvaWildMind._hound`): a tall shaggy grey deerhound, moss in its coat, eyes of green fire, a vine collar with a bone token. Packs of `PACK` (`Director._hound_pack`, the first the leader), at most `HOUND_MOST` out. The first of a pack to see you from beyond `HOUND_CLOSE` bays (`BAY_TELL`, head up) and its pack and any hound within `BAY_REACH` come; one bay a pack per `BAY_HUSH`. Within `HOUND_NOSE` it finds you by scent, thicket or none (`Zombie._can_see`). Close, they circle at `CIRCLE_RANGE` and lunge in turns: a crouch (`LEAP_TELL`), the ground marked where you stand (`MistSeal.Style.LUNGE`, a bite that slows you `LEAP_SLOW`), and a leap that lands just short of you; a stun breaks the crouch. Its death: legs go, it falls on its side and paddles, then the moss takes it. Sounds `vhound_*` (barks, never a wail).
- **The Night Owl** (`BirdRig` "owl", a flyer): circles and stoops as the eagles do, but first, seeing someone the hunt does not already see, hangs and hoots (`HOOT_TELL`): they are revealed (`hunted_by_horn`, `OWL_REVEAL`) on their own phone (`Net.selva_marked` for others and bots). At most every `HOOT_EVERY`; `Director.OWLS_MOST` at once. Sounds `nightowl_*`.
- Trophy Thralls are rarer (weight 2.2, was 3.0). A sim night (ranger and infantry, seeds as before) now sees about 12 packs, 12 to 18 bays, 24 to 76 leaps and 3 hoots; hounds dealt 98 and 117 damage, and the sim lasted 354 to 544 s (329 s mean before). The sim does not hide, so it cannot judge what the hounds and owls are for: Mario's play decides their numbers.

## The rebuild (DEC-027, Mario 13 Dec 2026)

Mario: "The map and gameplay could be improved greatly. Be ambitious." He chose distinct forest zones, a dark and frightening night, the lodges as set pieces, a stealth hunting loop and a night in acts, delivered as **one big rebuild** (pushed to `dev` only when all of it is done and tested). The island's shape, coast, trails and lodge places stay. Numbers marked *start* are for tuning.

**1. Forest zones** (`SelvaFlora.ZONES`): each part of the island its own trees, floor, light and sound, so every route looks and plays differently.
- **Old Oak Wood** (the middle, round the Heart Oak): ancient spreading oaks, a few giants with trunks two to three times as thick, mossy boulders, fallen oaks with their root plates up, ferns and bluebells. Medium cover.
- **Beech Height** (north-east, the Ruined Tower): tall straight grey beeches, a high canopy, a bare floor of copper leaves. Long sight lines and little cover: dangerous to cross.
- **Yew Dark** (north and west, the Trophy Hall): old yews, low and dense, a floor of needles and little light. The best cover and the darkest place.
- **Birch Marsh** (the lake shore and along the stream): birches and alders on tussocks, reeds and pools, mist over the water, moonlight on it.
- **Charcoal Coppice** (south-west): hazel stools, stumps and stacked logs, bramble, smoke drifting from the clamp.
- **Gorge** (east): steep mossy rock, ferns, the falls.
- **Crag Heath** (south-east, the Hermit): pines on rock, heather and gorse, boulders.
- New pieces: giant oak, yew, Scots pine, alder, a dead snag, fallen logs and root plates, boulders; floors of leaf litter, needles, reeds, heather.

**2. A dark night**: dark under the canopy, moonlit in the glades, so hiding means something.
- The dark follows where you stand: each zone has its own darkness (ambient light, fog thickness and colour) and the night's light eases to the zone you are in. Yew Dark is the darkest, the glades and marsh the brightest.
- Mist lying over the marsh, the gorge and the Yew Dark, fireflies in the marsh and glades; the lit lodge's fire glows through the trees. (Shafts of moonlight were tried and dropped: from a player's eye they read as slabs of light against the sky.)
- Your own light (`Player._light`) and enemies' glowing eyes keep the fight readable. Measured against step 9b for phone cost.

**3. The lodges as set pieces**, each its own place, with its hearth (`MapSelva` "sanctuary") inside:
- **Lakeside Boathouse**: a lodge on stilts over the lake, a deck, a jetty and a moored punt; reached along the jetty.
- **Ruined Tower**: a stair inside climbs to its broken top, a lookout over the beech canopy.
- **Gorge Lodge**: on the gorge's lip, a deck out over the falls, the fallen-tree bridge from its end.
- **Charcoal Burners' Clearing**: the clamp, a smoking earth mound glowing through its vents; its smoke hides you as a thicket does. Log stacks and the burners' hut with its lean-to.
- **Hermit's Cave**: a cave you walk into, a rock chamber with a bed, candles and drying herbs; one way in.

**4. The stealth hunting loop**: turn the hunt back on the hunters.
- Enemies show what they know: a small mark over each, none while unaware, "?" while suspicious or searching, "!" while hunting you.
- **Losing them**: hidden in a thicket (or smoke) and out of a hunter's sight for LOSE_TIME (*start* 3 s), it loses you and searches where it last saw you, beating through the thickets near it for SEARCH_TIME (*start* 12 s), then goes back to roaming. Hounds still find you by scent.
- **Ambush**: a blow struck from hiding on an enemy that is not hunting anyone, or on one searching for you, deals AMBUSH more (*start* +100%), with its own notice; struck from hiding it also staggers it. Not on any roaming enemy from the open, so a sniper gains nothing; not on bosses. Backstab gifts add to it.

**5. The night in acts**: each horn opens an act with a goal for the party, shown as a banner and a goal line, the same on every phone.
- **Kindle the lodge** (every act): a newly lit lodge's fire has to catch: someone stands at its hearth for KINDLE (*start* 20 s) while the hunt closes in. Until it catches, it does not mend or calm. Kindled, it drops a supply cache.
- **Act I, The Hunt Gathers** (the start): reach and kindle the first lodge.
- **Act II, The Hounds Loosed** (the first horn): Venadora's pack is loosed on the quarry from out of their sight; reach the new lodge and kindle it (a hound will not come into a kindled lodge's light).
- **Act III, The Master of the Horn** (the second horn, as before): he comes; silence him (lodges stay lit longer).
- **Act IV, Venadora** (her arrival): the hunt is hers.

**The rebuild, built (13 Dec 2026; one push, DEC-027).**
- **Zones** (`SelvaFlora.ZONES`): eleven entries, borders wandering (`ZONE_STEP` grid, noise), each its trees, floor colour (`Terrain._tint`), grass (`FontaFlora.carpet` "sparse"), herbs, fallen things and darkness. New trees: giant oak (eight placed by hand, `GIANTS`, solid trunk 1.35 m), yew, Scots pine, alder, dead snag; new floor plants: reeds, heather, gorse, fungi, leaf litter, needles; fallen logs, root plates and boulders (`_fallen_things`, solid). Thick parts plant a second tree in a square (`"dense"`): 934 trees, was 661. Thickets follow the parts (`tools/make_selvaria_map.py` OPEN/DENSE): 59, was 53, few on the Beech Height. The map screen names the parts.
- **Night** (`SelvaNight`, drawn only): the shade eases to `dark_here` (zone darkness, less where the canopy opens, `open_at` from the trees), darkening ambient, moon and fog (`World.shade_*`, `apply_shade`); your own light grows in the shade (`Player.night_eyes`); mist over the marsh, gorge and Yew Dark; fireflies. Selvaria's base night is darker too. The dark also counts in the rules: hidden in a thicket, enemies see you less far under darker trees (`SelvaHunt.DARK_HIDE`).
- **Lodges** (`MapSelva` "boathouse", "tower_stair", "lookout", "charcoal_clamp", "hermit_cave"): the boathouse's deck and jetty over the lake (its hearth on the deck), the tower raised to 24 m with a stair of slabs round it to a lookout over the canopy, the gorge lookout over the falls, the clamp smoking (its smoke hides you: `World.smoke_cover`), the Hermit's chamber with its hearth, bed, table and candles.
- **Stealth** (`SelvaStealth`): losing the hunt and beating the thickets (`LOSE_TIME`, `SEARCH_TIME`, `BEAT_MOST`, `BEAT_NEAR`), the Ambush (narrowed from the design: from hiding, or on a searcher; a shot from the open at a roaming enemy is only a shot), the marks.
- **Acts** (`SelvaHunt` kindling, `Director.loose_hounds`): every lodge's fire must be kindled (`KINDLE`, at most `KINDLE_MOST` speeding it), then mends, calms and drops a cache; the first horn looses a pack on the quarry; hounds wait at `FIRE_KEEP` from a kindled hearth; bots stand at the hearth to kindle it (`SelvaBot.KINDLE_WAIT`). `Net.selva_hunt` carries the kindling, `Net.PROTOCOL` 91.
- **Measured** from a player's eye (20 views, medium quality, software): 341k triangles on average (was 354k), 618k at worst (was 532k: the Landing looking inland, two giants near it), 278 draw calls on average (was 266). A second world builds in 1.3 s (was 1.4 s), after LL-048.
- A sim night after it (skill "good"): ranger 368 s (the Master), infantry 674 s (Venadora); before it 354 to 544 s. The sim does not hide, so it judges none of the stealth; no number was tuned on it.
- Not yet judged by anyone but renders: all of it on a phone, and whether the night is too dark to play there.

**Mario's second note (14 Dec 2026, DEC-028).**
- **The Thrall's scream** was its bugle (`thrall_bugle`, a breath swept up to 1.5 kHz through the skull). Remade as two deep bellows (88 to 64 Hz, 95% of the energy under 530 Hz) with bone knocks, and played at half the volume; `thrall_inhale` is a board's creak and a low breath.
- **The ? and ! marks** are gone, from every creature: `SelvaStealth` is static rules only now. Losing the hunt, searching and the Ambush stay.
- **Trophies:** the gate has `SelvaHall.PEGS` (seven) pegs, and a fallen Thrall adds `TROPHY_SHARE` (0.3) to `SelvaHall.trophy_tally`; one leaves a trophy each time the tally reaches one, so about one in three, and steadily, not by luck.
- **The Trophy Hall** stands on a terrace (`HALL_FLOOR_Y` 15.5, above all the hill round it; it was sunk to 7 m, so you could drop in over a wall and be trapped). Walls 7.5 m over its floor all round; a ramp (`HallWay`) climbs from the trail to the gate. Its grove of yews inside is kept. Features checks that no ground outside its walls is above its floor.
- **The map** (`MapPanel`, every map): painted once on a worker thread from the land itself (`Terrain.map_colour`, lit from the north-west, contour lines, woods from `World.tree_spots`, Selvaria's thickets stippled, `Terrain.water_top` water, a line of foam on every shore); roads, buildings, landmarks and players drawn over it crisply. Names are placed so none covers another (`_place_label`), points before regions; the parts of the forest are named once each, in a fainter hand (`MapSpot` "region"). Selvaria's lodges are drawn as lodges, the lit one burning (green once kindled), with the Heart Oak, the Hall's gate (open or shut) and a ring on the quarry. The map screen has a key.
- **The minimap** (`Hud.minimap`, a `MapPanel` with `follow`): top right under the menu buttons, `span` 90 m round you, north up, rounded (`assets/shaders/minimap.gdshader`), an arrow at its edge toward the lit lodge. A tap on it (or M) opens the whole map (`Main.open_map`; closing it goes straight back to the game).
- **The title screen** flies over Selvaria (`World.MENU_TOUR_SELVARIA`: the Landing, Crag Heath, the Gorge, the Beech Height, the Hall, the lake, the Heart Oak).
- **The Archer of the Hunt** (`selva_archer`, DEC-012): Selvaria's one that fights from afar. A hooded archer in a cloak of leaves with a yew longbow (`SelvaGear.archer`, `longbow`), on "normal_b". Keeps `ARCHER_BAND` (10 to 19 m) from its mark, draws (`DRAW_TELL` 1 s: pose "BowDraw", `sarcher_draw`, the glints in its hood flaring green on every phone), aims `DRAW_LEAD` ahead and looses its own arrow (`World._hunt_arrow_mesh`, `sarcher_loose`); then slips aside (`SLIP_TIME`). A stun in the draw spoils the shot; hard by it, it strikes with its bow. Roams from minute 1.5, at most `Director.ARCHERS_MOST` (4) at once, pool 5. Icon `selva_archer`; sounds `sarcher_*`, at the end of the lists; poses "BowDraw" and "BowLoose" at the end of `Net.ANIMS` (59 of 63); `Net.PROTOCOL` 92. `BodyAnim` can now turn the left wrist ("wrist_l"), only in animations that ask for it.
- **Tests:** features `_selva_archer` (its parts, the draw and its tell, the arrow, a hit, the spoilt shot, backing away, the cap), the Hall's terrace, the trophy share and seven pegs.

## Build order on `dev`

1. Map blockout and walk test.
2. Lodges, horn and quarry.
3. Beaters and Springbough.
4. Glowcap and the Hunted.
5. Master of the Horn.
6. Venadora.
6b. Selvaria's own roaming enemies (DEC-024).
7. Profession and finale.
8. Atlas, place texts, loading painting, music and Codex.
9. Bots, network and performance pass.

Each step lands with its tests.

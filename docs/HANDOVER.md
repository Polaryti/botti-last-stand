# Handover

**Updated:** 14 Dec 2026 (Selvaria rebuilt as one push, DEC-027; LL-048 to LL-052).

## Last completed work

- Nearby pickups, pickup notices and Codex entries share exact effects and the combat palette. This includes Honey and Royal Jelly, arrow potions, familiars and the actual Mysterious Flask result.
- Ranger, Bandit and Plague Doctor each add two bundles to the opening arrow stock and restock target. Weapon permissions determine who can take arrow ammo and arrow potions. The Thief Imp checks usefulness before fetch and on arrival.
- Gunner's Breach Round replaces Grapeshot under the same ownership key. Every fourth shot deals 50% more damage and pierces two extra enemies at normal reach. Both normal and charged musket balls take Fire and Bouncing Arrows effects.
- Stable stays at [0.23.3](https://github.com/Polaryti/botti-last-stand/releases/tag/v0.23.3), main commit `c212101`. Mario reported on 4 Dec that its open phone checks passed (Pelagros interruption as guest and host, late four-player Mist Bastion, Armory emblems, Rat King Fetch).
- Mario deleted the stale v0.24.0 GitHub release. Its Git tag (`ab38376`) remains; the updater reads releases, not tags.
- Selvaria rebuilt (DEC-027, Mario 13 Dec: "be ambitious"; he chose zones, a dark night, set-piece lodges, a stealth loop and a night in acts, as one big push). Forest zones with new trees (giant oak, yew, pine, alder, snag), floors and fallen things (`SelvaFlora`); a dark night that follows where you stand (`SelvaNight`, `World.shade_*`); five set-piece lodges (`MapSelva` boathouse, tower_stair, lookout, charcoal_clamp, hermit_cave); losing the hunt, searching, the Ambush and marks (`SelvaStealth`); kindling each lodge, its cache, the hounds loosed at the first horn (`SelvaHunt`, `Director.loose_hounds`, `Net.PROTOCOL` 91). Every map builds faster (LL-048). Details and measurements: `docs/SELVARIA.md` "The rebuild, built".
- Selvaria's variety (DEC-026, Mario's choice): packs of Hounds of Venadora (bay, track by scent through thickets, circle and lunge in turns with a marked leap) and Night Owls (hoot to reveal you to the hunt, then stoop). `WildModels`, `SelvaWildMind._hound`/`_night_owl`, `Director._hound_pack`, `MistSeal.Style.LUNGE`, sounds `vhound_*`/`nightowl_*` (LL-047: the first names overwrote Port Vael's and Mesenlla's sounds, restored). Thralls rarer. Details: `docs/SELVARIA.md` step 10.
- Mario's first play of Selvaria, fixed: the lobby's places wrap (`Main._setting_row` is an HFlowContainer); banners wrap to a headline and a smaller line (`Hud.lay_banner`) and Selvaria's messages are rewritten short; the Trophy Hall's walls are coursed stone (`MapSelva` "hall_wall") standing over the hills (LL-044); Selvaria's water has its own shader and you wade in it (LL-045, `Terrain.water_top`, wading splashes); Thralls' voice limited and remade (LL-046); Venadora stalks and circles instead of kiting, Hoof Stamp close in, bounds clear when stuck, shorter cooldowns, a new fall.
- Selvaria step 9c, a tuning screen (`tests/sim.gd` now takes `map=`): fixed the opening crowd (it counted spawn calls, so Thrall bands made it about 14 instead of 6, LL-043) and made Bloodticks fixtures. After that a sim player lasts about as long on Selvaria as on Fontanova; no numbers were changed.
- Selvaria step 9b: performance. Far trees past `SelvaFlora.TREE_NEAR`, a shorter reach for the forest floor (`HERB_SIGHT`), and the planting kept between worlds like Fontanova's. Medium quality: 340k triangles on average from the player's eye (was 541k), 492k worst (was 981k); a world after the first builds in 1.3 s (was 4.3 s).
- Selvaria step 9a: bots on Selvaria (`SelvaBot`): leave the White Hart and a calm sow's family be, cut down snared and ticked friends first, carry trophies to the gate, wait and mend at the lit lodge, chase Venadora's flight, brace the Boar Spear against a charge. Found and fixed (LL-042): a bot's `Player` was never in `world.players`, so no ring had ever struck a bot on any map, and Selvaria's hunt, hall, horn call, stampede and Fontanova's altar and blooms skipped bots. Rings now strike the host's bots, and bots step out of rings (`BotPlayer._out_of_ring`).
- Selvaria step 8e (step 8 complete): wood pigeons rise ahead of a stampede (`BirdRig` "woodpigeon"), the near sea stacks are Selvaria's own dark mossy rock (`MapSelva` "sea_stack"), and the Hermit has a cave mouth in his crag (`MapSelva` "cave_mouth").
- Selvaria step 8d: the falls (white water, foam, spray and a looping roar) and the Ruined Tower (broken top, ivy, fallen stones).
- Selvaria step 8c: its own music, `selva_night`, `selva_hunted`, `selva_dawn` (G minor, the hunting horn's call, the gallop, a dawn in B flat), rendered from the VSCO 2 CE samples (kept in the workspace at `/home/claude/vsco/repo`, never in Git).
- Selvaria step 8b (art pass, first part): the Heart Oak rebuilt (hollow with a green light, buttress roots, hanging moss), Selvaria's own forest ground and mossy rock, and the lodges dressed (timber and moss, antlers over the doors, fire rings, the lit lodge's fire).
- Selvaria step 8a: the island is offered on dev builds (night and co-op, never versus), with its place, map icon, painted loading view, sea-chart spot, dawn sound, boards and its own Codex group. It still plays the Village's music.
- Selvaria step 7c: the map weapons, the Boar Spear (braced: a charge from the front runs onto it, `BoarSpear`, `MesenllaMind.braced`, `Net.charge_stopped`) and the Hunter's Bolas (root, stop a charge). `Net.PROTOCOL` 90. Step 7 is complete.
- Selvaria step 7b (DEC-025): the Trophy Hall's gate, Thrall trophies to carry and hang, and its reward, Venadora's Recurve (marks the quarry) and the Mantle of Leaves (`SelvaHall`, `Pickup.Kind.TROPHY`, `QuarryMark`, `Net.selva_hall`/`selva_hang`, `Net.PROTOCOL` 89). Details in the brief's Progress.
- Selvaria step 7a: the Adorer of Venadora, the Ascendant's fourth profession, earned by a win on Selvaria as the Ascendant (`AscendantKit.horn`/`harry`/`brought_down`, `World.join_pack`, `Net.pack_call`, `HarriedMarks`, `TurnedHunt`, `ProfessionCapstone.turn_hunt`). Details in the brief's Progress. Also fixed for every toast: one-line toasts drew their words twice (`Hud.toast_detail`, LL-037).
- Selvaria step 6b (DEC-024): the White Hart (`WildModels`, `SelvaWildMind`, one a night, `Director.hart_slain`; its relic `PowerDefs.HART`; `SelvaHunt.make_quarry`, `Net.selva_marked`). Step 6b is complete.
- Selvaria step 6b (DEC-024): the Bloodtick (`WildModels`, `SelvaWildMind`, `Director.set_ticks`, `Player.latch_tick`, `Net.selva_latched`, status "Bloodtick"; trees record their girth in `World.tree_girth`).
- Selvaria step 6b (DEC-024): the Bristle Sow and her Tusklings (`SowModels`, `SelvaWildMind`, `Director._sow_family`; thickets torn up by `SelvaHunt.tear`/`Net.selva_torn`, drawn flattened by `flora_sway.gdshader`; seal styles TUSK and NIP; line attacks hit once, LL-035).
- Selvaria step 6b, first roamer (DEC-024): the Trophy Thrall (`SelvaGear.thrall`, `SelvaWildMind`, `Director._thrall_band`, body pose "Bugle"). `Net.PROTOCOL` 88.
- Selvaria step 6 (DEC-022): Venadora, the god (`VenaModels`, `VenaMind`; volley, antler charge stopped by trunks, snare, the Horn Call that marks everyone Hunted and sends the herd, Into the Green and the pounce, her flight to the Heart Oak). `Net.PROTOCOL` 87. Selvaria's roamers will be its own (DEC-024).
- Selvaria step 5 (DEC-022): the Master of the Horn (`SelvaGear.master`, `SelvaMind._master`, `Director.bring_master`, `SelvaHunt.master_alive`/`dark_early`, seal styles SPEAR, SPEAR_PATH, BOLAS and HORN). `Net.PROTOCOL` 86.
- Selvaria step 4 (DEC-022, DEC-023): the Glowcap (`9571b29`: spores light players and make enemies glow through leaves; `Player.spore_coat`, `Zombie.spore_glow`, `MistSeal.Style.SPORE`) and the Hunted (`SelvaStampede`, `Net.selva_stampede`, `Director.raise_stampede`). `Net.PROTOCOL` 85.
- Selvaria step 3b (DEC-022): the Springbough, a snare creature on its own rig (`SelvaModels`), set at 11 trail sites by `Director.set_snares`. It hangs a player by an ankle (`Player.hoist`, status Hoisted, `MistSeal.Style.HOIST`/`LASH`); a friend's blow or its death cuts them down (`Net.selva_unhoist` for guests). Others see a hung player upside down (`Avatar.show_hoisted`, pose "Hang"): `Net.POSE_BYTES` 42, `Net.PROTOCOL` 83.
- Selvaria step 3a (DEC-022): the Beaters (`SelvaGear`, `SelvaMind`, `Director.raise_drive`, `MistSeal.Style.DRIVE`, `tools/make_selvaria_audio.py`). Selvaria's pool is its own now (`Game.SELVA_POOLS`).
- Selvaria step 2 (DEC-022): hiding in thickets, the lit lodge and Venadora's horn on the clock, and the quarry with personal and shared notices (`scripts/selva_hunt.gd`, `Net.selva_hunt`, `Net.PROTOCOL` 82). New LAN mode `selvaria` in `tools/run_checks.py` and the CI matrix.
- Selvaria step 1 (DEC-022): the map blockout, not offered to players. `tools/make_selvaria_map.py` writes `maps/selvaria.tscn`; `MapSelva` and `SelvaFlora` are new. `PathGrid.block_off_decks` now keeps every way over a rope bridge on its planks, on Fontanova too (LL-029). Features gained a `_selvaria` block. See the brief's Progress section for the stand-ins left for the art pass.

## Immediate next task

On phones, check the nearest pickup text in the field and the notice after collection. Honey should show 25 healing and 30% faster movement for 6 s. The Flask notice should name the actual buff or poison. In LAN co-op, have a Bo Master walk over an arrow potion, then a Gunner take it and fire at a row of undead. Check the fourth-shot indicator, piercing and potion effects. With a full-health melee player, verify the Thief Imp passes over Bread and unusable ammo or potion to bring Speed.

Next: Mario plays the rebuilt Selvaria on the Dev app (the hounds and owls of 8 Dec are in it too). Above all: is the night too dark on his phone, and does the frame rate hold under the denser forest; then whether hiding, the Ambush and kindling make the night better. Numbers untuned for a player who hides (`docs/SELVARIA.md` "The rebuild, built"). Then his phone checks under Warnings. Selvaria's build order is complete; what follows is Mario's call (release, more tuning, or the next island).

Selvaria is now offered on dev builds, so Mario can play it on the Dev app once CI builds it.

## Files to inspect first

`scripts/world.gd` for pickup checks and imp delivery, `scripts/director.gd` for stock, `scripts/player.gd` for weapon permissions and musket firing, `scripts/power_defs.gd` for item effects, and `scripts/hud.gd` for formatted item feedback. See DEC-020 and LL-025.

## Warnings

- Bots now take ring attacks on every map (LL-042) and step out of them; before, they were immune. Bots may fall more often in god fights (Mists, Mesenlla, Port Vael, Fontanova, Thalys): Mario to judge on phones whether that feels right or bots need more care.
- The rebuild (DEC-027) is judged only in software renders and tests. On a phone: the darkness (the Yew Dark is near black beyond your own light; if too dark, `SelvaNight.SHADE_AMBIENT` and `EYES_LIGHT` are the numbers), the frame rate (worst view measured 618k triangles in software, was 532k: the Landing looking inland), the five lodges (the boathouse deck and jetty, the tower stair and lookout, the gorge lookout, the clamp's smoke, the cave), the ? and ! marks, kindling and its HUD chip, the pack loosed at the first horn.
- The static bodies now join the scene after the map is built, on every map (LL-048): all suites and five LAN modes pass, but anything on a phone that looks for walls during the build would show up here first.
- On phones, still to see: a hound pack baying and circling, its leap's mark and bite, its fall; an owl's hoot and the reveal it brings. Their sounds have not been heard by anyone (DEC-017).
- Selvaria's numbers have only been screened by the sim (step 9c), and its frame rate and load time are measured only in software (step 9b): Mario to check on phones, at Auto quality.
- Selvaria's music has not been heard by anyone yet (DEC-017): Mario to listen to the three stems on a phone, night, hunted (the horn and the gallop) and dawn.
- On phones, still to see: the wood pigeons over a stampede's lane, the sea stacks from the shore, and the Hermit's cave from his trail.
- On phones, still to see: the Heart Oak's hollow glow and the lit lodge's fire at night, and whether the forest's new ground colours read well on a phone screen.
- On phones, still to see: the Boar Spear meeting a sow's or Venadora's charge (the facing window, 60° either side), and the Hunter's Bolas' reach.
- On phones, still to see: the Trophy Hall's gate in its trench at night, the trophies on their pegs, the Recurve's mark over enemies at range, and the Mantle's hiding.
- On phones, still to see: the Adorer of Venadora's Harried pips over enemies at range, the horn's wave from the player's own view, and the Turned Hunt streaming past (judged so far in software renders).
- On phones, still to see: the White Hart bolting through the trees, and the Heart's speed.
- On phones, still to see: a Bloodtick riding a friend, and whether a friend's blow finds it easily enough.
- On phones, still to see: a torn thicket's plants flattened (a shader change, judged so far only in software renders), and the sow's toss.
- On phones, still to see: Venadora's eyes in the green at night, her charge into a trunk, and a guest breaking her call.
- On phones, still to see: the Springbough's hang from the hung player's own camera (a gentle roll, view over the trail), and a guest seen upside down on the host.

- `maps/selvaria.tscn` is generated: change `tools/make_selvaria_map.py` and rerun it, never the scene.
- Selvaria is in `Game.MAPS` and `Game.ARCHIPELAGO_MAPS`; never add it to `Game.VERSUS_MAPS` (DEC-022).

## Pending tests and open problems

Device layout, frame rates and Epic relay behaviour remain unmeasured on this revision. LL-015 and intermittent network checks remain open. Read the failure log before rerunning a known flake.

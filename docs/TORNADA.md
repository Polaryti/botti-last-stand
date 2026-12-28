# Tornada

**Status:** built on 26 Dec 2026, on `dev` (DEC-069), and done again the same day after Mario had played it (DEC-070): he found it plain, treeless, its beasts ridiculous and simple. Mario approved the design that day: the front carries over, the names Tornada and Ferrals stand, and Crown Hill lost is that match lost and no more. The second making has been seen in tests, bots' battles and software renders only.

His words: "It should be the capital of the Magitechnian Empire… some districts will already have been conquered by [beasts], whilst others remain under Imperial control." Our beasts are our own: a nation of many animals, each with a trade, who never had magic. They were hunted for a thousand years, and it was the Navy's conquests that opened the Mist over their land too.

*Tornada*: Valencian for coming home. A **Conquest** turned about: the ground was ours this morning.

## The city (`TornadaLand`, `MapTornada`, `TornadaKit`)
A round city on a hill, after Valencia's markets and stations of 1910: lower town and canal (out to 130 m), upper town behind a wall (82 m), Crown Hill (40 m). Six avenues climb from the edge; a district lies between each two. A place in a district is (u, v): out from the middle, and along the ring.

| District | Gives |
|---|---|
| Avenue of Triumph (the station; the wreck of the Lauds) | You come back here, supplies |
| Glass Market | You heal in any district of yours |
| Crystal Works | Everyone hits harder; the trams run |
| Air Docks | A broadside |
| Arsenal | Two more soldiers |
| Academy | Mist and abilities come back faster |
| Crown Hill | Yours from the first. Lost, the battle is lost |

**Two faces** (`TornadaFaces`): what stands while the Empire holds a district, and what the Ferrals put up. Each is a node, a body and cells nobody walks; they give way to one another along a ring from the standard. The houses and the baked light are the same under both.

**Trees and green** (`TornadaFlora`): planes, oranges, palms, cypresses, jacarandas, pines, figs, willows and almonds, a mixture to each district (`MapTornada.PLANTS`); hanging gardens, ivy and roof gardens on the walls; the **Mother Fig** over Crown Hill, that the palace is built into. On a district the Ferrals hold, all of it is charred. Leaves are `Grain.LEAF`: they stir in `still.gdshaderinc` and have a pattern within 40 m.

**The canal** (84 to 95 m): steps the whole length of its outer bank (`SLOPE`, `bank()`), a wall inside, and four barges to an arc that lie on the steps (`DECK`, `aboard()`), one jump from the quay. Whoever falls in walks out. The sea outside is `night_sea.gdshader`.

**The rails** cross the city wall and the ring road: nothing stands on them (`TornadaLand.on_track`, and a check walks a train's width along them).

**Trams** (`TornadaTram`): a car to a district, hung from its lit line, placed by the match's clock. Each has its own run (`SPANS`) so that it goes through nothing. To ride: the button at a standard of yours; it goes where they are marching, else to the front.

## A battle (`TornadaWar`, extends `AstraWar`)
1. **Coming home** (31 s, the first battle of a siege only; Skip once seen): aboard the Lauds, the sky tears at 9 s, she is hit at 13, falls at 25.
2. **The front.** Three dampers and the standard, as any region. They march on yours from the district beside it (`MARCH_*`); on Crown Hill only once one or none of the six is yours (`HILL_AT`).
3. **The Overture** (`TornadaTrain`): with five of six yours, but not before 150 s, or at 10 minutes whatever is. It stands in the station and shells everyone. Three boilers, then Marshal Karrag.
4. **What is left** (`Game.siege`, on the host's phone or yours alone): the front as it stood. Won with all six: the city is free, 150 doubloons and 600 XP to everyone, and the next siege is harder (`SIEGE_HARDER`). Lost: nothing changes.

## The Ferrals (`FerralMind`, `FerralModels`, `BeastRig`, `BeastMoves`, `BeastFall`)
Bodies are **sculpted** in Python (`tools/beasts/`, one file to a beast; `python3 tools/sculpt_beasts.py --godot <godot> [ids]`, then `tools/beast_icons.py` for their faces) into `assets/beasts/`, one skinned mesh each and a plainer one for afar. `BeastRig` moves them: feet planted by how far they have gone, a head that looks at you, weight, tails, and moves from `BeastMoves`; the dead fall by `BeastFall`.

They **hunt in packs**: each has a place round you (`COME_IN`, `PLACES`), few strike at once (`_my_turn`) and the rest circle (`_prowl`); they leap, dodge, strike in twos and threes, and a wolf's howl hurries those near it. Garrisons and marches are larger than before, and the Empire's soldiers fewer (`FERRALS`, `SQUAD_HERE`, `HOLDERS`, `CROWD_HERE`).

Hyena Grenadier, Boar Bulwark, Hare Marksman, Badger Engineer (guns), Weasel Sapper, Ox Breacher, Wolf Reaver, Iron Rook; the Land-Crawler and the Quartermistress; the Marshal in three acts. All of it is thrown, fired, built or run into you, and shown before it comes. Within 16 m of a **damper** abilities and Mist come back at half the pace (`Player.dampen`).

`BigRig` knows a pose that is held (`"holds"`: a joint and its turn): a shield, a rifle at the shoulder.

## What it brings (DEC-068)
The Powder Maul (`keg` in `WeaponDefs`); the Tram Drivers (`IslandAid.TRAMS`); Black Powder (win) and Damper (win with all six: `TornadaWar.freed`, part `liberator`); painting, chart, 47 sounds (`tools/make_tornada_audio.py`), three stems (`tornada_score`).

## Balance (bots only)
Three bots behind a leader who does not fight: the first district at 3:30 to 4:00, the second near 5:30, the train at 10:00, the Marshal (four players' health) in 2:30 to 4:45. A whole battle about 16 minutes. Numbers to turn: `FERRALS`, `MARCH_*`, `OVERTURE_*`, `TRAIN_*` in `tornada_war.gd`; the marshal's health in `ZombieDefs`.

## Where things are
Tests: `tests/tornada_checks.gd` (`ONLY=lands`), LAN mode `tornada`. After moving anything: `tools/bake_light.py tornada`, `crawl` (its traps outside the wall, beyond 134 m from the middle, are the test's own: it walks through a wall it hugs), `arrive`, `tools/map_faults.py`.

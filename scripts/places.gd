class_name Places
## The six places of the world, said the same way everywhere they are shown: the Codex, the loading
## screen and the world atlas. Each has a name, an icon, a colour, its lore, what is played there and
## a few hints about it for the loading screen.

const ORDER := ["village", "fort", "mists", "mesenlla", "bastion", "vael", "fontanova", "thalys", "selvaria", "campanara", "astravale"]

const ALL := {
	"village": {"name": "The Village", "icon": "map_village", "color": Color("efe8d8"), "plays": "Survive the Night, Co-op, All vs All and Teams",
		"lore": "The first village to be overrun and razed by the zombie hordes.",
		"tips": ["Use a bridge or the ford. The river pulls you downstream.",
			"The bell strikes once for each minute gone, and draws zombies to the church.",
			"Corn hides you better than anything. It also hides them."]},
	"fort": {"name": "The Fort", "icon": "map_fort", "color": Color("efe8d8"), "plays": "Defend the Fort",
		"lore": "The last bastion protecting the portal to The Mists.",
		"tips": ["Stand by a damaged gate with wood to repair it.",
			"Only you fit through the fort's small doors. Enemies have to break a gate.",
			"Drop off the walls when you need to get out fast. It does not hurt."]},
	"mists": {"name": "The Mists", "icon": "map_mists", "color": Color("6fb6d6"), "plays": "Survive the Night and Co-op",
		"lore": "The heart of mysterious worlds lying beyond our own.",
		"tips": ["Leave an island when its Mist Storm warning sounds.",
			"Stand in the centre of the Veil Regent's crown attack to stay safe.",
			"Portals open and close in turn. Watch the map for the open ones."]},
	"mesenlla": {"name": "Valleys of Mesenlla", "icon": "map_mesenlla", "color": UiTheme.TWILIGHT, "plays": "Survive the Night, Co-op, All vs All and Teams",
		"lore": "Fleeing a collapsed world and having conquered the heart of the Mists, new paths open to distant lands through its portals. The first leads to a mountain outpost under an endless twilight.",
		"tips": ["A bear rears up before it mauls. Step back, or stun it.",
			"Step out of attack markers before they fill.",
			"The Great Revenant Elemental rises at the Ring of Stones at about 8:30. Dawn waits for it."]},
	"bastion": {"name": "Mist Bastion", "icon": "map_bastion", "color": Color(0.45, 0.85, 0.82), "plays": "Defend the Fort",
		"lore": "Beyond the Mists, a Great Portal turns on a mountaintop, walled in by a citadel. Three lanes climb to its gates.",
		"tips": ["Fight beside the Mist Soldiers guarding each lane.",
			"The War Wyvern makes burning passes at the Great Portal. Bring it down before the portal falls.",
			"Each gate has a small door beside it that only you fit through."]},
	"vael": {"name": "Port Vael", "icon": "map_vael", "color": Color("7fd6c2"), "plays": "Survive the Night, Co-op, All vs All and Teams",
		"lore": "The old road descends from the Valleys of Mesenlla to a grey coast. Here the kingdom of Vael kept its harbour, until the night its crown went into the sea and the sea came after it. Every night since, the Mist Tide rolls in over the flats, and the drowned walk in with it.",
		"tips": ["Open wreck chests at low tide. Leave the flats before they flood.",
			"High tide slows you and obscures your view. Keep to the quay and moles.",
			"Explore the headland paths and Harbourmaster's House for supplies. The bells warn when the tide is about to turn."]},
	"fontanova": {"name": "Fontanova", "icon": "map_fontanova", "color": Color("c9a6f2"), "plays": "Survive the Night, Co-op, All vs All and Teams",
		"lore": "With Port Vael reclaimed, a ship sails on across distant waters. The first island of an archipelago rises out of the sea: olive terraces gone wild, a temple on its crag, and the statues of forgotten gods broken on every hill. Something on it is still awake.",
		"tips": ["Leave beaches at rising tide. You drown in deep water.",
			"The Ravine kills anyone who falls in. Knock enemies over the edge.",
			"Light the three braziers in the Oracle's Grotto. When an altar wakes, hold it for its god's blessing."]},
	"thalys": {"name": "Thalys", "icon": "map_thalys", "color": Color("f5bf69"), "plays": "Defend the Fort, alone or with a party",
		"lore": "Fontanova's merchant ship makes its next berth at Lantern Quay. Above it, the three harvest roads meet at a walled feast court. Pelagros once fed every visitor from its golden horn. Now the god of feasts demands the whole harvest back.",
		"tips": ["Guard Orchard, Vine and Hearth gates. Carry wood to a damaged gate to repair it.",
			"When Pelagros targets the cornucopia, strike him to interrupt the offering.",
			"Hold the cornucopia until dawn. Defeat Pelagros to unlock his Adorer profession for the Ascendant."]},
	"selvaria": {"name": "Selvaria", "icon": "map_selvaria", "color": Color("9fd07a"), "plays": "Survive the Night and Co-op",
		"lore": "Past Thalys the merchant ship finds a forest island no chart names. Its woods were Venadora's hunting ground, and every night she still blows her horn over them. Here the hunters are the dead, and the quarry is you.",
		"tips": ["Hide in the thickets: enemies see you from much closer, and under the darkest trees closer still. Stay hidden and they lose you and search. Strike from hiding for an Ambush.",
			"When Venadora's horn sounds, run for the lit lodge and stand at its hearth until the fire catches. Then it mends you, and nothing rises near it.",
			"Some Thralls leave a trophy. Hang one on every peg of the Trophy Hall's gate to open it. A Boar Spear stops a charge from the front."]},
	"campanara": {"name": "Campanara", "icon": "map_campanara", "color": Color("e0a24a"), "plays": "Survive the Night and Co-op",
		"lore": "Past Selvaria the merchant ship sails into gunfire. Campanara is the bell-founders' mountain, a walled city climbing over the old gods' carvings, whose bells rang those gods into silence. Every forgotten god's followers have landed to silence the last of them, and the founders' Brass Armada has come home to hold the island until dawn.",
		"tips": ["Stand in a bell tower's red ring, with no enemy near, to ring it: you earn 10 doubloons, the Armada musters there and the gunships shell the tribes round it. Near a ringing bell you heal and deal 20% more damage; each silent bell makes the tribes 10% stronger.",
			"Warbands and elite assaults march to cut the ropes of ringing bells: stand at the rope to stop them. Climb a tower's ladder to cut down a Bell-Silencer at its bell.",
			"Steam lifts climb the city's walls. An airship boards every 30 s at the beach (climb its rope ladder) and at the Boarding Stage; leap off anywhere and a canopy opens. The Temple Beneath's hall heals you."]},
	"astravale": {"name": "Astravale", "icon": "map_astravale", "color": Color("e6b8ff"), "plays": "Conquest, alone or in Co-op",
		"lore": "Past the edge of the chart lies a continent nobody has sailed to, because it does not touch the sea. Long ago a star fell on Astravale and never finished falling: it hangs broken over the land, and the land broke with it into pieces that float. The people who lived there built with its light. They are gone. What they built still obeys its last order, and lets nobody land. The Armada means to take it.",
		"tips": ["Break a region's three ward-stones, then stand by its standard for 30 s in all to raise it. Each region taken gives something of its own, and lights the bridges to its neighbours.",
			"From the second region on they strike back: go and stand by the standard they are after, or lose what the region gave. The Mirror Lake shows a strike 20 s sooner.",
			"A Warden's shield takes nine tenths of what comes from in front: get round it, or break it. Silence a Cantor first, and only the Prism that casts a shadow is there."]},
	"lantern_road": {"name": "The Lantern Road", "icon": "map_lantern_road", "color": Color("ffd36e"), "plays": "Last Light, alone or in Co-op",
		"lore": "Beyond Port Vael an old causeway runs out across the drowned Sound to the Isle of Lamps, where the ferrymen once rowed the dead. Its lanterns went out when the Mists rose. Only the Lantern Barge still carries a light along it, and the Mist Tide never goes out.",
		"tips": ["Keep inside the barge's light. Outside it, the tide starts to drown you after a few seconds.",
			"The barge only moves while one of you walks beside it, and stops while anything clings to it.",
			"At each waystation, choose a boon. They last until you reach the lighthouse."]},
}


## Where a match is played: the map of the night or fort being started, or "" for the Sandbox.
static func of_match(mode: int) -> String:
	if mode == Game.Mode.SANDBOX or mode == Game.Mode.MENU:
		return ""
	var id := Game.current_map()
	return id if ALL.has(id) else ""

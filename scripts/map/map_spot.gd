@tool
class_name MapSpot
extends MapPiece
## A place on the map that nobody sees in the game, but that the game uses.
## vael_spawn: a harbour approach where Port Vael may raise enemies.
## loot: where items can appear. cache: where ruins keep one of the rarer finds, filled again a while
## after it is taken. poi: where zombies wander to. crop: where a Scarecrow can rise, in a field.
## wood and yard_wood: where wood appears in the fort. start: where players begin, in order.
## rival: where players begin when they fight each other.
## place: a name on the map screen, for a point. region: a name on the map screen for a stretch of
## land (a wood, a marsh), in a fainter hand, across its middle. weapon, item and familiar: the Sandbox's stands.
## dummy: a training dummy in the Sandbox.
## lane, muster and post, on a stronghold with lanes (Mist Bastion), each for the gate numbered gate:
## lane is where the enemies sent against that gate come up from, lane_way a point of the road they
## keep to on the way up (as many as the road has bends, in any order), muster where its Mist Soldiers
## step out of the mist, and post where they wait before the gate.
## barge: a point of the Lantern Barge's course on the Lantern Road (Last Light), numbered in order by
## gate.
## The Trappers' Guild of the Valleys (TrappersGuild): snare, the middle of a line of snares running
## along the spot's X, with gate snares in it; hunter, where a Lodge hunter stands guard (gate 2: where
## the towers' hunters fall back to when the camp is lost; gate 4: the fallback camp's own); trap_cache,
## where the hunters leave a cache (gate 0 by the camp's fire, gate 1 once the camp is lost);
## guild_camp, the fallback camp's fire.

@export_enum("loot", "poi", "crop", "wood", "yard_wood", "start", "rival", "place", "weapon", "item", "familiar", "dummy", "lane", "muster", "post", "cache", "lane_way", "barge", "snare", "hunter", "trap_cache", "guild_camp", "vael_spawn", "hive", "region") var kind := "loot":
	set(v):
		kind = v
		refresh()
## For place and region: the name to show on the map screen.
@export var text := "":
	set(v):
		text = v
		refresh()
## For lane, muster and post: which gate, in the order the stronghold adds them.
@export var gate := 0:
	set(v):
		gate = v
		refresh()


func build(b: MapBuilder) -> void:
	var at := b.xf.origin
	match kind:
		"loot": b.w.loot_spots.append(at)
		"vael_spawn":
			if not b.is_preview:
				b.w.vael_approaches.append(at)
		"cache": b.w.cache_spots.append(at)
		"hive":
			if not b.is_preview:
				b.w.hive_spots.append(at)
		"poi": b.w.pois.append(at)
		"crop": b.w.crop_spots.append(at)
		"wood": b.w.wood_spots.append(at)
		"yard_wood": b.w.yard_wood_spots.append(at)
		"start": b.w.start_spots.append(at)
		"rival": b.w.rival_spots.append(at)
		"dummy": b.w.dummy_spots.append(at)
		"place": b.w.map_marks.append({"name": text, "at": Vector2(at.x, at.z)})
		"region": b.w.map_marks.append({"name": text, "at": Vector2(at.x, at.z), "region": true})
		"lane", "lane_way", "muster", "post", "barge": b.w.lane_marks.append({"kind": kind, "gate": gate, "at": at})
		"snare", "hunter", "trap_cache", "guild_camp": b.w.guild_marks.append({"kind": kind, "gate": gate, "at": at, "yaw": b.xf.basis.get_euler().y})
		"weapon", "item", "familiar": b.w.stands.append({"kind": kind, "at": at, "yaw": b.xf.basis.get_euler().y})
	if b.is_preview:
		b.w.show_spot(kind, text, at)

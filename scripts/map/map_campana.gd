@tool
class_name MapCampana
extends MapPiece
## A piece of Campanara, the island of the bell-founders (docs/CAMPANARA.md, DEC-030), drawn by code
## (scripts/map/campana_builder.gd):
##   bell_tower: one of the five bell towers, `size` tall; `index` which (CampanaWar.TOWERS), `title`
##     its name. Its door and bell rope face +Z, its ladder is up its east face (+X).
##   carillon: the cathedral and its clock tower, the tower at the front (+Z), the nave behind (-Z).
##   mooring_mast: an Armada mooring mast `size` tall.
##   boarding_stage: where the ferry Vespers comes alongside (its deck meets the stage's front, +Z).
##   tent: an Armada tent `size` long.
##   barricade: the Armada's barricade of carts and boiler plates, `size` long along X.
##   field_gun: an Armada field gun pointing +Z.
##   gas_lamp: a gas lamp on an iron post.
##   bell_fountain: the Old Town's fountain with its clockwork bells.
##   foundry_hall: the casting hall, `size` long and `wide` deep, open at the front (+Z).
##   chimney: a foundry chimney `size` tall.
##   furnace: a furnace, its mouth +Z.
##   casting_pit: the pit with the half-cast great bell `size` tall.
##   steam_pipes: steam pipes on trestles, `size` long along X.
##   wind_bells: a windmill of the Bell Ridge, its cap hung with bells.
##   war_ship: a tribe's ship aground and burning, `size` long; `tribe` whose.
##   war_camp: a tribe's war camp under its god's standard; `tribe` whose.
##   chapel: the Hermitage's chapel, its door +Z.
##   tier: one of the Bell-Mountain's walled tiers (Terrain.mesa): its top at this piece's height,
##     `size` its radius, `wide` its walls' fall from rim to foot, `stretch` along X, `rag` how uneven.
##   townhouse: a house of the mountain city, `size` wide (X), `wide` deep, `index` storeys, `variant`
##     its roof (CampanaCity.townhouse). Its door faces +Z.
##   bell_lift: a steam lift up a tier's wall, standing at the wall's foot, the wall ahead (+Z); its
##     height is found from the land (CampanaCity.bell_lift). The cage is CampanaWar's.
##   colossus: an old god carved into the mountain, `size` tall, `variant` which (FontaBuilder.GODS),
##     chained and gagged in brass by the founders, a bell hung from its chains.
##   temple_face: the Temple Beneath's front cut into a cliff (+Z out of the rock), `size` wide; its hall
##     goes `wide` metres into the rock.
##   bell_bridge: a chain bridge `size` long along Z, hung with bells (Terrain.bridge).

@export_enum("bell_tower", "carillon", "mooring_mast", "boarding_stage", "tent", "barricade", "field_gun", "gas_lamp", "bell_fountain",
	"foundry_hall", "chimney", "furnace", "casting_pit", "steam_pipes", "wind_bells", "war_ship", "war_camp", "chapel", "tier", "townhouse", "bell_lift", "colossus", "temple_face", "bell_bridge") var kind := "bell_tower":
	set(v):
		kind = v
		refresh()
@export var size := 8.0:
	set(v):
		size = v
		refresh()
@export var wide := 8.0:
	set(v):
		wide = v
		refresh()
@export var index := 0
@export var title := ""
@export var variant := 0:
	set(v):
		variant = v
		refresh()
@export var stretch := 1.0:
	set(v):
		stretch = v
		refresh()
@export var rag := 0.03:
	set(v):
		rag = v
		refresh()
## Which god a bell tower's bell was cast against (CampanaCity.GOD_BELLS): "founders", "thaleon",
## "venadora", "pelagros", "alquimelea".
@export var god := "founders":
	set(v):
		god = v
		refresh()
@export_enum("vael", "fonta", "thalys", "selva") var tribe := "vael":
	set(v):
		tribe = v
		refresh()


func build(b: MapBuilder) -> void:
	match kind:
		"bell_tower": CampanaBuilder.bell_tower(b, size, index, title, god)
		"carillon": CampanaBuilder.carillon(b)
		"mooring_mast": CampanaBuilder.mooring_mast(b, size)
		"boarding_stage": CampanaBuilder.boarding_stage(b)
		"tent": CampanaBuilder.tent(b, size)
		"barricade": CampanaBuilder.barricade(b, size)
		"field_gun": CampanaBuilder.field_gun(b)
		"gas_lamp": CampanaBuilder.gas_lamp(b)
		"bell_fountain": CampanaBuilder.bell_fountain(b)
		"foundry_hall": CampanaBuilder.foundry_hall(b, size, wide)
		"chimney": CampanaBuilder.chimney(b, size)
		"furnace": CampanaBuilder.furnace(b)
		"casting_pit": CampanaBuilder.casting_pit(b, size)
		"steam_pipes": CampanaBuilder.steam_pipes(b, size)
		"wind_bells": CampanaBuilder.wind_bells(b)
		"war_ship": CampanaBuilder.war_ship(b, size, tribe)
		"war_camp": CampanaBuilder.war_camp(b, tribe)
		"chapel": CampanaBuilder.chapel(b)
		"tier": pass # land only; its walls are dressed with the rest (CampanaCity.ramparts)
		"townhouse": CampanaCity.townhouse(b, size, wide, maxi(index, 2), variant)
		"bell_lift": CampanaCity.bell_lift(b)
		"colossus": CampanaCity.colossus(b, size, variant)
		"temple_face": CampanaCity.temple_face(b, size, wide)
		"bell_bridge": CampanaCity.bell_bridge(b)


## How far each piece reaches about its middle, so it settles on the lowest ground under it (no corner
## left hanging over a slope).
func footprint() -> Vector2:
	match kind:
		"bell_tower": return Vector2(CampanaBuilder.TOWER_HALF, CampanaBuilder.TOWER_HALF)
		"carillon": return Vector2(CampanaBuilder.CARILLON_HALF, CampanaBuilder.CARILLON_HALF)
		"mooring_mast": return Vector2(2.5, 2.5)
		"boarding_stage": return Vector2(3.0, 5.0)
		"tent": return Vector2(size * 0.45, size * 0.65)
		"barricade": return Vector2(size * 0.5, 0.6)
		"field_gun": return Vector2(1.1, 1.6)
		"gas_lamp": return Vector2(0.25, 0.25)
		"bell_fountain": return Vector2(3.0, 3.0)
		"foundry_hall": return Vector2(size * 0.5, wide * 0.5)
		"chimney", "furnace": return Vector2(1.5, 1.5)
		"casting_pit": return Vector2(size, size)
		"steam_pipes": return Vector2(size * 0.5, 0.6)
		"war_camp": return Vector2(4.0, 4.0)
		"chapel": return Vector2(3.5, 5.0)
		"townhouse": return Vector2(size * 0.5, wide * 0.5)
		"bell_lift": return Vector2(CampanaCity.LIFT_POST + 0.3, CampanaCity.LIFT_POST + 0.3)
		"colossus": return Vector2(size / 5.2 * 1.3, size / 5.2 * 1.3)
	return Vector2.ZERO


## Where nothing is to grow: the floors of its buildings (MapBuilder._reserve_plants), as [local
## centre, half extents]. The island's grass and shrubs once came up through the houses' floors.
func plant_rooms() -> Array:
	match kind:
		"townhouse", "foundry_hall", "chapel", "bell_tower", "boarding_stage", "tent", "furnace", "mooring_mast", "war_camp", "bell_lift", "field_gun", "chimney", "bell_fountain":
			return [[Vector3.ZERO, footprint()]]
		"casting_pit":
			return [[Vector3.ZERO, footprint() * 1.4]]
		"bell_bridge": # its deck and the ground before its gates
			return [[Vector3.ZERO, Vector2(CampanaCity.BRIDGE_HALF + 1.0, size * 0.5 + 5.0)]]
		"temple_face":
			return [[Vector3(0, 0, -wide * 0.5), Vector2(size * 0.34, wide * 0.5 + 1.0)]]
		"carillon":
			return [[Vector3.ZERO, Vector2(CampanaBuilder.CARILLON_HALF, CampanaBuilder.CARILLON_HALF)],
				[Vector3(0, 0, -CampanaBuilder.NAVE_LENGTH * 0.5 - CampanaBuilder.CARILLON_HALF * 0.5), Vector2(CampanaBuilder.NAVE_HALF, CampanaBuilder.NAVE_LENGTH * 0.5 + 1.0)]]
	return []


func land(t: Terrain, at: Transform3D) -> void:
	var c := Vector2(at.origin.x, at.origin.z)
	var yaw := at.basis.get_euler().y
	match kind:
		"bell_tower":
			t.level_auto(c, Vector2(CampanaBuilder.TOWER_HALF + 2.0, CampanaBuilder.TOWER_HALF + CampanaBuilder.ROPE_OUT + 1.5), yaw, 3.0)
		"carillon":
			# The tower and the nave behind it, on one level.
			var mid := at * Vector3(0, 0, -CampanaBuilder.NAVE_LENGTH * 0.5)
			t.level_auto(Vector2(mid.x, mid.z), Vector2(CampanaBuilder.NAVE_HALF + 3.0, CampanaBuilder.NAVE_LENGTH * 0.5 + CampanaBuilder.CARILLON_HALF + 5.0), yaw, 2.5)
		"mooring_mast":
			t.level_auto(c, Vector2(3.0, 3.0), yaw, 2.0)
		"boarding_stage":
			t.level_auto(Vector2((at * Vector3(0, 0, -3.0)).x, (at * Vector3(0, 0, -3.0)).z), Vector2(5.0, 7.0), yaw, 3.0)
		"foundry_hall":
			t.level_auto(c, Vector2(size * 0.5 + 1.5, wide * 0.5 + 1.5), yaw, 3.0)
		"casting_pit":
			t.level_auto(c, Vector2(size * 1.5, size * 1.5), yaw, 3.0)
		"chapel":
			t.level_auto(c, Vector2(4.0, 5.5), yaw, 2.0)
		"war_camp":
			t.level_auto(c, Vector2(4.0, 4.0), yaw, 2.0)
		"tier":
			t.mesa(c.x, c.y, size, at.origin.y, maxf(wide, 1.0), rag, Vector2(stretch, 1.0), yaw)
		"townhouse":
			t.level_auto(c, Vector2(size * 0.5 + 0.8, wide * 0.5 + 0.8), yaw, 1.5)
		"bell_lift":
			# Its foot, the way in behind it and the engine house beside it (+X), on one level.
			# (never reaching forward into the wall it climbs)
			var mid := at * Vector3(1.2, 0, -2.2)
			t.level_auto(Vector2(mid.x, mid.z), Vector2(4.4, 3.0), yaw, 1.0)
		"temple_face":
			# The hall: a level way into the rock, its walls, roof and the rock over it drawn (CampanaCity).
			var into := at.basis.z.normalized()
			into.y = 0.0
			into = into.normalized()
			# Three narrow ways side by side: one as wide as the hall ended in a half circle as wide again, out behind
			# the hall and through the terrace over it (LL-102).
			var along := Vector3(into.z, 0, -into.x)
			for k: float in [-1.0, 0.0, 1.0]:
				var lane := at.origin + along * k * (size * 0.32 - 2.3)
				t.cut([lane + into * 3.0, lane - into * (wide - 1.0)] as Array[Vector3], 2.4, 1.2)
		"bell_bridge":
			var a := at * Vector3(0, 0, -size * 0.5)
			var e := at * Vector3(0, 0, size * 0.5)
			t.bridge(Vector2(a.x, a.z), Vector2(e.x, e.z), -minf(size * 0.03, 1.2), CampanaCity.BRIDGE_HALF, true) # (hung: you can walk under it)


func shapes_land() -> bool:
	return kind in ["bell_tower", "carillon", "mooring_mast", "boarding_stage", "foundry_hall", "casting_pit", "chapel", "war_camp",
		"tier", "townhouse", "bell_lift", "temple_face", "bell_bridge"]

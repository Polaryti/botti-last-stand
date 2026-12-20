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

@export_enum("bell_tower", "carillon", "mooring_mast", "boarding_stage", "tent", "barricade", "field_gun", "gas_lamp", "bell_fountain",
	"foundry_hall", "chimney", "furnace", "casting_pit", "steam_pipes", "wind_bells", "war_ship", "war_camp", "chapel") var kind := "bell_tower":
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
@export_enum("vael", "fonta", "thalys", "selva") var tribe := "vael":
	set(v):
		tribe = v
		refresh()


func build(b: MapBuilder) -> void:
	match kind:
		"bell_tower": CampanaBuilder.bell_tower(b, size, index, title)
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


func land(t: Terrain, at: Transform3D) -> void:
	var c := Vector2(at.origin.x, at.origin.z)
	var yaw := at.basis.get_euler().y
	match kind:
		"bell_tower":
			t.level_auto(c, Vector2(CampanaBuilder.TOWER_HALF + 2.0, CampanaBuilder.TOWER_HALF + CampanaBuilder.ROPE_OUT + 1.5), yaw, 3.0)
		"carillon":
			# The tower and the nave behind it, on one level.
			var mid := at * Vector3(0, 0, -CampanaBuilder.NAVE_LENGTH * 0.5)
			t.level_auto(Vector2(mid.x, mid.z), Vector2(CampanaBuilder.NAVE_HALF + 3.0, CampanaBuilder.NAVE_LENGTH * 0.5 + CampanaBuilder.CARILLON_HALF + 6.0), yaw, 6.0)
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


func shapes_land() -> bool:
	return kind in ["bell_tower", "carillon", "mooring_mast", "boarding_stage", "foundry_hall", "casting_pit", "chapel", "war_camp"]

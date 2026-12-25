class_name AstraPlan
extends ConquestLand
## Astravale, as whoever conquers it asks (ConquestLand): all of it comes from AstraLand.


func _init() -> void:
	id = "astravale"
	name = "Astravale"
	taken = "Astravale is taken"
	took = "%s took Astravale in %s"
	sail_words = "[objective]Aboard the Lauds, for Astravale[/objective]\nMan the deck guns: their flocks have seen you"
	open_words = "[objective]The way to the Orrery is lit[/objective]\nThe Astrarch is waiting. More regions, or its heart: you choose"
	open_chip = "The Orrery is open"
	count = AstraLand.COUNT
	ring = AstraLand.RING
	capital = AstraLand.ORRERY
	regions.assign(AstraLand.REGIONS)
	names.assign(AstraLand.NAMES)
	short.assign(AstraLand.SHORT)
	lights.assign(AstraLand.LIGHTS)
	icons.assign(["anchor", "tree", "region_lake", "region_star", "region_statue", "region_forge", "region_orrery"])
	wards.assign(AstraLand.WARDS)
	standards.assign(AstraLand.STANDARDS)
	landings.assign(AstraLand.LANDINGS)
	landfall.assign(AstraLand.LANDFALL)
	worth = {"home": AstraLand.QUAY, "haste": AstraLand.ORCHARD, "spare": AstraLand.LAKE, "guns": AstraLand.OBSERVATORY, "woken": AstraLand.COURT, "harder": AstraLand.FOUNDRY}


func bridge_between(a: int, b: int) -> int:
	return AstraLand.bridge_between(a, b)


func rim(i: int, bearing: float) -> float:
	return AstraLand.rim(i, bearing)


func past_rim(i: int, x: float, z: float) -> float:
	return AstraLand.past_rim(i, x, z)


func region_at(p: Vector3, margin := 3.0) -> int:
	return AstraLand.region_at(p, margin)


func nearest_region(p: Vector3) -> int:
	return AstraLand.nearest_region(p)


## The Lake's first is on its last floating stone, the Observatory's on top of its tower.
func ward_floor(w: World, i: int, k: int) -> float:
	var high: float = (wards[i][k] as Vector3).z
	if high <= 0.0:
		return INF
	return w.astra_lake.y + high if i == AstraLand.LAKE else w.astra_well.y + high + 0.05

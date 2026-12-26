class_name TornadaPlan
extends ConquestLand
## Tornada, as whoever fights for it asks (ConquestLand): all of it comes from TornadaLand. One walks from any district to
## any other. The one in the middle is the Empire's from the first, and the match is lost with it.


func _init() -> void:
	id = "tornada"
	name = "Tornada"
	taken = "Tornada holds"
	took = "%s held Tornada for %s"
	ward = "ferral_pylon"
	break_words = "[objective]Break its three dampers[/objective]\nThen hold the ring at its standard"
	broke_words = "[objective]A damper breaks[/objective]\n%d left"
	bare_words = "[objective]Its dampers are down: raise the standard[/objective]\nHold the ring %d s"
	stand_words = "%s: %d dampers stand"
	stands_words = "%s: 1 damper stands"
	flock = "iron_rook"
	hunter = ""
	sail_words = "[objective]Aboard the Lauds, home from five conquests[/objective]\nThe whole city is out to see you"
	open_words = ""
	open_chip = "The Overture is in the station"
	count = TornadaLand.COUNT
	ring = TornadaLand.RING
	capital = TornadaLand.CAPITAL
	open_at = 5
	walked = true
	for i in count:
		var c := TornadaLand.centre(i)
		regions.append(Vector4(c.x, c.y, TornadaLand.CORE if i == capital else 34.0, TornadaLand.level(i)))
	names.assign(TornadaLand.NAMES)
	short.assign(TornadaLand.SHORT)
	lights.assign(TornadaLand.LIGHTS)
	icons.assign(["region_station", "region_market", "region_works", "region_docks", "region_arsenal", "region_academy", "region_crown"])
	wards.assign(TornadaLand.WARDS)
	standards.assign(TornadaLand.STANDARDS)
	landings.assign(TornadaLand.LANDINGS)
	landfall.assign([TornadaLand.AVENUE])
	worth = {"home": TornadaLand.AVENUE, "mends": TornadaLand.MARKET, "harder": TornadaLand.WORKS, "guns": TornadaLand.DOCKS, "squad": TornadaLand.ARSENAL, "haste": TornadaLand.ACADEMY}


## A district is its sixth of the ring, from the foot of the hill to the wall.
func rim(i: int, a: float) -> float:
	if i == capital:
		return TornadaLand.CORE
	var c := centre(i)
	var d := Vector2(cos(a), sin(a))
	var far := 200.0
	for side: float in [-0.5, 0.5]:
		var b := TornadaLand.bearing(i) + side * TAU / ring
		var off := Vector2(cos(b), -sin(b)) * signf(side) # the avenue's own way out, away from the district
		var lean := d.dot(off)
		if lean > 0.001:
			far = minf(far, -c.dot(off) / lean)
	var b2 := c.dot(d)
	var in_ := b2 * b2 - c.length_squared() + TornadaLand.CORE * TornadaLand.CORE
	if in_ > 0.0 and b2 < 0.0:
		far = minf(far, -b2 - sqrt(in_))
	return minf(far, -b2 + sqrt(maxf(0.0, b2 * b2 - c.length_squared() + TornadaLand.EDGE * TornadaLand.EDGE)))


func region_at(p: Vector3, _margin := 3.0) -> int:
	return TornadaLand.region(p.x, p.z) if Vector2(p.x, p.z).length() < TornadaLand.EDGE + 8.0 else -1


func nearest_region(p: Vector3) -> int:
	return TornadaLand.region(p.x, p.z)

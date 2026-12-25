class_name EndinsPlan
extends ConquestLand
## Endins, as whoever conquers it asks (ConquestLand): all of it comes from EndinsLand. One walks from any region to any
## other: what is shut here is not the way but the light.


func _init() -> void:
	id = "endins"
	name = "Endins"
	taken = "Endins is taken"
	ward = "sun_stone"
	break_words = "[objective]Break its three sun-stones[/objective]\nBy day they are open. Then hold the ring at its standard"
	broke_words = "[objective]A sun-stone breaks[/objective]\n%d left"
	bare_words = "[objective]Its sun-stones are down: raise the standard[/objective]\nHold the ring %d s"
	stand_words = "%s: %d sun-stones stand"
	stands_words = "%s: 1 sun-stone stands"
	flock = "rice_heron"
	hunter = ""
	sail_words = "[objective]Aboard the Lauds, down into Endins[/objective]\nMan the deck guns: their herons have seen you"
	open_words = "[objective]The Tower of the Sun is open[/objective]\nThe Lidkeeper is waiting. More regions, or the tower: you choose"
	open_chip = "The Tower of the Sun is open"
	took = "%s took Endins in %s"
	count = EndinsLand.COUNT
	ring = EndinsLand.RING
	capital = EndinsLand.CAPITAL
	walked = true
	for i in count:
		var c := EndinsLand.centre(i)
		regions.append(Vector4(c.x, c.y, EndinsLand.LEVEL if i != capital else EndinsLand.CORE, EndinsLand.level(i)))
	names.assign(EndinsLand.NAMES)
	short.assign(EndinsLand.SHORT)
	lights.assign(EndinsLand.LIGHTS)
	icons.assign(["region_sunflower", "region_town", "region_rice", "region_olive", "region_lavender", "region_winch", "region_tower"])
	wards.assign(EndinsLand.WARDS)
	standards.assign(EndinsLand.STANDARDS)
	landings.assign(EndinsLand.LANDINGS)
	landfall.assign(EndinsLand.LANDFALL)
	worth = {"mends": EndinsLand.SUNFLOWERS, "home": EndinsLand.TOWN, "guns": EndinsLand.RICE, "harder": EndinsLand.OLIVES, "haste": EndinsLand.LAVENDER, "winch": EndinsLand.WINCH}


## A region is its sixth of the bowl, from the square to the edge and from road to road.
func rim(i: int, a: float) -> float:
	if i == capital:
		return EndinsLand.CORE
	var c := centre(i)
	var d := Vector2(cos(a), sin(a))
	var far := 200.0
	for side: float in [-0.5, 0.5]:
		var b := EndinsLand.bearing(i) + side * TAU / ring
		var off := Vector2(cos(b), -sin(b)) * signf(side) # the road's own way out, away from the region
		var lean := d.dot(off)
		if lean > 0.001:
			far = minf(far, -c.dot(off) / lean)
	var b2 := c.dot(d)
	var in_ := b2 * b2 - c.length_squared() + EndinsLand.CORE * EndinsLand.CORE
	if in_ > 0.0 and b2 < 0.0:
		far = minf(far, -b2 - sqrt(in_))
	return minf(far, -b2 + sqrt(b2 * b2 - c.length_squared() + EndinsLand.EDGE * EndinsLand.EDGE))


func region_at(p: Vector3, _margin := 3.0) -> int:
	return EndinsLand.region(p.x, p.z) if Vector2(p.x, p.z).length() < EndinsLand.BEYOND else -1


func nearest_region(p: Vector3) -> int:
	return EndinsLand.region(p.x, p.z)

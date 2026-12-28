class_name ConquestLand
extends RefCounted
## What there is to know of a land that is conquered region by region, whichever land it is: its regions, what stands
## in them, what joins them and what each is worth. The war (AstraWar), its overlay (AstraHud), the maps and the bots
## all ask this, and never one land by name. AstraPlan is Astravale's.

var id := ""
var name := ""
var taken := "" # said when it is yours
var took := "" # and on the last card: who, and how long it was
var count := 0 # of its regions, the capital among them
var ring := 0 # and without it
var capital := 0
var open_at := 4 # of the ring yours, and the capital can be gone for
var walked := false # one can walk from any region to any other: nothing has to be opened first
var regions: Array[Vector4] = [] # x, z, how far out its people built, the height of its ground
var names: Array[String] = []
var short: Array[String] = []
var lights: Array[Color] = [] # each region's own, for its standard and its marks
var icons: Array[String] = []
var wards: Array = [] # of each region, three Vector3: u, v, and how high over the ground
var standards: Array[Vector2] = []
var landings: Array[Vector2] = []
var landfall: Array[int] = [] # the three the first landing may be made on
var ward := "ward_stone" # what each region is held by three of
var break_words := "[objective]Break its three ward-stones[/objective]\nThen hold the ring at its standard"
var broke_words := "[objective]A ward-stone breaks[/objective]\n%d left"
var bare_words := "[objective]Its wards are down: raise the standard[/objective]\nHold the ring %d s"
var stand_words := "%s: %d ward-stones stand"
var stands_words := "%s: 1 ward-stone stands"
var flock := "glasswing" # what comes at the flagship
var hunter := "skyray" # and what comes with it, or nothing
var sail_words := "" # said as it sets out
var open_words := "" # and when the capital can be gone for
var open_chip := "" # and beside the clock from then on
var worth := {} # what a region gives -> which region: "home", "haste", "spare", "guns", "woken", "harder", …


static func of(map_id: String) -> ConquestLand:
	match map_id:
		"astravale": return AstraPlan.new()
		"endins": return EndinsPlan.new()
		"tornada": return TornadaPlan.new()
	return null


## Which region gives this, or -1.
func region_with(gives: String) -> int:
	return int(worth.get(gives, -1))


func neighbours(i: int) -> Array[int]:
	var out: Array[int] = []
	if i == capital:
		for n in ring:
			out.append(n)
		return out
	out.append((i + 1) % ring)
	out.append((i + ring - 1) % ring)
	out.append(capital)
	return out


## The bridge that joins two regions, or -1.
func bridge_between(_a: int, _b: int) -> int:
	return -1


func centre(i: int) -> Vector2:
	return Vector2(regions[i].x, regions[i].y)


func outward(i: int) -> Vector2:
	return Vector2(0, 1) if i == capital else centre(i).normalized()


## A region's own frame: +Z out from the middle of the land, +X along the ring, its origin on its ground.
func frame(i: int) -> Transform3D:
	var o := outward(i)
	var z := Vector3(o.x, 0, o.y)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(regions[i].x, regions[i].w, regions[i].y))


## A place in a region: u metres out from the middle of the land, v along the ring.
func spot(i: int, u: float, v: float) -> Vector3:
	return frame(i) * Vector3(v, 0, u)


## How far a region goes from its middle, that way (radians, from +X towards +Z).
func rim(i: int, _bearing: float) -> float:
	return regions[i].z


## How far past its rim a place is (less than nothing: in it).
func past_rim(i: int, x: float, z: float) -> float:
	var from := Vector2(x - regions[i].x, z - regions[i].y)
	return from.length() - rim(i, from.angle())


## Which region a place is in (or within `margin` of), or -1.
func region_at(p: Vector3, margin := 3.0) -> int:
	var best := -1
	var least := margin
	for i in count:
		var past := past_rim(i, p.x, p.z)
		if past < least:
			least = past
			best = i
	return best


func nearest_region(p: Vector3) -> int:
	var best := 0
	var least := INF
	for i in count:
		var d := past_rim(i, p.x, p.z)
		if d < least:
			least = d
			best = i
	return best


## What a ward-stone stands on, when it is not the ground: how high that is, or INF.
func ward_floor(_w: World, _i: int, _k: int) -> float:
	return INF

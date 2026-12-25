@tool
class_name CampanaBuilder
extends RefCounted
## Campanara, the island of the bell-founders (docs/CAMPANARA.md, DEC-030), drawn by code: the
## traditional island (whitewash, terracotta, warm stone, bronze bells) and its steampunk craft (brass,
## copper pipes, iron lattice, clockwork) always together, never one alone.
## The parts that move (bells swinging, the Carillon's clock hands and jacquemarts) are drawn by
## CampanaWar at run time, where this records them (World.campana_towers, World.carillon).

const WHITEWASH := Color(0.86, 0.84, 0.78)
const WHITEWASH_SHADE := Color(0.74, 0.72, 0.67)
const TERRACOTTA := Color(0.66, 0.33, 0.2)
const TERRA_DARK := Color(0.48, 0.23, 0.14)
const STONE := Color(0.62, 0.57, 0.5)
const STONE_DARK := Color(0.42, 0.39, 0.35)
const BRASS := Color(0.82, 0.62, 0.27)
const BRASS_DARK := Color(0.5, 0.36, 0.15)
const BRONZE := Color(0.58, 0.4, 0.2)
const VERDIGRIS := Color(0.36, 0.56, 0.48)
const COPPER := Color(0.72, 0.4, 0.22)
const IRON := Color(0.24, 0.24, 0.26)
const IRON_LIGHT := Color(0.38, 0.38, 0.4)
const OAK := Color(0.45, 0.3, 0.17)
const OAK_DARK := Color(0.27, 0.18, 0.1)
const CANVAS := Color(0.82, 0.78, 0.66)
const ARMADA_BLUE := Color(0.16, 0.24, 0.42)
const BRICK := Color(0.55, 0.27, 0.18)
const BRICK_DARK := Color(0.36, 0.17, 0.11)
const SOOT := Color(0.12, 0.11, 0.1)
const HOT := Color(1.0, 0.55, 0.15)
const DOOR := Color(0.12, 0.08, 0.05)
const WINDOW_DARK := Color(0.08, 0.08, 0.1)
const LAMP := Color(1.0, 0.8, 0.45)
## The tribes' colours on their sails and standards: Port Vael's drowned, Fontanova's cult, Thalys's
## feast-folk, Selvaria's hunt.
const TRIBE_SAIL := {"vael": Color(0.32, 0.4, 0.38), "fonta": Color(0.48, 0.26, 0.6), "thalys": Color(0.78, 0.56, 0.2), "selva": Color(0.3, 0.42, 0.22)}
const TRIBE_GLOW := {"vael": Color(0.45, 0.95, 0.85), "fonta": Color(0.8, 0.55, 1.0), "thalys": Color(1.0, 0.75, 0.35), "selva": Color(0.7, 1.0, 0.5)}

## A bell tower's measures (bell_tower): its shaft's half-width, where its bell hangs below the top,
## and where its rope comes down at its foot (in front of its door, +Z).
const TOWER_HALF := 1.9
const BELL_DROP := 2.2 # metres below the belfry's top beam
const ROPE_OUT := 2.6 # in front of the door, where the ringer stands
const LADDER_SIDE := Vector3(1, 0, 0) # the Silencers' ladder is up the east face (+X) of every tower

## The Carillon's measures (carillon): the clock tower's half-width and height, the clock's height, the
## Great Bell's, and the cathedral's length behind it (-Z).
const CARILLON_HALF := 3.6
const CARILLON_HIGH := 42.0
const CLOCK_Y := 27.0
const GREAT_BELL_Y := 33.5
const NAVE_LENGTH := 30.0
const NAVE_HALF := 7.0
const NAVE_HIGH := 13.0
const CLOCK_ROOM_Y := 25.0 # the Clock Room's floor, behind the clock faces
const STAIR_WIDTH := 1.25
const DOOR_HALF := 1.3 # the Carillon's door (and the arch through to the nave): half its width, its height
const DOOR_HIGH := 4.4


# --- Shared pieces ---------------------------------------------------------------------------------

## A bell, its crown at the origin and its mouth `size` below, drawn with the profile of a cast bell:
## the crown and its canons, the shoulder, the waist, the sound-bow flaring out to the lip.
static func bell(l: LowPoly, top: Vector3, size: float, col: Color) -> void:
	var r := size * 0.62
	var a := top
	var was := l.stuff
	l.stuff = Grain.NONE # bronze, whatever its brown
	# The canons, the loops the bell hangs by.
	l.prism(a + Vector3(0, size * 0.08, 0), a, size * 0.09, size * 0.12, 6, col.darkened(0.25))
	var rows := [[0.0, 0.42], [0.12, 0.5], [0.3, 0.56], [0.55, 0.62], [0.78, 0.78], [0.92, 0.98], [1.0, 1.0]]
	for i in rows.size() - 1:
		var y0: float = rows[i][0]
		var y1: float = rows[i + 1][0]
		var r0: float = rows[i][1]
		var r1: float = rows[i + 1][1]
		var shade := col.darkened(0.05 * i) if i < 4 else col.lightened(0.06)
		l.prism(a - Vector3(0, size * y0, 0), a - Vector3(0, size * y1, 0), r * r0, r * r1, 12, shade)
	# The lip, a little thicker, and the clapper's ball showing under it.
	l.prism(a - Vector3(0, size * 0.98, 0), a - Vector3(0, size * 1.02, 0), r * 1.02, r * 1.0, 12, col.lightened(0.12))
	l.stuff = was
	l.ovoid(a - Vector3(0, size * 0.9, 0), Vector3.ONE * size * 0.11, IRON_LIGHT, IRON, 3, 6)


## A bell to swing at run time, its pivot (the yoke) at the origin.
static func bell_mesh(size: float, col := BRONZE) -> Mesh:
	var l := LowPoly.built()
	l.box(Vector3(0, 0.06, 0), Vector3(size * 1.5, size * 0.14, size * 0.22), OAK_DARK)
	bell(l, Vector3(0, -0.02, 0), size, col)
	return l.commit()


## A brass gear on a face: a ring of teeth round a hub, `r` across, facing +Z.
static func gear(l: LowPoly, at: Vector3, r: float, col: Color, teeth := 10) -> void:
	l.prism(at, at + Vector3(0, 0, 0.08), r * 0.78, r * 0.78, teeth, col)
	for i in teeth:
		var a := TAU * (i + 0.5) / teeth
		var p := at + Vector3(cos(a) * r * 0.86, sin(a) * r * 0.86, 0.04)
		l.box(p, Vector3(r * 0.22, r * 0.22, 0.08), col.darkened(0.1), Vector3(0, 0, rad_to_deg(a)))
	l.prism(at + Vector3(0, 0, 0.02), at + Vector3(0, 0, 0.14), r * 0.2, r * 0.2, 8, col.darkened(0.3))


## A pressure gauge facing +Z: a brass rim, a pale dial and its needle.
static func gauge(l: LowPoly, at: Vector3, r: float) -> void:
	l.prism(at, at + Vector3(0, 0, 0.08), r, r, 12, BRASS)
	l.prism(at + Vector3(0, 0, 0.08), at + Vector3(0, 0, 0.1), r * 0.82, r * 0.82, 12, Color(0.92, 0.86, 0.7))
	l.box(at + Vector3(r * 0.25, r * 0.2, 0.11), Vector3(r * 0.7, 0.03, 0.02), Color(0.6, 0.1, 0.08), Vector3(0, 0, 38))


## A copper pipe from a to b, with brass collars along it.
static func pipe(l: LowPoly, a: Vector3, b: Vector3, r: float) -> void:
	l.prism(a, b, r, r, 6, COPPER)
	var length := a.distance_to(b)
	var collars := int(length / 2.5)
	for i in collars:
		var t := (i + 0.5) / float(collars)
		var p := a.lerp(b, t)
		var d := (b - a).normalized() * 0.07
		l.prism(p - d, p + d, r * 1.4, r * 1.4, 6, BRASS)


## A pyramid roof of terracotta tiles over a square `half` across, from `y` up `rise`.
static func tiled_spire(l: LowPoly, y: float, half: float, rise: float, col: Color) -> void:
	var peak := Vector3(0, y + rise, 0)
	var c := [Vector3(-half, y, -half), Vector3(half, y, -half), Vector3(half, y, half), Vector3(-half, y, half)]
	for i in 4:
		var shade: Color = col if i % 2 == 0 else col.darkened(0.12)
		l.gable(c[i], c[(i + 1) % 4], peak, shade)
		# Tile courses as thin ridges down each face.
		for k in 3:
			var t := (k + 1) / 4.0
			l.prism(c[i].lerp(peak, t), c[(i + 1) % 4].lerp(peak, t), 0.04, 0.04, 3, col.darkened(0.2))
	l.prism(peak, peak + Vector3(0, 1.2, 0), 0.08, 0.02, 6, BRASS)
	l.ovoid(peak + Vector3(0, 0.3, 0), Vector3.ONE * 0.18, BRASS, BRASS_DARK, 3, 6)


## An arched opening's dark recess and its stone arch, in a face that looks along +Z (z is the face).
static func arch(l: LowPoly, x: float, y0: float, y1: float, z: float, w: float, depth: float, col: Color) -> void:
	l.box(Vector3(x, (y0 + y1) * 0.5, z), Vector3(w, y1 - y0, depth), WINDOW_DARK)
	for k in 5:
		var a := PI * (k + 0.5) / 5.0
		l.box(Vector3(x + cos(a) * w * 0.55, y1 + sin(a) * w * 0.3, z + depth * 0.5), Vector3(w * 0.3, 0.2, 0.1), col, Vector3(0, 0, rad_to_deg(a) - 90.0))


# --- The bell towers ---------------------------------------------------------------------------------

## One of the island's five bell towers (CampanaWar.TOWERS): a square shaft `high` tall of coursed stone
## under whitewash, quoins at its corners, a door in front (+Z) with the bell rope coming down beside
## it, clockwork medallions on its faces, a copper steam pipe up one corner, an open belfry under a
## terracotta spire, and an iron ladder up its east face (the Silencers' way up). `index` is which tower.
static func bell_tower(b: MapBuilder, high: float, index: int, title: String, god := "founders") -> void:
	var l := b.mesh()
	var half := TOWER_HALF
	var belfry := high - 4.4
	var rng := b.seeded()
	# The plinth and the shaft, in courses: whitewash, with the stone showing where it has worn away.
	l.box(Vector3(0, 0.2, 0), Vector3(half * 2.0 + 0.7, 0.9, half * 2.0 + 0.7), STONE_DARK)
	var y := 0.6
	var row := 0
	while y < belfry:
		var course := 0.9
		var mid := y + course * 0.5
		var worn := rng.randf() < 0.18
		l.box(Vector3(0, mid, 0), Vector3(half * 2.0, course - 0.02, half * 2.0), CampanaCity.ASHLAR_DARK if worn else (CampanaCity.ASHLAR if row % 2 == 0 else CampanaCity.ASHLAR_WARM).darkened(rng.randf_range(0.0, 0.06)))
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var long := 0.8 if (row + int(cx) + int(cz)) % 2 == 0 else 0.5
				l.box(Vector3(cx * (half - long * 0.5 + 0.05), mid, cz * (half + 0.04)), Vector3(long, course - 0.08, 0.12), CampanaCity.COPING)
				l.box(Vector3(cx * (half + 0.04), mid, cz * (half - (1.3 - long) * 0.5 + 0.05)), Vector3(0.12, course - 0.08, 1.3 - long), CampanaCity.COPING)
		y += course
		row += 1
	# The door, under a stone arch, and slit windows up the faces.
	l.box(Vector3(0, 1.45, half + 0.03), Vector3(1.3, 2.4, 0.08), DOOR)
	arch(l, 0, 0.6, 2.65, half + 0.02, 1.5, 0.1, STONE)
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		for k in 2:
			var wy := belfry * (0.42 + k * 0.28)
			l.box(out * (half + 0.03) + Vector3(0, wy, 0), Vector3(0.22 if side % 2 == 0 else 0.1, 1.1, 0.1 if side % 2 == 0 else 0.22), WINDOW_DARK)
	# A clockwork medallion on the front, under the belfry: brass gears meshing.
	var mid_y := belfry - 1.6
	gear(l, Vector3(-0.45, mid_y, half + 0.05), 0.55, BRASS)
	gear(l, Vector3(0.5, mid_y + 0.35, half + 0.05), 0.38, COPPER, 8)
	gear(l, Vector3(0.38, mid_y - 0.5, half + 0.05), 0.26, BRASS_DARK, 7)
	# A copper steam pipe up the back corner, a whistle at its top.
	pipe(l, Vector3(-half - 0.2, 0.4, -half - 0.2), Vector3(-half - 0.2, belfry + 0.6, -half - 0.2), 0.12)
	l.prism(Vector3(-half - 0.2, belfry + 0.6, -half - 0.2), Vector3(-half - 0.2, belfry + 1.2, -half - 0.2), 0.16, 0.08, 6, BRASS)
	# The string course, then the belfry: four piers, an arch open on every side.
	l.box(Vector3(0, belfry + 0.12, 0), Vector3(half * 2.0 + 0.35, 0.3, half * 2.0 + 0.35), STONE)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			l.box(Vector3(cx * (half - 0.35), belfry + 1.85, cz * (half - 0.35)), Vector3(0.7, 3.2, 0.7), CampanaCity.ASHLAR_WARM)
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		var across := Vector3(cos(a), 0, -sin(a))
		for k in 5:
			var t := PI * (k + 0.5) / 5.0
			var tilt := rad_to_deg(t) - 90.0
			l.box(out * (half - 0.1) + across * cos(t) * (half - 0.7) + Vector3(0, belfry + 3.1 + sin(t) * 0.45, 0),
				Vector3(0.75 if side % 2 == 0 else 0.24, 0.32, 0.24 if side % 2 == 0 else 0.75), STONE,
				Vector3(0, 0, tilt * signf(out.z)) if side % 2 == 0 else Vector3(tilt * signf(out.x), 0, 0))
	l.box(Vector3(0, belfry + 3.65, 0), Vector3(half * 2.0 + 0.25, 0.35, half * 2.0 + 0.25), STONE_DARK)
	# The sill between the piers on the three sides away from the ladder, knee-high: the belfry can be
	# stood in.
	for side in [0, 2, 3]:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		l.turned_box(turn * Vector3(0, belfry + 0.55, half - 0.12), Vector3(half * 2.0 - 1.2, 0.8, 0.24), CampanaCity.ASHLAR_WARM, turn)
		l.turned_box(turn * Vector3(0, belfry + 0.98, half - 0.12), Vector3(half * 2.0 - 1.1, 0.08, 0.34), STONE, turn)
	# The headstock beam the bell swings from.
	l.box(Vector3(0, belfry + 3.2, 0), Vector3(half * 2.0 - 0.8, 0.22, 0.24), OAK_DARK)
	var mark := CampanaCity.god_of(god)
	tiled_spire(l, belfry + 3.8, half + 0.15, 5.2, mark["spire"])
	CampanaCity.finial(l, god, Vector3(0, belfry + 3.8 + 5.2 + 1.0, 0))
	# The god's sign on the front, in bronze, under the belfry: the god this bell was cast against.
	l.box(Vector3(0, belfry - 3.3, half + 0.06), Vector3(1.5, 1.5, 0.08), CampanaCity.COPING)
	CampanaCity.god_sign(l, str(mark["sign"]), Vector3(0, belfry - 3.3, half + 0.14), 1.1, mark["bronze"])
	# The iron ladder up the east face, from the ground to the belfry's sill.
	var lx := half + 0.22
	for side: float in [-0.32, 0.32]:
		l.box(Vector3(lx, belfry * 0.5 + 0.3, side), Vector3(0.06, belfry, 0.06), IRON)
	var rung := 0.6
	while rung < belfry:
		l.box(Vector3(lx, rung, 0), Vector3(0.05, 0.05, 0.64), IRON_LIGHT)
		rung += 0.45
	# The rope's guide at the foot: a brass pulley on an iron arm by the door, the rope coming down the face.
	var rope_x := 0.95
	l.box(Vector3(rope_x, 3.2, half + 0.35), Vector3(0.12, 0.12, 0.7), IRON)
	l.prism(Vector3(rope_x, 3.2, half + 0.7), Vector3(rope_x + 0.1, 3.2, half + 0.7), 0.16, 0.16, 8, BRASS)
	l.prism(Vector3(rope_x, belfry, half + 0.08), Vector3(rope_x, 3.3, half + 0.7), 0.03, 0.03, 4, CANVAS.darkened(0.3))
	b.add(l)
	b.solid(Vector3(0, belfry * 0.5, 0), Vector3(half * 2.0 + 0.2, belfry, half * 2.0 + 0.2))
	# The belfry can be stood in (up the ladder, CampanaWar.try_climb): its four piers, a sill on the three
	# sides away from the ladder, and the roof over it.
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			b.collider(Vector3(cx * (half - 0.35), belfry + 1.85, cz * (half - 0.35)), Vector3(0.7, 3.2, 0.7))
	for side in [0, 2, 3]:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		b.w.add_collider_xf(b.xf * Transform3D(turn, turn * Vector3(0, belfry + 1.0, half - 0.12)), Vector3(half * 2.0, 2.0, 0.24))
	b.collider(Vector3(0, belfry + 4.6, 0), Vector3(half * 2.0, 2.0, half * 2.0))
	# A lamp by the door.
	var lamp := LowPoly.new()
	lamp.base = b.xf
	lamp.box(Vector3(-0.95, 2.7, half + 0.3), Vector3(0.24, 0.32, 0.24), LAMP)
	b.shine(lamp)
	if not b.is_preview:
		var w = b.w
		w.add_glow(b.xf * Vector3(-0.95, 2.7, half + 0.45), Color(1.0, 0.75, 0.4), 1.6, 70.0)
		w.campana_towers.append({"index": index, "title": title, "at": b.xf.origin, "facing": b.xf.basis.z.normalized(),
			"bell_at": b.xf * Vector3(0, belfry + 3.2, 0), "rope_at": b.xf * Vector3(rope_x, 0, half + ROPE_OUT),
			"ladder_foot": b.xf * Vector3(lx + 0.6, 0, 0), "ladder_top": b.xf * Vector3(lx + 0.3, belfry + 0.3, 0),
			"high": high, "belfry": belfry, "yaw": b.xf.basis.get_euler().y})
		# Nothing grows in the rope's ring or at the ladder's foot.
		var ring_at: Vector3 = b.xf * Vector3(rope_x, 0, half + ROPE_OUT)
		b._plant_clearings.append(Vector3(ring_at.x, ring_at.z, 4.0))
		var lfoot: Vector3 = b.xf * Vector3(lx + 0.6, 0, 0)
		b._plant_clearings.append(Vector3(lfoot.x, lfoot.z, 1.8))
		w.campana_climbs.append({"foot": b.xf * Vector3(lx + 0.6, 0, 0), "top": b.xf * Vector3(lx + 0.3, belfry + 0.3, 0),
			"off": b.xf * Vector3(half - 0.75, belfry + 0.1, 0), "tower": index, "out": (b.xf.basis * Vector3(1, 0, 0)).normalized(), "down": (b.xf.basis * Vector3(1, 0, 0)).normalized()})
	else:
		b.w.show_spot("place", title, b.xf.origin)


# --- The Carillon ------------------------------------------------------------------------------------

## The Carillon: the cathedral of the bell-founders on the island's hill, its clock tower at its front
## (+Z) the tallest thing on Campanara. The tower's four clock faces keep the night's time and two
## bronze jacquemarts strike the minute bell (CampanaWar draws the hands, the figures and the Great
## Bell). Inside the tower a stair climbs the walls to the Clock Room behind the faces.
static func carillon(b: MapBuilder) -> void:
	var l := b.mesh()
	var lit := LowPoly.new()
	lit.base = b.xf
	var rng := b.seeded()
	var half := CARILLON_HALF
	# --- The nave behind the tower: whitewashed walls between stone buttresses, tall arched windows
	# lit from inside, a terracotta roof and a rose window over the east end.
	var nz0 := -half
	var nz1 := -half - NAVE_LENGTH
	var nmid := (nz0 + nz1) * 0.5
	for sx: float in [-1.0, 1.0]:
		l.box(Vector3(sx * NAVE_HALF, NAVE_HIGH * 0.5, nmid), Vector3(0.6, NAVE_HIGH, NAVE_LENGTH), CampanaCity.ASHLAR)
		for k in 6:
			var z := nz0 - 2.5 - k * 5.0
			l.box(Vector3(sx * (NAVE_HALF + 0.6), NAVE_HIGH * 0.42, z), Vector3(1.0, NAVE_HIGH * 0.84, 1.1), STONE)
			l.box(Vector3(sx * (NAVE_HALF + 0.9), NAVE_HIGH * 0.88, z), Vector3(0.6, 1.0, 0.9), STONE_DARK, Vector3(0, 0, sx * 35.0))
			if k < 5:
				var wz := z - 2.5
				lit.box(Vector3(sx * NAVE_HALF, 6.0, wz), Vector3(0.8, 5.6, 1.5), CampanaCity.WINDOW_LIT)
				l.box(Vector3(sx * (NAVE_HALF + 0.08), 6.0, wz), Vector3(0.6, 0.12, 1.6), IRON)
				l.box(Vector3(sx * (NAVE_HALF + 0.08), 6.0, wz), Vector3(0.6, 5.6, 0.1), IRON)
	l.box(Vector3(0, NAVE_HIGH * 0.5, nz1), Vector3(NAVE_HALF * 2.0, NAVE_HIGH, 0.6), CampanaCity.ASHLAR)
	# The roof, its tiles in courses.
	var ridge := NAVE_HIGH + 6.0
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(sx * (NAVE_HALF + 0.8), NAVE_HIGH, nz0)
		var bb := Vector3(sx * (NAVE_HALF + 0.8), NAVE_HIGH, nz1 - 0.5)
		var c := Vector3(0, ridge, nz1 - 0.5)
		var d := Vector3(0, ridge, nz0)
		l.gable(a, bb, c, VERDIGRIS if sx < 0 else VERDIGRIS.darkened(0.12))
		l.gable(a, c, d, VERDIGRIS if sx < 0 else VERDIGRIS.darkened(0.12))
		for k in 5:
			var t := (k + 1) / 6.0
			l.prism(a.lerp(d, t), bb.lerp(c, t), 0.05, 0.05, 3, BRASS_DARK)
	l.gable(Vector3(-NAVE_HALF, NAVE_HIGH, nz1), Vector3(NAVE_HALF, NAVE_HIGH, nz1), Vector3(0, ridge, nz1), CampanaCity.ASHLAR_DARK)
	l.prism(Vector3(0, ridge + 0.1, nz0), Vector3(0, ridge + 0.1, nz1), 0.18, 0.18, 4, BRASS)
	# A copper flèche over the crossing, gone green.
	var fz := nmid
	l.prism(Vector3(0, ridge, fz), Vector3(0, ridge + 2.5, fz), 1.1, 1.0, 8, VERDIGRIS)
	l.prism(Vector3(0, ridge + 2.5, fz), Vector3(0, ridge + 9.0, fz), 1.0, 0.05, 8, VERDIGRIS.darkened(0.1))
	_carillon_nave(b, l, lit, nz0, nz1)
	# Nothing grows inside: the tower and the nave are floored.
	b._plant_rooms.append({"inverse": b.xf.translated_local(Vector3(0, 0, (half + nz1) * 0.5)).affine_inverse(), "half": Vector2(NAVE_HALF + 1.0, (half - nz1) * 0.5 + 0.6)})
	# --- The clock tower.
	var top := CARILLON_HIGH - 8.0 # where the open belfry ends and the spire begins
	# The plinth: a stepped ring round the tower's foot (its floor inside is the paving, flush with the ground).
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		if side == 2:
			continue # (the nave's floor runs on from the back)
		var plinth := Vector3(half * 2.0 + 1.2, 0.5, 0.6)
		if side == 0:
			for sx: float in [-1.0, 1.0]:
				l.turned_box(turn * Vector3(sx * (half + 1.3) * 0.5 + sx * 0.3, 0.2, half + 0.3), Vector3(half - 1.0, 0.5, 0.6), STONE_DARK, turn)
		else:
			l.turned_box(turn * Vector3(0, 0.2, half + 0.3), plinth, STONE_DARK, turn)
	l.box(Vector3(0, 0.03, 0), Vector3(half * 2.0 - 1.3, 0.06, half * 2.0 - 1.3), STONE_DARK.lerp(STONE, 0.4))
	var y := 0.0
	var row := 0
	while y < CLOCK_Y - 3.2:
		var course := 1.1
		var mid := y + course * 0.5
		# Each course a ring of four walls (the tower is hollow, its stair inside), the door's gap in the
		# front and the arch through to the nave in the back.
		var tone := (CampanaCity.ASHLAR if row % 2 == 0 else CampanaCity.ASHLAR_WARM).darkened(rng.randf_range(0.0, 0.05))
		var gap := mid < DOOR_HIGH
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI * 0.5)
			var long := half * 2.0 if side % 2 == 0 else half * 2.0 - 1.4
			if gap and side % 2 == 0:
				var piece := half - DOOR_HALF
				for sx: float in [-1.0, 1.0]:
					l.turned_box(turn * Vector3(sx * (DOOR_HALF + piece * 0.5), mid, half - 0.35), Vector3(piece, course - 0.02, 0.7), tone, turn)
			else:
				l.turned_box(turn * Vector3(0, mid, half - 0.35), Vector3(long, course - 0.02, 0.7), tone, turn)
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var long := 1.1 if (row + int(cx) + int(cz)) % 2 == 0 else 0.7
				l.box(Vector3(cx * (half - long * 0.5 + 0.06), mid, cz * (half + 0.05)), Vector3(long, course - 0.1, 0.14), STONE)
				l.box(Vector3(cx * (half + 0.05), mid, cz * (half - (1.8 - long) * 0.5 + 0.06)), Vector3(0.14, course - 0.1, 1.8 - long), STONE)
		y += course
		row += 1
	# The great door under its arch, and the bronze doors.
	# The great door stands open: its two bronze leaves swung back against the walls inside, the arch's
	# voussoirs and jambs round the opening, and the same arch, smaller, through to the nave at the back.
	for sx: float in [-1.0, 1.0]:
		var hinge := Vector3(sx * DOOR_HALF, 0, half - 0.75)
		var leaf_turn := Basis(Vector3.UP, sx * deg_to_rad(80.0))
		var leaf_mid := hinge + leaf_turn * Vector3(-sx * DOOR_HALF * 0.5, DOOR_HIGH * 0.48, 0)
		l.turned_box(leaf_mid, Vector3(DOOR_HALF - 0.05, DOOR_HIGH * 0.95, 0.12), BRONZE.darkened(0.3), leaf_turn)
		for k in 3:
			l.turned_box(leaf_mid + leaf_turn * Vector3(0, -1.4 + k * 1.4, 0.08), Vector3(DOOR_HALF - 0.2, 0.08, 0.04), BRASS_DARK, leaf_turn)
		l.turned_box(leaf_mid + leaf_turn * Vector3(0, 0, 0.1), Vector3(0.5, 0.5, 0.05), BRASS, leaf_turn * Basis(Vector3(0, 0, 1), PI * 0.25))
	for face: float in [1.0, -1.0]:
		var turn := Basis(Vector3.UP, 0.0 if face > 0.0 else PI)
		for sx: float in [-1.0, 1.0]:
			l.turned_box(turn * Vector3(sx * (DOOR_HALF + 0.12), DOOR_HIGH * 0.5, half + 0.02), Vector3(0.24, DOOR_HIGH, 0.2), STONE, turn)
		for k in 7:
			var a := PI * (k + 0.5) / 7.0
			l.turned_box(turn * Vector3(cos(a) * (DOOR_HALF + 0.1), DOOR_HIGH + sin(a) * 0.55, half + 0.05), Vector3(0.5, 0.28, 0.24), STONE if k != 3 else BRASS_DARK, turn * Basis(Vector3(0, 0, 1), a - PI * 0.5))
		l.turned_box(turn * Vector3(0, DOOR_HIGH + 0.08, half - 0.35), Vector3(DOOR_HALF * 2.0, 0.16, 0.72), STONE_DARK, turn)
	# The bell-founders' sign over the door: a brass gear.
	gear(l, Vector3(0, DOOR_HIGH + 1.25, half + 0.06), 0.42, BRASS)
	# Tall arched windows up the shaft, lit from within.
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		for k in 3:
			var wy := 8.0 + k * 5.5
			lit.box(out * (half + 0.04) + Vector3(0, wy, 0), Vector3(0.9 if side % 2 == 0 else 0.12, 2.6, 0.12 if side % 2 == 0 else 0.9), CampanaCity.WINDOW_LIT)
	# The clock stage: a wider band of stone carrying the four faces, brass gears worked round them.
	l.box(Vector3(0, CLOCK_Y - 3.0, 0), Vector3(half * 2.0 + 0.6, 0.4, half * 2.0 + 0.6), STONE)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		l.turned_box(turn * Vector3(0, CLOCK_Y, half - 0.25), Vector3(half * 2.0 + (0.4 if side % 2 == 0 else -1.0), 5.6, 0.9), CampanaCity.ASHLAR_DARK, turn)
	l.box(Vector3(0, CLOCK_Y + 3.0, 0), Vector3(half * 2.0 + 0.6, 0.4, half * 2.0 + 0.6), STONE)
	var face := LowPoly.built()
	face.base = b.xf
	for side in 4:
		var a := side * PI * 0.5
		var turn := Basis(Vector3.UP, a)
		var at := turn * Vector3(0, CLOCK_Y, half + 0.25)
		# The dial: a brass rim and twelve hour marks; its face glows from behind, like a moon.
		l.turned_box(at, Vector3(4.4, 4.4, 0.2), BRASS_DARK, turn * Basis(Vector3(0, 0, 1), PI * 0.25))
		l.prism(at, at + turn * Vector3(0, 0, 0.18), 2.25, 2.25, 24, BRASS)
		face.prism(at + turn * Vector3(0, 0, 0.18), at + turn * Vector3(0, 0, 0.2), 2.0, 2.0, 24, Color(0.95, 0.88, 0.68))
		for h in 12:
			var ha := TAU * h / 12.0
			l.turned_box(at + turn * Vector3(sin(ha) * 1.72, cos(ha) * 1.72, 0.24), Vector3(0.12, 0.42 if h % 3 == 0 else 0.26, 0.06), IRON, turn * Basis(Vector3(0, 0, 1), -ha))
		# Gears worked into the stone at the dial's corners.
		for corner in 2:
			var cxs := -2.6 if corner == 0 else 2.6
			var gt := turn * Vector3(cxs, CLOCK_Y - 2.0, half + 0.25)
			l.prism(gt, gt + turn * Vector3(0, 0, 0.1), 0.6, 0.6, 10, COPPER)
	b.shine(face)
	b.shine(lit)
	# The jacquemarts' ledge on the front, beside the dial, under a little canopy: the minute bell between them.
	var ledge := Vector3(0, CLOCK_Y - 4.2, half + 1.0)
	l.box(ledge, Vector3(4.6, 0.3, 1.6), STONE)
	l.box(ledge + Vector3(0, 2.6, 0.3), Vector3(4.6, 0.25, 1.2), TERRA_DARK)
	for sx: float in [-2.2, 2.2]:
		l.box(ledge + Vector3(sx, 1.3, 0.6), Vector3(0.2, 2.6, 0.2), BRASS_DARK)
	# The open belfry of the carillon: pillars, the arches between them, and the carillon's many small
	# bells hung in rows (the Great Bell, which swings, is CampanaWar's).
	var bel0 := CLOCK_Y + 3.2
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			l.box(Vector3(cx * (half - 0.45), (bel0 + top) * 0.5, cz * (half - 0.45)), Vector3(0.9, top - bel0, 0.9), CampanaCity.ASHLAR)
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		var across := Vector3(cos(a), 0, -sin(a))
		# The arch: voussoirs set edge to edge along its curve, and the wall over it up to the cornice.
		for k in 7:
			var t := PI * (k + 0.5) / 7.0
			var tilt := rad_to_deg(t) - 90.0
			l.box(out * (half - 0.15) + across * cos(t) * (half - 0.9) + Vector3(0, top - 1.6 + sin(t) * 1.0, 0),
				Vector3(1.0 if side % 2 == 0 else 0.3, 0.45, 0.3 if side % 2 == 0 else 1.0), STONE,
				Vector3(0, 0, tilt * signf(out.z)) if side % 2 == 0 else Vector3(tilt * signf(out.x), 0, 0))
		l.box(out * (half - 0.15) + Vector3(0, top - 0.25, 0), Vector3(half * 2.0 if side % 2 == 0 else 0.3, 0.5, 0.3 if side % 2 == 0 else half * 2.0), CampanaCity.ASHLAR)
		for e: float in [-1.0, 1.0]:
			l.box(out * (half - 0.15) + across * e * (half - 0.75) + Vector3(0, top - 1.0, 0), Vector3(1.5 if side % 2 == 0 else 0.3, 1.0, 0.3 if side % 2 == 0 else 1.5), CampanaCity.ASHLAR)
		l.box(out * (half - 0.15) + Vector3(0, bel0 + 0.6, 0), Vector3(half * 2.0 if side % 2 == 0 else 0.4, 1.2, 0.4 if side % 2 == 0 else half * 2.0), STONE)
	for row_i in 2:
		var by := top - 2.5 - row_i * 2.4
		l.box(Vector3(0, by + 0.3, 0), Vector3(half * 2.0 - 1.2, 0.18, 0.18), IRON)
		l.box(Vector3(0, by + 0.3, 0), Vector3(0.18, 0.18, half * 2.0 - 1.2), IRON)
		for k in 6:
			var bx := -half + 1.2 + k * (half * 2.0 - 2.4) / 5.0
			bell(l, Vector3(bx, by + 0.2, -half + 1.2 if row_i == 0 else half - 1.2), 0.55 - k * 0.04, BRONZE.lerp(VERDIGRIS, 0.25))
	l.box(Vector3(0, top + 0.2, 0), Vector3(half * 2.0 + 0.4, 0.5, half * 2.0 + 0.4), STONE_DARK)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var pin := Vector3(cx * (half + 0.1), top + 0.45, cz * (half + 0.1))
			l.box(pin + Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 0.8), CampanaCity.ASHLAR_WARM)
			l.prism(pin + Vector3(0, 2.0, 0), pin + Vector3(0, 5.5, 0), 0.5, 0.04, 4, VERDIGRIS)
			bell(l, pin + Vector3(0, 2.0, 0) + Vector3(cx, 0, cz) * 0.55, 0.35, BRASS)
	lit.prism(Vector3(0, NAVE_HIGH - 2.0, -half - NAVE_LENGTH - 0.35), Vector3(0, NAVE_HIGH - 2.0, -half - NAVE_LENGTH - 0.45), 2.2, 2.2, 16, CampanaCity.WINDOW_LIT_COOL)
	# The spire: an octagon of copper gone green, ribbed in brass, a gilded bell and vane at its tip.
	l.prism(Vector3(0, top + 0.4, 0), Vector3(0, top + 2.4, 0), half * 1.05, half * 0.95, 8, VERDIGRIS)
	l.prism(Vector3(0, top + 2.4, 0), Vector3(0, CARILLON_HIGH + 4.0, 0), half * 0.95, 0.06, 8, VERDIGRIS.darkened(0.08))
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		l.prism(Vector3(cos(a) * half * 0.95, top + 2.4, sin(a) * half * 0.95), Vector3(0, CARILLON_HIGH + 4.0, 0), 0.06, 0.04, 4, BRASS)
	bell(l, Vector3(0, CARILLON_HIGH + 5.2, 0), 0.7, BRASS)
	l.prism(Vector3(0, CARILLON_HIGH + 5.2, 0), Vector3(0, CARILLON_HIGH + 7.0, 0), 0.05, 0.03, 4, BRASS)
	# Pipes up the tower's corners: the clockwork's steam.
	for cx: float in [-1.0, 1.0]:
		pipe(l, Vector3(cx * (half + 0.35), 1.0, -half - 0.35), Vector3(cx * (half + 0.35), CLOCK_Y - 3.2, -half - 0.35), 0.16)
	b.add(l)
	# The tower is hollow: walls you cannot pass, the door in the front and the arch to the nave in the
	# back, the stair inside (carillon_stair) up to the Clock Room, and a ladder from there to the belfry.
	var wall := 0.7
	var shaft := CLOCK_Y + 3.0
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		if side % 2 == 0:
			var piece := half - DOOR_HALF
			for sx: float in [-1.0, 1.0]:
				b.w.add_solid_xf(b.xf * Transform3D(turn, turn * Vector3(sx * (DOOR_HALF + piece * 0.5), shaft * 0.5, half - wall * 0.5)), Vector3(piece, shaft, wall))
			b.w.add_solid_xf(b.xf * Transform3D(turn, turn * Vector3(0, (DOOR_HIGH + shaft) * 0.5, half - wall * 0.5)), Vector3(DOOR_HALF * 2.0, shaft - DOOR_HIGH, wall))
		else:
			b.w.add_solid_xf(b.xf * Transform3D(turn, turn * Vector3(0, shaft * 0.5, half - wall * 0.5)), Vector3(half * 2.0, shaft, wall))
	# The belfry: its floor over the Clock Room, a breast-high parapet between its four piers.
	b.collider(Vector3(0, bel0 - 0.2, 0), Vector3(half * 2.0, 0.4, half * 2.0))
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			b.collider(Vector3(cx * (half - 0.45), (bel0 + top) * 0.5, cz * (half - 0.45)), Vector3(0.9, top - bel0, 0.9))
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		# (the parapet's collider stands higher than its stone, so nobody hops over it by accident)
		b.w.add_collider_xf(b.xf * Transform3D(turn, turn * Vector3(0, bel0 + 1.2, half - 0.15)), Vector3(half * 2.0, 2.4, 0.4))
	b.collider(Vector3(0, top + 0.2, 0), Vector3(half * 2.0 + 0.4, 0.5, half * 2.0 + 0.4))
	_carillon_ladder(b, bel0)
	_carillon_stair(b)
	if not b.is_preview:
		var w = b.w
		var faces: Array = []
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI * 0.5)
			faces.append({"at": b.xf * (turn * Vector3(0, CLOCK_Y, half + 0.46)), "out": (b.xf.basis * (turn * Vector3(0, 0, 1))).normalized()})
		w.carillon = {"at": b.xf.origin, "facing": b.xf.basis.z.normalized(), "faces": faces,
			"great_bell": b.xf * Vector3(0, GREAT_BELL_Y, 0), "minute_bell": b.xf * (ledge + Vector3(0, 2.25, 0.4)),
			"jacks": [b.xf * (ledge + Vector3(-1.2, 0.15, 0.2)), b.xf * (ledge + Vector3(1.2, 0.15, 0.2))],
			"door": b.xf * Vector3(0, 0, half + 0.5), "rope_at": b.xf * Vector3(0, 0, half + 4.0),
			"room": b.xf * Vector3(0, CLOCK_ROOM_Y + 0.2, 0), "belfry": b.xf * Vector3(0, bel0 + 0.1, 0), "gate": b.xf * Vector3(0, 0, half - 1.6),
			"yaw": b.xf.basis.get_euler().y, "top": b.xf * Vector3(0, CARILLON_HIGH, 0)}
		for k in 6:
			w.add_glow(b.xf * Vector3(-NAVE_HALF - 0.4 if k % 2 == 0 else NAVE_HALF + 0.4, 6.0, -half - 5.0 - (k / 2) * 10.0), Color(1.0, 0.72, 0.38), 3.0, 140.0)
	else:
		b.w.show_spot("place", "The Carillon", b.xf.origin)


## The Carillon's ladder from the Clock Room up through a hatch to the belfry (World.campana_climbs), on
## the tower's -X wall, away from the clockwork and the stair.
static func _carillon_ladder(b: MapBuilder, bel0: float) -> void:
	var l := b.mesh()
	var inner := CARILLON_HALF - 0.7
	var x := -inner + 0.12
	var z := inner - 0.9
	for side: float in [-0.3, 0.3]:
		l.box(Vector3(x, (CLOCK_ROOM_Y + bel0) * 0.5 + 0.4, z + side), Vector3(0.06, bel0 - CLOCK_ROOM_Y + 0.8, 0.06), IRON)
	var rung := CLOCK_ROOM_Y + 0.35
	while rung < bel0 + 0.6:
		l.box(Vector3(x, rung, z), Vector3(0.05, 0.05, 0.6), IRON_LIGHT)
		rung += 0.4
	# The hatch in the belfry's floor, its lid thrown back.
	l.box(Vector3(x + 0.55, bel0 + 0.02, z), Vector3(1.1, 0.04, 1.1), WINDOW_DARK)
	l.box(Vector3(x + 0.55, bel0 + 0.55, z - 0.6), Vector3(1.1, 1.1, 0.08), OAK_DARK, Vector3(-12, 0, 0))
	b.add(l)
	if not b.is_preview:
		b.w.campana_climbs.append({"foot": b.xf * Vector3(x + 0.55, CLOCK_ROOM_Y, z), "top": b.xf * Vector3(x + 0.55, bel0, z),
			"off": b.xf * Vector3(x + 1.6, bel0 + 0.1, z - 0.4), "tower": -1, "out": (b.xf.basis * Vector3(1, 0, 0)).normalized(), "down": (b.xf.basis * Vector3(-1, 0, 0)).normalized()})


## Inside the Carillon's nave: its walls (and the west front either side of the tower), a ceiling of oak
## beams under the roof, pews either side of the aisle, brass chandeliers, the founders' altar under the
## rose window, and the organ of brass pipes, steam-blown, that the bell-founders built.
static func _carillon_nave(b: MapBuilder, l: LowPoly, lit: LowPoly, nz0: float, nz1: float) -> void:
	var half := CARILLON_HALF
	var nmid := (nz0 + nz1) * 0.5
	for sx: float in [-1.0, 1.0]:
		b.solid(Vector3(sx * NAVE_HALF, NAVE_HIGH * 0.5, nmid), Vector3(0.7, NAVE_HIGH, NAVE_LENGTH))
		# The west front either side of the tower.
		var wx := sx * (half + NAVE_HALF + 0.3) * 0.5
		l.box(Vector3(wx, NAVE_HIGH * 0.5, nz0 - 0.3), Vector3(NAVE_HALF - half + 0.4, NAVE_HIGH, 0.6), CampanaCity.ASHLAR)
		lit.box(Vector3(wx, 6.5, nz0 - 0.02), Vector3(1.2, 4.6, 0.62), CampanaCity.WINDOW_LIT)
		l.box(Vector3(wx, 6.5, nz0 + 0.02), Vector3(1.3, 0.12, 0.62), IRON)
		b.solid(Vector3(wx, NAVE_HIGH * 0.5, nz0 - 0.3), Vector3(NAVE_HALF - half + 0.4, NAVE_HIGH, 0.6))
		l.gable(Vector3(sx * half, NAVE_HIGH, nz0 - 0.3), Vector3(sx * (NAVE_HALF + 0.8), NAVE_HIGH, nz0 - 0.3), Vector3(sx * half, NAVE_HIGH + 6.0 * (1.0 - half / (NAVE_HALF + 0.8)), nz0 - 0.3), CampanaCity.ASHLAR_DARK)
	b.solid(Vector3(0, NAVE_HIGH * 0.5, nz1), Vector3(NAVE_HALF * 2.0, NAVE_HIGH, 0.7))
	# The floor: flagstones in two tones, flush with the ground.
	for k in 10:
		var z := nz0 - 1.5 - k * 3.0
		l.box(Vector3(0, 0.03, z), Vector3(NAVE_HALF * 2.0 - 0.6, 0.06, 2.9), STONE_DARK if k % 2 == 0 else STONE_DARK.lerp(STONE, 0.35))
	# The ceiling: tie-beams across the nave, and the roof's underside dark between them.
	for k in 7:
		var z := nz0 - 2.0 - k * 4.4
		l.box(Vector3(0, NAVE_HIGH - 0.3, z), Vector3(NAVE_HALF * 2.0, 0.4, 0.45), OAK_DARK)
		l.box(Vector3(0, NAVE_HIGH + 1.4, z), Vector3(0.3, 3.0, 0.3), OAK_DARK)
		for sx: float in [-1.0, 1.0]:
			l.box(Vector3(sx * NAVE_HALF * 0.5, NAVE_HIGH + 1.0, z), Vector3(NAVE_HALF * 1.05, 0.25, 0.3), OAK_DARK, Vector3(0, 0, -sx * 36.0))
	# Pews, an aisle down the middle; low enough to see over, solid enough to stand behind.
	for k in 7:
		var z := nz0 - 4.0 - k * 2.6
		for sx: float in [-1.0, 1.0]:
			var px := sx * (NAVE_HALF * 0.5 + 0.5)
			l.box(Vector3(px, 0.45, z), Vector3(NAVE_HALF - 2.2, 0.1, 0.6), OAK)
			l.box(Vector3(px, 0.75, z - 0.32), Vector3(NAVE_HALF - 2.2, 0.75, 0.08), OAK_DARK)
			for e: float in [-1.0, 1.0]:
				l.box(Vector3(px + e * (NAVE_HALF - 2.2) * 0.5, 0.5, z - 0.05), Vector3(0.1, 1.0, 0.75), OAK_DARK)
			b.solid(Vector3(px, 0.5, z - 0.1), Vector3(NAVE_HALF - 2.2, 1.0, 0.8))
	# Brass chandeliers: a ring of candles each, hung on chains from the beams.
	for k in 3:
		var at := Vector3(0, NAVE_HIGH - 4.0, nz0 - 6.0 - k * 8.8)
		l.prism(at + Vector3(0, 0.1, 0), at + Vector3(0, 3.7, 0), 0.03, 0.03, 4, IRON)
		l.prism(at, at + Vector3(0, 0.12, 0), 1.1, 1.1, 10, BRASS_DARK)
		for c in 8:
			var a := TAU * c / 8.0
			lit.box(at + Vector3(cos(a) * 1.05, 0.3, sin(a) * 1.05), Vector3(0.08, 0.3, 0.08), LAMP)
		if not b.is_preview:
			b.w.add_glow(b.xf * (at + Vector3(0, 0.3, 0)), Color(1.0, 0.76, 0.42), 3.4, 90.0)
	# The sanctuary: a dais, the founders' altar on it with a bell cast in gold, and the organ behind.
	var east := nz1 + 0.35
	l.box(Vector3(0, 0.15, east + 3.0), Vector3(NAVE_HALF * 2.0 - 0.8, 0.3, 6.0), STONE)
	b.collider(Vector3(0, 0.15, east + 3.0), Vector3(NAVE_HALF * 2.0 - 0.8, 0.3, 6.0))
	l.box(Vector3(0, 0.85, east + 3.0), Vector3(3.2, 1.1, 1.3), CampanaCity.ASHLAR_WARM)
	l.box(Vector3(0, 1.45, east + 3.0), Vector3(3.5, 0.12, 1.55), STONE_DARK)
	b.solid(Vector3(0, 0.75, east + 3.0), Vector3(3.5, 1.5, 1.55))
	bell(l, Vector3(0, 2.7, east + 3.0), 0.6, BRASS)
	for sx: float in [-1.4, 1.4]:
		l.prism(Vector3(sx, 1.5, east + 3.0), Vector3(sx, 2.0, east + 3.0), 0.07, 0.05, 6, BRASS)
		lit.box(Vector3(sx, 2.15, east + 3.0), Vector3(0.1, 0.3, 0.1), LAMP)
	lit.prism(Vector3(0, NAVE_HIGH - 2.0, east + 0.01), Vector3(0, NAVE_HIGH - 2.0, east + 0.06), 2.2, 2.2, 16, CampanaCity.WINDOW_LIT_COOL)
	# The organ: ranks of brass pipes up the east wall, a steam chest under them, gauges and valves.
	l.box(Vector3(0, 1.4, east + 0.7), Vector3(8.0, 2.8, 1.0), OAK_DARK)
	for k in 17:
		var px := -4.0 + k * 0.5
		var tall := 2.8 + 2.6 * (1.0 - absf(px) / 4.2) + (0.5 if k % 2 == 0 else 0.0)
		l.prism(Vector3(px, 2.8, east + 0.55), Vector3(px, 2.8 + tall, east + 0.55), 0.18, 0.18, 6, BRASS if k % 3 else COPPER)
		l.prism(Vector3(px, 2.8 + tall, east + 0.55), Vector3(px, 3.1 + tall, east + 0.55), 0.18, 0.08, 6, BRASS_DARK)
	for k in 3:
		gauge(l, Vector3(-1.5 + k * 1.5, 1.9, east + 1.22), 0.28)
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, 2.4, east + 3.0), Color(1.0, 0.8, 0.45), 2.4, 60.0)


## The stair inside the Carillon's tower: flights round its four walls, a landing at each corner, up
## from the ground to the Clock Room's floor behind the clock faces (CLOCK_ROOM_Y). Every flight is a
## walkable slope; drawn plain oak treads over iron.
static func _carillon_stair(b: MapBuilder) -> void:
	var l := b.mesh()
	var inner := CARILLON_HALF - 0.7 # the inside face of the walls
	var run := inner * 2.0 - STAIR_WIDTH * 2.0 # each flight's run, between the corner landings
	var rise_per := CLOCK_ROOM_Y / 10.0 # ten flights, each climbing 2.5: the last arrives at the Clock Room in full
	var y := 0.0
	var side := 0
	# The flights go round anticlockwise seen from above, starting by the door along the east wall.
	while y < CLOCK_ROOM_Y - 0.01:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var climb := minf(rise_per, CLOCK_ROOM_Y - y)
		# Along this wall: from one corner to the next, hugging the wall (x = inner - width/2).
		var x := inner - STAIR_WIDTH * 0.5
		var a := turn * Vector3(x, y, run * 0.5)
		var e := turn * Vector3(x, y + climb, -run * 0.5)
		var mid := (a + e) * 0.5
		var along := (e - a)
		var length := along.length()
		var tilt := Basis.looking_at(along.normalized(), Vector3.UP)
		var slab := Transform3D(tilt, mid - tilt.y * 0.12)
		b.w.add_collider_xf(b.xf * slab, Vector3(STAIR_WIDTH, 0.24, length + 0.1))
		l.turned_box(mid - tilt.y * 0.12, Vector3(STAIR_WIDTH, 0.24, length), IRON, tilt)
		var steps := int(length / 0.34)
		for k in steps:
			var t := (k + 0.5) / float(steps)
			l.turned_box(a.lerp(e, t) + Vector3(0, 0.06, 0), Vector3(STAIR_WIDTH, 0.1, 0.3), OAK, turn)
		# The landing in the next corner.
		var corner := turn * Vector3(inner - STAIR_WIDTH * 0.5, y + climb - 0.12, -inner + STAIR_WIDTH * 0.5)
		b.w.add_collider_xf(b.xf * Transform3D(turn, corner), Vector3(STAIR_WIDTH, 0.24, STAIR_WIDTH))
		l.turned_box(corner, Vector3(STAIR_WIDTH, 0.24, STAIR_WIDTH), OAK_DARK, turn)
		y += climb
		side = (side + 1) % 4
	# The Clock Room's floor: oak boards over the whole tower, with a hole along the wall the last flight
	# comes up beside.
	var room := CLOCK_ROOM_Y - 0.12
	var last := Basis(Vector3.UP, posmod(side - 1, 4) * PI * 0.5)
	b.w.add_collider_xf(b.xf * Transform3D(last, last * Vector3(-STAIR_WIDTH * 0.5, room, 0)), Vector3(inner * 2.0 - STAIR_WIDTH, 0.24, inner * 2.0))
	l.turned_box(last * Vector3(-STAIR_WIDTH * 0.5, room, 0), Vector3(inner * 2.0 - STAIR_WIDTH, 0.24, inner * 2.0), OAK_DARK, last)
	# An iron rail round the hole, but where the stair arrives.
	l.turned_box(last * Vector3(inner - STAIR_WIDTH - 0.04, room + 0.55, STAIR_WIDTH * 0.5), Vector3(0.06, 0.06, inner * 2.0 - STAIR_WIDTH), IRON, last)
	# Its clockwork: the great drum, gears on iron frames, the pendulum's well.
	l.box(Vector3(-0.8, room + 1.0, 0), Vector3(1.6, 1.8, 2.6), IRON)
	l.prism(Vector3(-1.7, room + 1.5, 0), Vector3(0.1, room + 1.5, 0), 0.9, 0.9, 12, BRASS_DARK)
	for k in 3:
		var gz := -1.2 + k * 1.2
		l.prism(Vector3(-0.2, room + 2.4 + k * 0.3, gz), Vector3(0.0, room + 2.4 + k * 0.3, gz), 0.5 - k * 0.1, 0.5 - k * 0.1, 10, BRASS)
	b.add(l)
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, CLOCK_ROOM_Y + 2.0, 0), Color(1.0, 0.85, 0.55), 3.0, 60.0)


# --- The Armada's camp --------------------------------------------------------------------------------

## A mooring mast: a stone base, a lattice of iron rising `high`, a platform at the top with a brass
## winch and the mooring arm, its lamps lit.
static func mooring_mast(b: MapBuilder, high: float) -> void:
	var l := b.mesh()
	l.box(Vector3(0, 1.2, 0), Vector3(4.0, 2.4, 4.0), STONE)
	l.box(Vector3(0, 2.5, 0), Vector3(4.3, 0.3, 4.3), STONE_DARK)
	var h := 2.6
	var w := 1.5
	var tw := 0.7
	# Four legs leaning in, cross-braced in X at every stage.
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			l.prism(Vector3(cx * w, h, cz * w), Vector3(cx * tw, high, cz * tw), 0.1, 0.08, 4, IRON)
	var stages := 6
	for s in stages:
		var y0 := h + (high - h) * s / stages
		var y1 := h + (high - h) * (s + 1) / stages
		var r0 := lerpf(w, tw, float(s) / stages)
		var r1 := lerpf(w, tw, float(s + 1) / stages)
		for side in 4:
			var a := side * PI * 0.5
			var c0 := Basis(Vector3.UP, a)
			var p0 := c0 * Vector3(-r0, y0, r0)
			var p1 := c0 * Vector3(r0, y0, r0)
			var q0 := c0 * Vector3(-r1, y1, r1)
			var q1 := c0 * Vector3(r1, y1, r1)
			l.prism(p0, q1, 0.04, 0.04, 3, IRON_LIGHT)
			l.prism(p1, q0, 0.04, 0.04, 3, IRON_LIGHT)
			l.prism(q0, q1, 0.05, 0.05, 3, IRON)
	# The platform, its rail and the winch.
	l.box(Vector3(0, high, 0), Vector3(3.0, 0.25, 3.0), OAK_DARK)
	for side in 4:
		var c0 := Basis(Vector3.UP, side * PI * 0.5)
		l.turned_box(c0 * Vector3(0, high + 0.6, 1.45), Vector3(2.96, 0.06, 0.06), BRASS, c0)
		for x: float in [-1.45, 0.0]:
			l.box(c0 * Vector3(x, high + 0.35, 1.45), Vector3(0.07, 0.52, 0.07), BRASS_DARK)
	l.prism(Vector3(-0.6, high + 0.55, 0), Vector3(0.6, high + 0.55, 0), 0.45, 0.45, 10, BRASS_DARK)
	l.box(Vector3(0, high + 1.4, 0.0), Vector3(0.3, 2.6, 0.3), IRON)
	l.prism(Vector3(0, high + 2.6, 0), Vector3(0, high + 2.6, 3.0), 0.12, 0.08, 4, IRON)
	l.ovoid(Vector3(0, high + 2.6, 3.1), Vector3.ONE * 0.28, BRASS, BRASS_DARK, 3, 6)
	b.add(l)
	b.solid(Vector3(0, 1.4, 0), Vector3(4.0, 2.8, 4.0))
	b.solid(Vector3(0, (h + high) * 0.5, 0), Vector3(1.6, high - h, 1.6))
	var lamps := LowPoly.new()
	lamps.base = b.xf
	for side in 4:
		var c0 := Basis(Vector3.UP, side * PI * 0.5 + PI * 0.25)
		lamps.box(c0 * Vector3(0, high + 1.0, 2.0), Vector3(0.22, 0.3, 0.22), Color(1.0, 0.5, 0.3))
	b.shine(lamps)
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, high + 1.2, 0), Color(1.0, 0.55, 0.3), 3.2, 220.0)


## The boarding stage where Vespers comes alongside: an oak platform 2.6 m up on iron trestles, a ramp
## down to the ground behind it (-Z), the deck's side meeting it in front (+Z). Records the stage
## (World.campana_stage) for the ferry's route and boarding.
static func boarding_stage(b: MapBuilder) -> void:
	var l := b.mesh()
	var top := 2.6
	l.box(Vector3(0, top - 0.12, 0), Vector3(8.0, 0.24, 4.0), OAK)
	for x: float in [-3.6, 0.0, 3.6]:
		for z: float in [-1.7, 1.7]:
			l.box(Vector3(x, (top - 0.24) * 0.5, z), Vector3(0.24, top - 0.24, 0.24), IRON)
	for x: float in [-4.0, 4.0]:
		l.box(Vector3(x, top + 0.5, 0), Vector3(0.06, 0.06, 4.0), BRASS)
		l.box(Vector3(x, top + 0.25, 0), Vector3(0.08, 0.5, 0.08), IRON)
	# The ramp down behind, at a walkable slope.
	var run := 7.0
	var ramp_mid := Vector3(0, top * 0.5 - 0.12, -2.0 - run * 0.5)
	var tilt := Basis.looking_at(Vector3(0, -top, -run).normalized() * -1.0, Vector3.UP)
	l.turned_box(ramp_mid, Vector3(3.0, 0.24, sqrt(run * run + top * top)), OAK_DARK, tilt)
	b.collider(Vector3(0, top - 0.12, 0), Vector3(8.0, 0.24, 4.0))
	b.w.add_collider_xf(b.xf * Transform3D(tilt, ramp_mid), Vector3(3.0, 0.24, sqrt(run * run + top * top)))
	# A brass signal bell on a post at its corner.
	bell(l, Vector3(3.6, top + 2.2, 1.6), 0.35, BRASS)
	l.box(Vector3(3.6, top + 1.1, 1.6), Vector3(0.1, 2.2, 0.1), IRON)
	b.add(l)
	if not b.is_preview:
		b.w.campana_stage = b.xf * Transform3D(Basis.IDENTITY, Vector3(0, top, 0))


## An Armada tent: canvas over a ridge pole, its door flap tied back, the blue pennant on its pole.
static func tent(b: MapBuilder, size: float) -> void:
	var l := b.mesh()
	var hw := size * 0.45
	var hl := size * 0.65
	var top := size * 0.6
	l.gable(Vector3(-hw, 0, -hl), Vector3(-hw, 0, hl), Vector3(0, top, hl), CANVAS)
	l.gable(Vector3(-hw, 0, -hl), Vector3(0, top, hl), Vector3(0, top, -hl), CANVAS)
	l.gable(Vector3(hw, 0, -hl), Vector3(hw, 0, hl), Vector3(0, top, hl), CANVAS.darkened(0.12))
	l.gable(Vector3(hw, 0, -hl), Vector3(0, top, hl), Vector3(0, top, -hl), CANVAS.darkened(0.12))
	l.gable(Vector3(-hw, 0, -hl), Vector3(hw, 0, -hl), Vector3(0, top, -hl), CANVAS.darkened(0.06))
	l.gable(Vector3(-hw, 0, hl), Vector3(-hw * 0.2, 0, hl), Vector3(0, top, hl), CANVAS.darkened(0.06))
	l.gable(Vector3(hw, 0, hl), Vector3(hw * 0.2, 0, hl), Vector3(0, top, hl), CANVAS.darkened(0.06))
	l.prism(Vector3(0, top, -hl - 0.2), Vector3(0, top, hl + 0.2), 0.05, 0.05, 4, OAK_DARK)
	l.prism(Vector3(0, 0, hl + 0.2), Vector3(0, top + 1.2, hl + 0.2), 0.04, 0.03, 4, OAK_DARK)
	l.gable(Vector3(0, top + 1.2, hl + 0.2), Vector3(0, top + 0.8, hl + 0.2), Vector3(0, top + 1.0, hl + 1.0), ARMADA_BLUE)
	b.add(l)
	b.solid(Vector3(0, top * 0.4, 0), Vector3(hw * 1.6, top * 0.8, hl * 2.0))


## A barricade of carts and boiler plates, `length` along X: the Armada's line.
static func barricade(b: MapBuilder, length: float) -> void:
	var l := b.mesh()
	var rng := b.seeded()
	var x := -length * 0.5
	while x < length * 0.5 - 0.5:
		var piece := rng.randi() % 3
		var w := rng.randf_range(1.6, 2.4)
		var cx := x + w * 0.5
		match piece:
			0: # a boiler plate, riveted
				l.box(Vector3(cx, 0.75, 0), Vector3(w, 1.5, 0.12), IRON, Vector3(0, rng.randf_range(-8, 8), rng.randf_range(-4, 4)))
				for k in 3:
					l.box(Vector3(cx - w * 0.35 + k * w * 0.35, 1.3, 0.08), Vector3(0.08, 0.08, 0.04), BRASS_DARK)
				l.box(Vector3(cx, 0.4, -0.5), Vector3(0.12, 0.9, 1.0), OAK_DARK, Vector3(40, 0, 0))
			1: # a cart on its side
				l.box(Vector3(cx, 0.7, 0), Vector3(w, 1.4, 0.4), OAK, Vector3(0, rng.randf_range(-6, 6), 0))
				l.prism(Vector3(cx - w * 0.3, 0.55, 0.3), Vector3(cx - w * 0.3, 0.55, 0.42), 0.5, 0.5, 10, OAK_DARK)
			2: # sacks and crates
				l.box(Vector3(cx, 0.45, 0), Vector3(w * 0.8, 0.9, 0.9), OAK.lightened(0.1))
				l.ovoid(Vector3(cx + 0.3, 1.1, 0.1), Vector3(0.45, 0.25, 0.35), CANVAS.darkened(0.2), CANVAS.darkened(0.35), 3, 6)
		x += w
	b.add(l)
	b.solid(Vector3(0, 0.6, 0), Vector3(length, 1.2, 0.8))


## A field gun of the Armada behind the line: a bronze barrel on a wheeled carriage, a brass gauge.
static func field_gun(b: MapBuilder) -> void:
	var l := b.mesh()
	l.box(Vector3(0, 0.55, -0.3), Vector3(0.7, 0.3, 2.0), OAK_DARK, Vector3(-8, 0, 0))
	l.prism(Vector3(-0.7, 0.62, 0.2), Vector3(0.7, 0.62, 0.2), 0.07, 0.07, 6, IRON) # the axle its trail lies on
	for sx: float in [-0.55, 0.55]:
		l.prism(Vector3(sx, 0.62, 0.2), Vector3(sx * 1.3, 0.62, 0.2), 0.62, 0.62, 12, OAK)
		l.prism(Vector3(sx * 1.31, 0.62, 0.2), Vector3(sx * 1.35, 0.62, 0.2), 0.14, 0.14, 6, IRON)
	l.prism(Vector3(0, 0.95, -0.6), Vector3(0, 1.15, 1.4), 0.26, 0.18, 10, BRONZE)
	l.prism(Vector3(0, 1.15, 1.4), Vector3(0, 1.17, 1.5), 0.22, 0.22, 10, BRONZE.darkened(0.2))
	l.prism(Vector3(0.18, 1.02, -0.2), Vector3(0.38, 1.02, -0.2), 0.12, 0.12, 8, BRASS)
	b.add(l)
	b.solid(Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 2.2))


## A gas lamp on an iron post with brass fittings: the streets of the Old Town, and the camp.
static func gas_lamp(b: MapBuilder) -> void:
	var l := b.cell()
	l.prism(Vector3(0, 0, 0), Vector3(0, 0.4, 0), 0.18, 0.14, 6, IRON)
	l.prism(Vector3(0, 0.4, 0), Vector3(0, 3.0, 0), 0.06, 0.05, 6, IRON)
	l.prism(Vector3(0, 1.4, 0), Vector3(0, 1.6, 0), 0.09, 0.09, 6, BRASS)
	l.prism(Vector3(0, 3.0, 0), Vector3(0, 3.1, 0), 0.22, 0.22, 6, BRASS_DARK)
	l.prism(Vector3(0, 3.55, 0), Vector3(0, 3.8, 0), 0.24, 0.02, 6, IRON)
	var glow := LowPoly.new()
	glow.base = b.xf
	glow.prism(Vector3(0, 3.1, 0), Vector3(0, 3.55, 0), 0.18, 0.2, 6, LAMP)
	b.shine(glow)
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, 3.3, 0), Color(1.0, 0.78, 0.45), 1.8, 90.0)


## The Old Town's fountain: a stone basin, and in it a clockwork of brass bells struck by the water's
## wheel, the island's oldest toy.
static func bell_fountain(b: MapBuilder) -> void:
	var l := b.mesh()
	l.prism(Vector3(0, 0, 0), Vector3(0, 0.7, 0), 2.6, 2.6, 12, STONE)
	l.prism(Vector3(0, 0.55, 0), Vector3(0, 0.72, 0), 2.3, 2.3, 12, Color(0.2, 0.34, 0.38))
	l.prism(Vector3(0, 0.7, 0), Vector3(0, 2.6, 0), 0.4, 0.3, 8, STONE_DARK)
	l.prism(Vector3(0, 2.6, 0), Vector3(0, 2.8, 0), 1.1, 1.1, 10, STONE)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		bell(l, Vector3(cos(a) * 0.9, 3.9, sin(a) * 0.9), 0.38, BRASS)
		l.prism(Vector3(cos(a) * 0.9, 3.95, sin(a) * 0.9), Vector3(0, 4.4, 0), 0.03, 0.03, 4, IRON)
	l.prism(Vector3(0, 2.8, 0), Vector3(0, 4.5, 0), 0.08, 0.08, 6, BRASS_DARK)
	gear(l, Vector3(0, 3.5, 0.15), 0.45, COPPER)
	b.add(l)
	b.solid(Vector3(0, 0.4, 0), Vector3(4.6, 0.8, 4.6))
	b.solid(Vector3(0, 1.5, 0), Vector3(0.8, 3.0, 0.8))


# --- The Foundry ---------------------------------------------------------------------------------------

## The foundry's casting hall: brick piers and an open front (+Z), iron trusses under a roof of copper
## sheets, `size` long (X) and `wide` deep. The light of the pour comes from inside.
static func foundry_hall(b: MapBuilder, size: float, wide: float) -> void:
	var l := b.mesh()
	var hx := size * 0.5
	var hz := wide * 0.5
	var high := 8.0
	l.box(Vector3(0, 0.1, 0), Vector3(size, 0.2, wide), Color(0.2, 0.17, 0.15))
	var piers := int(size / 5.0)
	for k in piers + 1:
		var x := -hx + k * size / piers
		for z: float in [-hz, hz]:
			l.box(Vector3(x, high * 0.5, z), Vector3(0.9, high, 0.9), BRICK if (k + int(z > 0)) % 2 == 0 else BRICK_DARK)
			if z > 0:
				continue
		l.prism(Vector3(x, high, -hz), Vector3(x, high + 3.0, 0), 0.1, 0.1, 4, IRON)
		l.prism(Vector3(x, high + 3.0, 0), Vector3(x, high, hz), 0.1, 0.1, 4, IRON)
		l.prism(Vector3(x, high, -hz), Vector3(x, high, hz), 0.08, 0.08, 4, IRON)
	# The back wall, brick, with round windows.
	l.box(Vector3(0, high * 0.5, -hz), Vector3(size, high, 0.5), BRICK)
	for k in piers:
		var x := -hx + (k + 0.5) * size / piers
		l.prism(Vector3(x, high * 0.6, -hz + 0.2), Vector3(x, high * 0.6, -hz + 0.3), 0.8, 0.8, 10, WINDOW_DARK)
	# The roof, in copper sheets, a vent along its ridge.
	for sz: float in [-1.0, 1.0]:
		var a := Vector3(-hx - 0.5, high, sz * (hz + 0.6))
		var e := Vector3(hx + 0.5, high, sz * (hz + 0.6))
		var c := Vector3(hx + 0.5, high + 3.0, 0)
		var d := Vector3(-hx - 0.5, high + 3.0, 0)
		l.gable(a, e, c, COPPER.darkened(0.15) if sz < 0 else VERDIGRIS.darkened(0.2))
		l.gable(a, c, d, COPPER.darkened(0.15) if sz < 0 else VERDIGRIS.darkened(0.2))
	l.box(Vector3(0, high + 3.4, 0), Vector3(size * 0.8, 0.6, 1.2), IRON)
	b.add(l)
	b.solid(Vector3(0, high * 0.5, -hz), Vector3(size, high, 0.6))
	for k in piers + 1:
		var x := -hx + k * size / piers
		b.solid(Vector3(x, high * 0.5, hz), Vector3(0.9, high, 0.9))
	b.collider(Vector3(0, high + 1.6, 0), Vector3(size, 0.4, wide))
	if not b.is_preview:
		for k in piers:
			b.w.add_glow(b.xf * Vector3(-hx + (k + 0.5) * size / piers, 3.0, 0), Color(1.0, 0.5, 0.2), 4.0, 160.0)


## A foundry chimney of brick, `high` tall, banded in iron, its mouth glowing and sparks over it.
static func chimney(b: MapBuilder, high: float) -> void:
	var l := b.mesh()
	l.box(Vector3(0, 1.0, 0), Vector3(3.4, 2.0, 3.4), BRICK_DARK)
	l.prism(Vector3(0, 2.0, 0), Vector3(0, high, 0), 1.3, 0.85, 10, BRICK)
	var y := 4.0
	while y < high - 0.5:
		var r := lerpf(1.3, 0.85, (y - 2.0) / (high - 2.0)) + 0.06
		l.prism(Vector3(0, y, 0), Vector3(0, y + 0.25, 0), r, r, 10, IRON)
		y += 3.5
	l.prism(Vector3(0, high, 0), Vector3(0, high + 0.6, 0), 1.05, 1.0, 10, SOOT)
	var mouth := LowPoly.new()
	mouth.base = b.xf
	mouth.prism(Vector3(0, high + 0.55, 0), Vector3(0, high + 0.62, 0), 0.75, 0.75, 10, HOT)
	b.shine(mouth)
	b.add(l)
	b.solid(Vector3(0, high * 0.5, 0), Vector3(2.2, high, 2.2))
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, high + 1.5, 0), Color(1.0, 0.45, 0.15), 5.0, 260.0)
		b.w.campana_chimneys.append(b.xf * Vector3(0, high + 0.8, 0))


## A furnace: a brick dome with a glowing mouth, a copper flue and a brass pressure gauge.
static func furnace(b: MapBuilder) -> void:
	var l := b.mesh()
	l.prism(Vector3(0, 0, 0), Vector3(0, 1.4, 0), 2.0, 1.9, 10, BRICK_DARK)
	l.ovoid(Vector3(0, 1.4, 0), Vector3(1.9, 1.5, 1.9), BRICK, BRICK_DARK, 4, 10)
	l.box(Vector3(0, 0.9, 1.75), Vector3(1.2, 1.2, 0.6), SOOT)
	pipe(l, Vector3(0, 2.6, 0), Vector3(0, 6.5, -0.8), 0.3)
	l.prism(Vector3(0.9, 1.6, 1.4), Vector3(1.0, 1.6, 1.5), 0.25, 0.25, 10, BRASS)
	var hot := LowPoly.new()
	hot.base = b.xf
	hot.box(Vector3(0, 0.9, 2.06), Vector3(0.9, 0.9, 0.04), HOT)
	b.shine(hot)
	b.add(l)
	b.solid(Vector3(0, 1.4, 0), Vector3(3.6, 2.8, 3.6))
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, 1.0, 2.4), Color(1.0, 0.5, 0.15), 2.6, 120.0)


## The casting pit: a sunken square of iron-edged stone, the half-cast great bell in its mould at the
## middle (`size` tall), channels of molten bronze glowing towards it from the furnaces.
static func casting_pit(b: MapBuilder, size: float) -> void:
	var l := b.mesh()
	var half := size * 1.3
	l.box(Vector3(0, -0.05, 0), Vector3(half * 2.0, 0.1, half * 2.0), SOOT)
	for side in 4:
		var c0 := Basis(Vector3.UP, side * PI * 0.5)
		l.turned_box(c0 * Vector3(0, 0.25, half), Vector3(half * 2.0 + 0.4, 0.5, 0.4), IRON, c0)
	# The mould: a clay cope, cracked open at one side to show the bronze bell inside.
	l.prism(Vector3(0, 0, 0), Vector3(0, size * 0.25, 0), size * 0.75, size * 0.72, 12, Color(0.5, 0.36, 0.26))
	bell(l, Vector3(0, size * 1.1, 0), size, BRONZE.lightened(0.15))
	l.prism(Vector3(0, size * 1.1, 0), Vector3(0, size * 1.5, 0), 0.15, 0.15, 6, IRON)
	# A gantry over it, its chain down to the bell's crown.
	for sx: float in [-1.0, 1.0]:
		l.box(Vector3(sx * half, size * 1.0 + 1.0, 0), Vector3(0.4, size * 2.0 + 2.0, 0.4), IRON)
	l.box(Vector3(0, size * 2.0 + 2.0, 0), Vector3(half * 2.0 + 0.6, 0.45, 0.45), IRON)
	l.prism(Vector3(0, size * 2.0 + 1.8, 0), Vector3(0, size * 1.5, 0), 0.06, 0.06, 4, IRON_LIGHT)
	var hot := LowPoly.new()
	hot.base = b.xf
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		hot.box(Vector3(cos(a) * half * 0.6, 0.02, sin(a) * half * 0.6), Vector3(0.35, 0.05, half * 0.9), HOT, Vector3(0, -rad_to_deg(a) + 90.0, 0))
	b.shine(hot)
	b.add(l)
	b.solid(Vector3(0, size * 0.6, 0), Vector3(size * 1.3, size * 1.2, size * 1.3))
	for sx: float in [-1.0, 1.0]:
		b.solid(Vector3(sx * half, size + 1.0, 0), Vector3(0.4, size * 2.0 + 2.0, 0.4))
	if not b.is_preview:
		b.w.add_glow(b.xf * Vector3(0, 0.6, 0), Color(1.0, 0.55, 0.2), 6.0, 200.0)


## Steam pipes on iron trestles across the foundry yard, `size` long along X, a valve wheel and a
## vent at the end.
static func steam_pipes(b: MapBuilder, size: float) -> void:
	var l := b.mesh()
	for z: float in [-0.3, 0.3]:
		pipe(l, Vector3(-size * 0.5, 2.6, z), Vector3(size * 0.5, 2.6, z), 0.2)
	var k := -size * 0.5
	var back := b.xf.affine_inverse()
	while k <= size * 0.5:
		# Each trestle stands on the ground under it, however the yard slopes.
		var foot := (back * b.on_ground(Vector3(k, 0, 0))).y
		l.box(Vector3(k, (2.5 + foot) * 0.5, 0), Vector3(0.18, 2.5 - foot, 0.18), IRON)
		l.box(Vector3(k, 2.4, 0), Vector3(0.2, 0.15, 1.2), IRON)
		k += 4.0
	l.prism(Vector3(size * 0.5, 2.6, 0), Vector3(size * 0.5, 4.2, 0), 0.3, 0.2, 8, COPPER)
	l.prism(Vector3(size * 0.5 - 0.6, 2.6, 0.5), Vector3(size * 0.5 - 0.6, 2.6, 0.6), 0.35, 0.35, 8, BRASS)
	b.add(l)
	b.solid(Vector3(0, 2.6, 0), Vector3(size, 0.6, 1.0))


# --- The Bell Ridge --------------------------------------------------------------------------------------

## A windmill of the ridge, its sails hung with wind-bells.
static func wind_bells(b: MapBuilder) -> void:
	b.windmill()
	var l := b.mesh()
	# Four iron brackets out from under the cap, a bell swinging from each in the wind.
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var out := Vector3(cos(a), 0, sin(a))
		l.prism(out * 2.2 + Vector3(0, 8.3, 0), out * 3.2 + Vector3(0, 8.3, 0), 0.05, 0.05, 4, IRON)
		bell(l, out * 3.2 + Vector3(0, 8.2, 0), 0.4, BRASS)
	b.add(l)


# --- The tribes ---------------------------------------------------------------------------------------

## A tribe's ship run aground and burning in the shallows, `size` long, its sail in the tribe's colour:
## "vael" Port Vael's drowned galleon, "fonta" Fontanova's cult barge, "thalys" a merchant cog of
## Thalys, "selva" Selvaria's longboat.
static func war_ship(b: MapBuilder, size: float, tribe: String) -> void:
	var t := b.terrain
	var sail: Color = TRIBE_SAIL.get(tribe, CANVAS)
	var hull := OAK_DARK if tribe != "vael" else Color(0.2, 0.24, 0.22)
	var half := size * 0.5
	var beam := size * 0.15
	# Run up the beach (Mario, 21 Dec: "refine the placement of the ships"): its keel rests on the sand
	# under its bow and stern, or floats in the shallows where the sand is deeper than the water, so
	# it is pitched up the beach and lies over on its side, never sunk under the sea nor hanging over
	# it. (It once stood level at the height of its middle: half drowned, or with its bow in the air.)
	var bow_w := b.xf * Vector3(0, 0, half * 0.85)
	var stern_w := b.xf * Vector3(0, 0, -half * 0.85)
	var keel_bow := maxf(t.ground_height(bow_w.x, bow_w.z), Terrain.ISLE_SEA_Y - 0.9)
	var keel_stern := maxf(t.ground_height(stern_w.x, stern_w.z), Terrain.ISLE_SEA_Y - 0.9)
	var base_y := b.xf.origin.y
	var pitch := atan2(keel_bow - keel_stern, half * 1.7)
	var lift := (keel_bow + keel_stern) * 0.5 - base_y - 0.15
	var set := Basis(Vector3(1, 0, 0), -pitch) * Basis(Vector3(0, 0, 1), 0.16) # pitched up the beach, listing
	var l := b.mesh()
	var shape := func(local: Vector3) -> Vector3:
		return set * local + Vector3(0, lift, 0)
	# The hull: a lofted shell of planking, narrow at the keel, flaring to the gunwales, its ends rising.
	const SECTIONS := 10
	var rows := []
	for k in SECTIONS + 1:
		var f := float(k) / SECTIONS
		var e := absf(f * 2.0 - 1.0)
		var z := lerpf(-half, half, f)
		var w := beam * (1.0 - pow(e, 2.0) * 0.85) + 0.05
		var top := 1.5 + 1.1 * pow(e, 2.4)
		var keel := 0.0 + 0.25 * pow(e, 3.0)
		rows.append([Vector3(-w, top, z), Vector3(-w * 0.55, top * 0.45 + keel * 0.5, z), Vector3(0, keel, z), Vector3(w * 0.55, top * 0.45 + keel * 0.5, z), Vector3(w, top, z)])
	for k in SECTIONS:
		var r0: Array = rows[k]
		var r1: Array = rows[k + 1]
		for m in 4:
			var col := hull.lightened(0.05 * ((k + m) % 2)) if m in [0, 3] else hull.darkened(0.12)
			CampanaCity._quad(l, shape.call(r0[m]), shape.call(r1[m]), shape.call(r1[m + 1]), shape.call(r0[m + 1]), col)
		# The gunwale rail along either side.
		for side in [0, 4]:
			var a: Vector3 = shape.call(r0[side] + Vector3(0, 0.08, 0))
			var c: Vector3 = shape.call(r1[side] + Vector3(0, 0.08, 0))
			l.prism(a, c, 0.09, 0.09, 4, OAK)
		# The deck, a little below the rail, between the middle sections.
		if k > 0 and k < SECTIONS - 1:
			var d0: float = (r0[4] as Vector3).y - 0.35
			var d1: float = (r1[4] as Vector3).y - 0.35
			CampanaCity._quad(l, shape.call(Vector3(-(r0[4] as Vector3).x * 0.92, d0, (r0[4] as Vector3).z)), shape.call(Vector3((r0[4] as Vector3).x * 0.92, d0, (r0[4] as Vector3).z)),
				shape.call(Vector3((r1[4] as Vector3).x * 0.92, d1, (r1[4] as Vector3).z)), shape.call(Vector3(-(r1[4] as Vector3).x * 0.92, d1, (r1[4] as Vector3).z)), OAK.darkened(0.08 * (k % 2)))
	# The stem and stern posts, the stem carrying the tribe's figure.
	l.prism(shape.call(Vector3(0, 0.3, half - 0.2)), shape.call(Vector3(0, 3.3, half + 0.6)), 0.16, 0.1, 6, hull)
	l.prism(shape.call(Vector3(0, 0.3, -half + 0.2)), shape.call(Vector3(0, 3.0, -half - 0.4)), 0.16, 0.1, 6, hull)
	l.ovoid(shape.call(Vector3(0, 3.4, half + 0.65)), Vector3(0.32, 0.42, 0.32), TRIBE_GLOW.get(tribe, LAMP).darkened(0.35), hull, 3, 6)
	# Oars along the sides, some shipped, some trailing in the sand.
	var oars := maxi(3, int(size / 4.0))
	for k in oars:
		var z := lerpf(-half * 0.55, half * 0.5, (k + 0.5) / oars)
		for sx: float in [-1.0, 1.0]:
			var w := beam * (1.0 - pow(absf(z / half), 2.0) * 0.85)
			var at := Vector3(sx * w, 1.35, z)
			l.prism(shape.call(at), shape.call(at + Vector3(sx * 2.6, -1.3 - 0.3 * (k % 2), 0.4)), 0.05, 0.05, 4, OAK)
	# Shields along the rail.
	for k in oars:
		var z := lerpf(-half * 0.5, half * 0.45, (k + 0.5) / oars)
		for sx: float in [-1.0, 1.0]:
			var w := beam * (1.0 - pow(absf(z / half), 2.0) * 0.85)
			l.prism(shape.call(Vector3(sx * (w + 0.02), 1.45, z)), shape.call(Vector3(sx * (w + 0.1), 1.45, z)), 0.38, 0.38, 8, sail.darkened(0.25) if k % 2 == 0 else hull.lightened(0.15))
	# The mast and yard, and the sail, torn and burning at its foot.
	var mast_foot: Vector3 = shape.call(Vector3(0, 1.2, -size * 0.05))
	var mast_top: Vector3 = shape.call(Vector3(0, size * 0.62, -size * 0.05))
	l.prism(mast_foot, mast_top, 0.18, 0.12, 6, OAK_DARK)
	var yard := mast_top.lerp(mast_foot, 0.2)
	var across: Vector3 = set * Vector3(beam * 1.7, 0, 0)
	l.prism(yard - across, yard + across, 0.08, 0.08, 4, OAK_DARK)
	var s1 := mast_top.lerp(mast_foot, 0.82)
	var billow: Vector3 = set * Vector3(0, 0, 0.7)
	l.gable(yard - across * 0.95, yard + across * 0.95, s1 + across * 0.6 + billow, sail)
	l.gable(yard - across * 0.95, s1 + across * 0.6 + billow, s1 - across * 0.35 + billow * 0.5, sail.darkened(0.15))
	b.add(l)
	b.solid(Vector3(0, lift + 0.9, 0), Vector3(beam * 2.0, 1.8, size * 0.85))
	if not b.is_preview:
		b.flame(b.xf * shape.call(Vector3(0, 1.9, -half * 0.45)), 1.6)
		b.flame(b.xf * shape.call(Vector3(beam * 0.4, 1.8, half * 0.3)), 1.2)
		b.w.add_glow(b.xf * shape.call(Vector3(0, 3.0, 0)), Color(1.0, 0.5, 0.2), 5.0, 260.0)
		b.w.add_glow(b.xf * shape.call(Vector3(0, 3.4, half + 0.65)), TRIBE_GLOW.get(tribe, LAMP), 2.0, 160.0)


## A tribe's war camp under its god's standard: a tall pole hung with the tribe's colours and its god's
## sign, a ring of stakes and a fire.
static func war_camp(b: MapBuilder, tribe: String) -> void:
	var l := b.mesh()
	var sail: Color = TRIBE_SAIL.get(tribe, CANVAS)
	l.prism(Vector3(0, 0, 0), Vector3(0, 7.0, 0), 0.14, 0.1, 6, OAK_DARK)
	l.box(Vector3(0, 6.4, 0), Vector3(2.4, 0.12, 0.12), OAK_DARK)
	l.gable(Vector3(-1.1, 6.35, 0), Vector3(1.1, 6.35, 0), Vector3(0, 3.6, 0.05), sail)
	match tribe:
		"vael":
			l.ovoid(Vector3(0, 7.4, 0), Vector3(0.5, 0.35, 0.5), Color(0.62, 0.58, 0.5), Color(0.4, 0.38, 0.32), 3, 8)
			l.prism(Vector3(0, 7.7, 0), Vector3(0, 8.3, 0), 0.08, 0.0, 4, Color(0.62, 0.58, 0.5))
		"fonta":
			l.prism(Vector3(0, 7.0, 0), Vector3(0, 8.0, 0), 0.5, 0.0, 6, BRASS)
		"thalys":
			l.prism(Vector3(-0.3, 7.0, 0), Vector3(0.5, 8.0, 0.0), 0.3, 0.05, 8, BRASS)
		"selva":
			for sx: float in [-1.0, 1.0]:
				l.prism(Vector3(0, 7.0, 0), Vector3(sx * 0.8, 8.0, 0), 0.06, 0.03, 4, Color(0.85, 0.8, 0.7))
				l.prism(Vector3(sx * 0.5, 7.6, 0), Vector3(sx * 0.9, 7.6, 0.2), 0.04, 0.02, 4, Color(0.85, 0.8, 0.7))
	for k in 7:
		var a := TAU * k / 7.0
		l.prism(Vector3(cos(a) * 3.0, 0, sin(a) * 3.0), Vector3(cos(a) * 3.3, 1.6, sin(a) * 3.3), 0.1, 0.02, 4, OAK_DARK)
	b.add(l)
	b.solid(Vector3(0, 3.5, 0), Vector3(0.3, 7.0, 0.3))
	if not b.is_preview:
		b.flame(b.xf * Vector3(2.0, 0.3, 1.0), 0.9)
		b.w.add_glow(b.xf * Vector3(2.0, 1.2, 1.0), Color(1.0, 0.55, 0.25), 2.4, 160.0)
		b.w.add_glow(b.xf * Vector3(0, 7.4, 0), TRIBE_GLOW.get(tribe, LAMP), 1.6, 200.0)


# --- The Hermitage ----------------------------------------------------------------------------------------

## The hermitage chapel on the south cliffs: a small whitewashed chapel with a terracotta roof and a
## round apse, a bench by its door.
static func chapel(b: MapBuilder) -> void:
	var l := b.mesh()
	l.box(Vector3(0, 2.0, 0), Vector3(5.0, 4.0, 7.0), WHITEWASH)
	l.prism(Vector3(0, 0, -3.5), Vector3(0, 3.6, -3.5), 2.4, 2.4, 10, WHITEWASH_SHADE)
	l.stuff = Grain.SHINGLES
	l.gable(Vector3(-2.8, 4.0, 3.6), Vector3(-2.8, 4.0, -3.6), Vector3(0, 6.0, -3.6), TERRACOTTA)
	l.gable(Vector3(-2.8, 4.0, 3.6), Vector3(0, 6.0, -3.6), Vector3(0, 6.0, 3.6), TERRACOTTA)
	l.gable(Vector3(2.8, 4.0, 3.6), Vector3(2.8, 4.0, -3.6), Vector3(0, 6.0, -3.6), TERRA_DARK)
	l.gable(Vector3(2.8, 4.0, 3.6), Vector3(0, 6.0, -3.6), Vector3(0, 6.0, 3.6), TERRA_DARK)
	l.stuff = Grain.PLAIN
	l.gable(Vector3(-2.5, 4.0, 3.5), Vector3(2.5, 4.0, 3.5), Vector3(0, 6.0, 3.5), WHITEWASH_SHADE)
	l.box(Vector3(0, 1.2, 3.52), Vector3(1.1, 2.2, 0.06), DOOR)
	l.box(Vector3(0, 4.7, 3.54), Vector3(0.5, 0.5, 0.04), Color(0.95, 0.7, 0.4))
	l.box(Vector3(2.0, 0.4, 4.5), Vector3(1.6, 0.15, 0.5), OAK)
	b.add(l)
	b.solid(Vector3(0, 2.0, 0), Vector3(5.0, 4.0, 7.0))
	if not b.is_preview:
		b.w.add_round_solid(b.xf * Vector3(0, 1.8, -3.5), 2.4, 3.6) # its apse

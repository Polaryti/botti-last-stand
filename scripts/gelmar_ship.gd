class_name GelmarShip
extends Node3D
## A longship of the third army (docs/GELMAR.md), hauled over the ice on runners from where the fleet lies to
## the wall between two gates (GelmarLand.berth). There it throws two ropes over the wall and its crew comes up
## them. Whoever stands by a rope's top cuts it. A boat does not drown: over a broken field it waits for the ice.
## The host moves it (GelmarSiege); every phone draws it by its berth, how far it has come and which ropes hold.

const HAUL := 17.0 # seconds from the fleet to the wall
const FROM := 112.0
const LONG := 11.0
const SINKS := 3.6 # seconds a whole one of `sinking` takes; and in its parts:
const SLIDE := 0.42 # with its ropes cut it slides back down the shore, out on the ice
const ADRIFT := 0.66 # to so far along its way, where the ice gives under it
const GONE := 1.5
const SAIL := [Color(0.52, 0.16, 0.14), Color(0.7, 0.64, 0.5)]

var world: World
var berth := 0
var come := 0.0 # 0 with the fleet, 1 at the wall
var ropes := 0 # one bit for each that holds
var sinking := 0.0
var crew := 0
var next := 0.0
var _place: Dictionary
var _hull: Node3D
var _lines: Array[MeshInstance3D] = []
var _hole: MeshInstance3D


func _init(w: World, n: int) -> void:
	world = w
	berth = n
	_place = GelmarLand.berth(n)
	name = "Longship%d" % n


static func mesh() -> ArrayMesh:
	return MesenllaModels._mesh("longship", func(l: LowPoly) -> void:
		var plank := MapGelmar.OAK
		# The hull: three strakes a side swept up to stem and stern.
		var ribs := 11
		for s: float in [-1.0, 1.0]:
			for strake in 4:
				for k in ribs - 1:
					var pts: Array[Vector3] = []
					for e: Array in [[k, strake], [k + 1, strake], [k + 1, strake + 1], [k, strake + 1]]:
						var q := float(e[0]) / (ribs - 1) * 2.0 - 1.0
						var up := float(e[1]) / 4.0
						var wide := (1.0 - pow(absf(q), 2.6)) * (0.35 + 1.15 * sqrt(up)) + 0.05
						pts.append(Vector3(s * wide, 0.25 + up * 1.15 + pow(absf(q), 3.0) * 1.5, q * LONG * 0.5))
					var c := plank.darkened(0.06 * ((strake + k) % 3) + 0.05 * strake)
					l.gable(pts[0], pts[1], pts[2], c)
					l.gable(pts[0], pts[2], pts[3], c)
			for k in 7: # shields along the rail
				var z := -2.7 + k * 0.9
				var o := Vector3(s * 1.52, 1.45, z)
				l.prism(o, o + Vector3(s * 0.07, 0, 0), 0.42, 0.4, 12, [Color(0.5, 0.14, 0.13), Color(0.72, 0.64, 0.46), Color(0.2, 0.3, 0.42)][k % 3])
				l.prism(o + Vector3(s * 0.07, 0, 0), o + Vector3(s * 0.15, 0, 0), 0.12, 0.06, 7, GelmarGear.STEEL)
			# The runners it is hauled on.
			MapAstra.rib(l, MapAstra.bend(Vector3(s * 0.8, 0.12, -4.0), Vector3(s * 0.8, 0.0, 1.6), Vector3(s * 0.7, 1.0, 4.8), 6), 0.11, 0.09, MapGelmar.IRON, Color(0, 0, 0, 0), 5)
			for z: float in [-3.0, -1.0, 1.0, 3.0]:
				l.prism(Vector3(s * 0.8, 0.12, z), Vector3(s * 0.7, 0.55, z), 0.07, 0.07, 5, MapGelmar.OAK_DARK)
		l.box(Vector3(0, 0.62, 0), Vector3(2.3, 0.08, 7.4), plank.darkened(0.2))
		# The dragon at the stem, its tail at the stern.
		MapAstra.rib(l, MapAstra.bend(Vector3(0, 2.3, 4.9), Vector3(0, 4.6, 6.2), Vector3(0, 4.7, 5.5), 7), 0.24, 0.17, plank.darkened(0.1), MapGelmar.BRASS, 6)
		l.prism(Vector3(0, 4.72, 5.35), Vector3(0, 4.45, 6.5), 0.26, 0.13, 6, plank)
		l.prism(Vector3(0, 4.4, 5.6), Vector3(0, 4.2, 6.35), 0.14, 0.07, 6, plank.darkened(0.2))
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.19, 4.78, 5.8), Vector3(0.05, 0.06, 0.06), GelmarGear.COLD, GelmarGear.COLD, 3, 5)
			l.prism(Vector3(s * 0.12, 4.9, 5.4), Vector3(s * 0.2, 5.25, 4.9), 0.07, 0.0, 5, MapGelmar.BRASS)
			for k in 3:
				l.prism(Vector3(s * 0.09, 4.4, 6.0 + k * 0.15), Vector3(s * 0.09, 4.27, 6.03 + k * 0.15), 0.025, 0.0, 4, GelmarGear.BONE)
		MapAstra.rib(l, MapAstra.bend(Vector3(0, 2.3, -4.9), Vector3(0, 4.3, -5.9), Vector3(0, 3.9, -5.0), 7), 0.22, 0.05, plank.darkened(0.1), MapGelmar.BRASS, 6)
		# Mast, yard and a striped sail full of an old wind, icicles along its foot.
		l.prism(Vector3(0, 0.6, 0.2), Vector3(0, 7.2, 0.2), 0.16, 0.1, 7, MapGelmar.OAK_DARK)
		l.prism(Vector3(-3.0, 6.7, 0.35), Vector3(3.0, 6.7, 0.35), 0.09, 0.09, 6, MapGelmar.OAK_DARK)
		for k in 8:
			var x0 := -2.8 + k * 0.7
			var x1 := x0 + 0.7
			for row in 4:
				var y0 := 6.65 - row * 0.95
				var y1 := y0 - 0.95
				var b0 := sin(row / 4.0 * PI) * 0.9 + 0.35
				var b1 := sin((row + 1) / 4.0 * PI) * 0.9 + 0.35
				var col: Color = (SAIL[k % 2] as Color).darkened(0.07 * (row % 2))
				l.gable(Vector3(x0, y0, b0), Vector3(x1, y0, b0), Vector3(x1, y1, b1), col)
				l.gable(Vector3(x0, y0, b0), Vector3(x1, y1, b1), Vector3(x0, y1, b1), col)
			l.prism(Vector3(x0 + 0.3, 2.86, 0.36), Vector3(x0 + 0.3, 2.45 - 0.2 * (k % 2), 0.36), 0.05, 0.0, 4, GelmarGear.RIME)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(0, 7.1, 0.2), Vector3(0, 2.6, s * 4.8), 0.02, 0.02, 3, GelmarGear.LEATHER))


static func rope_mesh(long: float) -> ArrayMesh:
	var l := LowPoly.new()
	var steps := int(long / 0.55)
	for k in steps:
		var a := float(k) / steps
		var e := float(k + 1) / steps
		l.prism(Vector3(sin(a * 9.0) * 0.04, 0, -a * long), Vector3(sin(e * 9.0) * 0.04, 0, -e * long), 0.05, 0.05, 5, Color(0.62, 0.52, 0.36))
		if k % 2 == 0:
			l.ovoid(Vector3(sin(a * 9.0) * 0.04, 0, -a * long), Vector3(0.09, 0.09, 0.09), Color(0.5, 0.41, 0.28), Color(0.36, 0.29, 0.2), 3, 5)
	return l.commit()


func _ready() -> void:
	_hull = Node3D.new()
	add_child(_hull)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull.add_child(mi)
	for n in 2:
		var line := MeshInstance3D.new()
		var r := rope(n)
		var long := (r["foot"] as Vector3).distance_to(r["top"])
		line.mesh = rope_mesh(long)
		line.transform = Transform3D(Basis.looking_at(((r["top"] as Vector3) - (r["foot"] as Vector3)).normalized(), Vector3.UP), r["foot"])
		line.visible = false
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		_lines.append(line)
		# The grapnel over the merlons.
		var hook := LowPoly.new()
		for k in 3:
			var a := TAU * k / 3.0
			hook.prism(Vector3.ZERO, Vector3(cos(a) * 0.18, sin(a) * 0.18, 0.05), 0.03, 0.025, 4, GelmarGear.IRON)
			hook.prism(Vector3(cos(a) * 0.18, sin(a) * 0.18, 0.05), Vector3(cos(a) * 0.2, sin(a) * 0.2, 0.2), 0.025, 0.0, 4, GelmarGear.STEEL)
		var claw := MeshInstance3D.new()
		claw.mesh = hook.commit()
		claw.position = Vector3(0, 0, -long)
		line.add_child(claw)
	_stand()


## A rope: its foot on the rock by the ship, its top on the wall's walk, and where one comes down inside.
func rope(n: int) -> Dictionary:
	var wall: Vector3 = _place["wall"]
	var out: Vector3 = _place["out"]
	var along: Vector3 = _place["along"]
	var x := along * (1.6 if n == 0 else -1.6)
	var foot := wall + out * 4.2 + x
	foot.y = world.ground_at(foot)
	var land := wall - out * 3.4 + x
	land.y = GelmarLand.FLOOR
	return {"foot": foot, "top": wall + x + out * 0.75 + Vector3.UP * (Fort.WALL_H + 0.5), "in": land, "ship": self, "n": n}


func at_wall() -> bool:
	return come >= 1.0 and sinking <= 0.0


## Its place and heading `k` of the way: down its own field, clear of the ridge, then in to the wall between the
## gate and the star's point.
func _on_way(k: float) -> Array[Vector3]:
	var wall: Vector3 = _place["wall"]
	var stop := wall + (_place["out"] as Vector3) * (4.8 + LONG * 0.5)
	var side := 1.0 if berth % 2 == 0 else -1.0
	var gate: float = GelmarLand.GATES[_place["gate"]]
	var mid := GelmarLand.at(gate + side * 0.6, 74.0)
	var e := k * k * (3.0 - 2.0 * k)
	var a := GelmarLand.at(gate + side * 0.62, FROM).lerp(mid, e)
	var b := mid.lerp(stop, e)
	return [a.lerp(b, e), Vector3(b.x - a.x, 0, b.z - a.z).normalized()]


## The hull upon its runners there: on the ice, up the shore and on the rock, leaning as they lean. (World.ground_at:
## the land's drawn height is the sea's floor where a field can open, and the ship went along under the ice.)
func _stand() -> void:
	var on := _on_way(come if sinking <= 0.0 else lerpf(come, minf(come, ADRIFT), smoothstep(0.0, SLIDE, sinking)))
	var p := on[0]
	var way := on[1]
	var fore := world.ground_at(p + way * LONG * 0.36)
	var aft := world.ground_at(p - way * LONG * 0.36)
	p.y = maxf((fore + aft) * 0.5, world.ground_at(p)) + 0.02
	var up := Vector3.UP
	var ahead := (way + up * ((fore - aft) / (LONG * 0.72))).normalized()
	_hull.transform = Transform3D(Basis.looking_at(-ahead, up), p)
	if come > 0.0 and come < 1.0:
		_hull.rotation.z = sin(world.now * 2.3 + berth) * 0.035
	if sinking > SLIDE:
		# The ice goes from under it, and it goes down by the stern through the hole it made.
		var k := (sinking - SLIDE) / (GONE - SLIDE)
		var under := smoothstep(0.12, 1.0, k)
		_hull.position.y -= under * under * 10.0
		_hull.rotation.x += 0.75 * smoothstep(0.0, 0.8, k)
		_hull.rotation.z += 0.3 * smoothstep(0.1, 0.9, k)


## The hole a ship goes down by: black water, and the ice about it broken and tipped up.
static func hole_mesh() -> ArrayMesh:
	return MesenllaModels._mesh("ship_hole", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.4, 0), Vector3(0, 0.05, 0), 1.0, 1.0, 15, Color(0.015, 0.05, 0.085))
		for k in 15:
			var a := TAU * k / 15.0
			var out := Vector3(sin(a), 0, cos(a))
			var size := 0.2 + 0.09 * ((k * 7) % 4)
			l.turned_box(out * (1.02 + 0.05 * (k % 3)) + Vector3.UP * 0.05, Vector3(size * 1.6, 0.055, size), MapGelmar.ICE_PALE.darkened(0.12 * (k % 3)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.35 - 0.12 * (k % 4))))


func _process(delta: float) -> void:
	if sinking > 0.0:
		var was := sinking
		sinking += delta / SINKS
		if sinking >= GONE:
			queue_free()
			return
		_show_hole(was)
	_stand()
	for n in 2:
		var on := ropes & (1 << n) != 0 and at_wall()
		if _lines[n].visible != on:
			_lines[n].visible = on


func _show_hole(was: float) -> void:
	if sinking <= SLIDE or _place.is_empty():
		return
	if _hole == null:
		var at := _on_way(minf(come, ADRIFT))
		_hole = MeshInstance3D.new()
		_hole.mesh = hole_mesh()
		_hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hole.transform = Transform3D(Basis(Vector3.UP, atan2(at[1].x, at[1].z)), at[0] + Vector3.UP * (world.ground_at(at[0]) + 0.02 - at[0].y))
		add_child(_hole)
		world.fx_water(_hole.position, 3.2)
		world.sfx_at("ship_crash", _hole.position, -3.0)
	var k := (sinking - SLIDE) / (GONE - SLIDE)
	var wide := smoothstep(0.0, 0.16, k) * (1.0 - smoothstep(0.86, 1.0, k)) # it opens under her, and freezes over her
	_hole.scale = Vector3(maxf(0.01, 3.1 * wide), 1.0 if wide > 0.1 else 0.1, maxf(0.01, (LONG * 0.62) * wide))
	if was < 0.62 and sinking >= 0.62 or was < 0.9 and sinking >= 0.9:
		world.fx_water(_hole.position, 2.4)


func founder() -> void:
	if sinking <= 0.0:
		sinking = 0.001
		ropes = 0
		world.sfx_at("ship_crash", _hull.position, 0.0)
		world.fx_dust(_hull.position, 2.6)

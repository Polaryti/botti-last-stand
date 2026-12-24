class_name RodamonFort
## The war fort on the Chained One's back (docs/RODAMON.md): tarred stakes, horned skulls, a tower of fire, and the
## three chains that hold the beast. What is seen of it (build), what is solid of it (solids), one of the planks
## that fall across, and the bale of fodder one carries. RodamonWalk puts them there.

const TAR := Color(0.18, 0.13, 0.11)
const BOARD := Color(0.29, 0.21, 0.15)
const IRON := Color(0.21, 0.21, 0.25)
const RED := Color(0.52, 0.1, 0.07)
const BONE := Color(0.72, 0.67, 0.56)
const FIRE := Color(1.0, 0.52, 0.18)
const TOWER := Vector3(6.5, RodamonLand.FLOOR, 6.0) # from the middle of its back
const TOWER_HALF := 3.4
## What stands on its deck: x, z in the world, and how wide.
const STANDS: Array[Vector3] = [Vector3(72.5, 0, 7.4), Vector3(58.5, 10, 4.4), Vector3(73, -20, 4.4),
	Vector3(58, -23, 3.4), Vector3(57, -10.5, 3.4), Vector3(65, -11, 3.0), Vector3(62, -1, 3.0), Vector3(71, 11.5, 3.4), Vector3(77, -12.5, 3.0)]


static func outline() -> PackedVector2Array: # its stakes, open towards the fort where the planks fall
	var out := PackedVector2Array()
	for p in RodamonLand.outline():
		out.append(p * Vector2(0.93, 0.86))
	return out


static func _open(p: Vector3) -> bool: # (told from its middle)
	return p.x < 0.0 and minf(absf(p.z + RodamonLand.OTHER.z - RodamonLand.PLANKS[0]), absf(p.z + RodamonLand.OTHER.z - RodamonLand.PLANKS[1])) < 3.4


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "WarFort"
	var l := LowPoly.built()
	l.stuff = Grain.WOOD
	var g := LowPoly.new()
	var F := RodamonLand.FLOOR
	var r := RandomNumberGenerator.new()
	r.seed = 3
	# The deck: boards across the whole of its back.
	for k in 58:
		var z := -28.6 + k * 1.0
		var x := RodamonLand.OTHER_RIM.x * pow(1.0 - pow(absf(z) / RodamonLand.OTHER_RIM.y, 2.6), 1.0 / 2.6) - 1.2
		l.box(Vector3(0, F - 0.06, z), Vector3(x * 2.0, 0.16, 0.94), BOARD.lerp(TAR, r.randf() * 0.6))
	var o := outline()
	for i in o.size():
		var a := Vector3(o[i].x, F, o[i].y)
		var c := Vector3(o[(i + 1) % o.size()].x, F, o[(i + 1) % o.size()].y)
		var out := (c - a).normalized().cross(Vector3.UP)
		var n := int(a.distance_to(c) / 1.0)
		for k in n:
			var at := a.lerp(c, (k + 0.5) / n)
			if _open(at):
				continue
			var tall := r.randf_range(4.6, 6.6)
			var lean := out * r.randf_range(0.2, 0.9)
			var tone := TAR.lerp(BOARD, r.randf() * 0.5)
			l.prism(at + Vector3.DOWN * 0.4, at + Vector3.UP * tall + lean, 0.52, 0.4, 6, tone)
			l.prism(at + Vector3.UP * tall + lean, at + Vector3.UP * (tall + 1.2) + lean * 1.2, 0.4, 0.0, 6, tone.lightened(0.1))
		var mid := (a + c) * 0.5
		if not _open(mid):
			for y: float in [1.6, 4.0]:
				if not _open(a.lerp(c, 0.2)) and not _open(a.lerp(c, 0.8)):
					l.prism(a + Vector3.UP * y + out * 0.6, c + Vector3.UP * y + out * 0.6, 0.14, 0.14, 5, IRON)
			var turn := rad_to_deg(atan2(out.x, out.z))
			l.box(mid + out * 0.95 + Vector3.UP * 2.7, Vector3(2.1, 4.0, 0.12), RED, Vector3(0, turn, 0))
			_skull(l, mid + out * 1.15 + Vector3.UP * 3.4, (c - a).normalized(), out, 1.0)
		if i % 2 == 0:
			var top := a + Vector3.UP * 6.2
			l.prism(a + Vector3.UP * 3.0, top, 0.18, 0.16, 6, IRON)
			l.prism(top, top + Vector3.UP * 0.5, 0.3, 0.62, 8, IRON)
			g.ovoid(top + Vector3.UP * 0.95, Vector3(0.46, 0.8, 0.46), FIRE, Color(0.95, 0.24, 0.06), 4, 6)
	# The tower of its drovers.
	for k in 4:
		var w := TOWER_HALF - k * 0.55
		var y := F + k * 4.6
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				l.prism(TOWER * Vector3(1, 0, 1) + Vector3(x * w, y, z * w), TOWER * Vector3(1, 0, 1) + Vector3(x * (w - 0.55), y + 4.6, z * (w - 0.55)), 0.36, 0.3, 6, TAR.lightened(0.05))
			l.box(TOWER * Vector3(1, 0, 1) + Vector3(x * (w - 0.2), y + 2.4, 0), Vector3(0.12, 2.8, w * 1.3), RED.darkened(0.14 * k))
		l.box(TOWER * Vector3(1, 0, 1) + Vector3(0, y + 4.6, 0), Vector3(w * 2.0, 0.34, w * 2.0), TAR.lightened(0.1))
	var head := TOWER * Vector3(1, 0, 1) + Vector3.UP * (F + 18.4)
	g.ovoid(head + Vector3.UP * 1.2, Vector3(1.0, 1.7, 1.0), FIRE, Color(0.95, 0.24, 0.06), 5, 7)
	l.prism(head, head + Vector3.UP * 8.5, 0.24, 0.1, 6, IRON)
	for k in 5: # its banner streams towards the tail
		l.box(head + Vector3(0, 6.9 - k * 0.1, 1.0 + k * 1.4), Vector3(0.1, 2.8 - k * 0.46, 1.42), RED.darkened(0.1 * (k % 2)))
	# A tent of hides, and a cage on wheels for whatever they catch.
	var tent := Vector3(STANDS[1].x - RodamonLand.OTHER.x, F, STANDS[1].y - RodamonLand.OTHER.z)
	l.prism(tent, tent + Vector3.UP * 3.8, 2.4, 0.2, 7, Color(0.42, 0.3, 0.2))
	_skull(l, tent + Vector3(-1.9, 2.0, 0), Vector3.BACK, Vector3.LEFT, 0.7)
	var cage := Vector3(STANDS[2].x - RodamonLand.OTHER.x, F, STANDS[2].y - RodamonLand.OTHER.z)
	l.box(cage + Vector3.UP * 0.8, Vector3(3.6, 0.3, 3.6), TAR.lightened(0.08))
	l.box(cage + Vector3.UP * 3.3, Vector3(3.8, 0.3, 3.8), TAR.lightened(0.08))
	for k in 5:
		for s: float in [-1.0, 1.0]:
			l.prism(cage + Vector3(-1.6 + k * 0.8, 0.8, s * 1.7), cage + Vector3(-1.6 + k * 0.8, 3.3, s * 1.7), 0.07, 0.07, 5, IRON)
			l.prism(cage + Vector3(s * 1.7, 0.8, -1.6 + k * 0.8), cage + Vector3(s * 1.7, 3.3, -1.6 + k * 0.8), 0.07, 0.07, 5, IRON)
	for k in range(3, STANDS.size()):
		var at := Vector3(STANDS[k].x - RodamonLand.OTHER.x, F, STANDS[k].y - RodamonLand.OTHER.z)
		match k:
			3, 4: _barricade(l, at)
			5: _drum(l, at)
			6: _fuel(l, at)
			7: _hides(l, at, 0.4)
			8: _hides(l, at, 1.4)
	var mi := MeshInstance3D.new()
	mi.name = "Works"
	mi.mesh = l.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var glow := MeshInstance3D.new()
	glow.mesh = g.commit()
	glow.material_override = MesenllaBuilder.glow_material()
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glow)
	for k in 3:
		var chain := MeshInstance3D.new()
		chain.name = "Chain%d" % k
		chain.mesh = _chain(k)
		chain.position = RodamonLand.CHAINS[k] - RodamonLand.OTHER
		chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(chain)
	return root


## Alongside, and still: its timber gets the grain that the fort's has (it is read by where a thing stands, so not while it walks).
static func settle(root: Node3D) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Works" or String(mi.name).begins_with("Chain") or mi.name == "Plank":
			StaticBatch.wear(mi)


## Stakes lashed into a cross, their points towards whoever comes over the planks.
static func _barricade(l: LowPoly, at: Vector3) -> void:
	l.prism(at + Vector3(0, 0.8, -1.7), at + Vector3(0, 0.8, 1.7), 0.17, 0.17, 6, TAR.lightened(0.1))
	for k in 6:
		var z := -1.5 + k * 0.6
		var s := 1.0 if k % 2 else -1.0
		l.prism(at + Vector3(s * 0.8, 0.0, z), at + Vector3(-s * 0.75, 1.75, z), 0.12, 0.1, 5, BOARD)
		l.prism(at + Vector3(-s * 0.75, 1.75, z), at + Vector3(-s * 0.95, 2.2, z), 0.1, 0.0, 5, BONE.darkened(0.2))
	for z: float in [-1.0, 0.2, 1.3]:
		l.prism(at + Vector3(0, 0.62, z), at + Vector3(0, 0.98, z), 0.24, 0.24, 6, IRON)


## The drum that keeps its feet in time.
static func _drum(l: LowPoly, at: Vector3) -> void:
	l.prism(at, at + Vector3.UP * 0.35, 1.5, 1.4, 8, TAR)
	l.stuff = Grain.NONE
	l.prism(at + Vector3.UP * 0.35, at + Vector3.UP * 1.7, 1.15, 1.35, 12, RED)
	l.prism(at + Vector3.UP * 1.7, at + Vector3.UP * 1.78, 1.38, 1.3, 12, Color(0.72, 0.62, 0.46))
	for k in 12:
		var a := TAU * k / 12.0
		var c := TAU * (k + 0.5) / 12.0
		l.prism(at + Vector3(sin(a) * 1.4, 1.7, cos(a) * 1.4), at + Vector3(sin(c) * 1.2, 0.45, cos(c) * 1.2), 0.035, 0.035, 4, BONE)
		l.prism(at + Vector3(sin(c) * 1.2, 0.45, cos(c) * 1.2), at + Vector3(sin(a + TAU / 12.0) * 1.4, 1.7, cos(a + TAU / 12.0) * 1.4), 0.035, 0.035, 4, BONE)
	l.stuff = Grain.WOOD
	for s: float in [-1.0, 1.0]: # its beaters, left across the skin
		l.prism(at + Vector3(s * 0.1 - 0.7, 1.86, s * 0.3), at + Vector3(s * 0.1 + 0.7, 1.9, s * 0.1), 0.05, 0.05, 5, BOARD)
		l.ovoid(at + Vector3(s * 0.1 + 0.75, 1.92, s * 0.1), Vector3(0.17, 0.15, 0.15), BONE, BONE.darkened(0.3), 3, 6)


## Logs for the tower's fire, and pitch in barrels.
static func _fuel(l: LowPoly, at: Vector3) -> void:
	for k in 9:
		var row := 0 if k < 4 else 1 if k < 7 else 2
		var n := k - [0, 4, 7][row] as int
		var y := 0.24 + row * 0.4
		var x := -0.72 + n * 0.48 + row * 0.24
		l.prism(at + Vector3(x - 0.4, y, -1.2), at + Vector3(x - 0.4, y, 1.0), 0.24, 0.23, 7, BOARD.lerp(TAR, 0.12 * (k % 4)))
	for k in 2:
		var b := at + Vector3(1.1, 0.0, -0.6 + k * 1.1)
		l.prism(b, b + Vector3.UP * 0.5, 0.36, 0.44, 9, TAR.lightened(0.12))
		l.prism(b + Vector3.UP * 0.5, b + Vector3.UP * 1.0, 0.44, 0.36, 9, TAR.lightened(0.12))
		for y: float in [0.22, 0.74]:
			l.prism(b + Vector3.UP * y, b + Vector3.UP * (y + 0.07), 0.435, 0.44, 9, IRON)


## A frame of hides, drying.
static func _hides(l: LowPoly, at: Vector3, turn: float) -> void:
	var was := l.base
	l.base = was * Transform3D(Basis(Vector3.UP, turn), at)
	for x: float in [-1.5, 1.5]:
		l.prism(Vector3(x, 0, -0.35), Vector3(x, 2.7, 0.0), 0.09, 0.07, 5, TAR.lightened(0.08))
		l.prism(Vector3(x, 0, 0.35), Vector3(x, 2.7, 0.0), 0.09, 0.07, 5, TAR.lightened(0.08))
	l.prism(Vector3(-1.7, 2.6, 0), Vector3(1.7, 2.6, 0), 0.07, 0.07, 5, TAR.lightened(0.08))
	l.stuff = Grain.NONE
	for k in 2:
		var x := -0.74 + k * 1.46
		var tone := Color(0.46, 0.32, 0.21) if k == 0 else Color(0.6, 0.52, 0.41)
		l.box(Vector3(x, 1.75, 0), Vector3(1.15, 1.5, 0.05), tone)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(x + s * 0.5, 0.86, 0), Vector3(0.3, 0.5, 0.05), tone.darkened(0.08), Basis(Vector3.BACK, s * 0.3))
			l.turned_box(Vector3(x + s * 0.62, 2.3, 0), Vector3(0.34, 0.3, 0.05), tone.darkened(0.08), Basis(Vector3.BACK, -s * 0.4))
	l.stuff = Grain.WOOD
	l.base = was


static func _skull(l: LowPoly, at: Vector3, along: Vector3, out: Vector3, size: float) -> void:
	l.ovoid(at, Vector3(0.6, 0.7, 0.6) * size, BONE, BONE.darkened(0.3), 4, 7)
	l.prism(at + (Vector3.DOWN * 0.3 + out * 0.25) * size, at + (Vector3.DOWN * 1.05 + out * 0.42) * size, 0.34 * size, 0.2 * size, 6, BONE.darkened(0.08))
	for s: float in [-1.0, 1.0]:
		l.ovoid(at + (along * s * 0.27 + out * 0.5 + Vector3.UP * 0.02) * size, Vector3(0.14, 0.14, 0.14) * size, Color(0.06, 0.05, 0.05), Color(0.04, 0.03, 0.03), 3, 6)
		var p := MapAstra.bend(at + (along * s * 0.5 + Vector3.UP * 0.35) * size, at + (along * s * 1.9 + Vector3.UP * 0.5) * size, at + (along * s * 1.6 + Vector3.UP * 1.9 + out * 0.4) * size, 5)
		for q in p.size() - 1:
			l.prism(p[q], p[q + 1], (0.19 - q * 0.032) * size, (0.158 - q * 0.032) * size, 5, BONE.darkened(0.1 * (q % 2)))


## A post of iron driven into its shell, and the chain that goes from it over the side to its harness.
static func _chain(k: int) -> Mesh:
	var l := LowPoly.new()
	l.prism(Vector3(0, -0.4, 0), Vector3(0, 2.5, 0), 0.42, 0.3, 8, IRON)
	l.prism(Vector3(0, 2.3, 0), Vector3(0, 2.9, 0), 0.5, 0.42, 8, IRON.lightened(0.1))
	for q in 4:
		var a := TAU * q / 4.0 + 0.4
		l.prism(Vector3(sin(a) * 0.3, 0.1, cos(a) * 0.3), Vector3(sin(a) * 1.1, -0.05, cos(a) * 1.1), 0.12, 0.05, 5, IRON)
	l.prism(Vector3(0, 1.5, 0), Vector3(0, 1.75, 0), 0.46, 0.46, 8, Color(0.75, 0.24, 0.1))
	var out: Vector3 = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-0.2, 0, 1)][k]
	var p := MapAstra.bend(Vector3(0, 2.0, 0), out * 3.4 + Vector3.UP * 1.4, out * 6.5 + Vector3.DOWN * 5.0, 15)
	for q in p.size() - 1: # links, each turned a quarter from the last
		var a: Vector3 = p[q]
		var c: Vector3 = p[q + 1]
		var side := (c - a).normalized().cross(Vector3.UP if q % 2 else out).normalized() * 0.2
		l.prism(a + side, c + side, 0.09, 0.09, 5, IRON.lightened(0.05))
		l.prism(a - side, c - side, 0.09, 0.09, 5, IRON.lightened(0.05))
		l.prism(a + side, a - side, 0.09, 0.09, 5, IRON)
	return l.commit()


## Its stakes, tower and stands, as something to walk into.
static func solids() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = RodamonLand.OTHER
	var put := func(at: Vector3, size: Vector3, turn: float) -> void:
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = Transform3D(Basis(Vector3.UP, turn), at)
		body.add_child(cs)
	var F := RodamonLand.FLOOR
	var o := outline()
	for i in o.size():
		var a := Vector3(o[i].x, F, o[i].y)
		var c := Vector3(o[(i + 1) % o.size()].x, F, o[(i + 1) % o.size()].y)
		var way := (c - a).normalized()
		var n := maxi(1, int(a.distance_to(c) / 2.0))
		for k in n:
			var at := a.lerp(c, (k + 0.5) / n)
			if not _open(at):
				put.call(at + Vector3.UP * 3.0, Vector3(a.distance_to(c) / n + 0.05, 6.4, 1.1), atan2(-way.z, way.x))
	put.call(TOWER + Vector3.UP * 4.0, Vector3(TOWER_HALF * 2.0, 8.0, TOWER_HALF * 2.0), 0.0)
	for s in STANDS.slice(1):
		put.call(Vector3(s.x - RodamonLand.OTHER.x, F + 1.6, s.y - RodamonLand.OTHER.z), Vector3(s.z - 0.8, 3.4, s.z - 0.8), 0.0)
	for k in 3:
		put.call(RodamonLand.CHAINS[k] - RodamonLand.OTHER + Vector3.UP * 1.3, Vector3(0.9, 2.6, 0.9), 0.0)
	for z in RodamonLand.PLANKS: # low curbs along the planks, so that nobody walks off by mistake
		for s: float in [-1.0, 1.0]:
			put.call(Vector3(-RodamonLand.OTHER.x + 35.0, F + 0.25, z - RodamonLand.OTHER.z + s * 2.15), Vector3(26.0, 0.6, 0.24), 0.0)
	return body


## One of the two bridges it lets fall: it hangs from the Chained One's edge and reaches the ledge.
static func plank() -> Node3D:
	var l := LowPoly.built()
	l.stuff = Grain.WOOD
	const LONG := 28.0
	var n := int(LONG / 0.9)
	for k in n:
		var x := -LONG + (k + 0.5) * LONG / n
		l.box(Vector3(x, 0.0, 0), Vector3(LONG / n - 0.06, 0.16, 4.1), BOARD.lerp(TAR, fposmod(k * 0.37, 1.0) * 0.6))
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(-LONG * 0.5, -0.2, s * 1.7), Vector3(LONG, 0.3, 0.3), TAR)
		l.box(Vector3(-LONG * 0.5, 0.26, s * 2.1), Vector3(LONG, 0.4, 0.2), TAR.lightened(0.08))
		for k in 4:
			l.prism(Vector3(-2.0 - k * 7.6, 0.2, s * 2.12), Vector3(-2.0 - k * 7.6, 0.75, s * 2.12), 0.12, 0.1, 6, IRON)
		for q in 2: # the hooks at its end
			l.prism(Vector3(-LONG + 0.2, 0.0, s * (0.7 + q * 0.8)), Vector3(-LONG - 0.7, -0.5, s * (0.7 + q * 0.8)), 0.12, 0.03, 5, IRON.lightened(0.1))
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "Plank"
	mi.mesh = l.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root


static var _bale: Mesh

static func bale() -> Mesh:
	if _bale == null:
		var l := LowPoly.new()
		l.box(Vector3.ZERO, Vector3(0.9, 0.55, 0.55), Color(0.52, 0.4, 0.2))
		for x: float in [-0.24, 0.24]:
			l.box(Vector3(x, 0, 0), Vector3(0.05, 0.58, 0.58), Color(0.25, 0.17, 0.1))
		for k in 10:
			l.prism(Vector3(-0.42 + k * 0.09, 0.26, 0.1 * sin(k * 3.0)), Vector3(-0.45 + k * 0.1, 0.38, 0.2 * sin(k * 5.0)), 0.02, 0.0, 3, Color(0.64, 0.5, 0.26))
		_bale = l.commit()
	return _bale

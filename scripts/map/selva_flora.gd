class_name SelvaFlora
## The plants of Selvaria: an old northern forest, green and damp. Oaks broad and crooked, beeches
## tall and smooth-barked in their own groves, birches white along the lake and the shore; ferns over
## the forest floor, drifts of bluebells under the oaks, foxgloves at the edges; and the thickets,
## fern, bramble and hazel together, deep enough to hide a player (MapSelva "thicket"). Everything
## moves in the wind with Fontanova's flora material (FontaFlora), and the small plants share its merged
## cells (FontaFlora.herb_cell), so the forest adds no draw calls of its own beyond its trees.
## Trees are drawn once each, in a few shapes, and scattered (MapBuilder.tree with "selva:<kind>").
## Each shape has a far version too, about a quarter of its triangles: fewer, larger clumps of leaves
## on the same crown and a plainer trunk. MapBuilder.flush draws a square's trees near and its far
## copy beyond TREE_NEAR (measured to the square's middle), so the forest costs a phone what it can see.

const NOMINAL := {"oak": 10.5, "beech": 15.0, "birch": 10.0}
const VARIANTS := 3
const TREE_NEAR := [50.0, 65.0, 75.0] # by quality: within this of a square's middle its trees are drawn in full
const FAR_SIDES := 5
const FAR_GROW := 1.25 # the far tree's clumps are this much larger, to fill the crown with fewer
const HERB_SIGHT := [40.0, 55.0, 72.0] # by quality: how far the forest floor's plants are drawn

const OAK_BARK := Color(0.22, 0.19, 0.15)
const OAK_LEAF := Color(0.15, 0.26, 0.11)
const OAK_LEAF_LIGHT := Color(0.23, 0.35, 0.15)
const BEECH_BARK := Color(0.42, 0.43, 0.41)
const BEECH_LEAF := Color(0.19, 0.33, 0.12)
const BEECH_LEAF_LIGHT := Color(0.28, 0.42, 0.16)
const BIRCH_BARK := Color(0.82, 0.8, 0.74)
const BIRCH_MARK := Color(0.12, 0.11, 0.1)
const BIRCH_LEAF := Color(0.33, 0.44, 0.17)
const BIRCH_LEAF_LIGHT := Color(0.43, 0.53, 0.21)
const FERN := Color(0.15, 0.28, 0.1)
const FERN_LIGHT := Color(0.22, 0.36, 0.13)
const BRAMBLE := Color(0.13, 0.21, 0.1)
const CANE := Color(0.2, 0.2, 0.12)
const BERRY := Color(0.08, 0.05, 0.09)
const BERRY_RED := Color(0.62, 0.08, 0.1)
const HAZEL_STEM := Color(0.36, 0.27, 0.2)
const HAZEL_LEAF := Color(0.24, 0.37, 0.15)
const FOXGLOVE := Color(0.72, 0.32, 0.62)
const BLUEBELL := Color(0.36, 0.38, 0.85)
const STEM := Color(0.25, 0.37, 0.16)

static var _meshes := {}
static var _scratch := LowPoly.new() # (where a far tree's left-out clumps go, so it draws as the near one does)
static var _far_rng := RandomNumberGenerator.new()


# --- Trees ---------------------------------------------------------------------------------------

static func tree(b: MapBuilder, kind: String, size: float) -> void:
	var nominal: float = NOMINAL.get(kind, 10.0)
	var variant := posmod(int(floor(b.xf.origin.x * 0.37)) * 7 + int(floor(b.xf.origin.z * 0.41)) * 13, VARIANTS)
	b.tree("selva:%s.%d" % [kind, variant], size / nominal, 1.0, true)


## A Selvaria tree's trunk radius at about 2 m up, at scale 1 (MapBuilder.tree "selva:<kind>.<n>"): what
## clings to the bark sits this far out (SelvaWildMind.set_on).
static func girth(path: String) -> float:
	match path.trim_prefix("selva:").get_slice(".", 0):
		"oak": return 0.49
		"beech": return 0.4
		"birch": return 0.15
	return 0.35


static func tree_mesh(key: String, far := false) -> Mesh:
	var kept := key + ("|far" if far else "")
	if _meshes.has(kept):
		return _meshes[kept]
	var kind := key.get_slice(".", 0)
	var l := LowPoly.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(key) ^ 9157
	_far_rng.seed = hash(key) ^ 2711
	match kind:
		"oak": _oak(l, r, far)
		"beech": _beech(l, r, far)
		"birch": _birch(l, r, far)
	_scratch = LowPoly.new()
	var m := l.commit()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, FontaFlora.tree_material())
	_meshes[kept] = m
	return m


## A clump of leaves. The far tree keeps only some (`keep`), larger and plainer; it still draws every
## other one aside, so it takes the same numbers from `r` and its crown has the near tree's shape.
static func _clump(l: LowPoly, at: Vector3, radius: float, squash: float, col: Color, r: RandomNumberGenerator, sides: int, far: bool, keep: bool) -> void:
	if not far:
		FontaFlora.clump(l, at, radius, squash, col, r, sides)
		return
	FontaFlora.clump(_scratch, at, radius, squash, col, r, sides)
	if keep:
		FontaFlora.clump(l, at, radius * FAR_GROW, squash, col, _far_rng, FAR_SIDES)


## The oak: a short massive trunk, flared at the foot, that splits low into crooked limbs reaching
## out more than up, and a broad, lumpy crown of dark leaves.
static func _oak(l: LowPoly, r: RandomNumberGenerator, far := false) -> void:
	FontaFlora.limb(l, [Vector3(0, -0.9, 0), Vector3(0.1, 1.5, 0.05), Vector3(-0.05, 3.0, 0.1)] as Array[Vector3], 0.62, 0.45, OAK_BARK, 5 if far else 8)
	for k in 4:
		var a := TAU * k / 4.0 + r.randf_range(-0.3, 0.3)
		if not far:
			l.prism(Vector3(0, 0.6, 0), Vector3(cos(a) * 1.0, -0.3, sin(a) * 1.0), 0.3, 0.08, 5, OAK_BARK.darkened(0.08))
	var limbs := 5
	var turn := r.randf() * TAU
	for k in limbs:
		var a := turn + TAU * k / limbs + r.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var kink := Vector3(-out.z, 0, out.x) * r.randf_range(-0.6, 0.6)
		var mid := out * 1.9 + kink + Vector3.UP * r.randf_range(4.0, 4.6)
		var end := out * r.randf_range(3.4, 4.1) - kink * 0.5 + Vector3.UP * r.randf_range(5.4, 6.4)
		FontaFlora.limb(l, [Vector3(0, 2.8, 0), mid, end] as Array[Vector3], 0.27, 0.09, OAK_BARK, 4 if far else 6)
		# Leaves along the limb as well as at its end, so no bare stick shows under the crown.
		_clump(l, mid + Vector3(0, 0.6, 0), r.randf_range(1.4, 1.8), 0.7, OAK_LEAF, r, 8, far, false)
		for q in 3:
			var at := end + Vector3(r.randf_range(-1.1, 1.1), r.randf_range(0.2, 1.3), r.randf_range(-1.1, 1.1))
			_clump(l, at, r.randf_range(1.6, 2.2), 0.72, OAK_LEAF_LIGHT if q == 0 else OAK_LEAF, r, 8, far, q == 0)
	_clump(l, Vector3(0, 4.4, 0), 1.9, 0.75, OAK_LEAF.darkened(0.12), r, 8, far, true)
	for q in 4:
		var at := Vector3(r.randf_range(-1.6, 1.6), r.randf_range(7.0, 8.4), r.randf_range(-1.6, 1.6))
		_clump(l, at, r.randf_range(1.9, 2.4), 0.68, OAK_LEAF_LIGHT if q % 2 == 0 else OAK_LEAF, r, 8, far, q % 2 == 0)


## The beech: a smooth grey column rising clear for half its height, limbs sweeping up from it, and a
## tall dome of fresh leaves in tiers, with low sprays held out flat.
static func _beech(l: LowPoly, r: RandomNumberGenerator, far := false) -> void:
	FontaFlora.limb(l, [Vector3(0, -0.9, 0), Vector3(0.02, 4.0, 0), Vector3(0.06, 7.6, 0.03)] as Array[Vector3], 0.46, 0.3, BEECH_BARK, 5 if far else 8)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4 + r.randf_range(-0.2, 0.2)
		if not far:
			l.prism(Vector3(0, 0.4, 0), Vector3(cos(a) * 0.8, -0.3, sin(a) * 0.8), 0.24, 0.08, 5, BEECH_BARK.darkened(0.1))
	var turn := r.randf() * TAU
	for k in 5:
		var a := turn + TAU * k / 5.0 + r.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var end := out * r.randf_range(2.2, 2.8) + Vector3.UP * r.randf_range(10.0, 11.0)
		if not far:
			FontaFlora.limb(l, [Vector3(0, 6.5, 0), out * 1.1 + Vector3.UP * 8.4, end] as Array[Vector3], 0.2, 0.07, BEECH_BARK, 6)
	# A dome: clumps scattered over a half-ellipsoid, lighter towards the top.
	for k in 16:
		var a := turn + TAU * k / 16.0 * 2.0 + r.randf_range(-0.3, 0.3)
		var up := clampf(float(k) / 15.0 + r.randf_range(-0.1, 0.1), 0.0, 1.0)
		var reach := 3.3 * sqrt(1.0 - up * up * 0.85)
		var at := Vector3(cos(a) * reach, 8.6 + up * 5.0, sin(a) * reach)
		_clump(l, at, r.randf_range(1.5, 1.95), 0.72, BEECH_LEAF.lerp(BEECH_LEAF_LIGHT, up), r, 8, far, k % 2 == 0)
	# Low sprays held out flat from the trunk, as beeches carry them in their own shade.
	for k in 3:
		var a := turn + 1.1 + TAU * k / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		if not far:
			FontaFlora.limb(l, [Vector3(0, 5.0 + k * 0.5, 0), out * 2.6 + Vector3.UP * (5.6 + k * 0.5)] as Array[Vector3], 0.09, 0.04, BEECH_BARK, 5)
		_clump(l, out * 2.9 + Vector3.UP * (5.8 + k * 0.5), 1.3, 0.32, BEECH_LEAF, r, 7, far, k == 0)


## The birch: a slender white stem marked with black, and a light, narrow crown of small yellow-green
## clumps all the way up.
static func _birch(l: LowPoly, r: RandomNumberGenerator, far := false) -> void:
	var lean := Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.25, 0.25))
	FontaFlora.limb(l, [Vector3(0, -0.9, 0), Vector3(0.08, 4.0, 0.03) + lean * 0.4, Vector3(0, 8.6, 0.05) + lean] as Array[Vector3], 0.19, 0.08, BIRCH_BARK, 4 if far else 7)
	for k in 9:
		var y := 0.4 + k * 0.75 + r.randf_range(0.0, 0.3)
		var a := r.randf() * TAU
		var radius := lerpf(0.19, 0.1, y / 8.0) + 0.01
		var at := Vector3(cos(a) * radius, y, sin(a) * radius) + lean * (y / 8.6)
		if not far: # (its black marks are too small to see from afar)
			l.box(at, Vector3(0.06, 0.05, 0.06), BIRCH_MARK, Vector3(0, rad_to_deg(-a), 0))
	for k in 11:
		var y := r.randf_range(4.2, 9.4)
		var a := r.randf() * TAU
		var reach := lerpf(1.3, 0.5, (y - 4.2) / 5.2)
		var at := Vector3(cos(a) * reach, y, sin(a) * reach) + lean * (y / 8.6)
		_clump(l, at, r.randf_range(0.8, 1.15), 0.7, BIRCH_LEAF_LIGHT if k % 3 == 0 else BIRCH_LEAF, r, 7, far, k % 2 == 0)


## The Heart Oak: Venadora's tree in the central glade, an oak many times the size of the rest, on a
## mound of its own roots. Drawn once (it is one of a kind), solid round its whole trunk.
const HEART_LEAF := Color(0.2, 0.36, 0.13)
const HEART_LEAF_LIGHT := Color(0.32, 0.5, 0.18)
const HEART_MOSS := Color(0.26, 0.4, 0.16)
const HEART_HANGING := Color(0.52, 0.6, 0.42)
const HEART_GLOW := Color(0.62, 1.0, 0.45)

## The Heart Oak, the island's middle (`size` metres tall): a trunk broader than any other tree's on
## buttress roots that flare across the glade, mossed; a hollow in it facing the glade (+Z), dark, with
## Venadora's green light deep inside; five great limbs, pale moss hanging from them, and a crown wider
## and higher than the forest round it, in a richer green.
static func heart_oak(b: MapBuilder, size: float) -> void:
	var s := size / 24.0
	# Drawn about its own foot and placed there, so the wind bends it from the ground up like any tree.
	var l := LowPoly.new()
	var r := RandomNumberGenerator.new()
	r.seed = 24601
	var trunk := 3.3 * s
	FontaFlora.limb(l, [Vector3(0, -1.0, 0), Vector3(0.2, 3.0, 0.1) * s, Vector3(-0.3, 6.0, 0.3) * s, Vector3(0, 8.0, 0) * s] as Array[Vector3], trunk, trunk * 0.62, OAK_BARK.darkened(0.08), 14)
	# Gnarls: great swellings on the trunk, here and there.
	for k in 5:
		var a := TAU * k / 5.0 + 0.6
		l.ovoid(Vector3(cos(a) * trunk * 0.82, r.randf_range(2.5, 6.0) * s, sin(a) * trunk * 0.82), Vector3(1.0, 1.4, 1.0) * s, OAK_BARK.darkened(0.05), OAK_BARK.darkened(0.25), 3, 8)
	# Buttress roots, flaring out and down into the glade.
	for k in 9:
		var a := TAU * k / 9.0 + r.randf_range(-0.15, 0.15)
		var out := Vector3(cos(a), 0, sin(a))
		var reach := r.randf_range(5.5, 7.5) * s
		FontaFlora.limb(l, [out * trunk * 0.55 + Vector3.UP * 3.0 * s, out * trunk * 1.25 + Vector3.UP * 0.9 * s, out * reach + Vector3.DOWN * 0.35] as Array[Vector3], 1.25 * s, 0.25 * s, OAK_BARK.darkened(0.12), 7)
		if k % 2 == 0:
			l.ovoid(out * trunk * 1.3 + Vector3.UP * 0.9 * s, Vector3(0.9, 0.35, 0.9) * s, HEART_MOSS, HEART_MOSS.darkened(0.3), 2, 7)
	# The hollow, facing the glade: its dark mouth, a lip of bark round it.
	var mouth := Vector3(0, 2.0 * s, trunk * 0.86)
	l.ovoid(mouth, Vector3(1.15, 1.75, 0.5) * s, Color(0.03, 0.04, 0.03), Color(0.02, 0.03, 0.02), 4, 12)
	for k in 10:
		var a := TAU * k / 10.0
		var p0 := mouth + Vector3(cos(a) * 1.2, sin(a) * 1.85, 0.12) * s
		var p1 := mouth + Vector3(cos(a + TAU / 10.0) * 1.2, sin(a + TAU / 10.0) * 1.85, 0.12) * s
		l.prism(p0, p1, 0.24 * s, 0.24 * s, 5, OAK_BARK.lightened(0.05))
	# Moss on the bark, thick on the north side.
	for k in 9:
		var a := r.randf_range(-PI, 0.0)
		l.ovoid(Vector3(cos(a) * trunk * 0.92, r.randf_range(0.5, 5.5) * s, sin(a) * trunk * 0.92), Vector3(1.0, 0.7, 1.0) * s * r.randf_range(0.6, 1.0), HEART_MOSS, HEART_MOSS.darkened(0.3), 2, 7)
	# Five great limbs, and the crown.
	var turn := r.randf() * TAU
	var hanging: Array[Vector3] = []
	for k in 5:
		var a := turn + TAU * k / 5.0 + r.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var mid := (out * 5.5 + Vector3.UP * r.randf_range(12.0, 13.5)) * s
		var end := (out * r.randf_range(11.0, 12.5) + Vector3.UP * r.randf_range(15.5, 17.5)) * s
		FontaFlora.limb(l, [Vector3(0, 7.5, 0) * s, mid, end] as Array[Vector3], 1.25 * s, 0.35 * s, OAK_BARK, 8)
		var side := out.cross(Vector3.UP)
		FontaFlora.limb(l, [mid, mid + (side * 3.5 + out * 2.0 + Vector3.UP * 3.0) * s] as Array[Vector3], 0.55 * s, 0.2 * s, OAK_BARK, 6)
		hanging.append(mid.lerp(end, 0.4))
		hanging.append(mid.lerp(end, 0.75))
		for q in 5:
			var at := end + Vector3(r.randf_range(-3.0, 3.0), r.randf_range(-0.5, 3.0), r.randf_range(-3.0, 3.0)) * s
			FontaFlora.clump(l, at, r.randf_range(4.0, 5.2) * s, 0.5, HEART_LEAF_LIGHT if q % 2 == 0 else HEART_LEAF, r, 9)
	for q in 6:
		var a := TAU * q / 6.0
		FontaFlora.clump(l, Vector3(cos(a) * 4.5, 22.0 + r.randf_range(-0.5, 1.5), sin(a) * 4.5) * s, 4.6 * s, 0.5, HEART_LEAF_LIGHT, r, 9)
	FontaFlora.clump(l, Vector3(0, 25.0, 0) * s, 4.4 * s, 0.5, HEART_LEAF_LIGHT, r, 9)
	# Pale moss hanging in strands from the limbs.
	for at: Vector3 in hanging:
		for q in 3:
			var top := at + Vector3(r.randf_range(-0.8, 0.8), -0.3, r.randf_range(-0.8, 0.8)) * s
			l.prism(top, top + Vector3(0, -r.randf_range(1.6, 3.2), 0) * s, 0.12 * s, 0.02 * s, 4, HEART_HANGING)
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	mi.material_override = FontaFlora.tree_material()
	b.w.add_child(mi)
	mi.transform = b.xf
	if not b.is_preview:
		b.w.tree_spots.append(b.xf.origin)
		b.w.tree_girth.append(trunk * 0.95)
		# Venadora's light, deep in the hollow: a faint green glow, and the glade lit a little by it.
		var heart := b.xf * (mouth + Vector3(0, -0.25, 0.32) * s)
		var core := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.32 * s
		ball.height = 0.64 * s
		ball.radial_segments = 10
		ball.rings = 5
		core.mesh = ball
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.albedo_color = HEART_GLOW
		core.material_override = look
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.w.add_child(core)
		core.global_position = heart
		b.w.add_glow(heart, HEART_GLOW, 2.6 * s, 0.0, true)
		var light := OmniLight3D.new()
		light.light_color = HEART_GLOW
		light.light_energy = 0.9
		light.omni_range = 11.0
		b.w.add_child(light)
		light.global_position = heart + b.xf.basis.z * 1.6
	b.solid(Vector3(0, 3.0, 0), Vector3(trunk * 1.8, 6.0, trunk * 1.8))


# --- The small plants -----------------------------------------------------------------------------

## One plant of the kind, its root at `at` (the wind bends it from there).
static func herb(l: LowPoly, kind: String, at: Vector3, r: RandomNumberGenerator) -> void:
	l.plant_root = at
	l.base = Transform3D.IDENTITY
	match kind:
		"fern": _fern(l, at, r, r.randf_range(0.55, 0.95))
		"tall_fern": _fern(l, at, r, r.randf_range(1.0, 1.45))
		"bramble": _bramble(l, at, r)
		"hazel": _hazel(l, at, r)
		"foxglove": _foxglove(l, at, r)
		"bluebell": _bluebell(l, at, r)


## A fern: a rosette of fronds arching out from the root, each a midrib with leaflets either side that
## shorten towards the tip.
static func _fern(l: LowPoly, at: Vector3, r: RandomNumberGenerator, tall: float) -> void:
	var fronds := r.randi_range(6, 9)
	var turn := r.randf() * TAU
	for k in fronds:
		var a := turn + TAU * k / fronds + r.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var reach := tall * r.randf_range(0.7, 1.0)
		var col := FERN.lerp(FERN_LIGHT, r.randf())
		# Rising, then bending over at the tip.
		var spine: Array[Vector3] = [at, at + out * reach * 0.3 + Vector3.UP * tall * 0.7, at + out * reach * 0.7 + Vector3.UP * tall * 0.85, at + out * reach + Vector3.UP * tall * 0.5]
		l.prism(spine[0], spine[1], 0.012, 0.009, 3, col.darkened(0.2))
		const PAIRS := 5
		for q in PAIRS:
			var f := (q + 1.0) / (PAIRS + 1.0)
			var seg := mini(int(f * 3.0), 2)
			var base := spine[seg].lerp(spine[seg + 1], f * 3.0 - seg)
			var length := tall * 0.32 * (1.0 - f * 0.6)
			for g: float in [-1.0, 1.0]:
				var tip := base + side * g * length + out * length * 0.35 - Vector3.UP * length * 0.15
				l.leaf(base - out * length * 0.12, tip, base + out * length * 0.12, col if q % 2 else col.lightened(0.05))
		l.leaf(spine[2] - side * tall * 0.03, spine[3], spine[2] + side * tall * 0.03, col.lightened(0.06))


## A bramble: a low dark mound of leaves, long canes arching out of it, and a few berries.
static func _bramble(l: LowPoly, at: Vector3, r: RandomNumberGenerator) -> void:
	for k in 3:
		var off := Vector3(r.randf_range(-0.45, 0.45), 0, r.randf_range(-0.45, 0.45))
		var size := r.randf_range(0.45, 0.7)
		FontaFlora.clump(l, at + off + Vector3.UP * size * 0.55, size, 0.7, BRAMBLE.lerp(BRAMBLE.lightened(0.15), r.randf()), r, 6)
	# Canes arching out of the mound and back down, leafy along their length.
	for k in 3:
		var a := r.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var top := at + out * 0.5 + Vector3.UP * r.randf_range(0.8, 1.05)
		var tip := at + out * r.randf_range(1.0, 1.3) + Vector3.UP * 0.3
		l.prism(at + Vector3.UP * 0.3, top, 0.02, 0.016, 3, CANE)
		l.prism(top, tip, 0.016, 0.01, 3, CANE)
		FontaFlora.clump(l, top.lerp(tip, 0.45), r.randf_range(0.22, 0.3), 0.7, BRAMBLE.lightened(0.08), r, 5)
		if k == 0:
			for q in 3:
				l.box(top.lerp(tip, 0.3 + q * 0.12) + Vector3.DOWN * 0.08, Vector3(0.05, 0.05, 0.05), BERRY if q % 2 else BERRY_RED)


## Hazel: a stool of thin straight stems, leafy from halfway up.
static func _hazel(l: LowPoly, at: Vector3, r: RandomNumberGenerator) -> void:
	var stems := r.randi_range(4, 6)
	var tall := r.randf_range(1.7, 2.5)
	for k in stems:
		var a := TAU * k / stems + r.randf_range(-0.3, 0.3)
		var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.3, 0.7)
		var top := at + lean + Vector3.UP * tall * r.randf_range(0.85, 1.05)
		l.prism(at + lean * 0.05, top, 0.035, 0.018, 4, HAZEL_STEM)
		for q in 2:
			var along := r.randf_range(0.5, 1.0)
			var c := (at + lean * 0.05).lerp(top, along)
			FontaFlora.clump(l, c, r.randf_range(0.35, 0.5), 0.75, HAZEL_LEAF.lerp(HAZEL_LEAF.lightened(0.18), r.randf()), r, 6)


## A foxglove: a rosette of leaves and a tall spike hung with bells, pink-purple, opening upward.
static func _foxglove(l: LowPoly, at: Vector3, r: RandomNumberGenerator) -> void:
	for k in 5:
		var a := TAU * k / 5.0 + r.randf() * 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		l.leaf(at - side * 0.05, at + out * 0.28 + Vector3.UP * 0.12, at + side * 0.05, STEM)
	var tall := r.randf_range(0.8, 1.2)
	var top := at + Vector3(r.randf_range(-0.05, 0.05), tall, r.randf_range(-0.05, 0.05))
	l.prism(at, top, 0.018, 0.01, 3, STEM)
	var bells := r.randi_range(6, 9)
	for k in bells:
		var f := 0.45 + 0.5 * float(k) / bells
		var a := r.randf() * TAU
		var c := at.lerp(top, f) + Vector3(cos(a), 0, sin(a)) * 0.045
		l.ovoid(c, Vector3(0.035, 0.05, 0.035) * (1.15 - f * 0.4), FOXGLOVE, FOXGLOVE.darkened(0.3), 2, 4)


## Bluebells: a few strap leaves and arching stems, each hung with a row of blue bells on one side.
static func _bluebell(l: LowPoly, at: Vector3, r: RandomNumberGenerator) -> void:
	for k in 4:
		var a := r.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.012
		l.leaf(at - side, at + out * 0.16 + Vector3.UP * 0.18, at + side, STEM)
	for k in 2:
		var a := r.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var top := at + out * 0.08 + Vector3.UP * r.randf_range(0.22, 0.3)
		l.prism(at, top, 0.008, 0.006, 3, STEM)
		for q in 4:
			l.box(top + out * (0.015 * q) + Vector3.DOWN * (0.02 + 0.035 * q), Vector3(0.028, 0.035, 0.028), BLUEBELL)


## A thicket (MapSelva "thicket"): fern, bramble and hazel packed close, waist to head high, the hazel
## in its heart and bramble round the edge.
static func thicket(b: MapBuilder, size: float) -> void:
	if not b.is_preview and _planted.has(_land_key(b)):
		_deferred.append([b.xf, size]) # (its plants are in the kept planting; see plant_island)
		return
	_thicket_plants(b, size)


static func _thicket_plants(b: MapBuilder, size: float) -> void:
	var r := b.seeded()
	var l := FontaFlora.herb_cell(b)
	var half := size * 0.5
	var count := int(size * size * [0.5, 0.8, 1.05][b.quality])
	for k in count:
		var a := r.randf() * TAU
		var d := sqrt(r.randf())
		var at := b.on_ground(Vector3(cos(a) * d * half, 0, sin(a) * d * half))
		if not _plantable(b, at.x, at.z):
			continue
		var kind := "hazel" if d < 0.5 and r.randf() < 0.4 else "bramble" if d > 0.65 and r.randf() < 0.45 else "tall_fern"
		herb(l, kind, at - Vector3(0, 0.04, 0), r)


static func _plantable(b: MapBuilder, x: float, z: float) -> bool:
	var t := b.terrain
	if t.isle_depth(x, z) > 0.0 or t.height(x, z) < Terrain.ISLE_SEA_Y + 0.4 or t.in_pool(x, z):
		return false
	return t.slope(x, z) < 0.8 and b._plant_allowed(Vector3(x, 0, z), 0.3)


# --- The whole island ------------------------------------------------------------------------------
# What grows where depends on the part of the island (ZONES), how high it is, how steep and how near
# the sea. Trees grow in groves with clearings between, never on the paths, the stream or anything built.

## The island's parts, laid out by tools/make_selvaria_map.py. "c" centre, "r" radius, "trees" weights
## by kind, "grove" the chance a tree stands in a 6 m square, "herbs" weights by kind, "lush" how thick
## the floor grows, "dry" how pale its grass is (below 0 stays green even where the ground is driest).
const ZONES := [
	{"name": "landing", "c": Vector2(0, 118), "r": 34.0, "trees": {"birch": 3, "oak": 1}, "grove": 0.18, "herbs": {"fern": 2, "foxglove": 1}, "lush": 0.4, "dry": 0.2},
	{"name": "oakwood", "c": Vector2(-10, 40), "r": 70.0, "trees": {"oak": 8, "birch": 2, "beech": 1}, "grove": 0.78, "herbs": {"fern": 6, "bluebell": 4, "foxglove": 1, "bramble": 1}, "lush": 0.9, "dry": -0.25},
	{"name": "beechwood", "c": Vector2(52, -80), "r": 56.0, "trees": {"beech": 10, "oak": 1}, "grove": 0.86, "herbs": {"fern": 2, "bluebell": 1}, "lush": 0.35, "dry": -0.15},
	{"name": "lakeshore", "c": Vector2(-64, -54), "r": 40.0, "trees": {"birch": 6, "oak": 2}, "grove": 0.55, "herbs": {"tall_fern": 3, "fern": 2, "foxglove": 2}, "lush": 0.8, "dry": -0.3},
	{"name": "charcoal", "c": Vector2(-88, 58), "r": 34.0, "trees": {"birch": 3, "oak": 2}, "grove": 0.4, "herbs": {"bramble": 3, "foxglove": 3, "fern": 2}, "lush": 0.7, "dry": 0.0},
	{"name": "gorge", "c": Vector2(84, -6), "r": 34.0, "trees": {"oak": 4, "beech": 3, "birch": 1}, "grove": 0.7, "herbs": {"tall_fern": 4, "fern": 3}, "lush": 1.0, "dry": -0.3},
	{"name": "crags", "c": Vector2(68, 80), "r": 38.0, "trees": {"oak": 3, "birch": 3}, "grove": 0.5, "herbs": {"fern": 3, "bramble": 2, "foxglove": 1}, "lush": 0.7, "dry": -0.05},
	{"name": "hall", "c": Vector2(-26, -102), "r": 34.0, "trees": {"beech": 4, "oak": 3}, "grove": 0.66, "herbs": {"fern": 4, "bramble": 2}, "lush": 0.75, "dry": -0.15},
]
const TREE_CELL := 6.0
const HERB_CELL := 3.0


static func zone_at(x: float, z: float) -> Dictionary:
	var best: Dictionary = ZONES[1]
	var best_d := INF
	for zone: Dictionary in ZONES:
		var d := Vector2(x, z).distance_to(zone["c"]) / float(zone["r"])
		if d < best_d:
			best_d = d
			best = zone
	return best


# --- Kept between worlds -------------------------------------------------------------------------
# As Fontanova's (FontaFlora "Kept between worlds"): the first world that plants the island keeps its
# cliff faces, its merged floor (herbs and the thickets in it) and its grass, and every later world with
# the same land and quality places those again; only the trees are worked out each time. The thickets,
# which come before the flora piece, leave their plants out when a kept planting is expected
# (_deferred), and are planted after all if it turns out the land has changed.
static var _planted := {} # "terrain id|quality" -> the key FontaFlora keeps this island's planting under
static var _deferred: Array = [] # [Transform3D, size] of each thicket left unplanted this build


static func _land_key(b: MapBuilder) -> String:
	return "%d|%d" % [b.terrain.get_instance_id(), b.quality]


## Forgets what was kept (FontaFlora.forget_planting).
static func forget_planting() -> void:
	_planted.clear()
	_deferred.clear()


static func plant_island(b: MapBuilder, radius: float) -> void:
	var key := FontaFlora.memo_key(b, radius) + "|selva"
	var deferred := _deferred
	_deferred = []
	if FontaFlora._memo.has(key):
		var kept: Dictionary = FontaFlora._memo[key]
		for m: Mesh in kept["cliffs"]:
			FontaFlora._place_mesh(b, m)
		_plant(b, radius, kept)
		return
	var keep := b.xf
	for d: Array in deferred: # (a kept planting was expected, but this land is new to it)
		b.stand_at(d[0])
		_thicket_plants(b, d[1])
	b.stand_at(keep)
	FontaFlora._recording = {"cliffs": [], "terraces": [], "carpet": [], "herbs": []}
	FontaBuilder.cliff_faces(b, radius, true)
	var made: Dictionary = FontaFlora._recording
	_plant(b, radius)
	FontaFlora._memo[key] = made
	_planted[_land_key(b)] = key


## The trees, then the forest floor in drifts and the grass; or, with a kept planting, the trees and
## what was kept.
static func _plant(b: MapBuilder, radius: float, kept := {}) -> void:
	var t := b.terrain
	var keep := b.xf
	var grove_noise := FastNoiseLite.new()
	grove_noise.seed = 3803
	grove_noise.frequency = 0.03
	var lush_noise := FastNoiseLite.new()
	lush_noise.seed = 5119
	lush_noise.frequency = 0.07
	var drift_noise := FastNoiseLite.new()
	drift_noise.seed = 6007
	drift_noise.frequency = 0.05
	var r := RandomNumberGenerator.new()
	r.seed = 434343
	var density: float = [0.35, 0.65, 1.0][b.quality]
	var steps := int(radius * 2.0 / TREE_CELL)
	for j in steps:
		for i in steps:
			var x := -radius + (i + r.randf_range(0.15, 0.85)) * TREE_CELL
			var z := -radius + (j + r.randf_range(0.15, 0.85)) * TREE_CELL
			var roll := r.randf()
			var kind_roll := r.randf()
			var size_roll := r.randf()
			if t.isle_depth(x, z) > 0.0 or t.height(x, z) < Terrain.ISLE_SEA_Y + 1.2 or t.slope(x, z) > 0.6 or t.in_pool(x, z):
				continue
			if not t.chasms.is_empty() and t.in_chasm(x, z):
				continue
			var zone := zone_at(x, z)
			var grove := 0.5 + 0.5 * grove_noise.get_noise_2d(x, z)
			if roll > float(zone["grove"]) * (0.4 + grove * 1.1):
				continue
			if FontaFlora.on_road(b, Vector2(x, z), 2.5):
				continue
			var kind := FontaFlora.pick(zone["trees"], kind_roll)
			b.stand_at(Transform3D(Basis(Vector3.UP, size_roll * TAU), Vector3(x, t.height(x, z), z)))
			if not b._plant_allowed(b.xf.origin, 2.0) or b.tree_clearings.any(func(c: Vector3) -> bool: return Vector2(x - c.x, z - c.y).length() < c.z):
				continue
			tree(b, kind, float(NOMINAL[kind]) * lerpf(0.75, 1.2, size_roll))
	if not kept.is_empty():
		FontaFlora._replay_herbs.assign(kept["herbs"])
		for patch: Array in kept["carpet"]:
			FontaFlora._carpet_patch(b, patch[0], patch[1])
		b.stand_at(keep)
		return
	# The forest floor, in drifts.
	steps = int(radius * 2.0 / HERB_CELL)
	for j in steps:
		for i in steps:
			var cx := -radius + (i + 0.5) * HERB_CELL
			var cz := -radius + (j + 0.5) * HERB_CELL
			if t.isle_depth(cx, cz) > 0.0 or t.height(cx, cz) < Terrain.ISLE_SEA_Y + 0.6:
				continue
			var zone := zone_at(cx, cz)
			var lush := float(zone["lush"]) * (0.45 + 0.55 * lush_noise.get_noise_2d(cx, cz)) * density
			var count := int(lush * 4.0 + r.randf())
			var drift := 0.5 + 0.5 * drift_noise.get_noise_2d(cx, cz)
			var main := FontaFlora.pick(zone["herbs"], drift)
			var other := FontaFlora.pick(zone["herbs"], fposmod(drift + 0.37, 1.0))
			b.stand_at(Transform3D(Basis.IDENTITY, Vector3(cx, t.height(cx, cz), cz)))
			var l := FontaFlora.herb_cell(b)
			for k in count:
				var x := cx + r.randf_range(-HERB_CELL * 0.5, HERB_CELL * 0.5)
				var z := cz + r.randf_range(-HERB_CELL * 0.5, HERB_CELL * 0.5)
				if not _plantable(b, x, z) or FontaFlora.on_road(b, Vector2(x, z), 0.2):
					continue
				herb(l, main if r.randf() < 0.75 else other, Vector3(x, t.height(x, z) - 0.04, z), r)
	FontaFlora.carpet(b, radius, func(x: float, z: float) -> float: return float(zone_at(x, z)["dry"]) + clampf((Terrain.ISLE_SEA_Y + 4.0 - t.height(x, z)) * 0.12, 0.0, 0.4))
	b.stand_at(keep)

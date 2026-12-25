class_name Airship
extends Node3D
## An airship of the Brass Armada over Campanara (docs/CAMPANARA.md, DEC-030): an oak hull under a long
## gas envelope, propellers turning in brass pods at its sides, fins at its tail, bronze guns along its
## flanks and a searchlight under its bow, like Guild Wars 2's. Every ship flies a route kept by the
## night's clock (route_at), so every phone draws the same ship in the same place with no message sent;
## only a broadside's target travels (CampanaWar).
##   KIND_FERRY  Vespers, the ferry players ride (CampanaWar's route, deck space: deck_transform)
##   KIND_GUN    Matins and Compline, the gunships circling over the battle
##   KIND_FLAG   Lauds, the flagship that comes at dawn
## The model's +Z is its bow; its deck is at y 0.

const KIND_FERRY := 0
const KIND_GUN := 1
const KIND_FLAG := 2
const KIND_MERCHANT := 3 # the merchant ship from Selvaria, under sail on the sea (the Arrival)
## Length and beam of each kind's hull, and the envelope's height over the deck.
const LENGTH := [22.0, 28.0, 42.0, 24.0]
const BEAM := [6.0, 6.4, 9.0, 6.4]
const ENVELOPE_UP := [8.0, 8.5, 11.0, 0.0]
const GUNS := [1, 4, 7, 0] # guns a side
## Vespers' rope ladder: hung from the starboard rail amidships, this long, when it is let down.
const MAX_SPEED := 30.0 # no ship goes faster: anything more is the clock jumping
const POD_Y := -2.0 # the propeller pods hang below the deck, out of a rider's way
const LADDER_LENGTH := 7.0
const LADDER_OUT := 0.35 # how far out from the rail it hangs
const OAK := Color(0.42, 0.27, 0.15)
const OAK_DARK := Color(0.24, 0.15, 0.08)
const DECK := Color(0.55, 0.4, 0.24)
## The Navy's ships (all but the merchant): enamel and gold, as its soldiers wear (NavyLook).
const HULL := Color(0.17, 0.25, 0.47)
const HULL_DARK := Color(0.09, 0.13, 0.27)
const BRASS := Color(0.85, 0.64, 0.28)
const BRASS_DARK := Color(0.52, 0.37, 0.15)
const BRONZE := Color(0.55, 0.38, 0.2)
const IRON := Color(0.22, 0.22, 0.24)
const IVORY := Color(0.9, 0.87, 0.8)
const IVORY_B := Color(0.8, 0.78, 0.74)
const CANVAS := Color(0.8, 0.76, 0.64)
const CANVAS_B := Color(0.7, 0.66, 0.56)
const ARMADA_BLUE := Color(0.18, 0.28, 0.5)
const LAMP := Color(1.0, 0.8, 0.45)

static var _meshes := {}
static var _beam_material: StandardMaterial3D
static var _pool_material: StandardMaterial3D
## The searchlight: its lens under the bow, how wide its beam spreads for each metre it runs, and how
## far it reaches.
const LENS_Y := -2.65
const BEAM_SPREAD := 0.075
const BEAM_REACH := 95.0

var kind := KIND_GUN
var title := ""
var index := 0 # which of CampanaWar.ships
var route: Callable # elapsed -> Transform3D
var _props: Array[Node3D] = []
var _beam: MeshInstance3D
var _beam_pivot: Node3D
var _beam_holder: Node3D
var _pool: MeshInstance3D
var _aim := Vector3.INF
var _hold_aim := Vector3.INF
var _hold_left := 0.0
var _gun_flash: Array[MeshInstance3D] = []
var _flash_left := 0.0
var _last := Transform3D()
var _roll := 0.0
var _beam_sweep := 0.0
var fallen := false # Compline after its fall: it no longer flies (CampanaWar draws its wreck)
var hidden_until := -1.0 # Lauds: out of sight, far out at sea, until then
var ladder_down := false # Vespers: its rope ladder hangs down (CampanaWar says when)
var _ladder: MeshInstance3D
var velocity := Vector3.ZERO # how fast it is going, for someone leaving its deck


func _init(ship_kind: int, ship_title: String, ship_index: int) -> void:
	kind = ship_kind
	title = ship_title
	index = ship_index
	name = "Airship_%s" % ship_title


func _ready() -> void:
	if kind == KIND_MERCHANT:
		var hull := MeshInstance3D.new()
		hull.mesh = merchant_mesh()
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hull)
		var lamps := MeshInstance3D.new()
		lamps.mesh = lamps_mesh(kind)
		lamps.material_override = MesenllaBuilder.glow_material()
		add_child(lamps)
		return
	var body := MeshInstance3D.new()
	body.mesh = hull_mesh(kind)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	var glow := MeshInstance3D.new()
	glow.mesh = lamps_mesh(kind)
	glow.material_override = MesenllaBuilder.glow_material()
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	var half: float = BEAM[kind] * 0.5
	var length: float = LENGTH[kind]
	# The propellers, in their pods, turning.
	for side: float in [-1.0, 1.0]:
		var prop := MeshInstance3D.new()
		prop.mesh = propeller_mesh(kind)
		prop.position = Vector3(side * (half + 2.6), POD_Y, -length * 0.12 - 1.6)
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(prop)
		_props.append(prop)
	if kind == KIND_FLAG:
		for side: float in [-1.0, 1.0]:
			var prop := MeshInstance3D.new()
			prop.mesh = propeller_mesh(kind)
			prop.position = Vector3(side * (half + 2.6), POD_Y, length * 0.2 - 1.6)
			add_child(prop)
			_props.append(prop)
	if kind == KIND_FERRY:
		_ladder = MeshInstance3D.new()
		_ladder.mesh = ladder_mesh()
		_ladder.position = Vector3(half * 0.85 + LADDER_OUT, 0.2, 0.0)
		_ladder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ladder.visible = false
		add_child(_ladder)
	# The searchlight under the bow: its beam starts at the lens (the pivot) and reaches the ground
	# where it is aimed, swept slowly ahead and to the sides (or held on a broadside's mark), and lays a
	# pool of light where it lands.
	_beam_pivot = Node3D.new()
	_beam_pivot.position = Vector3(0, LENS_Y, length * 0.42)
	add_child(_beam_pivot)
	_beam = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.004
	cone.bottom_radius = BEAM_SPREAD
	cone.height = 1.0
	cone.radial_segments = 14
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	_beam.mesh = cone
	_beam.material_override = beam_material()
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cone_holder := Node3D.new()
	_beam_pivot.add_child(cone_holder)
	cone_holder.add_child(_beam)
	_beam.position = Vector3(0, -0.5, 0)
	_beam_holder = cone_holder
	_pool = MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(1, 1)
	_pool.mesh = disc
	_pool.material_override = pool_material()
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.top_level = true
	add_child(_pool)
	# The guns' flashes along each side, shown for a moment when it fires.
	for side: float in [-1.0, 1.0]:
		for g in GUNS[kind]:
			var flash := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(2.6, 2.6)
			flash.mesh = q
			flash.material_override = flash_material()
			flash.position = Vector3(side * (half + 1.6), -1.0, _gun_z(g) )
			flash.visible = false
			flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(flash)
			_gun_flash.append(flash)


func _gun_z(g: int) -> float:
	var n: int = GUNS[kind]
	var length: float = LENGTH[kind]
	return lerpf(length * 0.28, -length * 0.3, (g + 0.5) / float(n))


## Where it is and which way it faces at this time of the night.
func place_at(elapsed: float, delta: float) -> void:
	if fallen:
		return
	visible = hidden_until < 0.0 or elapsed >= hidden_until
	var xf: Transform3D = route.call(elapsed)
	if kind == KIND_MERCHANT:
		var was := transform.origin
		transform = xf
		velocity = (xf.origin - was) / maxf(delta, 0.001) if delta > 0.0 else Vector3.ZERO
		if velocity.length() > MAX_SPEED:
			velocity = Vector3.ZERO # a jump in the clock, not a ship going that fast
		return
	# A gentle roll into its turns, and a slow bob, so it floats rather than slides.
	var ahead: Transform3D = route.call(elapsed + 0.5)
	var turn := wrapf(ahead.basis.get_euler().y - xf.basis.get_euler().y, -PI, PI)
	_roll = lerpf(_roll, clampf(-turn * 2.2, -0.16, 0.16), minf(1.0, delta * 1.5))
	var bob := sin(elapsed * 0.7 + index * 1.3) * 0.25
	var before := transform.origin
	transform = Transform3D(xf.basis * Basis(Vector3(0, 0, 1), _roll), xf.origin + Vector3(0, bob, 0))
	velocity = (transform.origin - before) / maxf(delta, 0.001) if delta > 0.0 else Vector3.ZERO
	if velocity.length() > MAX_SPEED:
		velocity = Vector3.ZERO # a jump in the clock, not a ship going that fast
	_last = transform
	if _ladder:
		_ladder.visible = ladder_down
	for i in _props.size():
		_props[i].rotation.z += delta * 14.0 * (1.0 if i % 2 == 0 else -1.0)
	_aim_beam(delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			for f in _gun_flash:
				f.visible = false


## Holds the searchlight on a spot for a while (a broadside's mark), then lets it sweep again.
func spot(at: Vector3, seconds: float) -> void:
	_hold_aim = at
	_hold_left = seconds


## The searchlight's beam from its lens to where it is aimed: ahead and down, swept slowly to either side,
## or held on a spot; its pool of light where it meets the ground.
func _aim_beam(delta: float) -> void:
	if _beam_pivot == null:
		return
	_beam_sweep += delta
	var w := get_parent()
	var fwd := global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := Vector3(fwd.z, 0, -fwd.x)
	var want := global_position + fwd * (34.0 + 12.0 * sin(_beam_sweep * 0.31 + index)) + side * (26.0 * sin(_beam_sweep * 0.23 + index * 2.0))
	if _hold_left > 0.0:
		_hold_left -= delta
		want = _hold_aim
	if w and w.has_method("ground_at") and _hold_left <= 0.0:
		want.y = w.ground_at(want)
	_aim = want if _aim == Vector3.INF else _aim.lerp(want, minf(1.0, delta * 1.6))
	if w and w.get("daylight"):
		_beam_pivot.visible = false # nobody lights a lamp at noon
		_pool.visible = false
		return
	var from := _beam_pivot.global_position
	var to := _aim - from
	var reach := to.length()
	if reach < 0.5:
		return
	var dir := to / reach
	var dist := minf(reach, BEAM_REACH)
	_beam_pivot.global_basis = Basis(Quaternion(Vector3.DOWN, dir))
	_beam_holder.scale = Vector3.ONE * dist
	_pool.visible = visible and reach <= BEAM_REACH
	if _pool.visible:
		var radius := BEAM_SPREAD * dist * 1.15
		_pool.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(radius * 2.0, radius * 2.0, 1.0)), from + dir * dist + Vector3(0, 0.25, 0))


## The deck's frame in the world: what CampanaWar turns a rider's deck position into a place with.
func deck_transform() -> Transform3D:
	return transform


## Where a rider may stand, in the deck's own frame: inside the rails, off the bowsprit, and (on an
## airship) clear of the stern cabin.
## Keeps a place on the walkable deck: from the stern cabin (or the merchant's poop) right up into the
## bow, between the rails as the hull narrows there, and round the masts.
func deck_clamp(at: Vector3) -> Vector3:
	var length: float = LENGTH[kind]
	var half: float = BEAM[kind] * 0.5
	var merchant := kind == KIND_MERCHANT
	var z := clampf(at.z, -length * (0.34 if merchant else 0.27), length * (0.465 if merchant else 0.455))
	var t := z / length + 0.5
	var w := half * (1.0 - pow(absf(t * 2.0 - 1.0), 2.0) * 0.65) - 0.42 if merchant else half * (1.0 - pow(absf(t * 2.0 - 1.0), 2.2) * 0.7) * 0.95 - 0.45
	var out := Vector3(clampf(at.x, -maxf(w, 0.2), maxf(w, 0.2)), 0.0, z)
	if merchant:
		for mast_z: float in [length * 0.18, -length * 0.14]:
			var off := Vector2(out.x, out.z - mast_z)
			if off.length() < 0.5:
				off = (off if off.length() > 0.01 else Vector2(1, 0)).normalized() * 0.5
				out = Vector3(off.x, 0.0, mast_z + off.y)
	return out


## Whether a place in the deck's frame is on the deck (for someone stepping aboard from the stage).
func on_deck(local: Vector3) -> bool:
	var length: float = LENGTH[kind]
	var half: float = BEAM[kind] * 0.5
	return absf(local.z) < length * 0.4 and absf(local.x) < half * 0.92 and local.y > -0.8 and local.y < 1.8


## Where Vespers' ladder hangs, in its own frame: its top (at the rail) and its foot.
func ladder_top() -> Vector3:
	return Vector3(BEAM[kind] * 0.5 * 0.85 + LADDER_OUT, 0.2, 0.0)


func ladder_foot() -> Vector3:
	return ladder_top() + Vector3(0, -LADDER_LENGTH, 0)


## The guns fire down one side (the side nearer `at`): flashes all along it.
func fire_broadside(at: Vector3) -> void:
	var local := to_local(at)
	var side := 1.0 if local.x > 0.0 else -1.0
	var n: int = GUNS[kind]
	for i in _gun_flash.size():
		var on_side := (i < n and side < 0.0) or (i >= n and side > 0.0)
		_gun_flash[i].visible = on_side
	_flash_left = 0.22


## Where a gun's muzzle is, in the world, on the side nearer `at`.
func muzzle(at: Vector3, which: int) -> Vector3:
	var local := to_local(at)
	var side := 1.0 if local.x > 0.0 else -1.0
	return to_global(Vector3(side * (BEAM[kind] * 0.5 + 1.2), -1.0, _gun_z(which % maxi(1, GUNS[kind]))))


# --- The model ---------------------------------------------------------------------------------

static func pool_material() -> StandardMaterial3D:
	if _pool_material == null:
		_pool_material = StandardMaterial3D.new()
		_pool_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pool_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pool_material.albedo_texture = load("res://assets/sprites/glow.png")
		_pool_material.albedo_color = Color(1.0, 0.86, 0.6, 0.55)
		_pool_material.disable_fog = true
	return _pool_material


static func beam_material() -> StandardMaterial3D:
	if _beam_material == null:
		_beam_material = StandardMaterial3D.new()
		_beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_beam_material.albedo_color = Color(1.0, 0.88, 0.62, 0.09)
		_beam_material.disable_fog = true
	return _beam_material


static func flash_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = load("res://assets/sprites/glow.png")
	m.albedo_color = Color(1.0, 0.7, 0.3, 1.0)
	m.disable_fog = true
	return m


static func hull_mesh(ship: int) -> Mesh:
	var key := "hull%d" % ship
	if _meshes.has(key):
		return _meshes[key]
	var l := LowPoly.new()
	var length: float = LENGTH[ship]
	var half: float = BEAM[ship] * 0.5
	var up: float = ENVELOPE_UP[ship]
	# The hull: sections tapering to the bow and stern, strakes of dark oak, a brass rubbing strake.
	var sections := 9
	for i in sections:
		var t := (i + 0.5) / sections
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var taper := 1.0 - pow(absf(t * 2.0 - 1.0), 2.2) * 0.7
		var w := half * 2.0 * taper
		var deep := 2.4 * (1.0 - pow(absf(t * 2.0 - 1.0), 3.0) * 0.5)
		l.box(Vector3(0, -deep * 0.5, z), Vector3(w, deep, length / sections + 0.02), HULL if i % 2 == 0 else HULL.darkened(0.07))
		l.box(Vector3(0, -deep - 0.15, z), Vector3(w * 0.45, 0.3, length / sections + 0.02), HULL_DARK)
		l.box(Vector3(w * 0.5 + 0.03, -0.55, z), Vector3(0.08, 0.12, length / sections + 0.02), BRASS)
		l.box(Vector3(-w * 0.5 - 0.03, -0.55, z), Vector3(0.08, 0.12, length / sections + 0.02), BRASS)
		l.box(Vector3(w * 0.5 + 0.02, -1.4, z), Vector3(0.06, 0.08, length / sections + 0.02), HULL_DARK)
		l.box(Vector3(-w * 0.5 - 0.02, -1.4, z), Vector3(0.06, 0.08, length / sections + 0.02), HULL_DARK)
	# The deck, its planks, and the rails with brass posts. The deck stands a little proud of the hull's
	# top, following its taper section by section (it once lay flush with it, one long slab: the two
	# fought over every pixel, in stripes; Mario, 21 Dec: "airship ground texture").
	for i in sections:
		var t := (i + 0.5) / sections
		if absf(t * 2.0 - 1.0) > 0.92:
			continue
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var w := half * 2.0 * (1.0 - pow(absf(t * 2.0 - 1.0), 2.2) * 0.7)
		l.box(Vector3(0, 0.012 * (i % 2), z), Vector3(w * 0.96, 0.1, length / sections + 0.05), DECK if i % 2 == 0 else DECK.darkened(0.04))
		for k in range(-2, 3):
			l.box(Vector3(k * w * 0.19, 0.062, z), Vector3(0.035, 0.03, length / sections + 0.02), DECK.darkened(0.3))
	var posts := int(length / 2.5)
	for i in posts + 1:
		var z := lerpf(-length * 0.43, length * 0.43, float(i) / posts)
		var t := (z / length) + 0.5
		var w := half * (1.0 - pow(absf(t * 2.0 - 1.0), 2.2) * 0.7) * 0.95
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(side * w, 0.5, z), Vector3(0.08, 1.0, 0.08), BRASS_DARK)
	for side: float in [-1.0, 1.0]:
		l.box(Vector3(side * half * 0.9, 1.0, 0), Vector3(0.1, 0.08, length * 0.8), BRASS)
	# The bowsprit, and at its foot the figurehead: a bronze bell.
	l.prism(Vector3(0, 0.3, length * 0.48), Vector3(0, 1.6, length * 0.5 + 4.0), 0.14, 0.06, 6, HULL_DARK)
	CampanaBuilder.bell(l, Vector3(0, 0.6, length * 0.52), 0.8, BRONZE)
	# The stern cabin, its windows lit, and the wheel.
	l.box(Vector3(0, 1.1, -length * 0.36), Vector3(half * 1.4, 2.2, length * 0.14), HULL)
	l.box(Vector3(0, 2.3, -length * 0.36), Vector3(half * 1.55, 0.2, length * 0.16), HULL_DARK)
	l.prism(Vector3(0, 1.0, -length * 0.27), Vector3(0, 1.0, -length * 0.26), 0.55, 0.55, 8, BRASS_DARK)
	lantern_fittings(l, ship)
	# The gas envelope: canvas panels bound in brass rings, long and plump, with its tail fins.
	var env_l := length * 0.55
	var env_r := half * 1.05 + 1.2
	var rings := 10
	for i in rings:
		var t0 := float(i) / rings
		var t1 := float(i + 1) / rings
		var z0 := lerpf(-env_l, env_l * 0.9, t0)
		var z1 := lerpf(-env_l, env_l * 0.9, t1)
		var r0 := env_r * sqrt(maxf(0.04, 1.0 - pow(t0 * 2.0 - 1.0, 2.0)))
		var r1 := env_r * sqrt(maxf(0.04, 1.0 - pow(t1 * 2.0 - 1.0, 2.0)))
		l.prism(Vector3(0, up, z0), Vector3(0, up, z1), r0, r1, 14, [IVORY, IVORY_B, HULL][i % 3] if ship != KIND_FERRY else IVORY if i % 2 == 0 else IVORY_B)
		if i > 0:
			l.prism(Vector3(0, up, z0 - 0.08), Vector3(0, up, z0 + 0.08), r0 + 0.06, r0 + 0.06, 14, BRASS)
	l.ovoid(Vector3(0, up, env_l * 0.9), Vector3(env_r * 0.42, env_r * 0.42, 1.4), HULL, HULL_DARK, 4, 12)
	l.ovoid(Vector3(0, up, -env_l), Vector3(env_r * 0.25, env_r * 0.25, 0.9), IVORY_B, IVORY_B, 3, 10)
	# A spine of brass along its top, and the Armada's colours painted along its flank.
	l.box(Vector3(0, up + env_r - 0.05, 0), Vector3(0.24, 0.16, env_l * 1.6), BRASS)
	for side: float in [-1.0, 1.0]:
		l.box(Vector3(side * env_r * 0.98, up, env_l * 0.1), Vector3(0.06, env_r * 0.35, env_l * 0.9), HULL_DARK)
	# The tail fins: canvas on brass frames, a rudder upright and the planes either side.
	for fin: Vector3 in [Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var root := Vector3(0, up, -env_l * 0.75) + fin * env_r * 0.5
		var tip := Vector3(0, up, -env_l * 1.05) + fin * env_r * 1.25
		var lead := Vector3(0, up, -env_l * 0.55) + fin * env_r * 0.55
		l.gable(root, tip, lead, HULL)
		l.gable(root, Vector3(0, up, -env_l * 1.1) + fin * env_r * 0.6, tip, IVORY)
		l.prism(lead, tip, 0.06, 0.06, 4, BRASS)
	# Rigging: the envelope held down to the rails by lines, and the struts of the propeller pods.
	for i in 5:
		var z := lerpf(-length * 0.35, length * 0.35, i / 4.0)
		for side: float in [-1.0, 1.0]:
			l.prism(Vector3(side * half * 0.85, 1.0, z), Vector3(side * env_r * 0.7, up - env_r * 0.7, z * 0.9), 0.03, 0.03, 3, HULL_DARK)
	for side: float in [-1.0, 1.0]:
		var pod := Vector3(side * (half + 2.6), POD_Y, -length * 0.12)
		l.prism(Vector3(side * half * 0.8, -1.2, -length * 0.12), pod, 0.14, 0.12, 6, IRON)
		l.prism(pod + Vector3(0, 0, 1.6), pod + Vector3(0, 0, -1.4), 0.55, 0.65, 10, BRASS)
		l.prism(pod + Vector3(0, 0, 1.6), pod + Vector3(0, 0, 2.2), 0.55, 0.1, 10, BRASS_DARK)
		if ship == KIND_FLAG:
			var fore := Vector3(side * (half + 2.6), POD_Y, length * 0.2)
			l.prism(Vector3(side * half * 0.8, -1.2, length * 0.2), fore, 0.14, 0.12, 6, IRON)
			l.prism(fore + Vector3(0, 0, 1.6), fore + Vector3(0, 0, -1.4), 0.55, 0.65, 10, BRASS)
	# The guns, bronze barrels out of their ports along each flank.
	var n: int = GUNS[ship]
	for g in n:
		var z := lerpf(length * 0.28, -length * 0.3, (g + 0.5) / float(n))
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(side * half * 0.98, -1.0, z), Vector3(0.1, 0.7, 0.8), IRON)
			l.prism(Vector3(side * half * 0.9, -1.0, z), Vector3(side * (half + 1.1), -1.0, z), 0.2, 0.15, 8, BRONZE)
	# The searchlight's housing under the bow.
	l.prism(Vector3(0, -2.0, length * 0.42), Vector3(0, -2.6, length * 0.42), 0.5, 0.42, 10, BRASS_DARK)
	# The pennant on its staff at the stern.
	l.prism(Vector3(0, 2.4, -length * 0.42), Vector3(0, 5.5, -length * 0.42), 0.05, 0.04, 4, HULL_DARK)
	l.gable(Vector3(0, 5.4, -length * 0.42), Vector3(0, 4.6, -length * 0.42), Vector3(0.5, 5.1, -length * 0.42 - 3.0), ARMADA_BLUE) # (blown to one side, out of the fin's plane)
	if ship == KIND_FERRY:
		# The rope ladder, rolled at the rail amidships on the starboard side (the ladder's own node hangs).
		l.prism(Vector3(half * 0.85, 0.2, -0.6), Vector3(half * 0.85, 0.2, 0.6), 0.22, 0.22, 6, CANVAS.darkened(0.35))
		# The swivel guns on their posts at the bow, one each side.
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(side * half * 0.62, 0.55, length * 0.3), Vector3(0.18, 1.1, 0.18), IRON)
			l.prism(Vector3(side * half * 0.62, 1.15, length * 0.3 - 0.6), Vector3(side * half * 0.62, 1.2, length * 0.3 + 0.9), 0.14, 0.11, 8, BRONZE)
	_refit(l, ship, length, half, up, env_l, env_r)
	var m := l.commit()
	_meshes[key] = m
	return m


## What makes them the Magitechian Navy's: a gold prow like a swallow's beak with a crystal held in it, crescent sails
## swept back from the hull and the envelope, a hoop round each engine, and a great open ring astern.
static func _refit(l: LowPoly, ship: int, length: float, half: float, up: float, env_l: float, env_r: float) -> void:
	var gold := MagitechLook.GOLD
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(s * half * 0.3, -1.6, length * 0.4), Vector3(s * half * 0.34, -0.9, length * 0.52), Vector3(s * half * 0.2, 0.5, length * 0.6), Vector3(0, 1.9, length * 0.66)], 0.3, gold)
		# Crescent sails: from the hull's side out and back, ivory between two gold spars.
		for deck: Array in [[-1.2, -0.06, 1.0], [-1.9, -0.24, 0.7]]:
			var root := Vector3(s * half * 0.95, deck[0], length * float(deck[1]))
			var big: float = float(deck[2]) * length * 0.2
			var tip := root + Vector3(s * big * 1.25, big * 0.35, -big * 0.9)
			var back := root + Vector3(s * big * 0.2, 0.0, -big * 0.95)
			# (two sheets a hand apart: in one plane they fought for every pixel)
			var under := (tip - root).cross(back - root).normalized() * 0.05
			under *= signf(-under.y)
			l.gable(root, tip, back, IVORY)
			l.gable(back + under, root + under, tip + under, HULL)
			MagitechLook.vane(l, [root, root.lerp(tip, 0.5) + Vector3(0, big * 0.12, big * 0.2), tip, tip + Vector3(s * 0.2, 0.7, -1.2)], 0.16, gold)
		# And from the envelope's flanks.
		var high := Vector3(s * env_r * 0.95, up + env_r * 0.25, env_l * 0.28)
		var far := high + Vector3(s * env_r * 0.9, env_r * 0.75, -env_l * 0.62)
		l.gable(high, far, high + Vector3(0, -0.2, -env_l * 0.55), HULL)
		MagitechLook.vane(l, [high, high.lerp(far, 0.55) + Vector3(0, env_r * 0.16, 1.0), far], 0.17, gold)
		MagitechLook.ring(l, Vector3(s * (half + 2.6), POD_Y, -length * 0.12), Vector3.BACK, 1.05, 0.1, gold, 14)
	# A crest along the top, and the ring astern that nothing turns.
	MagitechLook.vane(l, [Vector3(0, up + env_r * 0.8, env_l * 0.6), Vector3(0, up + env_r + 0.9, env_l * 0.1), Vector3(0, up + env_r + 1.7, -env_l * 0.4), Vector3(0, up + env_r + 1.4, -env_l * 0.95)], 0.32, gold)
	MagitechLook.ring(l, Vector3(0, up, -env_l * 1.16), Vector3.BACK, env_r * 0.95, 0.16, gold, 22)
	MagitechLook.ring(l, Vector3(0, up, env_l * 0.96), Vector3.BACK, env_r * 0.5, 0.13, gold, 16)
	if ship == KIND_FLAG: # the flagship wears a crown of rays about its bow
		for k in 8:
			var a := TAU * k / 8.0
			var way := Vector3(cos(a), sin(a), 0)
			MagitechLook.vane(l, [Vector3(0, up, env_l * 0.94) + way * env_r * 0.52, Vector3(0, up, env_l * 0.86) + way * env_r * (1.25 if k % 2 == 0 else 1.0)], 0.2, MagitechLook.PALE)


## A rope ladder: two ropes and wooden rungs, hanging LADDER_LENGTH down from its top.
static func ladder_mesh() -> Mesh:
	if _meshes.has("ladder"):
		return _meshes["ladder"]
	var l := LowPoly.new()
	for side: float in [-0.3, 0.3]:
		l.prism(Vector3(0, 0, side), Vector3(0, -LADDER_LENGTH, side), 0.03, 0.03, 4, CANVAS.darkened(0.35))
	var y := -0.4
	while y > -LADDER_LENGTH:
		l.box(Vector3(0, y, 0), Vector3(0.06, 0.05, 0.66), OAK)
		y -= 0.4
	var m := l.commit()
	_meshes["ladder"] = m
	return m


## The merchant ship from Selvaria: a stout two-masted trader, square sails patched and full, its hull
## tarred, a lantern at its stern. Its deck is at y 0 (its waterline about 2 m below).
static func merchant_mesh() -> Mesh:
	if _meshes.has("merchant"):
		return _meshes["merchant"]
	var l := LowPoly.new()
	var length: float = LENGTH[KIND_MERCHANT]
	var half: float = BEAM[KIND_MERCHANT] * 0.5
	var sections := 9
	for i in sections:
		var t := (i + 0.5) / sections
		var z := lerpf(-length * 0.5, length * 0.5, t)
		var taper := 1.0 - pow(absf(t * 2.0 - 1.0), 2.0) * 0.65
		var w := half * 2.0 * taper
		var deep := 3.2 * (1.0 - pow(absf(t * 2.0 - 1.0), 3.0) * 0.4)
		l.box(Vector3(0, -deep * 0.5 + 0.3, z), Vector3(w, deep, length / sections + 0.02), Color(0.2, 0.15, 0.1) if i % 2 == 0 else Color(0.24, 0.18, 0.11))
		l.box(Vector3(w * 0.5 + 0.02, 0.6, z), Vector3(0.1, 0.5, length / sections + 0.02), OAK)
		l.box(Vector3(-w * 0.5 - 0.02, 0.6, z), Vector3(0.1, 0.5, length / sections + 0.02), OAK)
	l.box(Vector3(0, -0.06, 0), Vector3(half * 1.9, 0.12, length * 0.92), DECK)
	# The raised poop at the stern, and the bowsprit.
	l.box(Vector3(0, 0.6, -length * 0.42), Vector3(half * 1.6, 1.2, length * 0.14), OAK_DARK)
	l.prism(Vector3(0, 0.6, length * 0.46), Vector3(0, 2.4, length * 0.5 + 5.0), 0.16, 0.07, 6, OAK_DARK)
	# Two masts, their yards and full square sails, patched; the rigging down to the rails.
	for mast_z: float in [length * 0.18, -length * 0.14]:
		var high := 15.0 if mast_z > 0.0 else 13.0
		l.prism(Vector3(0, 0, mast_z), Vector3(0, high, mast_z), 0.22, 0.14, 8, OAK_DARK)
		for k in 2:
			var y := high * (0.48 + k * 0.32)
			var w := half * (2.6 - k * 0.7)
			l.prism(Vector3(-w, y, mast_z), Vector3(w, y, mast_z), 0.08, 0.08, 5, OAK_DARK)
			var drop := high * 0.28
			var a := Vector3(-w * 0.95, y - 0.1, mast_z + 0.2)
			var b := Vector3(w * 0.95, y - 0.1, mast_z + 0.2)
			var c := Vector3(w * 0.85, y - drop, mast_z + 0.9)
			var d := Vector3(-w * 0.85, y - drop, mast_z + 0.9)
			l.gable(a, b, c, CANVAS)
			l.gable(a, c, d, CANVAS_B)
			l.box((a + c) * 0.5 + Vector3(w * 0.3, 0, 0.05), Vector3(0.9, 0.8, 0.02), Color(0.55, 0.32, 0.22))
		for side: float in [-1.0, 1.0]:
			l.prism(Vector3(side * half * 0.95, 0.8, mast_z - 1.5), Vector3(0, high * 0.9, mast_z), 0.025, 0.025, 3, OAK_DARK)
			l.prism(Vector3(side * half * 0.95, 0.8, mast_z + 1.5), Vector3(0, high * 0.9, mast_z), 0.025, 0.025, 3, OAK_DARK)
	lantern_fittings(l, KIND_MERCHANT)
	# Selvaria's green pennant at the masthead: the ship has come from there.
	l.gable(Vector3(0, 15.0, length * 0.18), Vector3(0, 14.3, length * 0.18), Vector3(0, 14.7, length * 0.18 - 3.0), Color(0.3, 0.5, 0.25))
	var m := l.commit()
	_meshes["merchant"] = m
	return m


## Every lamp of a ship, each where the hull holds it (lantern_fittings draws what holds them): the
## bow lantern hung under the bowsprit, the stern lantern on its post, the cabin's lit windows in its
## walls, the red and green lights on the rails, and on an airship the searchlight's lens.
static func lamps_mesh(ship: int) -> Mesh:
	var key := "lamps%d" % ship
	if _meshes.has(key):
		return _meshes[key]
	var l := LowPoly.new()
	var length: float = LENGTH[ship]
	var half: float = BEAM[ship] * 0.5
	var bow := bow_lantern(ship)
	var stern := stern_lantern(ship)
	for at: Vector3 in [bow, stern]:
		l.box(at, Vector3(0.22, 0.3, 0.22), LAMP if at == bow else Color(1.0, 0.62, 0.38))
	if ship == KIND_MERCHANT:
		# The poop's two windows, in its front.
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(side * half * 0.4, 0.65, -length * 0.35 + 0.02), Vector3(0.5, 0.4, 0.04), LAMP)
	else:
		# The stern cabin's windows: three down each side, two in its front.
		var cabin_half := half * 0.7
		for side: float in [-1.0, 1.0]:
			for k in 3:
				l.box(Vector3(side * (cabin_half + 0.02), 1.3, -length * 0.4 + k * length * 0.04), Vector3(0.04, 0.55, 0.45), LAMP)
			l.box(Vector3(side * cabin_half * 0.45, 1.3, -length * 0.29 + 0.02), Vector3(0.55, 0.55, 0.04), LAMP)
		l.prism(Vector3(0, LENS_Y + 0.05, length * 0.42), Vector3(0, LENS_Y - 0.02, length * 0.42), 0.4, 0.4, 10, Color(1.0, 0.95, 0.8))
	if ship != KIND_MERCHANT: # what drives them: a crystal in the prow, one in each engine, a line of light along the keel
		var light := MagitechLook.CRYSTAL
		MagitechLook.gem(l, Vector3(0, 0.1, length * 0.58), Vector3(0, 0.6, 1), 2.6, 0.42, light)
		for side: float in [-1.0, 1.0]:
			var pod := Vector3(side * (half + 2.6), POD_Y, -length * 0.12)
			l.prism(pod + Vector3(0, 0, -1.42), pod + Vector3(0, 0, -2.6), 0.5, 0.0, 8, light)
			l.box(Vector3(side * half * 0.42, -2.35, 0), Vector3(0.14, 0.1, length * 0.56), light)
		var up_: float = ENVELOPE_UP[ship]
		var r_ := half * 1.05 + 1.2
		MagitechLook.gem(l, Vector3(0, up_, -length * 0.55 * 1.16), Vector3.UP, r_ * 1.1, r_ * 0.2, light)
	# Red to port, green to starboard, on the rail posts amidships.
	for side: float in [-1.0, 1.0]:
		l.box(rail_light(ship, side), Vector3(0.14, 0.16, 0.14), Color(0.5, 1.0, 0.5) if side > 0 else Color(1.0, 0.35, 0.3))
	var m := l.commit()
	_meshes[key] = m
	return m


## Where a ship's bow lantern hangs: under its bowsprit, a third of the way out.
static func bow_lantern(ship: int) -> Vector3:
	var length: float = LENGTH[ship]
	var from := Vector3(0, 0.6, length * 0.46) if ship == KIND_MERCHANT else Vector3(0, 0.3, length * 0.48)
	var to := Vector3(0, 2.4, length * 0.5 + 5.0) if ship == KIND_MERCHANT else Vector3(0, 1.6, length * 0.5 + 4.0)
	return from.lerp(to, 0.35) + Vector3(0, -0.55, 0)


## Where its stern lantern stands: on a post on the cabin's roof (an airship's) or the poop (the merchant's).
static func stern_lantern(ship: int) -> Vector3:
	var length: float = LENGTH[ship]
	if ship == KIND_MERCHANT:
		return Vector3(0, 2.35, -length * 0.47)
	return Vector3(0, 3.2, -length * 0.41)


## Where its side lights stand, on the rail amidships.
static func rail_light(ship: int, side: float) -> Vector3:
	var length: float = LENGTH[ship]
	var half: float = BEAM[ship] * 0.5
	var z := length * 0.1
	var t := (z / length) + 0.5
	var w := half * (1.0 - pow(absf(t * 2.0 - 1.0), 2.2) * 0.7) * 0.95
	if ship == KIND_MERCHANT:
		w = half * (1.0 - pow(absf(t * 2.0 - 1.0), 2.0) * 0.65) + 0.02
		return Vector3(side * w, 0.98, z)
	return Vector3(side * w, 1.12, z)


## What holds a ship's lanterns: the bow lantern's hanger from the bowsprit and its iron cap, and the
## stern lantern's post and cap.
static func lantern_fittings(l: LowPoly, ship: int) -> void:
	var bow := bow_lantern(ship)
	l.prism(bow + Vector3(0, 0.55, 0), bow + Vector3(0, 0.2, 0), 0.02, 0.02, 3, IRON)
	l.prism(bow + Vector3(0, 0.15, 0), bow + Vector3(0, 0.26, 0), 0.17, 0.06, 6, IRON)
	l.box(bow + Vector3(0, -0.17, 0), Vector3(0.28, 0.05, 0.28), IRON)
	var stern := stern_lantern(ship)
	var base_y := 1.2 if ship == KIND_MERCHANT else 2.4
	l.prism(Vector3(stern.x, base_y, stern.z), stern + Vector3(0, -0.17, 0), 0.04, 0.04, 4, IRON)
	l.prism(stern + Vector3(0, 0.15, 0), stern + Vector3(0, 0.3, 0), 0.17, 0.06, 6, IRON)
	l.box(stern + Vector3(0, -0.17, 0), Vector3(0.28, 0.05, 0.28), IRON)


static func propeller_mesh(ship: int) -> Mesh:
	var key := "prop%d" % ship
	if _meshes.has(key):
		return _meshes[key]
	var l := LowPoly.new()
	var r := 1.6 if ship != KIND_FLAG else 2.0
	l.prism(Vector3(0, 0, -0.2), Vector3(0, 0, 0.2), 0.2, 0.2, 8, BRASS)
	for k in 4:
		var a := TAU * k / 4.0
		l.box(Vector3(cos(a), sin(a), 0) * r * 0.5, Vector3(r, 0.32, 0.05), OAK_DARK, Vector3(18.0, 0, rad_to_deg(a)))
	var m := l.commit()
	_meshes[key] = m
	return m

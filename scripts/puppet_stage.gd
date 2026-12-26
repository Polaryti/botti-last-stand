class_name PuppetStage
extends Node3D
## What moves in Titella and is nobody (docs/TITELLA.md): the great cross over the house and every thread that hangs
## from it, the light that chooses, the footlights, the golden scissors, the tangles, the sandbags and the needles.
## Drawn on each phone from what PuppetNight says.

const HEIGHTS := [43.0, 36.0, 29.0] # of the cross, by the act
const MIDDLE := Vector3(0, 0, 4)
const FALL_TIME := 3.4
const RESTS := 13.4 # on the broken walls
const THREADS := 128
const NEEDLES := 14
const NEEDLE_SPEED := 46.0
const TONE := Color(1.0, 0.72, 0.5)
const RED := Color(1.0, 0.36, 0.28)
const WOOD := Color(0.36, 0.2, 0.12)
const WOOD_PALE := Color(0.52, 0.32, 0.19)
const GOLD := Color(0.93, 0.68, 0.24)
const GOLD_DARK := Color(0.55, 0.36, 0.12)
## Where threads are made fast to it, in its own frame.
const FASTS := [Vector3(-15, 0, -8), Vector3(15, 0, -8), Vector3(0, 0, 21), Vector3(-10, 0, 10), Vector3(10, 0, 10), Vector3(0, 0, -21), Vector3(-5, 0, 0), Vector3(5, 0, 0)]

var night: PuppetNight
var world: World
var cross: Node3D
var _threads: MultiMesh
var _count := 0
var _cone: MeshInstance3D
var _cone_look: ShaderMaterial
var _spot: SpotLight3D
var _feet: Array[Node3D] = []
var _row: OmniLight3D
var _scissors: Node3D
var _held: Node3D
var _needles: Array[Dictionary] = []
var _bags: Array[Dictionary] = []
var _loops: Array[Dictionary] = []
var _curtain: MeshInstance3D
var _falling := -1.0
var _closing := -1.0
var _at := Vector3.ZERO # what the light is on, following
var _lamp := 1.0
var _jolt := 0.0


func _init(rule: PuppetNight) -> void:
	night = rule
	world = rule.world
	name = "Stage"


func _ready() -> void:
	cross = Node3D.new()
	add_child(cross)
	var wood := MeshInstance3D.new()
	wood.mesh = _cross_mesh()
	wood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cross.add_child(wood)
	cross.position = MIDDLE + Vector3.UP * HEIGHTS[0]
	_threads = MultiMesh.new()
	_threads.transform_format = MultiMesh.TRANSFORM_3D
	_threads.use_colors = true
	_threads.use_custom_data = true
	_threads.mesh = _ribbon()
	_threads.instance_count = THREADS
	_threads.visible_instance_count = 0
	var strung := MultiMeshInstance3D.new()
	strung.multimesh = _threads
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/thread.gdshader")
	strung.material_override = look
	strung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strung.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 80, 120))
	add_child(strung)
	_cone = MeshInstance3D.new()
	_cone.mesh = _cone_mesh()
	_cone_look = ShaderMaterial.new()
	_cone_look.shader = load("res://assets/shaders/limelight.gdshader")
	_cone.material_override = _cone_look
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.visible = false
	add_child(_cone)
	_spot = SpotLight3D.new()
	_spot.light_color = Color(1.0, 0.9, 0.7)
	_spot.spot_range = 40.0
	_spot.spot_angle = 9.0
	_spot.spot_attenuation = 0.4
	_spot.light_energy = 0.0
	_spot.visible = false
	add_child(_spot)
	_row = OmniLight3D.new()
	_row.position = Vector3(0, TitellaLand.STAGE + 1.0, TitellaLand.STAGE_TO - 1.8)
	_row.light_color = Color(1.0, 0.76, 0.42)
	_row.omni_range = 13.0
	_row.omni_attenuation = 1.1
	_row.light_energy = 0.0
	add_child(_row)
	_scissors = _scissors_node(1.0)
	_scissors.visible = false
	add_child(_scissors)
	_held = _scissors_node(0.42)
	_held.visible = false
	add_child(_held)
	for k in NEEDLES:
		var mi := MeshInstance3D.new()
		mi.mesh = _needle_mesh()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_needles.append({"node": mi, "left": 0.0, "dir": Vector3.ZERO, "from": Vector3.ZERO})


# --- What it is made of -------------------------------------------------------------------------------------

## A ribbon a metre tall and a metre wide: the shader makes a thread of it.
static func _ribbon() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(c)
		st.set_color(Color.WHITE)
		st.add_vertex(Vector3(c.x - 0.5, c.y, 0))
	return st.commit()


static func _cone_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 22
	for k in SIDES:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var a := TAU * (k + c.x) / SIDES
			st.set_uv(Vector2((k + c.x) / SIDES, c.y))
			st.set_normal(Vector3(cos(a), 0, sin(a)))
			st.add_vertex(Vector3(cos(a), 0, sin(a)) * lerpf(0.09, 1.0, c.y) + Vector3.DOWN * c.y)
	return st.commit()


## The control of a marionette as long as the house: the great beam, the arms across it, the bow at its head.
static func _cross_mesh() -> ArrayMesh:
	var l := LowPoly.new()
	l.box(Vector3.ZERO, Vector3(2.6, 1.7, 46.0), WOOD)
	l.box(Vector3(0, 0.95, 0), Vector3(1.7, 0.4, 45.0), WOOD_PALE)
	for z: float in [-8.0, 10.0]:
		var half := 15.5 if z < 0.0 else 10.8
		l.box(Vector3(0, 1.6, z), Vector3(half * 2.0, 1.4, 2.2), WOOD.lightened(0.05))
		l.box(Vector3(0, 2.4, z), Vector3(half * 2.0 - 1.0, 0.36, 1.4), WOOD_PALE)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * (half - 0.4), 1.6, z), Vector3(s * (half + 1.3), 1.6, z), 1.25, 0.7, 8, GOLD_DARK)
			l.ovoid(Vector3(s * (half + 1.6), 1.6, z), Vector3(0.9, 0.9, 0.9), GOLD, GOLD_DARK, 5, 9)
			for k in 3: # bands of iron
				l.box(Vector3(s * (3.0 + k * (half - 4.0) / 3.0), 1.6, z), Vector3(0.6, 1.6, 2.4), Color(0.18, 0.17, 0.2))
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(0, 0, s * 22.6), Vector3(0, 0, s * 24.6), 1.6, 0.8, 8, GOLD_DARK)
		l.ovoid(Vector3(0, 0, s * 25.0), Vector3(1.1, 1.1, 1.1), GOLD, GOLD_DARK, 5, 9)
	MagitechLook.ring(l, Vector3(0, 3.6, 0), Vector3.RIGHT, 2.6, 0.42, GOLD_DARK, 20) # what it was hung up by
	for k in 9:
		var z := -20.0 + k * 5.0
		l.box(Vector3(0, 0, z), Vector3(2.8, 1.9, 0.5), Color(0.18, 0.17, 0.2))
	for f: Vector3 in FASTS:
		MagitechLook.ring(l, f + Vector3(0, -1.0 if absf(f.x) < 1.0 else 0.4, 0), Vector3.RIGHT, 0.7, 0.16, GOLD, 10)
	return l.commit()


static func _needle_mesh() -> ArrayMesh:
	var l := LowPoly.new()
	l.prism(Vector3(0, 0, 0.0), Vector3(0, 0, -0.95), 0.028, 0.002, 6, Color(0.95, 0.96, 1.0))
	MagitechLook.ring(l, Vector3(0, 0, 0.07), Vector3.RIGHT, 0.055, 0.014, GOLD, 8)
	return l.commit()


static func _scissors_node(size: float) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * size
	for s: float in [-1.0, 1.0]:
		var half := MeshInstance3D.new()
		var l := LowPoly.new()
		l.gable(Vector3(-0.05, 0.0, 0.012 * s), Vector3(0.06, 0.0, 0.012 * s), Vector3(0.0, 0.78, 0.012 * s), GOLD)
		l.gable(Vector3(0.06, 0.0, 0.012 * s), Vector3(-0.05, 0.0, 0.012 * s), Vector3(0.0, 0.78, 0.012 * s), GOLD.lightened(0.2))
		l.prism(Vector3(0, 0.02, 0.012 * s), Vector3(-0.1 * s, -0.3, 0.012 * s), 0.035, 0.028, 6, GOLD)
		MagitechLook.ring(l, Vector3(-0.15 * s, -0.43, 0.012 * s), Vector3.BACK, 0.13, 0.03, GOLD, 14)
		l.ovoid(Vector3(0, 0, 0.03 * s), Vector3(0.04, 0.04, 0.02), GOLD_DARK, GOLD_DARK, 3, 7)
		half.mesh = l.commit()
		half.material_override = MesenllaModels.glow_material()
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		half.name = "A" if s > 0.0 else "B"
		root.add_child(half)
	return root


## The footlights, once it is known how many there are: a shell of tin, a flame behind it.
func _set_feet(count: int) -> void:
	for n in _feet:
		n.queue_free()
	_feet.clear()
	for k in count:
		var n := Node3D.new()
		n.position = TitellaLand.footlight(k, count)
		var tin := MeshInstance3D.new()
		var l := LowPoly.new()
		for q in 7: # a scallop shell, its back to the house
			var a := -0.95 + q * 0.317
			l.prism(Vector3(sin(a) * 0.1, 0.02, 0.12), Vector3(sin(a) * 0.42, 0.1 + cos(a) * 0.44, 0.2), 0.05, 0.08, 5, GOLD if q % 2 else GOLD_DARK)
		l.prism(Vector3(0, 0, -0.05), Vector3(0, 0.12, -0.05), 0.14, 0.1, 8, GOLD_DARK)
		tin.mesh = l.commit()
		tin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(tin)
		var flame := MeshInstance3D.new()
		flame.name = "Flame"
		var g := LowPoly.new()
		g.ovoid(Vector3(0, 0.26, -0.05), Vector3(0.07, 0.15, 0.07), Color(1.0, 0.86, 0.5), Color(1.0, 0.62, 0.25), 5, 7)
		flame.mesh = g.commit()
		flame.material_override = MesenllaModels.glow_material()
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(flame)
		add_child(n)
		_feet.append(n)


# --- What is said to it -------------------------------------------------------------------------------------

func over(peer: int) -> Vector3:
	var t := night.body_of(peer)
	return t.global_position + Vector3.UP * 1.4 if t else MIDDLE


func knot_cut(i: int) -> void:
	_jolt = 1.0
	if world.player:
		world.player.shake(0.7)
	world.fx_blast((TitellaLand.KNOTS[i] as Vector3) + Vector3.UP * 1.6, 5.0, Color(RED, 0.4))


func fall() -> void:
	_falling = 0.0
	AstraBeam.hear(world, "cross_falls", MIDDLE + Vector3.UP * 14.0, 10.0)


func hauled(_secs: float) -> void:
	pass


## A needle on its way; the one who threw it works out what it strikes (Puppeteer).
func needle(from: Vector3, dir: Vector3, by: int, own := false) -> void:
	if not own and by == Net.my_id():
		return # (already drawn, as it left the hand)
	for n: Dictionary in _needles:
		if float(n["left"]) <= 0.0:
			n["left"] = Puppeteer.NEEDLE_REACH / NEEDLE_SPEED
			n["dir"] = dir
			n["from"] = from
			var node := n["node"] as Node3D
			node.visible = true
			node.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT), from)
			break
	if not own:
		AstraBeam.hear(world, "needle_throw", from, 0.0)


func needle_stops(from: Vector3) -> void:
	for n: Dictionary in _needles:
		if float(n["left"]) > 0.0 and (n["from"] as Vector3).is_equal_approx(from):
			n["left"] = 0.0
			(n["node"] as Node3D).visible = false


func bag(at: Vector3, secs: float) -> void:
	var mi := MeshInstance3D.new()
	var l := LowPoly.new()
	l.ovoid(Vector3(0, 0.55, 0), Vector3(0.62, 0.72, 0.62), Color(0.5, 0.41, 0.28), Color(0.32, 0.26, 0.18), 6, 10)
	l.prism(Vector3(0, 1.1, 0), Vector3(0, 1.5, 0), 0.16, 0.24, 7, Color(0.42, 0.34, 0.24))
	MagitechLook.ring(l, Vector3(0, 1.18, 0), Vector3.UP, 0.19, 0.045, Color(0.72, 0.56, 0.36), 10)
	mi.mesh = l.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at + Vector3.UP * 24.0
	_bags.append({"node": mi, "at": at, "t": 0.0, "secs": secs, "landed": false})


func tangle(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var l := LowPoly.new()
	MagitechLook.ring(l, Vector3.ZERO, Vector3.UP, 1.0, 0.05, RED, 26)
	MagitechLook.ring(l, Vector3(0, 0.05, 0), Vector3.UP, 0.94, 0.03, GOLD, 26)
	mi.mesh = l.commit()
	mi.material_override = MesenllaModels.glow_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at + Vector3.UP * 7.0
	_loops.append({"node": mi, "at": at, "t": 0.0})
	world.show_ring(at, PuppetNight.TANGLE_REACH, RED)


## The curtain, over all of it.
func close(_heroes_won: bool) -> void:
	_closing = 0.0
	_curtain = MeshInstance3D.new()
	var l := LowPoly.new()
	MapTitella.drape(l, Vector3(-12.4, 14.0, 0), Vector3(12.4, 14.0, 0), 13.6, 34, 0.42, Color(0.55, 0.05, 0.08))
	_curtain.mesh = l.commit()
	_curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_curtain.position = Vector3(0, TitellaLand.STAGE + 13.0, TitellaLand.STAGE_TO + 0.5)
	add_child(_curtain)
	AstraBeam.hear(world, "curtain", _curtain.position, 8.0)


# --- Every frame --------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_lamp = night.lamplight()
	_swing_cross(delta)
	_light(delta)
	_tend_feet(delta)
	_tend_scissors()
	_fly(delta)
	_drop(delta)
	if _curtain:
		_closing = minf(1.0, _closing + delta / 1.6)
		_curtain.position.y = TitellaLand.STAGE + 13.0 * (1.0 - _closing * _closing)
	_string_up()


func _swing_cross(delta: float) -> void:
	var t := world.now
	_jolt = move_toward(_jolt, 0.0, delta * 0.5)
	if _falling >= 0.0:
		var was := _falling
		_falling += delta / FALL_TIME
		var k := minf(1.0, _falling)
		var drop := k * k
		cross.position = MIDDLE + Vector3(0, lerpf(HEIGHTS[2], RESTS, drop), 0)
		cross.rotation = Vector3(0.09 * k, 0.16 + 0.4 * k, 0.11 * sin(k * PI * 1.5) + 0.05 * k)
		if was < 1.0 and _falling >= 1.0: # it lies across the walls
			AstraBeam.hear(world, "cross_crash", MIDDLE + Vector3.UP * 8.0, 14.0)
			if world.player:
				world.player.shake(1.6)
			for at: Vector3 in [Vector3(-14, 0, 6), Vector3(12, 0, 2), Vector3(2, 0, 20)]:
				world.fx_dust(Vector3(at.x, world.ground_at(at), at.z), 4.0)
		return
	var high: float = HEIGHTS[clampi(night.act(), 0, 2)]
	var here := cross.position.y
	cross.position = MIDDLE + Vector3(sin(t * 0.21) * 0.8, lerpf(here, high, minf(1.0, delta * 0.9)), cos(t * 0.17) * 0.6)
	var tilt := 0.025 + 0.05 * night.act()
	cross.rotation = Vector3(sin(t * 0.31) * tilt + sin(t * 9.0) * 0.03 * _jolt, 0.16 + sin(t * 0.13) * 0.07, cos(t * 0.27) * tilt * 1.4 + cos(t * 11.0) * 0.04 * _jolt)


## The follow-spot: while it chooses, and from a gallery's lamp.
func _light(delta: float) -> void:
	var from := Vector3.ZERO
	var on: Target = null
	var tight := 1.7
	if night.phase == PuppetNight.Phase.PROLOGUE and night.spot != 0:
		on = night.body_of(night.spot)
		from = Vector3(0, 15.5, 12.0)
	elif night.phase == PuppetNight.Phase.PLAY and night.lit_left > 0.0:
		on = night.body_of(night.boss)
		from = PuppetNight.LAMPS[night.lit_by] + Vector3.UP * 1.7
	_cone.visible = on != null
	_spot.visible = on != null and Game.quality > 0
	if on == null:
		_at = Vector3.ZERO
		return
	var to := on.global_position + Vector3.UP * 0.9
	_at = to if _at == Vector3.ZERO else _at.lerp(to, minf(1.0, delta * (16.0 if night.phase == PuppetNight.Phase.PROLOGUE else 7.0)))
	var way := _at - from
	var far := way.length() + 1.6
	var down := -way.normalized()
	var side := down.cross(Vector3.RIGHT).normalized()
	_cone.global_transform = Transform3D(Basis(side.cross(down).normalized() * tight, down * far, side * tight), from)
	_cone_look.set_shader_parameter("power", 1.0 + 0.1 * sin(world.now * 13.0))
	_spot.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT), from)
	_spot.spot_angle = rad_to_deg(atan(tight / far)) * 1.25
	_spot.light_energy = 5.0


func _tend_feet(_delta: float) -> void:
	if _feet.size() != night.lights_most:
		_set_feet(night.lights_most)
	for k in _feet.size():
		var flame := _feet[k].get_node("Flame") as Node3D
		flame.visible = k < night.lights
		flame.scale = Vector3(1.0, 1.0 + 0.16 * sin(world.now * 11.0 + k * 2.1), 1.0)
	_row.light_energy = 1.5 * _lamp * night.lights / maxf(1.0, night.lights_most)
	_row.visible = night.lights > 0


func _tend_scissors() -> void:
	_scissors.visible = night.scissors >= 0
	var snip := 0.16 + 0.14 * sin(world.now * 3.0)
	if _scissors.visible:
		var at: Vector3 = TitellaLand.SCISSORS[night.scissors]
		_scissors.global_position = at + Vector3.UP * (1.35 + 0.12 * sin(world.now * 2.0))
		_scissors.rotation.y = world.now * 1.4
		(_scissors.get_node("A") as Node3D).rotation.z = snip
		(_scissors.get_node("B") as Node3D).rotation.z = -snip
	var bearer := night.body_of(night.armed) if night.armed != 0 else null
	_held.visible = bearer != null and not bearer.dead and bearer != world.player
	if _held.visible:
		_held.global_position = bearer.global_position + Vector3.UP * 2.45
		_held.rotation.y = world.now * 2.4
		(_held.get_node("A") as Node3D).rotation.z = snip * 1.6
		(_held.get_node("B") as Node3D).rotation.z = -snip * 1.6


func _fly(delta: float) -> void:
	for n: Dictionary in _needles:
		if float(n["left"]) <= 0.0:
			continue
		n["left"] = float(n["left"]) - delta
		var node := n["node"] as Node3D
		var next := node.global_position + (n["dir"] as Vector3) * NEEDLE_SPEED * delta
		if float(n["left"]) <= 0.0 or world.walled(node.global_position, next, 1 | Terrain.LAYER):
			n["left"] = 0.0
			node.visible = false
			continue
		node.global_position = next


func _drop(delta: float) -> void:
	for b: Dictionary in _bags.duplicate():
		b["t"] = float(b["t"]) + delta
		var k := clampf(float(b["t"]) / float(b["secs"]), 0.0, 1.0)
		var node := b["node"] as Node3D
		node.global_position = (b["at"] as Vector3) + Vector3.UP * (1.0 - k * k) * 24.0
		node.rotation.y = float(b["t"]) * 2.0
		if k >= 1.0:
			if not b["landed"]:
				b["landed"] = true
				world.fx_dust(b["at"], 1.8)
				AstraBeam.hear(world, "bag_lands", b["at"], 6.0)
				node.scale = Vector3(1.25, 0.6, 1.25)
			if float(b["t"]) > float(b["secs"]) + 1.6:
				node.queue_free()
				_bags.erase(b)
	for l: Dictionary in _loops.duplicate():
		l["t"] = float(l["t"]) + delta
		var k := clampf(float(l["t"]) / PuppetNight.TANGLE_TELL, 0.0, 1.0)
		var node := l["node"] as Node3D
		node.global_position = (l["at"] as Vector3) + Vector3.UP * lerpf(7.0, 0.15, k * k)
		node.scale = Vector3.ONE * lerpf(PuppetNight.TANGLE_REACH, PuppetNight.TANGLE_REACH * 0.96, k)
		if k >= 1.0:
			var out := clampf((float(l["t"]) - PuppetNight.TANGLE_TELL) / 0.35, 0.0, 1.0) # and snatched up again
			node.global_position.y += out * 6.0
			node.scale = Vector3.ONE * lerpf(PuppetNight.TANGLE_REACH, 0.2, out)
			if out >= 1.0:
				node.queue_free()
				_loops.erase(l)


# --- The threads --------------------------------------------------------------------------------------------

func _thread(a: Vector3, b: Vector3, col: Color, thick: float, bright: float, runs := 0.4) -> void:
	if _count >= THREADS:
		return
	var way := b - a
	_threads.set_instance_transform(_count, Transform3D(Basis(Vector3.RIGHT, way, Vector3.BACK), a))
	_threads.set_instance_color(_count, col)
	_threads.set_instance_custom_data(_count, Color(thick, bright, runs, 0.0))
	_count += 1


func _fast(at: Vector3, n := 0) -> Vector3:
	return cross.to_global((FASTS[n % FASTS.size()] as Vector3) + Vector3(clampf(at.x * 0.3, -4.0, 4.0), -0.9, clampf(at.z * 0.2, -4.0, 4.0)))


func _string_up() -> void:
	_count = 0
	if _falling < 0.0:
		for i in 3:
			if night.knot_left[i] <= 0.0 or night.boss == 0:
				continue
			var top: Vector3 = (TitellaLand.KNOTS[i] as Vector3) + Vector3.UP * 3.2
			var to := cross.to_global(FASTS[i])
			var strain := 1.0 - night.knot_left[i]
			for s in 3:
				var off := Vector3(sin(s * 2.1), 0, cos(s * 2.1)) * 0.34
				_thread(top + off * 0.3, to + off, RED.lerp(Color(1, 0.9, 0.6), strain), 0.05, 0.95, 0.5 + strain)
		var him := night.body_of(night.boss) if night.boss != 0 else null
		if him and not him.dead and night.phase != PuppetNight.Phase.OVER:
			if him == world.player:
				var eye := world.player.camera.global_transform
				for s: float in [-1.0, 1.0]:
					_thread(eye.origin + eye.basis.x * s * 0.9 + Vector3.UP * 1.1, _fast(him.global_position, 6 if s < 0.0 else 7), RED, 0.012, 0.5)
			elif him is Avatar and (him as Avatar).master:
				for at: Vector3 in PuppetModels.ties((him as Avatar).master):
					_thread(at, _fast(at, 6 if at.x < him.global_position.x else 7), RED, 0.016, 0.95, 0.8)
		var cheer := 1.0 if night.encore() else 0.0
		for z: Zombie in world.zombies:
			if not z.is_alive() or z.model_id not in PuppetModels.KINDS or z.model_id == "string_knot":
				continue
			var near := z.position.distance_squared_to(world.view_at)
			if near > 1600.0:
				_thread(z.position + Vector3.UP * 2.0, _fast(z.position, z.net_id), TONE, 0.01, 0.4 + 0.4 * cheer)
				continue
			var body := z._visual.get_child(0) as Node3D if z._visual and z._visual.get_child_count() > 0 else null
			var root := z._visual if z._visual and z._visual.has_meta("dims") else body
			if root and root.has_meta("dims"):
				for at: Vector3 in PuppetModels.ties(root):
					_thread(at, _fast(z.position, z.net_id), TONE.lerp(RED, cheer), 0.01, 0.55 + 0.4 * cheer, 0.4 + cheer)
	for peer: int in night.hung:
		var t := night.body_of(peer)
		if t:
			var at := t.global_position + Vector3.UP * 1.5
			for s: float in [-1.0, 1.0]:
				_thread(at + Vector3(s * 0.25, 0, 0), at + Vector3(s * 0.5, 18.0, 0) if _falling >= 0.0 else _fast(at, 3 if s < 0.0 else 4), RED, 0.03, 1.0, 1.4)
	for n: Dictionary in _needles:
		if float(n["left"]) > 0.0:
			var tail := (n["node"] as Node3D).global_position
			_thread(tail, tail.move_toward(n["from"], 5.0), RED, 0.02, 0.9, 1.0)
	_threads.visible_instance_count = _count

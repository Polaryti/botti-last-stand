class_name AlhoraNight
extends LandRule
## The night of Alhora (docs/ALHORA.md): the clock that turns the whole city between two times (AlhoraTimes), four
## things that can be done for the city while it lives and stay done, who is about in each time, and at the end of
## it the Last Queen in her three acts (AlhoraMind). The host decides; `state` tells the other phones.

enum Deed { SLUICES, CRYPTS, CHEST, MIRROR }

const NOW := AlhoraLand.NOW
const THEN := AlhoraLand.THEN
const NOW_TIME := 90.0
const THEN_TIME := 60.0
const INTRO := 6.0 # the city shows itself, and falls
const WARN := 10.0
const EATER_AT := 320.0
const CALLED_AT := 492.0
const FINALE := 510.0
const DEED_REACH := 2.6
const DEED_QUIET := 4.2 # nobody nearer than this, to work in peace
const SLUICE_TIME := 5.0 # each of the two
const CRYPT_TIME := 10.0
const MIRROR_TIME := 9.0
const FOUNTAIN_REACH := 5.0
const FOUNTAIN_HEAL := 4.0 # a second
const BEAM_FAR := 24.0
const BEAM_BURN := 55.0 # a second
const BEAM_TURN := 0.42 # radians a second
const BEAM_QUEEN := 42.0 # what the mirror takes from the Queen a second while its beam is on her
const HAND_TURN := 0.62
const HAND_HURT := 15.0
const HAND_REACH := 19.0
const STORM_FAR := 3.0 # seconds between gusts
const NOW_KINDS := ["sandbound", "tile_scorpion", "mirage"]
const THEN_KINDS := ["lamp_guard", "astrologer"]
const DEEDS := [
	{"name": "The sluices", "do": "Open the sluices", "icon": "sluice", "word": "The sluices are open: the fountains run"},
	{"name": "The crypts", "do": "Bar the crypts", "icon": "crypt", "word": "The crypts are barred: fewer will come"},
	{"name": "The caravan's chest", "do": "Hide the caravan's chest", "icon": "caravan_chest", "word": "The chest is down the well: it will be there now"},
	{"name": "The great mirror", "do": "Light the great mirror", "icon": "great_mirror", "word": "The great mirror burns: its beam guards the square"}]

## The deed each place of work belongs to (place_of).
const DEED_OF: Array[int] = [Deed.SLUICES, Deed.SLUICES, Deed.CRYPTS, Deed.MIRROR]

var times: AlhoraTimes
var act := 0 # of the Queen's fight: 0 before it, 4 when she has fallen
var made := 0 # which deeds are done, a bit each
var work := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0]) # how far along: the two sluices, the door, the mirror
var carrier := 0 # who has the chest
var opened := false
var hand_at := 0.0
var beam_at := 0.0
var storm := 0.0
var _want := NOW
var _eater_sent := false
var _called := false
var _hands: Array[Node3D] = []
var _jets: Array[Node3D] = []
var _mirror: Node3D
var _beam: MeshInstance3D
var _chest: Node3D
var _bar: Node3D
var _blade: Node3D
var _rings: Array[MeshInstance3D] = []
var _pools := {} # lamp guard -> the light on the ground before it
var _pictures := {} # mirage -> {node, anim}
var _heaps := {}
var _heal_in := 0.0
var _side := {} # player -> which side of the hand
var _gust_in := 0.0
var _burn_in := 0.0
var _started := false
static var _pool_look: Array[ShaderMaterial] = []
static var _haze: StandardMaterial3D


func _ready() -> void:
	times = world.times
	_build()
	times.stand(THEN)
	_dress(THEN)
	if world.aided(IslandAid.HOURS, 4):
		made |= 1 << Deed.SLUICES


func done(deed: int) -> bool:
	return made & (1 << deed) != 0


func then_time() -> float:
	return THEN_TIME + (IslandAid.CITY_LONGER if world.aided(IslandAid.HOURS) else 0.0)


## Which time it is, so far into the night.
func time_at(t: float) -> int:
	if t < INTRO:
		return THEN
	return NOW if fmod(t, NOW_TIME + then_time()) < NOW_TIME else THEN


## Seconds until the clock turns.
func turns_in(t: float) -> float:
	if t < INTRO:
		return INTRO - t
	var into := fmod(t, NOW_TIME + then_time())
	return minf(NOW_TIME - into if into < NOW_TIME else NOW_TIME + then_time() - into, FINALE - t)


# --- What stands here for the night to work -------------------------------------------------------------------

func _part(l: LowPoly, at: Vector3, glows := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if glows:
		mi.material_override = MesenllaBuilder.glow_material()
	add_child(mi)
	return mi


func _build() -> void:
	# The clock's hands, before its face: one a turn round for each time, one that points to which it is.
	for k in 2:
		var l := LowPoly.new()
		var long := AlhoraLand.FACE_R * (0.86 if k == 0 else 0.56)
		l.turned_box(Vector3(0, long * 0.42, 0.05 * k), Vector3(0.24 if k == 0 else 0.4, long, 0.08), Color(1.0, 0.86, 0.5), Basis.IDENTITY)
		l.prism(Vector3(0, long * 0.9, 0.05 * k), Vector3(0, long * 1.08, 0.05 * k), 0.34, 0.0, 4, Color(1.0, 0.92, 0.66))
		l.prism(Vector3(0, 0, -0.05), Vector3(0, 0, 0.1), 0.5 - 0.15 * k, 0.5 - 0.15 * k, 12, Color(0.9, 0.66, 0.3))
		_hands.append(_part(l, AlhoraLand.CLOCK + Vector3(0, AlhoraLand.FACE_Y, 4.25 + 0.16 * k), true))
	for f in AlhoraLand.FOUNTAINS.size():
		var l := LowPoly.new()
		var water := Color(0.36, 0.82, 0.95)
		var r := 1.95 if f == 0 else 1.4
		l.prism(Vector3(0, 0.5, 0), Vector3(0, 0.54, 0), r, r, 8, water.darkened(0.45))
		l.prism(Vector3(0, 1.4, 0), Vector3(0, 1.45, 0), 0.72, 0.72, 8, water.darkened(0.2))
		l.prism(Vector3(0, 2.1, 0), Vector3(0, 2.9, 0), 0.09, 0.03, 6, Color(0.85, 0.98, 1.0))
		for k in 8:
			var a := TAU * k / 8.0
			var out := Vector3(cos(a), 0, sin(a))
			l.prism(Vector3(0, 2.75, 0), out * 0.45 + Vector3(0, 2.05, 0), 0.03, 0.05, 4, water)
			l.prism(out * 0.7 + Vector3(0, 1.42, 0), out * 1.1 + Vector3(0, 0.54, 0), 0.05, 0.06, 4, water)
		_jets.append(_part(l, AlhoraLand.FOUNTAINS[f], true))
	# The great mirror's dish, on its arm.
	_mirror = Node3D.new()
	_mirror.position = AlhoraLand.MIRROR + Vector3.UP * 3.6
	add_child(_mirror)
	var d := LowPoly.new()
	d.prism(Vector3(0, 0, -0.16), Vector3(0, 0, 0.0), 1.75, 1.75, 24, Color(0.78, 0.55, 0.2))
	d.prism(Vector3(0, 0, 0.0), Vector3(0, 0, 0.05), 1.52, 1.52, 24, Color(0.34, 0.36, 0.38))
	for k in 12:
		var a := TAU * k / 12.0
		d.turned_box(Vector3(sin(a) * 1.64, cos(a) * 1.64, 0.02), Vector3(0.3, 0.16, 0.12), Color(0.07, 0.3, 0.44) if k % 2 else Color(0.9, 0.66, 0.28), Basis(Vector3.BACK, -a))
	var dish := MeshInstance3D.new()
	dish.mesh = d.commit()
	_mirror.add_child(dish)
	var g := LowPoly.new()
	g.prism(Vector3(0, 0, 0.06), Vector3(0, 0, 0.1), 1.4, 1.4, 24, Color(1.0, 0.84, 0.5))
	g.ovoid(Vector3(0, 0, 0.7), Vector3(0.28, 0.34, 0.28), Color(1.0, 0.8, 0.4), Color(1.0, 0.5, 0.15), 4, 8)
	var lit := MeshInstance3D.new()
	lit.mesh = g.commit()
	lit.material_override = MesenllaBuilder.glow_material()
	lit.name = "Lit"
	_mirror.add_child(lit)
	_beam = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.7, 1.0)
	_beam.mesh = box
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = Color(1.0, 0.78, 0.4, 0.2)
	_beam.material_override = look
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	# The caravan's chest.
	_chest = Node3D.new()
	add_child(_chest)
	var c := LowPoly.new()
	var wood := Color(0.36, 0.2, 0.1)
	c.box(Vector3(0, 0.32, 0), Vector3(1.1, 0.62, 0.72), wood)
	for k in 5:
		var a := lerpf(-1.2, 1.2, k / 4.0)
		c.turned_box(Vector3(0, 0.62 + cos(a) * 0.14, sin(a) * 0.32), Vector3(1.12, 0.1, 0.24), wood.lightened(0.06), Basis(Vector3.RIGHT, a))
	for x: float in [-0.4, 0.4]:
		c.box(Vector3(x, 0.38, 0), Vector3(0.1, 0.86, 0.78), Color(0.86, 0.62, 0.24))
	c.box(Vector3(0, 0.6, 0.4), Vector3(0.2, 0.24, 0.08), Color(0.86, 0.62, 0.24))
	c.box(Vector3(0, 0.3, 0.375), Vector3(0.62, 0.3, 0.03), Color(0.07, 0.3, 0.44))
	var body := MeshInstance3D.new()
	body.mesh = c.commit()
	_chest.add_child(body)
	# The clock's hand as it goes round her hall: a blade of light, knee high.
	var e := LowPoly.new()
	e.box(Vector3(0, 0.32, 0), Vector3(0.1, 0.14, HAND_REACH * 2.0), Color(1.0, 0.86, 0.5))
	e.box(Vector3(0, 0.05, 0), Vector3(0.34, 0.03, HAND_REACH * 2.0), Color(0.45, 0.85, 1.0))
	for s: float in [-1.0, 1.0]:
		e.prism(Vector3(0, 0.32, s * HAND_REACH), Vector3(0, 0.32, s * (HAND_REACH + 1.4)), 0.42, 0.0, 4, Color(1.0, 0.92, 0.66))
	_blade = _part(e, AlhoraLand.HALL_MID, true)
	# Where one stands to do each of the deeds.
	for one in 4:
		var ring := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * DEED_REACH * 2.0
		ring.mesh = q
		var look2 := ShaderMaterial.new()
		look2.shader = load("res://assets/shaders/hold_ring.gdshader")
		ring.material_override = look2
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = place_of(one) + Vector3.UP * 0.12
		add_child(ring)
		_rings.append(ring)
	# The bar across the crypts' door.
	var b := LowPoly.new()
	for k in 2:
		b.box(Vector3(0, 1.2 + k * 1.1, 0), Vector3(4.6, 0.34, 0.3), Color(0.44, 0.29, 0.13))
		for x: float in [-1.8, 0.0, 1.8]:
			b.box(Vector3(x, 1.2 + k * 1.1, 0), Vector3(0.24, 0.44, 0.4), Color(0.86, 0.62, 0.24))
	b.box(Vector3(0, 1.9, 0.12), Vector3(3.2, 3.6, 0.12), Color(0.28, 0.2, 0.13))
	_bar = _part(b, AlhoraLand.CRYPTS + Vector3(0, 0, -1.0))


# --- On every phone ------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if world.director == null:
		return
	var t := elapsed()
	var till := turns_in(t)
	if world.director.running and act == 0 and t > INTRO + 2.0 and till < WARN and till > 0.0 and times.turning < 0.0:
		times.warn(clampf(1.0 - till / WARN, 0.05, 1.0))
	elif times.warned > 0.0 and times.turning < 0.0:
		times.warn(0.0)
	# The hands.
	var long: float = then_time() if times.shown == THEN else NOW_TIME
	_hands[0].rotation.z = (hand_at if act == 3 else TAU * clampf(till / long, 0.0, 1.0)) * (1.0 if times.shown == NOW else -1.0)
	_hands[1].rotation.z = lerp_angle(_hands[1].rotation.z, 0.0 if times.shown == THEN else PI, minf(1.0, delta * 2.0))
	for k in _jets.size():
		_jets[k].visible = done(Deed.SLUICES)
		_jets[k].scale = Vector3(1.0, 1.0 + 0.05 * sin(world.now * 6.0 + k), 1.0)
	_bar.visible = done(Deed.CRYPTS)
	for one in 4:
		_rings[one].visible = times.shown == THEN and act == 0 and t > INTRO and work[one] < 1.0 and not done(DEED_OF[one])
		(_rings[one].material_override as ShaderMaterial).set_shader_parameter("done", work[one])
	_tick_mirror(delta)
	_tick_chest()
	_heal_in -= delta
	if _heal_in <= 0.0:
		_heal_in = 0.25
		if done(Deed.SLUICES):
			for p: Player in world.local_players():
				for f in AlhoraLand.FOUNTAINS:
					if not p.dead and p.hp < p.max_hp() and Vector2(p.global_position.x - f.x, p.global_position.z - f.z).length() < FOUNTAIN_REACH:
						p.heal(FOUNTAIN_HEAL * 0.25)
						break
	_blade.visible = act == 3
	if act == 3:
		_blade.rotation.y = hand_at
		hand_at = wrapf(hand_at + delta * HAND_TURN, 0.0, TAU)
		times.hand(hand_at)
		_sweep()
	_tick_storm(delta)
	_tick_bodies(delta)


## The hand of the clock goes round the hall, knee high: over it, or it strikes.
func _sweep() -> void:
	for p: Player in world.local_players():
		var off := p.global_position - AlhoraLand.HALL_MID
		var side := signf(off.x * cos(hand_at) - off.z * sin(hand_at))
		var was: float = _side.get(p, side)
		_side[p] = side
		if side == was or p.dead or Vector2(off.x, off.z).length() > HAND_REACH or Vector2(off.x, off.z).length() < 1.0:
			continue
		if p.global_position.y - world.ground_at(p.global_position) > 0.45:
			continue
		p.hurt(HAND_HURT, AlhoraLand.HALL_MID, null)
		p.velocity += Vector3.UP * 4.0
		p.sfx("clock_turn", -6.0)


## Her sandstorm, in the second act, unless the sluices were opened: the far side of the hall is gone, and it pushes.
func _tick_storm(delta: float) -> void:
	var blowing := act == 2 and not done(Deed.SLUICES)
	var dark := act in [1, 3] and not done(Deed.MIRROR)
	var want := 1.0 if blowing else 0.62 if dark else 0.0
	if world.air:
		world.air.wild = blowing
	if storm != want:
		storm = move_toward(storm, want, delta / 2.0)
		world.night_fog = lerpf(_fog(), 0.055, storm)
		world._sky_value = -1.0
	if not blowing:
		return
	_gust_in -= delta
	for p: Player in world.local_players():
		if not p.dead and _gust_in < 1.0:
			p.velocity += Vector3(sin(world.now * 0.13), 0, cos(world.now * 0.13)) * delta * 9.0
	if _gust_in <= 0.0:
		_gust_in = STORM_FAR
		Sfx.play("blizzard", -8.0, 0.8, 1.0)


func _tick_mirror(delta: float) -> void:
	var lit := done(Deed.MIRROR)
	(_mirror.get_node("Lit") as Node3D).visible = lit
	beam_at = wrapf(beam_at + delta * BEAM_TURN, 0.0, TAU)
	var on := lit and (times.shown == NOW or act > 0) and act < 4
	_beam.visible = on
	if not on:
		_mirror.rotation = Vector3(0, 0.78, 0)
		return
	var from := _mirror.position
	var aim := AlhoraLand.SQUARE + Vector3(sin(beam_at), 0, cos(beam_at)) * 12.0
	var queen := _queen()
	if act > 0 and queen: # for the end of it, turned on her
		aim = queen.position + Vector3.UP * 1.6
		from = AlhoraLand.CLOCK + Vector3(0, AlhoraLand.FACE_Y + 5.0, 5.0) # (thrown down off the clock's face, over everybody's heads)
	var way := aim - from
	var there := from - _mirror.position if act > 0 else way
	_mirror.rotation = Vector3(-asin(there.normalized().y), atan2(there.x, there.z), 0)
	var far := way.length() if act > 0 else minf(way.length() + 6.0, BEAM_FAR)
	_beam.position = from + way.normalized() * far * 0.5
	_beam.basis = Basis.looking_at(way.normalized()) * Basis.from_scale(Vector3(1.0, 1.0, far))
	if rules():
		_burn_in -= delta
		if _burn_in <= 0.0:
			_burn_in = 0.25
			_burn(from, way, far, queen)


func _burn(from: Vector3, way: Vector3, far: float, queen: Zombie) -> void:
	if act > 0:
		if queen and queen.is_alive():
			queen.next_hitter = 0
			queen.take_damage(BEAM_QUEEN * 0.25, Vector3.ZERO, 0.0, queen.centre())
		return
	var foot := AlhoraLand.SQUARE + Vector3(sin(beam_at), 0, cos(beam_at)) * 12.0
	for z: Zombie in world.zombies_near(foot, 3.4, 12):
		z.take_damage(BEAM_BURN * 0.25, Vector3.ZERO, 0.0, z.centre())
	world.fx_rise(foot + Vector3.UP * 0.3, Color(1.0, 0.8, 0.45))


func _tick_chest() -> void:
	_chest.visible = act < 4 and (carrier != 0 or (times.shown == THEN and not done(Deed.CHEST)) or (done(Deed.CHEST) and not opened and times.shown == NOW))
	if carrier != 0:
		var who: Target = _whoever(carrier)
		if who:
			_chest.position = who.global_position + Vector3.UP * 2.0
			_chest.rotation.y = who.rotation.y
			if who is Player and who in world.local_players():
				(who as Player).slowed_left = maxf((who as Player).slowed_left, 0.2)
		_chest.scale = Vector3.ONE * 0.75
	else:
		_chest.scale = Vector3.ONE
		_chest.rotation.y = 0.4
		_chest.position = (AlhoraLand.WELL + Vector3(1.9, 0, 0.6) if done(Deed.CHEST) else AlhoraLand.CHEST)


## What is seen of some of them, which only this phone draws: a guard's circle of light, a mirage's picture beside
## the shimmer that is really there, a heap of sand.
func _tick_bodies(delta: float) -> void:
	for z: Zombie in world.zombies:
		if not z.active:
			continue
		match z.type_id:
			"lamp_guard":
				if not _pools.has(z):
					_pools[z] = _pool()
				var pool: MeshInstance3D = _pools[z]
				pool.visible = z.is_alive() and z.visible
				var at := AlhoraMind.lit_by(z)
				pool.global_position = Vector3(at.x, world.ground_at(at) + 0.12, at.z)
				pool.material_override = _pool_look[1 if z.state == Zombie.State.CHASE or z.puppet and z._current_anim in ["Running_A", "Thrust"] else 0]
			"mirage": _picture(z, delta)
			"sandbound":
				var down := z.is_alive() and z._current_anim == "Heap"
				var was: float = _heaps.get(z, 0.0)
				if down or was > 0.0:
					var k := move_toward(was, 1.0 if down else 0.0, delta * 3.0)
					_heaps[z] = k
					z._visual.position.y = -0.95 * k
	for list: Dictionary in [_pools, _pictures]:
		for z: Variant in list.keys():
			if not is_instance_valid(z) or not (z as Zombie).active or not (z as Zombie).is_alive() or (z as Zombie).type_id not in ["lamp_guard", "mirage"]:
				if list == _pools:
					(list[z] as Node3D).queue_free()
				else:
					(list[z]["node"] as Node3D).queue_free()
					if is_instance_valid(z):
						(z as Zombie)._restore_materials()
				list.erase(z)
	for z: Variant in _heaps.keys():
		if not is_instance_valid(z) or not (z as Zombie).active or float(_heaps[z]) <= 0.0:
			if is_instance_valid(z):
				(z as Zombie)._visual.position.y = 0.0
			_heaps.erase(z)


func _pool() -> MeshInstance3D:
	if _pool_look.is_empty():
		for hue: Vector3 in [Vector3(1.0, 0.74, 0.34), Vector3(1.0, 0.26, 0.14)]:
			var m := ShaderMaterial.new()
			m.shader = load("res://assets/shaders/hold_ring.gdshader")
			m.set_shader_parameter("hue", hue)
			m.set_shader_parameter("done", 0.0)
			_pool_look.append(m)
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * AlhoraMind.LAMP_REACH * 2.0
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## A mirage stands where it is as a shimmer, and its picture, whole and plain, a few steps to the side. Struck (its
## bar shows), it is seen for what it is for a moment.
func _picture(z: Zombie, delta: float) -> void:
	if not z.is_alive():
		return
	if not _pictures.has(z):
		var made_of := Zombie.show_body("mirage")
		var holder := Node3D.new()
		holder.add_child(made_of["node"])
		add_child(holder)
		_pictures[z] = {"node": holder, "anim": made_of["anim"], "seen": true, "turn": randf() * TAU, "next": 0.0}
	var one: Dictionary = _pictures[z]
	var caught := z.bar_time > 0.0
	if caught != one["seen"]:
		one["seen"] = caught
		if caught:
			z._restore_materials()
		else:
			for part: MeshInstance3D in z._parts:
				part.material_override = _shimmer()
	one["next"] = float(one["next"]) - delta
	if float(one["next"]) <= 0.0:
		one["next"] = randf_range(3.0, 5.5)
		one["turn"] = randf() * TAU
	var node: Node3D = one["node"]
	node.visible = not caught and z.visible
	var off := Vector3(cos(float(one["turn"])), 0, sin(float(one["turn"]))) * 2.7
	var to := z.global_position + off
	to.y = world.ground_at(to)
	node.global_position = node.global_position.lerp(to, minf(1.0, delta * 6.0)) if node.global_position.distance_to(to) < 6.0 else to
	node.rotation.y = z.rotation.y
	node.scale = Vector3.ONE * z._scale
	var anim: AnimationPlayer = one["anim"]
	var now := z._current_anim if anim.has_animation(z._current_anim) else "Idle"
	if anim.current_animation != now and node.visible:
		anim.play(now, 0.15)


static func _shimmer() -> StandardMaterial3D:
	if _haze == null:
		_haze = StandardMaterial3D.new()
		_haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_haze.albedo_color = Color(0.7, 0.92, 1.0, 0.06)
		_haze.rim_enabled = false
	return _haze


func _fog() -> float:
	return 0.0072 if Game.quality > 0 else 0.0098


## Each time's own light: cold and blue over the sand, warm over the lamps.
func _dress(time: int) -> void:
	if time == THEN:
		world.night_bg = Color(0.07, 0.055, 0.12)
		world.night_fog_colour = Color(0.34, 0.22, 0.17)
		world.night_ambient = Color(0.7, 0.56, 0.54)
		world.night_moon_colour = Color(1.0, 0.84, 0.62)
		world.night_moon = 0.7
		world._sky_material.set_shader_parameter("tint", Vector3(1.25, 0.9, 1.0))
	else:
		world.night_bg = Color(0.03, 0.05, 0.12)
		world.night_fog_colour = Color(0.19, 0.2, 0.29)
		world.night_ambient = Color(0.5, 0.5, 0.62)
		world.night_moon_colour = Color(0.86, 0.88, 1.0)
		world.night_moon = 0.95
		world._sky_material.set_shader_parameter("tint", Vector3(0.95, 1.0, 1.15))
	world._sky_value = -1.0


# --- The host -----------------------------------------------------------------------------------------------------------

func direct(delta: float) -> void:
	var t := elapsed()
	if act == 0:
		if t >= FINALE:
			say("act", [1])
			_summon()
			return
		_want = time_at(t)
		if _want != times.shown:
			say("turn", [_want])
			_turned()
		if not _called and t >= CALLED_AT:
			_called = true
			say("called")
			_lay_supplies()
		if not _eater_sent and t >= EATER_AT:
			var at := world.spawn_point_near(AlhoraLand.SQUARE, 26.0, 44.0)
			if at != Vector3.INF and world.spawn_zombie("hour_eater", at):
				_eater_sent = true
				say("eater")
		if times.shown == THEN and t > INTRO:
			_labour(delta)
	if carrier != 0:
		var who: Target = _whoever(carrier)
		if who == null or who.dead or times.shown != THEN:
			say("dropped")


## Those of the other time are gone with it; whoever is in both, and stands where a wall has come, steps out of it.
func _turned() -> void:
	var gone: Array = THEN_KINDS if times.shown == NOW else NOW_KINDS
	for z: Zombie in world.zombies.duplicate():
		if not z.is_alive():
			continue
		if z.type_id in gone:
			world.fx_dust(z.position, 1.2)
			z.release()
		else:
			z._clear_goal()
			_out_of_the_wall(z)
	for a: Ally in world.allies:
		if is_instance_valid(a) and not a.dead:
			_out_of_the_wall(a)


func _out_of_the_wall(body: Node3D) -> void:
	var cell := world.grid.to_cell(body.global_position)
	if world.grid.is_free(cell):
		return
	var at := world.grid.to_world(world.grid.nearest_free(cell))
	at.y = world.ground_at(at) + 0.1
	body.global_position = at


## Where a deed is being done, by whoever stands there in peace.
func _labour(delta: float) -> void:
	var faster := IslandAid.DEED_FASTER if world.aided(IslandAid.HOURS, 2) else 1.0
	for one in 4:
		if work[one] >= 1.0 or done(DEED_OF[one]):
			continue
		var hands := _at_work(place_of(one))
		if hands > 0:
			work[one] = minf(1.0, work[one] + delta * faster * minf(2.0, hands) / [SLUICE_TIME, SLUICE_TIME, CRYPT_TIME, MIRROR_TIME][one])
			if work[one] >= 1.0:
				if one < 2 and (work[0] < 1.0 or work[1] < 1.0):
					say("half")
				else:
					say("deed", [DEED_OF[one]])


static func place_of(one: int) -> Vector3:
	return [AlhoraLand.SLUICES[0], AlhoraLand.SLUICES[1], AlhoraLand.DOOR, AlhoraLand.LIGHTING][one]


func _at_work(at: Vector3) -> int:
	var hands := 0
	for p: Target in world.players:
		if not p.dead and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < DEED_REACH and absf(p.global_position.y - at.y) < 3.0:
			hands += 1
	if hands > 0:
		for z: Zombie in world.zombies_near(at, DEED_QUIET, 6):
			if z.is_alive():
				return 0
	return hands


func _whoever(peer: int) -> Target:
	for p: Target in world.players:
		if world.peer_of(p) == peer:
			return p
	return null


func _summon() -> void:
	for z: Zombie in world.zombies.duplicate():
		if z.is_alive(): # (the Hour-Eater too: this is hers)
			world.fx_dust(z.position, 1.2)
			z.release()
	world.spawn_zombie("last_queen", AlhoraLand.HALL_MID + Vector3(0, 0, -5.0))


## What the hall has for whoever comes to fight in it: something to eat for each, and arrows.
func _lay_supplies() -> void:
	for k in world.players.size() + 1:
		var side := -1.0 if k % 2 else 1.0
		var at := AlhoraLand.HALL_MID + Vector3(side * 9.0, 0, 9.0 - 3.0 * (k / 2))
		at = world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(at)))
		at.y = world.ground_at(at)
		world.spawn_pickup_at(at, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))
		world.spawn_pickup_at(at + Vector3(0, 0, 1.6), Pickup.Kind.ARROWS, "arrows")


func _queen() -> Zombie:
	for z: Zombie in world.zombies:
		if z.type_id == "last_queen" and z.active and z.is_alive():
			return z
	return null


## Her fight's next act (AlhoraMind).
func next_act() -> void:
	say("act", [act + 1])


# --- What happens once, on every phone ---------------------------------------------------------------------------------------

func said(what: String, args: Array) -> void:
	match what:
		"turn": _turn(clampi(int(args[0]), 0, 1))
		"called":
			world.director.local_banner("The clock is calling: to the Palace!", 4.0)
			Sfx.play("clock_warning", 0.0, 0.8, 1.0)
		"eater":
			world.director.local_banner("Something is gnawing at the clock", 4.0)
			Sfx.play("hour_eater_voice", 0.0, 0.9, 1.0)
		"half":
			Sfx.play("sluice_open", -4.0, 1.1, 1.0)
			world.director.local_banner("One sluice is open: now the other", 3.0)
		"deed":
			var deed := clampi(int(args[0]), 0, 3)
			made |= 1 << deed
			world.director.local_banner(DEEDS[deed]["word"], 4.0)
			Sfx.play("deed_done", 0.0, 1.0, 1.0)
			Sfx.play(["sluice_open", "crypt_bar", "deed_work", "mirror_burn"][deed], -3.0, 1.0, 1.0)
			if deed == Deed.CHEST:
				carrier = 0
		"took":
			carrier = int(args[0])
			Sfx.play("deed_work", -3.0, 1.0, 1.0)
		"dropped": carrier = 0
		"opened":
			opened = true
			world.sfx_at("cache_drop", AlhoraLand.WELL, 3.0)
			world.fx_rise(AlhoraLand.WELL + Vector3(1.9, 1.0, 0.6), Color(1.0, 0.8, 0.4))
		"act":
			act = clampi(int(args[0]), 0, 4)
			match act:
				1: _turn(THEN)
				2:
					world.fx_dust(AlhoraLand.HALL_MID, 4.0)
					_turn(NOW)
					world.director.local_banner("The sand remembers her", 3.5)
					Sfx.play("queen_rise", 0.0, 1.0, 1.0)
				3:
					hand_at = 0.0
					_side.clear()
					times.hand(0.0)
					_dress(NOW)
					world.director.local_banner("Both times at once: jump the clock's hand!", 4.0)
					Sfx.play("queen_break", 0.0, 1.0, 1.0)
				4:
					times.stand(NOW)
					_turn(THEN)
					Sfx.play("clock_turn", 2.0, 1.0, 1.0)


func _turn(time: int) -> void:
	var from := AlhoraLand.HALL_MID if act > 0 else AlhoraLand.CLOCK
	times.turn(time, from)
	_dress(time)
	if act == 0:
		world.director.local_banner("The city lives again" if time == THEN else "The sand comes back", 3.0)
	Sfx.play("clock_turn", 0.0, 1.0, 1.0)
	for p: Player in world.local_players():
		if not p.dead:
			var was := p.global_position
			_out_of_the_wall(p)
			if p.global_position != was:
				p.velocity = Vector3.ZERO
	carrier = 0 if time == NOW else carrier


func asked(what: String, args: Array, peer: int) -> void:
	match what:
		"chest":
			var who: Target = _whoever(peer)
			if who == null or who.dead:
				return
			if times.shown == THEN and act == 0 and not done(Deed.CHEST):
				if carrier == 0 and who.global_position.distance_to(AlhoraLand.CHEST) < 4.0:
					say("took", [peer])
				elif carrier == peer and who.global_position.distance_to(AlhoraLand.WELL) < 4.5:
					say("deed", [Deed.CHEST])
			elif times.shown == NOW and done(Deed.CHEST) and not opened and who.global_position.distance_to(AlhoraLand.WELL) < 4.5:
				say("opened")
				for k in 4:
					var at := AlhoraLand.WELL + Vector3(2.6 + k * 0.5, 0, -1.6 + k * 1.1)
					if k < 2:
						world.spawn_pickup_at(at, Pickup.Kind.WEAPON, "scimitar_queen" if k == 0 else WeaponDefs.pick_rare(world.spawn_map()))
					else:
						world.spawn_pickup_at(at, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))
		"fallen":
			if act < 4:
				say("act", [4])
				world.director.elapsed = maxf(world.director.elapsed, world.director.match_length() - 9.0)
	if args.is_empty():
		return


# --- For the phones that joined ------------------------------------------------------------------------------------------------

func state() -> Array:
	return [times.shown, act, made, work, carrier, opened, snappedf(hand_at, 0.001), snappedf(beam_at, 0.001)]


func follow(s: Array) -> void:
	if s.size() < 8:
		return
	made = int(s[2])
	for k in mini(work.size(), (s[3] as PackedFloat32Array).size()):
		work[k] = s[3][k]
	carrier = int(s[4])
	opened = bool(s[5])
	if absf(angle_difference(hand_at, float(s[6]))) > 0.25:
		hand_at = float(s[6])
	if absf(angle_difference(beam_at, float(s[7]))) > 0.3:
		beam_at = float(s[7])
	# One who came in late: the city as it stands.
	if int(s[1]) != act:
		act = clampi(int(s[1]), 0, 4)
	if act != 3 and int(s[0]) != times.shown and times.turning < 0.0:
		times.stand(clampi(int(s[0]), 0, 1))
		_dress(times.shown)


# --- What the rest of the game asks -------------------------------------------------------------------------------------------------

func roamer() -> String:
	if elapsed() < INTRO + 2.0 or act > 0 or _called: # (a breath, on the way to the Palace)
		return ""
	if times.shown == NOW:
		var r := randf()
		if r >= 0.84 and elapsed() > NOW_TIME and world.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "tile_scorpion" and z.is_alive()).size() <= world.players.size():
			return "tile_scorpion" # (never on the first turn of the clock, and never many)
		return "sandbound" if r < 0.7 or r >= 0.84 else "mirage"
	return "lamp_guard" if randf() < 0.72 else "astrologer"


## They come from the dunes, and from the crypts in the south until its door is barred.
func spawn_point(kind: String) -> Vector3:
	if kind in ["sandbound"] and not done(Deed.CRYPTS) and randf() < 0.4:
		for n in 6:
			var at := AlhoraLand.DOOR + Vector3(randf_range(-7.0, 7.0), 0, randf_range(-4.0, 1.0))
			if world.grid.is_free(world.grid.to_cell(at)) and world.players.all(func(p: Target) -> bool: return p.global_position.distance_to(at) > 12.0):
				at.y = world.ground_at(at)
				return at
	var near := world.random_player_position()
	return world.spawn_point_near(near, 18.0 if times.shown == NOW else 20.0, 40.0)


func crowd() -> float:
	return (0.8 if done(Deed.CRYPTS) else 1.0) * (1.0 if times.shown == THEN else 1.25)


func opening_line() -> String:
	return "Survive until her last night ends"


func over() -> bool:
	return act == 4


func may_lie(at: Vector3) -> bool:
	return maxf(absf(at.x) / AlhoraLand.CITY.x, absf(at.z) / 78.0) < 1.05


func dawn() -> void:
	times.warn(0.0)


func button(p: Player) -> Array:
	if act > 0:
		return []
	if times.shown == THEN and not done(Deed.CHEST):
		if carrier == 0 and p.global_position.distance_to(AlhoraLand.CHEST) < 3.4:
			return ["chest_take", "Take the chest"]
		if carrier == p.net_id() and p.global_position.distance_to(AlhoraLand.WELL) < 3.8:
			return ["chest_hide", "Hide it in the well"]
	elif times.shown == NOW and done(Deed.CHEST) and not opened and p.global_position.distance_to(AlhoraLand.WELL) < 3.8:
		return ["chest_open", "Open the chest"]
	return []


func press(p: Player) -> void:
	if not button(p).is_empty():
		if rules():
			asked("chest", [], p.net_id())
		else:
			ask("chest")


## Under the clock: a small one of its own, with which time it is and how long it has; and the four deeds.
func draw_state(h: Hud, s: Vector2, top: float) -> float:
	const W := 292.0
	var x := s.x * 0.5 - W * 0.5
	Ink.style_box(h.pen, h._backing, Rect2(x, top, W, 48.0))
	var t := elapsed()
	var till := maxf(0.0, turns_in(t))
	var then := times.shown == THEN
	var c := Vector2(x + 28.0, top + 24.0)
	var hue := Color(1.0, 0.76, 0.36) if then else Color(0.55, 0.78, 1.0)
	if till < WARN and act == 0:
		hue = hue.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	Ink.circle(h.pen, c, 18.0, Color(0.05, 0.09, 0.15, 0.95))
	if act == 0:
		var long := then_time() if then else NOW_TIME
		Ink.arc(h.pen, c, 15.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(till / long, 0.0, 1.0), 28, hue, 4.0, true)
	else:
		Ink.arc(h.pen, c, 15.5, 0.0, TAU, 28, hue, 4.0, true)
	var left := ("%d" % ceili(till)) if act == 0 else "!"
	h._text(left, c + Vector2(-h.font.get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, h.HUD_SMALL).x * 0.5, 5.0), h.HUD_SMALL, UiTheme.BONE)
	h._text("Then" if then else "Now", Vector2(x + 54.0, top + 29.0), h.HUD_SMALL, hue)
	for k in 4:
		var at := Vector2(x + 136.0 + k * 40.0, top + 24.0)
		var on := done(k)
		Ink.circle(h.pen, at, 16.0, Color(0.16, 0.4, 0.3, 0.95) if on else Color(0.05, 0.07, 0.11, 0.9))
		h._sign(Icons.glyph(DEEDS[k]["icon"]), Rect2(at - Vector2.ONE * 12.0, Vector2.ONE * 24.0), Color.WHITE if on or then and act == 0 else Color(1, 1, 1, 0.35))
		if not on and act == 0:
			var far: float = [(work[0] + work[1]) * 0.5, work[2], 0.5 if carrier != 0 else 0.0, work[3]][k]
			if far > 0.0:
				Ink.arc(h.pen, at, 15.0, -PI * 0.5, -PI * 0.5 + TAU * far, 20, Color(1.0, 0.82, 0.42), 3.0, true)
	return top + 52.0


func chips(p: Player) -> Array:
	var out: Array = []
	if act == 1 and not done(Deed.CHEST):
		out.append(["Her shield holds: half damage", "shield", Color(1.0, 0.8, 0.45)])
	elif act == 2 and not done(Deed.SLUICES):
		out.append(["Sandstorm", "storm", Color(1.0, 0.8, 0.5)])
	elif act == 3:
		out.append(["Jump the hand", "two_times", Color(1.0, 0.86, 0.5)])
	if act > 0 or not world.director.running:
		return out
	if times.warned > 0.0 and times.would_wall(1 - times.shown, p.global_position):
		out.append(["A wall is about to stand here", "two_times", UiTheme.EMBER])
	if carrier == p.net_id():
		out.append(["Take it to the well", "caravan_chest", Color(1.0, 0.8, 0.42)])
	if times.shown == THEN and elapsed() > INTRO:
		for one in 4:
			var at := place_of(one)
			if work[one] < 1.0 and not done(DEED_OF[one]) and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < DEED_REACH:
				if _at_work(at) > 0:
					out.append(["%s: %d%%" % [Lingo.say(DEEDS[DEED_OF[one]]["do"]), floori(work[one] * 100.0)], DEEDS[DEED_OF[one]]["icon"], Color(1.0, 0.82, 0.42)])
				else:
					out.append(["Too close: clear them away", DEEDS[DEED_OF[one]]["icon"], UiTheme.EMBER])
	return out


## The places a mark stands on now: [where, icon, colour, words].
func _marks() -> Array:
	var out := []
	var gold := Color(1.0, 0.8, 0.42)
	if act > 0 or _called:
		return [[AlhoraLand.HALL_MID + Vector3(0, 3.0, 12.0), "last_queen", gold, "THE PALACE"]] if act == 0 or act < 4 and not AlhoraLand.in_rect(AlhoraLand.HALL, world.player.global_position, 6.0) else []
	if times.shown == THEN and elapsed() > INTRO:
		for one in 4:
			var deed: int = DEED_OF[one]
			if work[one] < 1.0 and not done(deed):
				out.append([place_of(one) + Vector3.UP * 1.6, DEEDS[deed]["icon"], gold, ""])
		if not done(Deed.CHEST):
			if carrier == 0:
				out.append([AlhoraLand.CHEST + Vector3.UP * 1.6, "caravan_chest", gold, ""])
			elif carrier == world.player.net_id():
				out.append([AlhoraLand.WELL + Vector3.UP * 2.6, "caravan_chest", Color(0.6, 1.0, 0.7), "HIDE IT"])
	elif times.shown == NOW and done(Deed.CHEST) and not opened:
		out.append([AlhoraLand.WELL + Vector3.UP * 2.2, "caravan_chest", Color(0.6, 1.0, 0.7), "OPEN IT"])
	return out


func draw_marks(h: Hud) -> void:
	if h.player.dead:
		return
	for m: Array in _marks():
		if (m[0] as Vector3).distance_to(h.player.global_position) > 3.4:
			AstraHud._mark(h, m[0], m[1], m[2], m[3], true)


func draw_land(panel: MapPanel) -> void:
	var then := times.shown == THEN
	var street := Color(0.62, 0.52, 0.42) if then else Color(0.56, 0.45, 0.32)
	for r: Rect2 in [Rect2(-4.5, -44, 9, 100), Rect2(-62, -4.5, 124, 9), Rect2(-15, -15, 30, 30)]:
		_block(panel, r, street)
	for h: Array in AlhoraLand.HOUSES:
		var r := Rect2(float(h[0]) - float(h[2]) * 0.5, float(h[1]) - float(h[3]) * 0.5, h[2], h[3])
		if then:
			_block(panel, r, Color(0.9, 0.85, 0.74))
			_edge(panel, r, Color(0.09, 0.32, 0.46), 1.6)
		else:
			_edge(panel, r.grow(-0.4), Color(0.4, 0.3, 0.22), 2.2, true)
	for r: Rect2 in [AlhoraLand.WATER, AlhoraLand.CARAVAN]:
		_edge(panel, r, Color(0.09, 0.32, 0.46) if then else Color(0.4, 0.3, 0.22), 2.0, not then)
	_block(panel, AlhoraLand.HALL, Color(0.78, 0.7, 0.58))
	_edge(panel, AlhoraLand.HALL, Color(0.86, 0.62, 0.24), 2.4)
	if not then:
		for s: Array in AlhoraLand.HEAPS:
			Ink.circle(panel.pen, panel.spot(Vector3(s[0], 0, s[1])), maxf(2.0, minf(s[2], s[3]) * panel._ppm), Color(0.72, 0.56, 0.36))
	for f in AlhoraLand.FOUNTAINS:
		Ink.circle(panel.pen, panel.spot(f), maxf(2.0, 2.2 * panel._ppm), Color(0.35, 0.85, 1.0) if done(Deed.SLUICES) else Color(0.3, 0.36, 0.42))


static func _block(panel: MapPanel, r: Rect2, col: Color) -> void:
	var a := panel.spot(Vector3(r.position.x, 0, r.position.y))
	panel.pen.draw_rect(Rect2(a, r.size * panel._ppm), col)


static func _edge(panel: MapPanel, r: Rect2, col: Color, width: float, broken := false) -> void:
	var c := [Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y)]
	for k in 4:
		var a := panel.spot(c[k])
		var b := panel.spot(c[(k + 1) % 4])
		if broken:
			panel.pen.draw_line(a, a.lerp(b, 0.36), col, width)
			panel.pen.draw_line(a.lerp(b, 0.66), b, col, width)
		else:
			panel.pen.draw_line(a, b, col, width)


func keys() -> Array[String]:
	var out: Array[String] = []
	if times.shown == THEN and act == 0:
		out.append("deed")
	if done(Deed.SLUICES):
		out.append("fountain")
	return out


func draw_map(panel: MapPanel) -> void:
	for m: Array in _marks():
		panel._token(panel.spot(m[0]), panel._icon_r(), m[1], m[2], true)


## A bot does what is nearest to be done while the city lives, and goes to the palace when it is called.
func errand(bot: Player) -> Vector3:
	if act > 0 or _called:
		return AlhoraLand.HALL_MID + Vector3(0, 0, 9.0) if not AlhoraLand.in_rect(AlhoraLand.HALL, bot.global_position) else Vector3.INF
	if times.shown == NOW:
		if done(Deed.CHEST) and not opened and bot.global_position.distance_to(AlhoraLand.WELL) < 30.0:
			if bot.global_position.distance_to(AlhoraLand.WELL) < 3.6:
				asked("chest", [], bot.net_id())
			return AlhoraLand.WELL + Vector3(2.4, 0, 0)
		return Vector3.INF
	if carrier == bot.net_id():
		if bot.global_position.distance_to(AlhoraLand.WELL) < 3.6:
			asked("chest", [], bot.net_id())
		return AlhoraLand.WELL + Vector3(2.4, 0, 0)
	var best := Vector3.INF
	var near := 60.0
	for one in 4:
		if work[one] < 1.0 and not done(DEED_OF[one]):
			var d := bot.global_position.distance_to(place_of(one))
			if d < near:
				near = d
				best = place_of(one)
	if not done(Deed.CHEST) and carrier == 0 and turns_in(elapsed()) > 30.0 and bot.global_position.distance_to(AlhoraLand.CHEST) < near:
		if bot.global_position.distance_to(AlhoraLand.CHEST) < 3.2:
			asked("chest", [], bot.net_id())
		return AlhoraLand.CHEST
	return best


func leap(body: Player) -> bool:
	if act != 3:
		return false
	var off := body.global_position - AlhoraLand.HALL_MID
	if Vector2(off.x, off.z).length() > HAND_REACH:
		return false
	var toward := atan2(off.x, off.z) # the hand lies along (sin, cos) of its turn, both ways
	var ahead := fposmod(toward - hand_at, PI)
	return ahead < HAND_TURN * 0.3

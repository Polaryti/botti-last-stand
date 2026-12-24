class_name RodamonBeast
extends Node3D
## The beast that carries the fort (docs/RODAMON.md): its shell stands still with the town on it, its legs, neck,
## head and tail move, and the land goes past beneath (RodamonRoad). `rival`: the Chained One, that comes alongside.
## Every phone walks its own; what it does (its pace, a stamp, kneeling, which way it looks) is RodamonWalk's.

const HIDE := Color(0.33, 0.35, 0.3)
const HIDE_DARK := Color(0.2, 0.215, 0.195)
const HIDE_PALE := Color(0.48, 0.48, 0.39)
const SHELL := Color(0.34, 0.27, 0.19)
const SHELL_DARK := Color(0.2, 0.155, 0.12)
const SHELL_PALE := Color(0.52, 0.43, 0.29)
const MOSS := Color(0.24, 0.32, 0.13)
const HORN := Color(0.62, 0.56, 0.44)
const NAIL := Color(0.3, 0.26, 0.21)
const EYE := Color(1.0, 0.68, 0.24)
const BRASS := MapGelmar.BRASS
const IRON := MapGelmar.IRON
const HIP_Y := -5.6
const THIGH := 9.6
const SHANK := 8.4
const FOOT := 1.9
const STAMP := 1.9 # seconds of a stamp, both legs
const STRIDE := 13.5
const PERIOD := 4.4 # seconds a stride: its steps fall on the beat

var rival := false
var size := RodamonLand.RIM
var legs: Array[Vector2] = []
var pace := 1.0
var phase := 0.0
var bob := 0.0
var down := 0.0 # 1 on its knees
var stamping := 0.0 # seconds into a stamp, while it lasts
var look := 0.0 # which way it turns its head: -1 left, 1 right
var hurt := Vector2.ZERO # how lame each side is: 0 to 1
var _looks := 0.0
var _calling := 0.0
var _legs: Array[Node3D] = []
var _neck: Array[Node3D] = []
var _head: Node3D
var _jaw: Node3D
var _lit: MeshInstance3D
var _tail: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


static func speed() -> float:
	return STRIDE / (PERIOD * 0.58)


func _init(chained := false) -> void:
	rival = chained
	size = RodamonLand.OTHER_RIM if rival else RodamonLand.RIM
	name = "ChainedOne" if rival else "Beast"
	for at in RodamonLand.LEGS:
		legs.append(at * size / RodamonLand.RIM)


func _ready() -> void:
	_rng.seed = 41 if rival else 12
	_part(self, _shell())
	for i in legs.size():
		_legs.append(_leg(i))
	_build_neck()
	_build_tail()


func _part(to: Node3D, l: LowPoly, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	mi.material_override = MesenllaBuilder.glow_material() if glow else LowPoly.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 20.0
	to.add_child(mi)
	return mi


func _hide(c: Color) -> Color:
	return c.lerp(Color(0.33, 0.24, 0.25), 0.55) if rival else c


func _bone(c: Color) -> Color:
	return c.lerp(Color(0.22, 0.2, 0.24), 0.55) if rival else c


## The shell from its rim down: a ring of great scutes, each with a boss in the middle, moss on what looks up; the
## hide under it, down to the belly.
func _shell() -> LowPoly:
	var l := LowPoly.new()
	const SCUTES := 34
	const COLS := 4
	# out from the rim, and height
	var rows: Array[Vector2] = [Vector2(-2.6, 0.03), Vector2(-0.9, 0.16), Vector2(0.5, 0.42), Vector2(1.5, -0.6), Vector2(1.75, -2.4), Vector2(1.0, -4.4), Vector2(-0.8, -5.6)]
	var F := RodamonLand.FLOOR
	for s in SCUTES:
		var tone := _bone(SHELL.lerp(SHELL_DARK, _rng.randf() * 0.5).lerp(SHELL_PALE, _rng.randf() * 0.22))
		var grid: Array = []
		for c in COLS + 1:
			var a := TAU * (s + float(c) / COLS) / SCUTES
			var in_it := sin(PI * float(c) / COLS) # 0 at its edges, 1 in its middle
			var line: Array[Vector3] = []
			for r in rows.size():
				var bulge := in_it * 0.6 * sin(PI * clampf((r - 0.5) / 5.0, 0.0, 1.0)) - (0.34 if c % COLS == 0 and r > 0 else 0.0)
				var p := RodamonLand.rim(a, rows[r].x + bulge, size)
				p.y = F + rows[r].y + bulge * 0.35
				line.append(p)
			grid.append(line)
		for c in COLS:
			for r in rows.size() - 1:
				var p0: Vector3 = grid[c][r]
				var p1: Vector3 = grid[c + 1][r]
				var p2: Vector3 = grid[c][r + 1]
				var p3: Vector3 = grid[c + 1][r + 1]
				var mid := (p0 + p1 + p2 + p3) * 0.25
				var inside := mid - Vector3(mid.x, 0, mid.z).normalized() * 3.0 + Vector3.DOWN * 4.0
				var ring := absf(r - 2.5) / 2.5
				var shade := tone.lerp(_bone(SHELL_DARK), 0.35 * ring).lerp(_bone(SHELL_PALE), 0.3 if (c == 1 or c == 2) and r == 2 else 0.0)
				var top := shade.lerp(MOSS if not rival else Color(0.2, 0.19, 0.2), clampf(1.25 - r * 0.42 + _rng.randf() * 0.2, 0.0, 0.92))
				var low := shade.lerp(MOSS if not rival else Color(0.2, 0.19, 0.2), clampf(1.25 - (r + 1) * 0.42 + _rng.randf() * 0.2, 0.0, 0.92))
				l._tri_shaded(p0, p1, p2, inside, top, top, low)
				l._tri_shaded(p1, p3, p2, inside, top, low, low)
	# The hide beneath, in folds.
	const ROUND := 40
	var skin: Array[Vector2] = [Vector2(-0.9, -5.3), Vector2(-1.8, -7.6), Vector2(-4.6, -10.0), Vector2(-9.0, -11.8), Vector2(-14.5, -12.6)]
	for s in ROUND:
		for r in skin.size() - 1:
			var q: Array[Vector3] = []
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var i := (s + k.x) % ROUND
				var fold := 0.5 * sin(i * 2.4) * (1.0 if r + k.y > 0 else 0.0)
				var p := RodamonLand.rim(TAU * i / ROUND, skin[r + k.y].x + fold, size)
				p.y = F + skin[r + k.y].y
				q.append(p)
			var c0 := _hide(HIDE.lerp(HIDE_DARK, clampf(r / 3.0, 0.0, 1.0)))
			var c1 := _hide(HIDE.lerp(HIDE_DARK, clampf((r + 1) / 3.0, 0.0, 1.0)))
			var inside := Vector3(q[0].x, 0, q[0].z) * 0.6 + Vector3.UP * (F - 6.0)
			l._tri_shaded(q[0], q[1], q[2], inside, c0, c0, c1)
			l._tri_shaded(q[1], q[3], q[2], inside, c0, c1, c1)
	# Moss that hangs from the rim, and the ropes of the harness round it.
	for k in 46:
		var a := _rng.randf() * TAU
		var at := RodamonLand.rim(a, 1.6, size) + Vector3.UP * (F - 3.4 - _rng.randf())
		var long := _rng.randf_range(1.4, 4.6)
		l.prism(at, at + Vector3(0, -long, 0) + RodamonLand.rim(a, 0.0, size).normalized() * 0.2, 0.34, 0.03, 4, (MOSS if not rival else Color(0.2, 0.18, 0.2)).darkened(_rng.randf() * 0.35))
	# Shoulders.
	for at: Vector2 in legs:
		var s := signf(at.x)
		l.ovoid(Vector3(at.x - s * 1.6, HIP_Y + 0.4, at.y), Vector3(5.2, 5.0, 6.4), _hide(HIDE), _hide(HIDE_DARK), 6, 12)
	return l


func _leg(i: int) -> Node3D:
	var at: Vector2 = legs[i]
	var root := Node3D.new()
	root.position = Vector3(at.x, HIP_Y, at.y)
	add_child(root)
	var l := LowPoly.new()
	l.ovoid(Vector3(0, -1.2, 0), Vector3(4.1, 4.6, 4.6), _hide(HIDE), _hide(HIDE.darkened(0.1)), 6, 11)
	l.prism(Vector3(0, -2.0, 0), Vector3(0, -THIGH, 0), 3.7, 2.7, 11, _hide(HIDE.darkened(0.06)))
	for k in 3:
		l.prism(Vector3(0, -4.6 - k * 1.5, 0), Vector3(0, -5.0 - k * 1.5, 0), 3.42 - k * 0.26, 3.36 - k * 0.26, 11, _hide(HIDE_DARK))
	_part(root, l)
	var shank := Node3D.new()
	shank.name = "Shank"
	shank.position = Vector3(0, -THIGH, 0)
	root.add_child(shank)
	l = LowPoly.new()
	l.ovoid(Vector3.ZERO, Vector3(3.0, 2.9, 3.1), _hide(HIDE), _hide(HIDE_DARK), 5, 11)
	var front := -1.0
	l.ovoid(Vector3(0, 0.1, front * 2.0), Vector3(2.0, 2.3, 1.5), _bone(SHELL), _bone(SHELL_DARK), 4, 9) # the kneecap: a plate of shell
	l.ovoid(Vector3(0, 0.2, front * 2.9), Vector3(1.0, 1.3, 0.9), _bone(SHELL_PALE), _bone(SHELL), 4, 7)
	l.prism(Vector3(0, 0, 0), Vector3(0, -SHANK + 0.5, 0), 2.7, 2.35, 11, _hide(HIDE.darkened(0.1)))
	l.prism(Vector3(0, -3.4, 0), Vector3(0, -4.0, 0), 2.62, 2.6, 11, IRON) # the climbing ring of the harness
	for k in 6:
		var a := TAU * k / 6.0
		l.prism(Vector3(sin(a) * 2.55, -3.7, cos(a) * 2.55), Vector3(sin(a) * 2.95, -3.7, cos(a) * 2.95), 0.22, 0.12, 5, BRASS)
	_part(shank, l)
	var foot := Node3D.new()
	foot.name = "Foot"
	foot.position = Vector3(0, -SHANK, 0)
	shank.add_child(foot)
	l = LowPoly.new()
	l.prism(Vector3(0, 1.0, 0), Vector3(0, -FOOT, 0), 2.4, 3.5, 11, _hide(HIDE_DARK))
	for k in 5:
		var a := (k - 2) * 0.5
		var d := Vector3(sin(a), 0, -cos(a))
		l.ovoid(d * 3.2 + Vector3(0, -FOOT + 0.75, 0), Vector3(0.85, 0.95, 0.85), _bone(HORN), _bone(NAIL), 4, 7)
	_part(foot, l)
	return root


func _build_neck() -> void:
	var parent: Node3D = self
	var at := Vector3(0, -2.6, 1.5 - size.y)
	var r := 6.0
	for k in 5:
		var n := Node3D.new()
		n.position = at
		parent.add_child(n)
		_neck.append(n)
		var l := LowPoly.new()
		var r2 := r * 0.885
		var fr := _hide(HIDE.lerp(HIDE_PALE, 0.06 * k))
		l.ovoid(Vector3(0, 0, -1.8), Vector3(r, r * 0.98, 4.2), fr, _hide(HIDE_DARK), 7, 12)
		l.prism(Vector3(0, -r * 0.05, -0.6), Vector3(0, -r * 0.05, -5.6), r * 0.93, r2 * 0.93, 12, fr.darkened(0.08))
		# Plates along the back of it, and moss between them.
		l.ovoid(Vector3(0, r * 0.82, -2.0), Vector3(r * 0.52, r * 0.34, 2.3), _bone(SHELL_PALE.lerp(SHELL, 0.5)), _bone(SHELL_DARK), 4, 8)
		l.prism(Vector3(0, r * 1.0, -2.0), Vector3(0, r * 1.42, -0.9), r * 0.2, 0.0, 5, _bone(HORN))
		for q in 5:
			var s := _rng.randf_range(-1.0, 1.0)
			l.ovoid(Vector3(s * r * 0.8, r * (0.72 - absf(s) * 0.32), _rng.randf_range(-4.0, 0.4)), Vector3(1.1, 0.5, 1.2), MOSS if not rival else Color(0.2, 0.18, 0.2), (MOSS if not rival else Color(0.2, 0.18, 0.2)).darkened(0.2), 3, 6)
		if k % 2 == 1: # the harness: a collar of iron and brass, chains from it back to the prow
			l.prism(Vector3(0, 0, -2.4), Vector3(0, 0, -3.3), r * 1.03, r * 1.02, 14, IRON)
			for q in 9:
				var a := TAU * q / 9.0
				l.ovoid(Vector3(sin(a) * r * 1.03, cos(a) * r * 1.03, -2.85), Vector3.ONE * 0.34, BRASS, BRASS.darkened(0.3), 3, 6)
		_part(n, l)
		parent = n
		at = Vector3(0, 0, -4.9)
		r = r2
	_head = Node3D.new()
	_head.scale = Vector3.ONE * 1.32
	_head.position = Vector3(0, 0.8, -4.2)
	parent.add_child(_head)
	_part(_head, _skull())
	_lit = _part(_head, _lights(not rival), true)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -2.0, -1.2)
	_head.add_child(_jaw)
	var l := LowPoly.new()
	l.ovoid(Vector3(0, -0.6, -4.2), Vector3(2.5, 1.1, 5.2), _hide(HIDE_PALE), _hide(HIDE_DARK), 5, 10)
	l.prism(Vector3(0, -0.2, -8.2), Vector3(0, 0.9, -9.4), 1.3, 0.3, 6, _bone(HORN))
	for k in 16: # its beard
		var s := _rng.randf_range(-2.0, 2.0)
		var z := _rng.randf_range(-7.4, -1.0)
		l.prism(Vector3(s, -1.2, z), Vector3(s * 1.1, -1.8 - _rng.randf_range(1.2, 3.8), z + 0.5), 0.42, 0.02, 4, (MOSS if not rival else Color(0.16, 0.14, 0.16)).darkened(_rng.randf() * 0.3))
	_part(_jaw, l)


## Its eyes: gold, or a chained one's red; and a lantern on each horn of ours.
func _lights(free: bool) -> LowPoly:
	var g := LowPoly.new()
	for s: float in [-1.0, 1.0]:
		g.ovoid(Vector3(s * 3.42, 1.5, -4.6), Vector3(0.42, 0.72, 0.8), EYE if free else Color(1.0, 0.25, 0.12), EYE.darkened(0.25) if free else Color(0.7, 0.1, 0.05), 4, 8)
		if not rival:
			g.prism(Vector3(s * 8.7, 1.4, -5.6), Vector3(s * 8.7, 2.9, -5.6), 0.5, 0.62, 7, Color(1.0, 0.74, 0.36))
	return g


## Its chains are off: it looks at you as ours does.
func set_free() -> void:
	if _lit:
		_lit.mesh = _lights(true).commit()


## Its head: long and heavy, a beak like a tortoise's, a brow of shell, and two horns that sweep out and forward.
func _skull() -> LowPoly:
	var l := LowPoly.new()
	l.ovoid(Vector3(0, 0.6, -1.6), Vector3(3.7, 3.4, 4.2), _hide(HIDE), _hide(HIDE_DARK), 7, 12)
	l.ovoid(Vector3(0, 0.1, -6.0), Vector3(2.8, 2.4, 4.4), _hide(HIDE_PALE), _hide(HIDE), 6, 11)
	l.prism(Vector3(0, 0.4, -8.6), Vector3(0, -1.9, -11.2), 2.1, 0.25, 8, _bone(HORN)) # the beak
	l.ovoid(Vector3(0, 0.9, -9.0), Vector3(1.9, 1.3, 1.6), _bone(HORN.darkened(0.12)), _bone(HORN.darkened(0.3)), 4, 9)
	for s: float in [-1.0, 1.0]:
		l.ovoid(Vector3(s * 0.8, 1.5, -10.0), Vector3(0.34, 0.24, 0.4), Color(0.08, 0.07, 0.07), Color(0.05, 0.05, 0.05), 3, 6)
		l.ovoid(Vector3(s * 3.0, 1.45, -4.6), Vector3(0.8, 1.15, 1.35), _hide(HIDE_DARK), _hide(HIDE_DARK.darkened(0.2)), 4, 9) # the socket
		l.ovoid(Vector3(s * 2.75, 2.75, -4.5), Vector3(1.35, 0.6, 1.9), _bone(SHELL), _bone(SHELL_DARK), 4, 8, Basis(Vector3.BACK, -s * 0.3)) # the brow over it
		l.ovoid(Vector3(s * 3.4, -0.2, -0.6), Vector3(0.9, 1.6, 1.4), _hide(HIDE_DARK), _hide(HIDE_DARK), 4, 8)
		var p := MapAstra.bend(Vector3(s * 2.6, 2.9, -0.8), Vector3(s * 11.2, 6.4, 1.8), Vector3(s * 8.7, 4.6, -7.6), 10)
		for k in p.size() - 1:
			var ra := lerpf(1.35, 0.12, float(k) / 10.0)
			var rb := lerpf(1.35, 0.12, float(k + 1) / 10.0)
			l.prism(p[k], p[k + 1], ra, rb, 8, _bone(HORN.darkened(0.16 * (k % 2) + 0.02 * k)))
		if not rival:
			l.prism(Vector3(s * 8.9, 5.0, -5.6), Vector3(s * 8.7, 3.1, -5.6), 0.07, 0.07, 4, IRON)
			l.prism(Vector3(s * 8.7, 2.9, -5.6), Vector3(s * 8.7, 3.4, -5.6), 0.85, 0.12, 7, BRASS)
			l.prism(Vector3(s * 8.7, 1.1, -5.6), Vector3(s * 8.7, 1.4, -5.6), 0.4, 0.7, 7, BRASS)
		# The bridle.
		l.prism(Vector3(s * 3.6, 0.8, -1.6), Vector3(s * 2.7, -0.4, -7.2), 0.2, 0.2, 5, IRON)
	l.ovoid(Vector3(0, 3.5, -1.8), Vector3(2.4, 1.0, 3.0), _bone(SHELL_PALE), _bone(SHELL), 4, 10)
	l.ovoid(Vector3(0, 4.1, -1.2), Vector3(1.6, 0.7, 2.0), MOSS if not rival else IRON, (MOSS if not rival else IRON).darkened(0.2), 3, 8)
	l.prism(Vector3(0, 0.1, -7.1), Vector3(0, 0.1, -7.6), 2.72, 2.62, 12, IRON)
	for q in 7:
		var a := PI * (q - 3) / 6.5
		l.ovoid(Vector3(sin(a) * 2.75, cos(a) * 2.4 + 0.1, -7.35), Vector3.ONE * 0.28, BRASS, BRASS.darkened(0.3), 3, 6)
	if rival: # driven: a hood of iron, and hooks in it
		l.ovoid(Vector3(0, 2.3, -4.8), Vector3(3.5, 1.7, 3.1), IRON, IRON.darkened(0.3), 5, 10)
		for s: float in [-1.0, 1.0]:
			for k in 3:
				l.prism(Vector3(s * 2.6, 3.0, -3.0 - k * 1.6), Vector3(s * 3.9, 4.8, -2.4 - k * 1.6), 0.34, 0.0, 5, IRON.lightened(0.15))
	return l


func _build_tail() -> void:
	var parent: Node3D = self
	var at := Vector3(0, -4.4, size.y - 2.0)
	var r := 4.0
	for k in 5:
		var n := Node3D.new()
		n.position = at
		parent.add_child(n)
		_tail.append(n)
		var l := LowPoly.new()
		l.prism(Vector3(0, 0, -0.6), Vector3(0, 0, 5.0), r, r * 0.72, 9, _hide(HIDE.darkened(0.05 * k)))
		l.prism(Vector3(0, r * 0.6, 2.0), Vector3(0, r * 1.35, 3.2), r * 0.26, 0.0, 5, _bone(SHELL_PALE))
		_part(n, l)
		parent = n
		at = Vector3(0, 0, 4.7)
		r *= 0.72


## `delta` seconds further on: feet on the ground where the ground is, the neck and tail after them.
func walk(delta: float) -> void:
	phase = fposmod(phase + delta * pace / PERIOD, 1.0)
	bob = sin(phase * TAU * 2.0) * 0.28 * pace
	if stamping > 0.0:
		stamping = maxf(0.0, stamping - delta)
	var under := RodamonLand.GROUND + down * RodamonRoad.KNEEL
	for i in legs.size():
		var step := AstraModels.stride(phase + (0.5 if i in [0, 3, 4] else 0.0) + (0.06 if i > 3 else 0.0), STRIDE * maxf(pace, 0.04), 3.6 * minf(1.0, pace * 1.6))
		var side := 0 if legs[i].x < 0.0 else 1
		var lift := step.y
		if stamping > 0.0 and i in [2, 3]: # up, held, and down with all its weight: the left, then the right
			var t := clampf((STAMP - stamping - 0.62 * side) / 1.15, 0.0, 1.0)
			lift += 6.4 * sin(minf(t / 0.72, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.74, 0.86, t)) if t > 0.0 else 0.0
		var lame: float = hurt[side]
		lift *= 1.0 - 0.6 * lame
		var foot := Vector2(-step.x * (1.0 - 0.25 * lame) + legs[i].y * 0.02 + down * 4.0, under + FOOT + lift - bob - HIP_Y) # along z, and height, from the hip
		var d := clampf(foot.length(), 2.6, THIGH + SHANK - 0.05)
		var lean := atan2(foot.x, -foot.y)
		var at_hip := acos(clampf((THIGH * THIGH + d * d - SHANK * SHANK) / (2.0 * THIGH * d), -1.0, 1.0))
		var at_knee := acos(clampf((THIGH * THIGH + SHANK * SHANK - d * d) / (2.0 * THIGH * SHANK), -1.0, 1.0))
		var thigh := _legs[i]
		thigh.rotation.x = -(lean - at_hip)
		var shank := thigh.get_node("Shank") as Node3D
		shank.rotation.x = -(PI - at_knee)
		(shank.get_node("Foot") as Node3D).rotation.x = -(thigh.rotation.x + shank.rotation.x) - step.z * 0.7 * pace
	var t := phase * TAU
	_looks = move_toward(_looks, look, delta * 0.35)
	for k in _neck.size():
		var up := [0.42, 0.2, 0.04, -0.1, -0.2][k] as float
		_neck[k].rotation = Vector3(up - down * ([0.42, 0.24, 0.1, 0.0, -0.1][k] as float) + sin(t * 2.0 - k * 0.5) * 0.014 * pace, sin(t - k * 0.45) * 0.035 - _looks * 0.16, 0)
	_head.rotation = Vector3(-0.2 + down * 0.25 + sin(t * 2.0 - 2.6) * 0.035 * pace, sin(t - 2.4) * 0.05 - _looks * 0.2, sin(t - 2.0) * 0.03)
	_calling = move_toward(_calling, 0.0, delta * 0.5)
	_jaw.rotation.x = -0.1 - maxf(0.0, sin(t)) * 0.05 - _calling * 0.5
	for k in _tail.size():
		_tail[k].rotation = Vector3(0.2 - 0.05 * k, sin(t - k * 0.6) * 0.09 + _looks * 0.05, 0)


## It opens its mouth and calls.
func call_out() -> void:
	_calling = 1.0


## A place on the middle leg of this side: `down_by` metres under the hip along it, on its outer face, and `along`
## it (towards the tail). It moves as the leg does.
func on_leg(side: int, down_by: float, along := 0.0) -> Vector3:
	var thigh := _legs[2 + side]
	var out := 1.0 if side == 1 else -1.0
	if down_by < THIGH:
		return thigh.global_transform * Vector3(out * (4.0 - down_by * 0.12), -down_by, along * 3.6)
	return (thigh.get_node("Shank") as Node3D).global_transform * Vector3(out * 2.9, -(down_by - THIGH), along * 2.6)


func foot_at(i: int) -> Vector3:
	return (_legs[i].get_node("Shank/Foot") as Node3D).global_position

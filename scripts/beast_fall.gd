class_name BeastFall
extends RefCounted
## A Ferral dead. Its joints are points with weight, held apart as its bones held them; the blow that killed it
## throws them, and they come down on the ground and on each other. No two fall alike, and no phone is told how.

const PULL := -19.0
const TIMES := 5 # over the ties, each step

var rig: BeastRig
var settled := 0.0
var landed := false # the trunk has struck the ground: once, for the dust and the sound
var _p := PackedVector3Array()
var _was := PackedVector3Array()
var _r := PackedFloat32Array() # how thick it is there
var _m := PackedFloat32Array() # one over its weight
var _ties: Array[PackedFloat32Array] = [] # a, b, least, most
var _bones := PackedStringArray()
var _i := {}
var _ground := 0.0
var _heat := 1.0
var _hip_rest: Basis
var _chest_rest: Basis


func _init(r: BeastRig, push: Vector3, ground: float) -> void:
	rig = r
	var s := r.shape
	var h := s.tall
	var fat := float(s.gait.fat)
	var here := r.global_basis.inverse().orthonormalized()
	_ground = ground - r.global_position.y
	for n: String in ["thigh_l", "thigh_r", "arm_l", "arm_r", "neck", "head", "nose", "fore_l", "hand_l", "fore_r", "hand_r", "shin_l", "foot_l", "toe_l", "shin_r", "foot_r", "toe_r"]:
		_i[n] = _p.size()
		_bones.append(n)
		var at: Vector3 = r._g[s.bone[n]].origin if n != "nose" else r._g[s.bone.head] * Vector3(0, -0.02, 0.24 * h)
		_p.append(at)
		_r.append(h * (0.13 * fat if n.begins_with("thigh") or n.begins_with("arm") else 0.1 if n in ["neck", "head"] else 0.05))
		_m.append(0.35 if n.begins_with("thigh") or n.begins_with("arm") else 1.0)
	var shove := here * push
	var spin := Vector3(randf_range(-2.0, 2.0), randf_range(-2.5, 2.5), randf_range(-2.0, 2.0))
	var mid := (_p[0] + _p[1] + _p[2] + _p[3]) * 0.25
	for i in _p.size():
		var high := clampf(_p[i].y / h, 0.0, 2.0)
		var v := shove * (0.35 + 0.5 * high) + spin.cross(_p[i] - mid) + r._vel * 0.7 + Vector3(0, push.length() * 0.22, 0)
		_was.append(_p[i] - v / 60.0)
	var trunk := [0, 1, 2, 3, 4]
	for a: int in trunk:
		for b: int in trunk:
			if a < b:
				_tie(a, b, 1.0, 1.0)
	_tie(4, 5, 1.0, 1.0)
	_tie(5, 6, 1.0, 1.0)
	_tie(4, 6, 0.75, 1.02)
	_tie(2, 5, 0.7, 1.25)
	_tie(3, 5, 0.7, 1.25)
	for n: String in ["_l", "_r"]:
		_tie(_i["arm" + n], _i["fore" + n], 1.0, 1.0)
		_tie(_i["fore" + n], _i["hand" + n], 1.0, 1.0)
		_tie_free(_i["arm" + n], _i["hand" + n], 0.45, 0.99, _i["fore" + n])
		_tie(_i["thigh" + n], _i["shin" + n], 1.0, 1.0)
		_tie(_i["shin" + n], _i["foot" + n], 1.0, 1.0)
		_tie(_i["foot" + n], _i["toe" + n], 1.0, 1.0)
		_tie_free(_i["thigh" + n], _i["foot" + n], 0.42, 0.97, _i["shin" + n])
		_tie_free(_i["shin" + n], _i["toe" + n], 0.55, 0.95, _i["foot" + n])
	_tie(_i.shin_l, _i.shin_r, 0.5, 9.0)
	_tie(_i.fore_l, _i.fore_r, 0.6, 9.0)
	_hip_rest = _frame(s.at[s.bone.thigh_l], s.at[s.bone.thigh_r], (s.at[s.bone.arm_l] + s.at[s.bone.arm_r]) * 0.5)
	_chest_rest = _frame(s.at[s.bone.arm_l], s.at[s.bone.arm_r], (s.at[s.bone.thigh_l] + s.at[s.bone.thigh_r]) * 0.5)


func _tie(a: int, b: int, least: float, most: float) -> void:
	var d := _p[a].distance_to(_p[b])
	_ties.append(PackedFloat32Array([a, b, d * least, d * most]))


## A joint between the two bends, but neither shuts on itself nor turns inside out.
func _tie_free(a: int, b: int, least: float, most: float, by: int) -> void:
	var d := _p[a].distance_to(_p[by]) + _p[by].distance_to(_p[b])
	_ties.append(PackedFloat32Array([a, b, d * least, d * most]))


static func _frame(l: Vector3, r: Vector3, other: Vector3) -> Basis:
	var x := (l - r).normalized()
	var y := other - (l + r) * 0.5
	y = (y - x * y.dot(x)).normalized()
	if y.length_squared() < 0.5 or x.length_squared() < 0.5: # (folded flat on itself, for a frame)
		return Basis.IDENTITY
	return Basis(x, y, x.cross(y))


func step(delta: float) -> void:
	var steps := clampi(roundi(delta * 60.0), 1, 4)
	var moved := 0.0
	for n in steps:
		for i in _p.size():
			var v := (_p[i] - _was[i]) * 0.985
			var on := _p[i].y <= _ground + _r[i] + 0.012
			if on:
				v.x *= 0.72
				v.z *= 0.72
			_was[i] = _p[i]
			_p[i] += v + Vector3(0, PULL / 3600.0, 0)
			moved = maxf(moved, v.length())
		for t in TIMES:
			for c in _ties:
				var a := int(c[0])
				var b := int(c[1])
				var d := _p[b] - _p[a]
				var far := d.length()
				if far < 0.0001 or (far >= c[2] and far <= c[3]):
					continue
				var fix := d * ((far - clampf(far, c[2], c[3])) / far / (_m[a] + _m[b]))
				_p[a] += fix * _m[a]
				_p[b] -= fix * _m[b]
			for i in _p.size():
				if _p[i].y < _ground + _r[i]:
					_p[i].y = _ground + _r[i]
	if not landed and minf(minf(_p[0].y, _p[1].y), minf(_p[2].y, _p[3].y)) < _ground + _r[0] * 1.5:
		landed = true
	settled = settled + delta if moved < 0.004 else 0.0
	_wear(delta)


func _wear(delta: float) -> void:
	var s := rig.shape
	var b := s.bone
	var g := rig._g
	var hips := _frame(_p[0], _p[1], (_p[2] + _p[3]) * 0.5) * _hip_rest.transposed()
	var chest := _frame(_p[2], _p[3], (_p[0] + _p[1]) * 0.5) * _chest_rest.transposed()
	g[b.hips] = Transform3D(hips, (_p[0] + _p[1]) * 0.5 - hips * ((s.at[b.thigh_l] + s.at[b.thigh_r]) * 0.5 - s.at[b.hips]))
	g[b.spine] = Transform3D(hips.orthonormalized().slerp(chest.orthonormalized(), 0.5), g[b.hips] * (s.at[b.spine] - s.at[b.hips]))
	g[b.chest] = Transform3D(chest, g[b.spine] * (s.at[b.chest] - s.at[b.spine]))
	var neck := BeastRig._along(chest, s.at[b.head] - s.at[b.neck], _p[5] - _p[4])
	g[b.neck] = Transform3D(neck, g[b.chest] * (s.at[b.neck] - s.at[b.chest]))
	var head := BeastRig._along(neck, Vector3(0, -0.02, 0.24), _p[6] - _p[5])
	g[b.head] = Transform3D(head, g[b.neck] * (s.at[b.head] - s.at[b.neck]))
	g[b.jaw] = Transform3D(head * Basis(Vector3.RIGHT, 0.45), g[b.head] * (s.at[b.jaw] - s.at[b.head]))
	for n: String in ["_l", "_r"]:
		g[b["clav" + n]] = Transform3D(chest, g[b.chest] * (s.at[b["clav" + n]] - s.at[b.chest]))
		var arm := BeastRig._along(chest, s.at[b["fore" + n]] - s.at[b["arm" + n]], _p[_i["fore" + n]] - _p[_i["arm" + n]])
		g[b["arm" + n]] = Transform3D(arm, g[b["clav" + n]] * (s.at[b["arm" + n]] - s.at[b["clav" + n]]))
		var fore := BeastRig._along(arm, s.at[b["hand" + n]] - s.at[b["fore" + n]], _p[_i["hand" + n]] - _p[_i["fore" + n]])
		g[b["fore" + n]] = Transform3D(fore, g[b["arm" + n]] * (s.at[b["fore" + n]] - s.at[b["arm" + n]]))
		g[b["hand" + n]] = Transform3D(fore, g[b["fore" + n]] * (s.at[b["hand" + n]] - s.at[b["fore" + n]]))
		var last := hips
		for pair: Array in [["thigh", "shin"], ["shin", "foot"], ["foot", "toe"]]:
			var i: int = b[pair[0] + n]
			last = BeastRig._along(last, s.at[b[pair[1] + n]] - s.at[i], _p[_i[pair[1] + n]] - _p[_i[pair[0] + n]])
			g[i] = Transform3D(last, _p[_i[pair[0] + n]])
		g[b["toe" + n]] = Transform3D(last, _p[_i["toe" + n]])
		if b.has("ear" + n):
			g[b["ear" + n]] = Transform3D(head, g[b.head] * (s.at[b["ear" + n]] - s.at[b.head]))
	for k in s.tail:
		var i: int = b["tail%d" % k]
		var mum: Transform3D = g[s.up[i]]
		g[i] = Transform3D(mum.basis * Basis(Vector3.RIGHT, 0.25), mum * (s.at[i] - s.at[s.up[i]]))
	rig._commit()
	_heat = maxf(0.05, _heat - delta * 0.55) # its fire goes out
	if rig.ember:
		var heat := _heat * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.03))
		rig.ember.albedo_color = Color(heat, heat, heat)

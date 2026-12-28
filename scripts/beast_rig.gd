class_name BeastRig
extends Node3D
## The bodies of Tornada's Ferrals: one sculpted skin (tools/beasts, assets/beasts) on some thirty bones,
## and what moves it. Nothing here is a recorded animation. Every frame a pose is made of:
##   - its gait: feet that stay where they are put (each leg is solved from hip to toe), as long a stride as it
##     is going fast, on two legs or, for those that can, down on all fours;
##   - its move: a blow, a howl, a shot, from BeastMoves, as angles over time;
##   - what a body does by itself: breath, weight leaning into turns, a flinch when struck, a tail that follows.
## The head is posed against the ground and not against the neck, so it stays on you while the body works.
## When it dies its joints become points with weight, thrown by the blow, and fall as they fall (Fallen).

const LOOK := preload("res://assets/shaders/beast.gdshader")
const NEAR := 15.0 # metres from the eye within which it is posed every frame
const WHOLE := 11.0 # within which it is drawn with every point it was sculpted with (4 m less on Low)
const FAR := 38.0 # and beyond which only every fourth

## What a pose is made of. Angles in degrees; lengths in the height of its hips. Forward and up are positive:
## a spine leans forward, an arm swings forward, an elbow and a jaw open and close from 0 up.
enum {HX, HY, HZ, HP, HW, HR, SP, SW, SR, CP, CW, CR, NP, NW, NR, DP, DW, DR, JAW,
	LA, LO, LT, LE, LW, RA, RO, RT, RE, RW, LX, LY, LZ, LP, RX, RY, RZ, RP, TP, TW, EAR, FOUR, UP, HEAT, COUNT}
const NAMES := {"hx": HX, "hy": HY, "hz": HZ, "hp": HP, "hw": HW, "hr": HR, "sp": SP, "sw": SW, "sr": SR, "cp": CP, "cw": CW, "cr": CR,
	"np": NP, "nw": NW, "nr": NR, "dp": DP, "dw": DW, "dr": DR, "jaw": JAW, "la": LA, "lo": LO, "lt": LT, "le": LE, "lw": LW,
	"ra": RA, "ro": RO, "rt": RT, "re": RE, "rw": RW, "lx": LX, "ly": LY, "lz": LZ, "lp": LP, "rx": RX, "ry": RY, "rz": RZ, "rp": RP,
	"tp": TP, "tw": TW, "ear": EAR, "four": FOUR, "up": UP, "heat": HEAT}

static var _look: ShaderMaterial
static var _skins := {}
static var _made := {} # id -> what is worked out once for every body of a kind
static var _looked := -1
static var _eye_at := Vector3.ZERO
static var _eye := false
static var _eye_way := Vector3.FORWARD

class Shape: # how a kind is made
	var names: PackedStringArray
	var up: PackedInt32Array
	var at: PackedVector3Array
	var bone := {}
	var tall := 1.0 # its hips over the ground
	var marks := {}
	var tail := 0
	var i_root := 0
	var i_hips := 0
	var i_spine := 0
	var i_chest := 0
	var i_neck := 0
	var i_head := 0
	var i_jaw := 0
	var thigh := PackedInt32Array() # left, right: and so on
	var shin := PackedInt32Array()
	var foot := PackedInt32Array()
	var toe := PackedInt32Array()
	var clav := PackedInt32Array()
	var arm := PackedInt32Array()
	var fore := PackedInt32Array()
	var hand := PackedInt32Array()
	var ear := PackedInt32Array()
	var tails := PackedInt32Array()
	var l_thigh := 1.0 # how long each is
	var l_shin := 1.0
	var l_arm := 1.0
	var l_fore := 1.0
	var g_walk := 0.0 # how it goes (BeastMoves.GAIT)
	var g_leap := 0.0
	var g_run := 0.0
	var g_four := 0.0
	var g_always := 0.0
	var g_breath := 0.0
	var g_weight := 0.0
	var g_sink := 0.0
	var g_lean := 0.0
	var g_lift := 0.0
	var g_swing := 0.0
	var g_head := 0.0
	var g_twitch := 0.0
	var g_palm := 0.0
	var g_jaw := 0.0
	var d_y := 0.0 # and how, on all fours
	var d_z := 0.0
	var d_hips := 0.0
	var d_spine := 0.0
	var d_chest := 0.0
	var d_feet := 0.0
	var d_hands := 0.0
	var extra := PackedInt32Array() # what is carried: bones that no gait knows, that go where theirs goes
	var gait: Dictionary

var id := ""
var skeleton: Skeleton3D
var shape: Shape
var _whole: ArrayMesh
var _small: ArrayMesh
var ember: StandardMaterial3D
var mesh_node: MeshInstance3D
var fallen: BeastFall
var clock := randf() * 10.0
var carried := {} # a carried bone's own turn (Basis), by its name
var held := {} # and its aim, in the body's space
var hold := 0.0 # how firmly: the left hand goes to its grip
var slid := {} # and how far it has gone along itself (Vector3)
var step_done := 0 # footfalls, for whoever wants to hear them

var _pose := PackedFloat32Array()
var _from := PackedFloat32Array()
var _move := ""
var _since := 0.0
var _phase := randf()
var _vel := Vector3.ZERO # over the ground, in its own space
var _was_at := Vector3.INF
var _was_yaw := 0.0
var _turn := 0.0
var _flinch := Vector3.ZERO # pitch, roll, twist
var _flinch_v := Vector3.ZERO
var _tail := Vector2.ZERO
var _tail_v := Vector2.ZERO
var _lean := Vector2.ZERO
var _run := 0.0
var _four := 0.0
var _count := randi() % 4
var _stood := false # it has been given a pose since it came
var _owed := 0.0
var _g: Array[Transform3D] = [] # each bone in the body's space, this frame


static func look() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = LOOK
	return _look


static func _shape_of(id_: String, mesh: ArrayMesh) -> Shape:
	if _made.has(id_):
		return _made[id_]
	var s := Shape.new()
	s.names = mesh.get_meta("bones")
	s.up = mesh.get_meta("parents")
	s.at = mesh.get_meta("at")
	s.marks = mesh.get_meta("marks", {})
	for i in s.names.size():
		s.bone[s.names[i]] = i
		if s.names[i].begins_with("tail"):
			s.tail += 1
	for i in s.names.size():
		var n := s.names[i]
		if not (n.begins_with("tail") or n in ["root", "hips", "spine", "chest", "neck", "head", "jaw"] or n.get_slice("_", 0) in ["clav", "arm", "fore", "hand", "thigh", "shin", "foot", "toe", "ear"]):
			s.extra.append(i)
	if not s.bone.has("hips"): # an engine, or a bird: driven by whoever made it (FerralModels)
		s.tall = float(mesh.get_meta("tall", 1.0)) * 0.5
	else:
		s.tall = s.at[s.bone["hips"]].y
	s.gait = BeastMoves.GAITS.get(id_, BeastMoves.GAIT).duplicate()
	s.gait.merge(BeastMoves.GAIT)
	for key: String in s.gait:
		if key == "down":
			for d: String in s.gait.down:
				s.set("d_" + d, float(s.gait.down[d]))
		elif key != "fat":
			s.set("g_" + key, float(s.gait[key]))
	if s.bone.has("hips"):
		for n: String in ["root", "hips", "spine", "chest", "neck", "head", "jaw"]:
			s.set("i_" + n, s.bone[n])
		for n: String in ["thigh", "shin", "foot", "toe", "clav", "arm", "fore", "hand", "ear"]:
			if s.bone.has(n + "_l"):
				s.set(n, PackedInt32Array([s.bone[n + "_l"], s.bone[n + "_r"]]))
		for k in s.tail:
			s.tails.append(s.bone["tail%d" % k])
		s.l_thigh = s.at[s.shin[0]].distance_to(s.at[s.thigh[0]])
		s.l_shin = s.at[s.foot[0]].distance_to(s.at[s.shin[0]])
		s.l_arm = s.at[s.fore[0]].distance_to(s.at[s.arm[0]])
		s.l_fore = s.at[s.hand[0]].distance_to(s.at[s.fore[0]])
	_made[id_] = s
	var skin := Skin.new()
	for i in s.names.size():
		skin.add_bind(i, Transform3D(Basis.IDENTITY, -s.at[i]))
	_skins[id_] = skin
	return s


static func make(id_: String) -> BeastRig:
	var rig := BeastRig.new()
	var mesh := load("res://assets/beasts/%s.res" % id_) as ArrayMesh
	var s := _shape_of(id_, mesh)
	rig.id = id_
	rig.shape = s
	rig.name = "FerralBody"
	var bones := Skeleton3D.new()
	rig.skeleton = bones
	for i in s.names.size():
		bones.add_bone(s.names[i])
		bones.set_bone_parent(i, s.up[i])
		bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, s.at[i] - (s.at[s.up[i]] if s.up[i] >= 0 else Vector3.ZERO)))
	bones.reset_bone_poses()
	rig.add_child(bones)
	var mi := MeshInstance3D.new()
	rig._whole = mesh
	rig._small = load("res://assets/beasts/%s_far.res" % id_)
	mi.mesh = mesh
	mi.skin = _skins[id_]
	mi.set_surface_override_material(0, look())
	if mesh.get_surface_count() > 1:
		rig.ember = MesenllaModels.glow_material().duplicate()
		mi.set_surface_override_material(1, rig.ember)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	bones.add_child(mi)
	mi.skeleton = NodePath("..")
	rig.mesh_node = mi
	rig._pose.resize(COUNT)
	rig._from.resize(COUNT)
	rig._g.resize(s.names.size())
	return rig


## Struck: it gives where it was hit. way: where the blow was going, in the world.
func flinch(way: Vector3, hard: float) -> void:
	var here := global_basis.inverse() * way if is_inside_tree() else way
	_flinch_v += Vector3(here.z * 9.0, randf_range(-3.0, 3.0), -here.x * 9.0 + randf_range(-3.0, 3.0)) * clampf(hard, 0.25, 1.6)


## Every frame. move: a name in BeastMoves of this kind ("" for none), warning: its wind-up or its blow, act_t: how
## long it has been at it, moving: metres a second.
func drive(move: String, warning: bool, act_t: float, moving: float, delta: float) -> void:
	if fallen:
		return
	_count += 1
	_owed += delta
	var every := 1
	if is_inside_tree():
		_look_out()
		if _eye:
			var to := global_position - _eye_at
			var far := to.length()
			every = 1 if far < (NEAR if Game.quality > 0 else 9.0) else 2 if far < FAR else 4
			if far > 6.0 and to.dot(_eye_way) < far * 0.35:
				every = 5 # out of sight: only so that it is right when you turn
	if _count % every != 0 and _stood:
		return
	_stood = true
	_dress()
	delta = minf(_owed, 0.2)
	_owed = 0.0
	clock += delta
	_feel(moving, delta)
	_blend(move, warning, act_t, delta)
	_put(delta)


## Near, whole; farther, the same with a third of the points: a phone moves every point of every body every frame.
func _dress() -> void:
	if not _eye or not is_inside_tree():
		return
	var far := global_position.distance_to(_eye_at)
	var edge := WHOLE * maxf(1.0, shape.tall) - (4.0 if Game.quality == 0 else 0.0)
	var want := _whole if far < edge - (0.0 if mesh_node.mesh == _whole else 1.0) else _small
	if mesh_node.mesh != want:
		mesh_node.mesh = want


func _look_out() -> void:
	var frame := Engine.get_process_frames()
	if frame == _looked:
		return
	_looked = frame
	var cam := get_viewport().get_camera_3d()
	_eye = cam != null
	if _eye:
		_eye_at = cam.global_position
		_eye_way = -cam.global_basis.z


## How it is going, from where it was: what no phone has to be told.
func _feel(moving: float, delta: float) -> void:
	var yaw := global_rotation.y if is_inside_tree() else 0.0
	var at := global_position if is_inside_tree() else Vector3.ZERO
	var vel := Vector3(0, 0, moving)
	if _was_at != Vector3.INF and moving > 0.05 and is_inside_tree():
		var over := (at - _was_at) / delta
		over.y = 0.0
		if over.length() < 40.0 and over.length() > 0.1:
			vel = Basis(Vector3.UP, -yaw) * over
	_was_at = at
	var ease := 1.0 - exp(-delta * 9.0)
	var gain := (vel - _vel) * ease
	_vel += gain
	var turn := clampf(angle_difference(_was_yaw, yaw) / delta, -8.0, 8.0)
	_was_yaw = yaw
	_turn = lerpf(_turn, turn, ease)
	_lean = _lean.lerp(Vector2(clampf(gain.z / delta * 1.1, -14.0, 14.0), clampf(_turn * minf(_vel.length(), 7.0) * 1.6, -16.0, 16.0)), 1.0 - exp(-delta * 7.0))
	# A flinch is a spring let go.
	var steps := maxi(1, ceili(delta / 0.03))
	for i in steps:
		var h := delta / steps
		_flinch_v += (-_flinch * 190.0 - _flinch_v * 17.0) * h
		_flinch += _flinch_v * h * 9.0
		_tail_v += (Vector2(-_vel.z * 1.6, -_turn * 9.0) - _tail * 1.0) * 26.0 * h - _tail_v * 6.0 * h
		_tail += _tail_v * h
	_flinch = _flinch.clamp(Vector3.ONE * -32.0, Vector3.ONE * 32.0)
	_tail = _tail.clamp(Vector2(-60, -60), Vector2(60, 60))


## From what it was doing to what it is doing.
func _blend(move: String, warning: bool, act_t: float, delta: float) -> void:
	var key := move + ("<" if warning else ">") if move != "" else ""
	if key != _move:
		_from = _pose.duplicate()
		_move = key
		_since = 0.0
	_since += delta
	var want := BeastMoves.sample(id, move, warning, act_t if move != "" else clock)
	if move == "" and _run > 0.01: # how it stands is not how it runs
		for i in BeastMoves.said(id):
			want[i] *= 1.0 - _run * 0.75
	var k := smoothstep(0.0, 0.07 if key.ends_with(">") else 0.16, _since)
	if k >= 1.0:
		_pose = want
	else:
		for i in COUNT:
			_pose[i] = lerpf(_from[i], want[i], k)


## The pose, made bones.
func _put(delta: float) -> void:
	var p := _pose
	var s := shape
	var h := s.tall
	var speed := _vel.length()
	var pace := speed / h
	_run = lerpf(_run, smoothstep(s.g_run * 0.62, s.g_run, speed), 1.0 - exp(-delta * 6.0))
	var want_four := maxf(p[FOUR], s.g_four * smoothstep(s.g_run * 0.75, s.g_run * 1.05, speed) * (1.0 if _move == "" else 0.0))
	want_four = maxf(want_four, s.g_always - p[UP])
	_four = lerpf(_four, want_four, 1.0 - exp(-delta * 7.0))
	var going := smoothstep(0.12, 0.6, speed)
	# --- the stride
	var duty := lerpf(0.62, 0.36, maxf(_run, _four))
	var stride := h * lerpf(s.g_walk, s.g_leap, maxf(_run, _four * 0.9)) * clampf(0.6 + pace * 0.12, 0.6, 1.25)
	var was := _phase
	_phase = fposmod(_phase + minf(speed / stride, 3.4) * delta, 1.0)
	if speed > 0.4 and (int(was * 2.0) != int(_phase * 2.0)):
		step_done += 1
	var up_run := _run * (1.0 - _four)
	var way := _vel / speed if speed > 0.05 else Vector3(0, 0, 1)
	var w1 := TAU * _phase
	var bob := sin(w1 * 2.0) * going
	var sway := sin(w1) * going
	var breath := sin(clock * s.g_breath)
	var still := 1.0 - going
	var weight := s.g_weight
	# --- hips
	var four := _four
	var flex := sin(w1 + 0.6) * four * going # the back opens and shuts as it gallops
	var hips := s.at[s.i_hips] + Vector3(p[HX] + sway * 0.028 * weight * (1.0 - four) + sin(clock * 0.7) * 0.012 * still,
		p[HY] + bob * lerpf(0.018, 0.05, _run) - up_run * s.g_sink - four * s.d_y + flex * 0.05 + breath * 0.004,
		p[HZ] + four * s.d_z) * h
	var hip_b := _basis(p[HP] + _lean.x * 0.5 + up_run * s.g_lean * 0.4 + four * s.d_hips - flex * 9.0 + _flinch.x * 0.3,
		p[HW] - sin(w1) * 7.0 * going * (1.0 - four) + _flinch.z * 0.2, p[HR] + sway * 4.0 * (1.0 - four) - _lean.y * 0.5 + _flinch.y * 0.3)
	_g[s.i_root] = Transform3D.IDENTITY
	_g[s.i_hips] = Transform3D(hip_b, hips)
	# --- back
	_turn_bone(s.i_spine, _basis(p[SP] + up_run * s.g_lean * 0.35 + four * s.d_spine + flex * 13.0 + breath * 0.6 + _flinch.x * 0.4,
		p[SW] + sin(w1) * 6.0 * going * (1.0 - four) + _flinch.z * 0.4 + sin(clock * 0.43) * 2.0 * still, p[SR] - sway * 3.0 * (1.0 - four) - _lean.y * 0.3 + _flinch.y * 0.4))
	_turn_bone(s.i_chest, _basis(p[CP] + up_run * s.g_lean * 0.25 + four * s.d_chest + flex * 11.0 + breath * 1.6 + _flinch.x * 0.5,
		p[CW] + sin(w1) * 8.0 * going * (1.0 - four) + _flinch.z * 0.5, p[CR] - sway * 2.0 * (1.0 - four) + _flinch.y * 0.5))
	# --- the head keeps to where it looks, whatever the back is doing
	var scan := (sin(clock * 0.61) + sin(clock * 0.37 + 2.0)) * 7.0 * still * (1.0 if _move == "" else 0.0)
	var twitch := maxf(0.0, sin(clock * 1.9 + sin(clock * 0.8) * 3.0) - 0.965) * 260.0 * s.g_twitch * (1.0 if _move == "" else 0.3)
	var see := _basis(p[DP] + s.g_head * (1.0 - four) + bob * 1.5 + _flinch.x * 0.7, p[DW] + scan + _turn * 5.0 + _flinch.z * 0.8, p[DR] + twitch + sin(clock * 0.5) * 3.0 * still + _flinch.y)
	var chest_b := _g[s.i_chest].basis
	var neck_b := chest_b.orthonormalized().slerp(see, 0.42) * _basis(p[NP], p[NW], p[NR])
	_g[s.i_neck] = Transform3D(neck_b.orthonormalized(), _g[s.i_chest] * (s.at[s.i_neck] - s.at[s.i_chest]))
	_g[s.i_head] = Transform3D(see, _g[s.i_neck] * (s.at[s.i_head] - s.at[s.i_neck]))
	_turn_bone(s.i_jaw, Basis(Vector3.RIGHT, deg_to_rad(p[JAW] + breath * 2.0 + s.g_jaw + maxf(0.0, bob) * 5.0 * _run)))
	# --- legs, from the ground up
	for k in 2:
		var side := 1.0 if k == 0 else -1.0
		var u := fposmod(_phase + (0.0 if k == 0 else lerpf(0.5, 0.14, four)), 1.0)
		var foot := _foot(u, duty, stride, lerpf(0.12, 0.3, maxf(_run, four)) * h * s.g_lift) * going
		var c := LX if k == 0 else RX
		var lead := way * foot.x
		var toe := s.at[s.toe[k]] + lead + Vector3(p[c] * side * h, foot.y + p[c + 1] * h, p[c + 2] * h + four * s.d_feet * h)
		_leg(k, side, toe, foot.z * going + p[c + 3], hip_b)
	# --- arms: swung from the shoulder; on all fours, put down like feet
	for k in 2:
		var c := LA if k == 0 else RA
		var swing := (sin(w1) * (1.0 if k == 1 else -1.0)) * going * (1.0 - four) * lerpf(s.g_swing, s.g_swing * 1.7, _run) * (1.0 if _move == "" else 0.25)
		var free := (1.0 if _move == "" else 0.3)
		_arm(k, p[c] + swing + _run * 8.0 * free - _lean.x * 0.4, p[c + 1] + breath * 1.2 + _run * 6.0 * free, p[c + 2], p[c + 3] + (maxf(0.0, swing) * 0.7 + _run * 26.0) * free, p[c + 4])
		if four > 0.02:
			var u := fposmod(_phase + 0.5 + (0.0 if k == 0 else 0.16), 1.0)
			var foot := _foot(u, duty, stride, 0.26 * h) * going
			var side := 1.0 if k == 0 else -1.0
			var shoulder := _g[s.arm[k]].origin
			_reach(k, side, Vector3(shoulder.x * 0.92, 0.03 * h + s.g_palm + foot.y, shoulder.z + s.d_hands * h) + way * foot.x, foot.z * going, four)
	# --- what follows
	for k in s.tail:
		var bone: int = s.tails[k]
		var more := 1.0 + k * 0.5
		_turn_bone(bone, _basis(p[TP] * 0.6 + _tail.x * 0.5 * more - four * 22.0 + sin(clock * 1.7 - k) * 4.0, p[TW] * 0.6 + _tail.y * 0.5 * more + sin(clock * (1.3 + _run * 6.0) - k * 0.9) * 8.0, 0))
	if s.ear.size() == 2:
		var lay := -p[EAR] - _run * 34.0 - minf(absf(_flinch.x) * 2.0, 40.0)
		var flick := maxf(0.0, sin(clock * 2.7) - 0.93) * 400.0
		_turn_bone(s.ear[0], _basis(lay, flick, 0))
		_turn_bone(s.ear[1], _basis(lay, -maxf(0.0, sin(clock * 2.1 + 1.0) - 0.93) * 400.0, 0))
	_commit()
	if ember:
		var heat := 0.78 + 0.14 * sin(clock * 5.0) + 0.07 * sin(clock * 13.0) + p[HEAT] * 1.4
		ember.albedo_color = Color(heat, heat, heat)


## Where a foot is at u (0..1) of its stride: along the way, up, and how far its heel is off the ground.
static func _foot(u: float, duty: float, stride: float, lift: float) -> Vector3:
	var half := stride * duty * 0.5
	if u < duty:
		var k := u / duty
		return Vector3(lerpf(half, -half, k), 0.0, smoothstep(0.55, 1.0, k) * 34.0)
	var w := (u - duty) / (1.0 - duty)
	var e := w * w * (3.0 - 2.0 * w)
	return Vector3(lerpf(-half, half, e), sin(w * PI) * lift, lerpf(34.0, -14.0, e) + sin(w * PI) * 22.0)


static func _basis(pitch: float, yaw: float, roll: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll)))


func _turn_bone(i: int, local: Basis) -> void:
	var up := _g[shape.up[i]]
	_g[i] = Transform3D(up.basis * local, up * (shape.at[i] - shape.at[shape.up[i]]))


## A limb of two bones from `from` to `to`: where its middle joint goes, on the side of `pole`.
static func _joint(from: Vector3, to: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := to - from
	var far := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998)
	var way := d.normalized()
	var a := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var out := pole - way * pole.dot(way)
	return from + way * a + out.normalized() * sqrt(maxf(0.0, l1 * l1 - a * a))


## Turned so that what lay along `rest` lies along `now`, having first been turned with `base`.
static func _along(base: Basis, rest: Vector3, now: Vector3) -> Basis:
	if now.length_squared() < 1e-8:
		return base
	var a := (base * rest).normalized()
	var b := now.normalized()
	if a.dot(b) > 0.99999:
		return base
	return Basis(Quaternion(a, b)) * base


func _leg(k: int, side: float, toe: Vector3, heel: float, hip_b: Basis) -> void:
	var s := shape
	var at := s.at
	var thigh: int = s.thigh[k]
	var shin: int = s.shin[k]
	var foot: int = s.foot[k]
	var toes: int = s.toe[k]
	var yaw := Basis(Vector3.UP, hip_b.get_euler().y + side * 0.06)
	var from := _g[s.i_hips] * (at[thigh] - at[s.i_hips])
	var up_ := yaw * (Basis(Vector3.RIGHT, deg_to_rad(heel)) * (at[foot] - at[toes]))
	var hock := toe + up_
	var l1 := s.l_thigh
	var l2 := s.l_shin
	var far := from.distance_to(hock)
	if far > (l1 + l2) * 0.995: # out of reach: the heel comes up, then the foot does
		hock = from + (hock - from) * ((l1 + l2) * 0.995 / far)
		toe = toe.lerp(hock - up_, 0.75)
		hock = toe + (hock - toe).normalized() * up_.length()
	var knee := _joint(from, hock, l1, l2, yaw * Vector3(side * 0.22, 0.1, 1.0))
	_g[thigh] = Transform3D(_along(yaw, at[shin] - at[thigh], knee - from), from)
	_g[shin] = Transform3D(_along(yaw, at[foot] - at[shin], hock - knee), knee)
	_g[foot] = Transform3D(_along(yaw, at[toes] - at[foot], toe - hock), hock)
	_g[toes] = Transform3D(yaw * Basis(Vector3.RIGHT, deg_to_rad(maxf(0.0, heel - 34.0) * 0.8 + minf(heel, 0.0))), toe)


func _arm(k: int, swing: float, out: float, twist: float, elbow: float, wrist: float) -> void:
	var s := shape
	var side := 1.0 if k == 0 else -1.0
	# The shoulder goes with the arm it carries.
	_turn_bone(s.clav[k], _basis(clampf(-swing * 0.12, -16.0, 16.0), side * clampf(-swing * 0.1, -14.0, 14.0), side * clampf(out * 0.2, -8.0, 24.0)))
	var turn := Basis(Vector3.UP, deg_to_rad(twist) * -side)
	_turn_bone(s.arm[k], Basis(Vector3.BACK, deg_to_rad(out) * side) * Basis(Vector3.RIGHT, deg_to_rad(-swing)) * turn)
	_turn_bone(s.fore[k], Basis(Vector3.RIGHT, deg_to_rad(-elbow)))
	_turn_bone(s.hand[k], Basis(Vector3.RIGHT, deg_to_rad(-wrist)))


## An arm put down as a leg.
func _reach(k: int, side: float, to: Vector3, heel: float, much: float) -> void:
	var s := shape
	var at := s.at
	var arm: int = s.arm[k]
	var fore: int = s.fore[k]
	var hand: int = s.hand[k]
	var from := _g[arm].origin
	var l1 := s.l_arm
	var l2 := s.l_fore
	var mid := _joint(from, to, l1, l2, Vector3(side * 0.35, 0.0, -1.0))
	var end := from + (to - from).limit_length((l1 + l2) * 0.998)
	var up_arm := _along(Basis.IDENTITY, at[fore] - at[arm], mid - from)
	var low := _along(Basis.IDENTITY, at[hand] - at[fore], end - mid)
	var arm_b := _g[arm].basis.orthonormalized().slerp(up_arm.orthonormalized(), much)
	_g[arm] = Transform3D(arm_b, from)
	var elbow := from + arm_b * (at[fore] - at[arm])
	var fore_b := _g[fore].basis.orthonormalized().slerp(low.orthonormalized(), much)
	_g[fore] = Transform3D(fore_b, elbow)
	var flat := Basis(Vector3.RIGHT, deg_to_rad(-78.0 + heel * 0.8))
	_g[hand] = Transform3D(_g[hand].basis.orthonormalized().slerp(flat, much), elbow + fore_b * (at[hand] - at[fore]))


## The left hand, to what the right one holds.
func _grip(to: Vector3, much: float) -> void:
	var s := shape
	var at := s.at
	var arm: int = s.arm[0]
	var fore: int = s.fore[0]
	var hand: int = s.hand[0]
	var from := _g[arm].origin
	var l1 := s.l_arm
	var l2 := s.l_fore
	var mid := _joint(from, to, l1, l2, Vector3(0.7, -1.0, -0.2))
	var arm_b := _g[arm].basis.orthonormalized().slerp(_along(_g[s.i_chest].basis, at[fore] - at[arm], mid - from), much).orthonormalized()
	var elbow := from + arm_b * (at[fore] - at[arm])
	_g[arm] = Transform3D(arm_b, from)
	var fore_b := _along(arm_b, at[hand] - at[fore], (to - elbow) if much > 0.6 else _g[hand].origin.lerp(to, much) - elbow)
	_g[fore] = Transform3D(fore_b, elbow)
	_g[hand] = Transform3D(fore_b, elbow + fore_b * (at[hand] - at[fore]))


func _commit() -> void:
	var up := shape.up
	for i in shape.extra:
		var n := shape.names[i]
		_turn_bone(i, carried.get(n, Basis.IDENTITY))
		if slid.has(n):
			_g[i].origin += _g[i].basis * (slid[n] as Vector3)
		if fallen == null and held.has(n): # held as it is aimed, whatever the hand does
			_g[i].basis = _g[i].basis.orthonormalized().slerp(held[n], hold)
	if hold > 0.0 and fallen == null and shape.marks.has("grip"):
		var m: Array = shape.marks.grip
		var i: int = shape.bone[m[0]]
		_grip(_g[i] * (Vector3(m[1][0], m[1][1], m[1][2]) - shape.at[i]), hold)
	for i in range(1, _g.size()):
		var mum := up[i]
		skeleton.set_bone_pose_rotation(i, (_g[mum].basis.transposed() * _g[i].basis).get_rotation_quaternion())
	skeleton.set_bone_pose_position(1, _g[1].origin)
	for n: String in slid:
		var i: int = shape.bone[n]
		skeleton.set_bone_pose_position(i, shape.at[i] - shape.at[up[i]] + (slid[n] as Vector3))


## Where a mark of the body is in the world (its muzzle, its hand, its furnace).
func mark(key: String) -> Vector3:
	if not shape.marks.has(key) or not is_inside_tree() or not shape.bone.has("hips"):
		if shape.marks.has(key) and is_inside_tree():
			var m_: Array = shape.marks[key]
			var j: int = shape.bone[m_[0]]
			return global_transform * (skeleton.get_bone_global_pose(j) * (Vector3(m_[1][0], m_[1][1], m_[1][2]) - shape.at[j]))
		return global_position + Vector3.UP * shape.tall * 1.4
	var m: Array = shape.marks[key]
	var i: int = shape.bone[m[0]]
	var v := Vector3(m[1][0], m[1][1], m[1][2])
	return global_transform * (_g[i] * (v - shape.at[i]))


## For whoever is not driven by a pose (the Rook, the Land-Crawler).
func look_after() -> void:
	_count += 1
	if _count % 8 == 0 and is_inside_tree():
		_look_out()
		_dress()


## Dead: the body is let go. push: the blow that did it, in metres a second.
func let_go(push: Vector3, ground: float) -> void:
	if not _stood: # killed before anyone had looked at it: it falls from its feet, not from a point
		drive("", false, 0.0, 0.0, 0.016)
	fallen = BeastFall.new(self, push, ground)


func get_up() -> void:
	fallen = null
	_stood = false
	_pose.fill(0.0)
	_from.fill(0.0)
	_move = ""
	_flinch = Vector3.ZERO
	_flinch_v = Vector3.ZERO
	_was_at = Vector3.INF
	_vel = Vector3.ZERO
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	if ember:
		ember.albedo_color = Color.WHITE

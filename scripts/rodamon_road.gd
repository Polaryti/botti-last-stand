class_name RodamonRoad
extends Node3D
## The land the beast walks through (docs/RODAMON.md): lengths of it that go past beneath, drawn from what the walk
## has chosen (`choose`), each made on another thread before it comes in sight and used again. Nothing of it is
## solid: only what comes up from it is.
##   A length knows what it is by its key (`key_of`): a kind of land, how two of them meet, or a fork.
##   A fork is a mountain in the middle of the way: the road to the left of it and the road to the right are
##   LEAN metres off to each side, and the whole land swings round the beast as it takes one of them (`track`).
##   In the ford the bed is DEEP lower and the land comes up by as much: the water reaches its belly.

const LONG := 72.0
const AHEAD := 5
const BEHIND := 2
const COLS := [-210.0, -170.0, -138.0, -112.0, -94.0, -80.0, -69.0, -60.0, -52.0, -45.0, -39.5, -35.0, -31.0, -26.0, -18.0, -8.0, 0.0, 8.0, 18.0, 26.0, 31.0, 35.0, 39.5, 45.0, 52.0, 60.0, 69.0, 80.0, 94.0, 112.0, 138.0, 170.0, 210.0]
const ROWS := 12
const LEAN := 92.0
const WIDE := 84.0 # how much wider the way is by the mountain
const VOTE := Vector2(-350.0, -205.0) # metres from a fork: the choice opens, and it is made
const DEEP := 9.0
const KNEEL := 13.5 # how much nearer the ground is when it is on its knees
## The night, by lengths: what each stretch is, and how many lengths it takes. Two at a fork: left, and right.
const STRETCHES := [
	{"kinds": ["forest"], "long": [9]},
	{"kinds": ["gorge", "salt"], "long": [7, 11]},
	{"kinds": ["ford"], "long": [9]},
	{"kinds": ["bones", "storm"], "long": [7, 11]},
	{"kinds": ["field"], "long": [99]}]

static var _noise: FastNoiseLite

var gone := 0.0 # metres walked
var picks := [-1, -1] # which way at each fork: 0 left, 1 right, -1 not yet
var rise := 0.0 # metres the land is nearer (it kneels)
var _pieces := {} # number of a length -> its MeshInstance3D
var _made := {} # key -> Mesh, or the task making it
var _mat: ShaderMaterial
var _wet: ShaderMaterial


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/passing.gdshader")
	_wet = ShaderMaterial.new()
	_wet.shader = load("res://assets/shaders/ford.gdshader")
	noise(0, 0, 1)
	for n in range(-BEHIND, AHEAD + 1): # the first of it is there from the start
		_mesh_now(key_of(n))
	place(0.0, 0.0)


func _exit_tree() -> void:
	for key: String in _made:
		if _made[key] is Dictionary:
			WorkerThreadPool.wait_for_task_completion((_made[key] as Dictionary)["task"])


# --- Which land is where -------------------------------------------------------------------------------

## The length each stretch begins at, as far as what is chosen says; the last entry is where it stops being known.
func begins() -> Array[int]:
	var out: Array[int] = [0]
	for i in STRETCHES.size():
		var s: Dictionary = STRETCHES[i]
		var which := 0
		if (s["kinds"] as Array).size() > 1:
			which = picks[0 if i == 1 else 1]
			if which < 0:
				break
		out.append(out[-1] + int(s["long"][which]))
	return out


## Metres left to the last of its roads: past a fork nobody has chosen at, as far as the middle of the two.
func to_last() -> float:
	var all := 0.0
	for i in STRETCHES.size() - 1:
		var long: Array = STRETCHES[i]["long"]
		var pick: int = picks[0 if i == 1 else 1] if long.size() > 1 else 0
		all += float(long[pick]) if pick >= 0 else (float(long[0]) + float(long[1])) * 0.5
	return maxf(0.0, all * LONG - gone)


func stretch_at(n: int) -> int:
	var b := begins()
	for i in range(b.size() - 1, -1, -1):
		if n >= b[i]:
			return mini(i, STRETCHES.size() - 1)
	return 0


func kind_of(stretch: int) -> String:
	var kinds: Array = STRETCHES[stretch]["kinds"]
	if kinds.size() == 1:
		return kinds[0]
	var which: int = picks[0 if stretch == 1 else 1]
	return kinds[which] if which >= 0 else ""


## What the n-th length is: "kind#variant", "a>b" where they meet, "a^1" and "a^2" where the way opens before a
## fork, "a^b|c" the fork itself, or "" while nobody has chosen.
func key_of(n: int) -> String:
	if n < 0:
		return "forest#%d" % posmod(n, 2)
	var b := begins()
	var i := stretch_at(n)
	if i >= b.size() - 1 and i < STRETCHES.size() - 1 and kind_of(i) == "":
		return ""
	var kind := kind_of(i)
	var last: int = b[i + 1] - 1 if i + 1 < b.size() else 1 << 20
	var forks := i in [0, 2]
	if forks and n == last:
		var two: Array = STRETCHES[i + 1]["kinds"]
		return "%s^%s|%s" % [kind, two[0], two[1]]
	if forks and n >= last - 2:
		return kind + ("^2" if n == last - 1 else "^1")
	if i in [1, 3] and n == last:
		return "%s>%s" % [kind, STRETCHES[i + 1]["kinds"][0]]
	return "%s#%d" % [kind, posmod(n, 2)]


## Where a fork's mountain stands (metres along the road), or INF.
func fork_at(which: int) -> float:
	var b := begins()
	var i := 1 if which == 0 else 3
	return (b[i] - 0.5) * LONG if i < b.size() else INF


## How far to the side the way lies here, all told (+X is right).
func track(at: float) -> float:
	var x := 0.0
	for k in 2:
		if picks[k] >= 0:
			var f := fork_at(k)
			x += (1.0 if picks[k] == 1 else -1.0) * LEAN * smoothstep(f - 170.0, f + 50.0, at)
	return x


## The road's own height here: only the ford's bed is not at 0.
func floor_at(at: float) -> float:
	var n := floori(at / LONG)
	var f := at / LONG - n
	var i := stretch_at(maxi(n, 0))
	if i == 2 and not key_of(n).contains("|"):
		return -DEEP
	if key_of(n).ends_with(">ford"):
		return -DEEP * smoothstep(0.1, 0.9, f)
	if n >= 0 and key_of(n).contains("|") and key_of(n).begins_with("ford"):
		return -DEEP * (1.0 - smoothstep(0.35, 1.0, f))
	return 0.0


# --- Walking -------------------------------------------------------------------------------------------

func walk(delta: float, speed: float) -> void:
	gone += delta * speed


## `bob` is the beast's step; the land goes the other way.
func place(bob: float, sway: float) -> void:
	var first := floori(gone / LONG)
	for n: int in _pieces.keys():
		if n < first - BEHIND or n > first + AHEAD:
			(_pieces[n] as Node).queue_free()
			_pieces.erase(n)
	for n in range(first - BEHIND, first + AHEAD + 1):
		var key := key_of(n)
		if key == "":
			continue
		if _pieces.has(n) and (_pieces[n] as Node).get_meta("key") == key:
			continue
		var mesh := _mesh_soon(key)
		if mesh:
			_put(n, key, mesh)
	for n in [first + AHEAD + 1, first + AHEAD + 2]: # and the next ones are being made
		if key_of(n) != "":
			_mesh_soon(key_of(n))
	var x := track(gone)
	var turn := atan2(track(gone + 4.0) - track(gone - 4.0), 8.0)
	var lift := -floor_at(gone) - bob + rise
	transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, sway), Vector3(0, RodamonLand.GROUND + lift, 0))
	for n: int in _pieces:
		(_pieces[n] as Node3D).position = Vector3(lane(n) - x, 0, gone - n * LONG)
	if _made.size() > 26:
		_forget()


## How far to the side this length was laid.
func lane(n: int) -> float:
	var x := 0.0
	for k in 2:
		if picks[k] >= 0 and (n + 0.5) * LONG > fork_at(k) + 1.0:
			x += LEAN if picks[k] == 1 else -LEAN
	return x


func _put(n: int, key: String, mesh: Mesh) -> void:
	if _pieces.has(n):
		(_pieces[n] as Node).queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("key", key)
	add_child(mi)
	_pieces[n] = mi
	if key.contains("ford"):
		var water := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(420, LONG)
		water.mesh = q
		water.material_override = _wet
		water.position = Vector3(0, -0.7, -LONG * 0.5)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(water)


func _forget() -> void:
	var used := {}
	for n: int in _pieces:
		used[(_pieces[n] as Node).get_meta("key")] = true
	for key: String in _made.keys():
		if _made[key] is Mesh and not used.has(key):
			_made.erase(key)


func _mesh_soon(key: String) -> Mesh:
	if not _made.has(key):
		var box := {"arrays": []}
		box["task"] = WorkerThreadPool.add_task(func() -> void: box["arrays"] = arrays_of(key))
		_made[key] = box
		return null
	if _made[key] is Mesh:
		return _made[key]
	var box: Dictionary = _made[key]
	if not WorkerThreadPool.is_task_completed(box["task"]):
		return null
	WorkerThreadPool.wait_for_task_completion(box["task"])
	return _keep(key, box["arrays"])


func _mesh_now(key: String) -> Mesh:
	return _made[key] if _made.get(key) is Mesh else _keep(key, arrays_of(key))


func _keep(key: String, arrays: Array) -> Mesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	_made[key] = m
	return m


# --- What each land is like ---------------------------------------------------------------------------------

static func noise(x: float, z: float, scale: float, seed_off := 0.0) -> float: # the same every LONG metres along z
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 77
		n.frequency = 1.0
		n.fractal_octaves = 3
		_noise = n
	var a := TAU * z / LONG
	var r := LONG / TAU
	return _noise.get_noise_3d(x * scale + seed_off, cos(a) * r * scale, sin(a) * r * scale)


static func height(kind: String, x: float, z: float) -> float:
	var out := absf(x)
	var side := 0.0 if x < 0.0 else 40.0
	var fine := noise(x, z, 0.09, side)
	var wide := noise(x, z, 0.022, side + 9.0)
	match kind:
		"forest":
			return smoothstep(26.0, 64.0, out) * (7.0 + wide * 12.0) + smoothstep(70.0, 190.0, out) * (26.0 + wide * 26.0) + fine * 1.3 * smoothstep(14.0, 30.0, out)
		"gorge":
			var edge := 39.0 + wide * 7.0 + fine * 2.5
			var up := smoothstep(edge, edge + 5.0, out) * 16.0 + smoothstep(edge + 7.0, edge + 11.0, out) * 11.5 + smoothstep(edge + 22.0, edge + 34.0, out) * 14.0
			return up + smoothstep(90.0, 190.0, out) * 16.0 + fine * (1.0 + up * 0.06) + smoothstep(24.0, edge, out) * 2.0
		"salt":
			return smoothstep(120.0, 200.0, out) * (10.0 + wide * 20.0) + fine * 0.18
		"ford":
			return -DEEP + smoothstep(48.0, 92.0, out) * (DEEP + 2.0 + wide * 5.0) + smoothstep(90.0, 190.0, out) * (18.0 + wide * 22.0) + fine * 1.2
		"bones":
			return smoothstep(60.0, 190.0, out) * (12.0 + wide * 22.0) + wide * 2.0 * smoothstep(20.0, 60.0, out) + fine * 0.8
		"storm":
			return smoothstep(40.0, 190.0, out) * (9.0 + wide * 16.0) + fine * 1.1 * smoothstep(20.0, 40.0, out)
		"field":
			return smoothstep(90.0, 200.0, out) * (14.0 + wide * 24.0) + wide * 2.4 * smoothstep(24.0, 70.0, out) + fine * 0.5
	return 0.0


static func colour(kind: String, x: float, z: float, h: float, steep: float) -> Color:
	var f := noise(x, z, 0.13, 21.0) * 0.5 + 0.5
	var w := noise(x, z, 0.04, 33.0) * 0.5 + 0.5
	match kind:
		"forest":
			var c := Color(0.105, 0.17, 0.085).lerp(Color(0.2, 0.235, 0.1), f).lerp(Color(0.21, 0.165, 0.1), w * 0.5)
			return c.lerp(Color(0.24, 0.25, 0.25), smoothstep(0.5, 0.9, steep)).lerp(Color(0.25, 0.2, 0.13), smoothstep(16.0, 7.0, absf(x)) * 0.7)
		"gorge":
			var band := fposmod(h * 0.19 + noise(x, z, 0.02, 5.0) * 0.5, 1.0)
			var rock := Color(0.42, 0.235, 0.15).lerp(Color(0.6, 0.39, 0.235), smoothstep(0.2, 0.5, band)).lerp(Color(0.3, 0.165, 0.13), smoothstep(0.62, 0.78, band))
			var top := Color(0.4, 0.3, 0.17).lerp(Color(0.27, 0.28, 0.13), f * 0.8)
			return top.lerp(rock, smoothstep(0.25, 0.7, steep))
		"salt":
			return Color(0.66, 0.66, 0.68).lerp(Color(0.8, 0.79, 0.78), f).lerp(Color(0.52, 0.5, 0.54), smoothstep(0.55, 0.75, w) * 0.7).lerp(Color(0.42, 0.33, 0.29), smoothstep(5.0, 13.0, h))
		"ford":
			var c := Color(0.14, 0.17, 0.13).lerp(Color(0.24, 0.25, 0.15), f)
			return c.lerp(Color(0.34, 0.31, 0.22), smoothstep(-2.4, -0.6, h) * (1.0 - smoothstep(0.2, 2.5, h))).lerp(Color(0.13, 0.2, 0.1), smoothstep(2.0, 6.0, h))
		"bones":
			return Color(0.42, 0.4, 0.4).lerp(Color(0.56, 0.52, 0.47), f).lerp(Color(0.3, 0.29, 0.33), w * 0.6)
		"storm":
			return Color(0.2, 0.22, 0.16).lerp(Color(0.33, 0.31, 0.18), f).lerp(Color(0.16, 0.16, 0.2), w * 0.55)
		"field":
			return Color(0.3, 0.36, 0.14).lerp(Color(0.5, 0.46, 0.19), f).lerp(Color(0.24, 0.31, 0.13), w * 0.5)
	return Color.GRAY


## The mountain in the middle of a fork.
static func massif(x: float, z: float) -> float:
	var d := Vector2(x / 34.0, (z + LONG * 0.5) / 33.0).length()
	var rough := noise(x, z, 0.06, 60.0)
	return maxf(0.0, 1.0 - d * d * (0.9 + rough * 0.5)) * (62.0 + rough * 22.0)


## How much wider the way is here, before a fork.
static func opened(key: String, z: float) -> float:
	if not key.contains("^"):
		return 0.0
	if key.contains("|"):
		return WIDE
	var f := clampf(-z / LONG, 0.0, 1.0)
	return WIDE * smoothstep(0.0, 2.0, f if key.ends_with("1") else 1.0 + f)


## Height, and how it is coloured there: [height, kind, kind it turns into, how far, rock].
static func _mix(key: String, x: float, z: float) -> Array:
	var f := clampf(-z / LONG, 0.0, 1.0) # 0 at its near end, 1 at its far one
	if key.contains("|"):
		var from := key.get_slice("^", 0)
		var two := key.get_slice("^", 1).split("|")
		var to: String = two[0] if x < 0.0 else two[1]
		var there := height(to, x + (LEAN if x < 0.0 else -LEAN), z)
		var k := smoothstep(0.35, 1.0, f)
		var here := height(from, signf(x) * maxf(0.0, absf(x) - WIDE), z)
		var hill := massif(x, z)
		return [lerpf(here, there, k) + hill, from, to, k, hill]
	if key.contains("^"):
		var kind := key.get_slice("^", 0)
		return [height(kind, signf(x) * maxf(0.0, absf(x) - opened(key, z)), z), kind, kind, 0.0, 0.0]
	if key.contains(">"):
		var a := key.get_slice(">", 0)
		var b := key.get_slice(">", 1)
		var k := smoothstep(0.1, 0.9, f)
		return [lerpf(height(a, x, z), height(b, x, z), k), a, b, k, 0.0]
	var kind := key.get_slice("#", 0)
	return [height(kind, x, z), kind, kind, 0.0, 0.0]


static func _tone(m: Array, x: float, z: float, h: float, steep: float) -> Color:
	var c := colour(m[1], x, z, h, steep)
	if float(m[3]) > 0.0:
		c = c.lerp(colour(m[2], x, z, h, steep), m[3])
	if float(m[4]) > 1.0:
		c = c.lerp(Color(0.33, 0.32, 0.34).lerp(Color(0.5, 0.48, 0.47), noise(x, z, 0.11, 3.0) * 0.5 + 0.5).lerp(Color(0.22, 0.27, 0.15), clampf(0.7 - steep * 1.4, 0.0, 0.7)), smoothstep(1.0, 6.0, m[4]))
	return c


static func arrays_of(key: String) -> Array:
	var l := LowPoly.new()
	var at: Array = []
	var mixes: Array = []
	for r in ROWS + 1:
		var row: Array[Vector3] = []
		var mix: Array = []
		for c in COLS.size():
			var z := (float(r) / ROWS - 1.0) * LONG
			var x: float = COLS[c]
			if r > 0 and r < ROWS and c > 0 and c < COLS.size() - 1:
				x += noise(x, z, 0.3, 50.0) * 3.0
			var m := _mix(key, x, z)
			row.append(Vector3(x, m[0], z))
			mix.append(m)
		at.append(row)
		mixes.append(mix)
	for r in ROWS:
		for c in COLS.size() - 1:
			var ways := [[0, 0], [0, 1], [1, 0], [1, 1]]
			for t: Array in ([[0, 1, 2], [1, 3, 2]] if (r + c) % 2 == 0 else [[0, 1, 3], [0, 3, 2]]):
				var p: Array[Vector3] = []
				for i: int in t:
					p.append(at[r + ways[i][0]][c + ways[i][1]])
				var steep := 1.0 - absf((p[2] - p[0]).cross(p[1] - p[0]).normalized().y)
				var tones: Array[Color] = []
				for i in 3:
					tones.append(_tone(mixes[r + ways[t[i]][0]][c + ways[t[i]][1]], p[i].x, p[i].z, p[i].y, steep))
				l._tri_shaded(p[0], p[1], p[2], (p[0] + p[1] + p[2]) / 3.0 + Vector3.DOWN * 4.0, tones[0], tones[1], tones[2])
	for r: int in [0, ROWS]: # its two ends go down, so that no seam is open
		for c in COLS.size() - 1:
			var a: Vector3 = at[r][c]
			var b: Vector3 = at[r][c + 1]
			var tone := _tone(mixes[r][c], a.x, a.z, a.y, 0.9).darkened(0.25)
			for inside: float in [-1.0, 1.0]:
				l._tri(a, b, b + Vector3.DOWN * 26.0, (a + b) * 0.5 + Vector3(0, -8, inside), tone)
				l._tri(a, b + Vector3.DOWN * 26.0, a + Vector3.DOWN * 26.0, (a + b) * 0.5 + Vector3(0, -8, inside), tone)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	_dress(l, key, rng)
	return l._st.commit_to_arrays()


## What stands on it. `stand` gives a place for something of `kind`, or INF where the way must be clear.
static func _dress(l: LowPoly, key: String, rng: RandomNumberGenerator) -> void:
	var many: float = [0.55, 0.85, 1.0][Game.quality]
	var stand := func(kind: String, near: float, far: float) -> Vector3:
		var x := rng.randf_range(near, far) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := -rng.randf() * LONG
		var m := _mix(key, x, z)
		if rng.randf() > (float(m[3]) if m[2] == kind and m[1] != kind else 1.0 - float(m[3]) if m[1] == kind and m[2] != kind else 1.0 if m[1] == kind else 0.0):
			return Vector3.INF
		if key.contains("^") and absf(x) < near + opened(key, z) and float(m[4]) < 5.0:
			return Vector3.INF
		return Vector3(x, m[0], z)
	for k in int(150 * many):
		var at: Vector3 = stand.call("forest", 44.0, 66.0 if k % 3 == 0 else 150.0)
		if at != Vector3.INF:
			pine(l, at + Vector3.DOWN * 0.6, rng.randf_range(19.0, 33.0) * (1.0 if absf(at.x) < 70.0 else 0.8), rng, absf(at.x) > 75.0)
	for k in int(34 * many):
		var at: Vector3 = stand.call("gorge", 47.0, 110.0)
		if at != Vector3.INF:
			olive(l, at + Vector3.DOWN * 0.3, rng.randf_range(2.4, 5.0), rng)
	for kind: Array in [["forest", 26, 12.0, 34.0, Color(0.24, 0.27, 0.2)], ["gorge", 22, 20.0, 36.0, Color(0.5, 0.33, 0.21)], ["bones", 28, 18.0, 150.0, Color(0.5, 0.48, 0.45)], ["storm", 30, 24.0, 150.0, Color(0.27, 0.27, 0.3)], ["field", 12, 26.0, 120.0, Color(0.42, 0.4, 0.33)], ["salt", 10, 22.0, 140.0, Color(0.72, 0.7, 0.7)]]:
		for k in int(int(kind[1]) * many):
			var at: Vector3 = stand.call(kind[0], kind[2], kind[3])
			if at != Vector3.INF:
				var s := rng.randf_range(0.6, 2.6)
				l.ovoid(at + Vector3.UP * s * 0.2, Vector3(s, s * 0.7, s * 0.9), kind[4], (kind[4] as Color).darkened(0.4), 3, 6)
	if key == "gorge#0": # a watchtower on the edge
		_tower(l, Vector3(52, 24, -LONG * 0.42))
	elif key == "bones#0":
		_skeleton(l, Vector3(-62, 0, -LONG * 0.5), 0.5, rng)
	elif key == "bones#1":
		_skeleton(l, Vector3(76, 0, -LONG * 0.5), -0.8, rng)
	for k in int(26 * many): # pillars the wind cut out of the salt, and the ribs of ships that crossed it
		var at: Vector3 = stand.call("salt", 38.0, 170.0)
		if at != Vector3.INF:
			_salt(l, at, rng)
	if key == "salt#1":
		_wreck(l, Vector3(-66, 0, -LONG * 0.5), 0.7)
	for k in int(120 * many): # reeds, and willows on the banks
		var at: Vector3 = stand.call("ford", 52.0, 80.0)
		if at != Vector3.INF and at.y > -2.4 and at.y < 1.2:
			for q in 5:
				var foot := at + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
				l.prism(foot, foot + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(2.4, 4.4), rng.randf_range(-0.3, 0.3)), 0.1, 0.02, 3, Color(0.3, 0.36, 0.17))
	for k in int(26 * many):
		var at: Vector3 = stand.call("ford", 66.0, 150.0)
		if at != Vector3.INF and at.y > 1.0:
			_willow(l, at, rng.randf_range(9.0, 15.0), rng)
	for k in int(22 * many): # stones that the lightning split, and trees it burnt
		var at: Vector3 = stand.call("storm", 34.0, 150.0)
		if at != Vector3.INF:
			_blasted(l, at, rng.randf_range(7.0, 15.0), rng)
	for k in int(170 * many): # poppies, and poplars along the horizon
		var at: Vector3 = stand.call("field", 6.0, 90.0)
		if at != Vector3.INF:
			for q in 3:
				var foot := at + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
				l.ovoid(foot + Vector3.UP * 0.6, Vector3(0.42, 0.26, 0.42), Color(0.82, 0.16, 0.08), Color(0.5, 0.07, 0.05), 2, 5)
	for k in int(26 * many):
		var at: Vector3 = stand.call("field", 60.0, 170.0)
		if at != Vector3.INF:
			_poplar(l, at, rng.randf_range(13.0, 22.0), rng)


static func _tower(l: LowPoly, at: Vector3) -> void:
	l.prism(at, at + Vector3.UP * 17.0, 3.0, 2.5, 9, Color(0.5, 0.37, 0.26))
	l.prism(at + Vector3.UP * 17.0, at + Vector3.UP * 18.4, 3.2, 3.2, 9, Color(0.4, 0.29, 0.21))
	l.prism(at + Vector3.UP * 18.4, at + Vector3.UP * 22.4, 3.4, 0.1, 9, Color(0.33, 0.17, 0.12))
	l.box(at + Vector3(-2.9, 14.0, 0), Vector3(0.4, 1.8, 1.1), Color(1.6, 1.0, 0.45))


static func _salt(l: LowPoly, at: Vector3, rng: RandomNumberGenerator) -> void:
	var tall := rng.randf_range(4.0, 19.0)
	var wide := tall * rng.randf_range(0.14, 0.24)
	var y := 0.0
	for k in 4:
		var up := tall * [0.34, 0.26, 0.22, 0.18][k] as float
		var r := wide * [1.0, 0.72, 0.9, 0.66][k] as float
		l.prism(at + Vector3.UP * (y - 0.4), at + Vector3(rng.randf_range(-0.3, 0.3), y + up, rng.randf_range(-0.3, 0.3)), r, r * 0.8, 6, Color(0.74, 0.72, 0.72).lerp(Color(0.56, 0.47, 0.44), 0.5 if k % 2 else rng.randf() * 0.2))
		y += up


static func _wreck(l: LowPoly, at: Vector3, turn: float) -> void:
	var was := l.base
	l.base = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, 0.24), at)
	var wood := Color(0.27, 0.19, 0.13)
	l.prism(Vector3(0, 0.4, -17), Vector3(0, 0.4, 17), 0.8, 0.8, 5, wood)
	for k in 11:
		var z := -15.0 + k * 3.0
		var w := 5.6 * sqrt(1.0 - pow(z / 17.5, 2.0))
		for s: float in [-1.0, 1.0]:
			if (k * 3 + int(s)) % 5 == 0:
				continue
			var p := MapAstra.bend(Vector3(0, 0.4, z), Vector3(s * w * 1.1, 0.4, z), Vector3(s * w, 6.5 + absf(z) * 0.14, z), 5)
			for q in 5:
				l.prism(p[q], p[q + 1], 0.42, 0.36, 5, wood.darkened(0.1 * (q % 2)))
	l.prism(Vector3(0, 0, -2), Vector3(1.0, 17.0, -2), 0.6, 0.3, 6, wood.lightened(0.05))
	l.prism(Vector3(-5.0, 13.0, -2), Vector3(6.0, 13.6, -2), 0.26, 0.2, 5, wood)
	l.gable(Vector3(-4.0, 13.0, -2), Vector3(4.0, 13.4, -2), Vector3(2.0, 6.0, -1), Color(0.5, 0.46, 0.4))
	l.base = was


static func _willow(l: LowPoly, at: Vector3, tall: float, rng: RandomNumberGenerator) -> void:
	l.prism(at + Vector3.DOWN * 0.5, at + Vector3(rng.randf_range(-1, 1), tall * 0.55, 0), tall * 0.05, tall * 0.03, 5, Color(0.2, 0.17, 0.12))
	var top := at + Vector3.UP * tall * 0.66
	l.ovoid(top, Vector3(tall * 0.32, tall * 0.24, tall * 0.32), Color(0.2, 0.28, 0.13), Color(0.1, 0.16, 0.08), 4, 8)
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf() * 0.4
		var from := top + Vector3(sin(a), 0.1, cos(a)) * tall * 0.26
		l.prism(from, from + Vector3(sin(a) * tall * 0.08, -tall * rng.randf_range(0.3, 0.5), cos(a) * tall * 0.08), tall * 0.06, 0.05, 4, Color(0.17, 0.25, 0.11).lightened(rng.randf() * 0.08))


static func _blasted(l: LowPoly, at: Vector3, tall: float, rng: RandomNumberGenerator) -> void:
	var bark := Color(0.12, 0.11, 0.13)
	if rng.randf() < 0.4: # a standing stone, split
		for s: float in [-1.0, 1.0]:
			l.prism(at + Vector3(s * tall * 0.09, -0.5, 0), at + Vector3(s * tall * 0.17, tall * rng.randf_range(0.5, 0.75), 0), tall * 0.1, tall * 0.05, 5, Color(0.3, 0.3, 0.35).darkened(rng.randf() * 0.2))
		return
	var top := at + Vector3(rng.randf_range(-1.4, 1.4), tall * 0.6, rng.randf_range(-1.4, 1.4))
	l.prism(at + Vector3.DOWN * 0.5, top, tall * 0.045, tall * 0.022, 5, bark)
	for k in 5:
		var a := rng.randf() * TAU
		var from := at.lerp(top, rng.randf_range(0.5, 1.0))
		var to := from + Vector3(sin(a) * 0.22, rng.randf_range(0.12, 0.34), cos(a) * 0.22) * tall
		l.prism(from, to, tall * 0.018, tall * 0.004, 4, bark)
		l.prism(from.lerp(to, 0.6), from.lerp(to, 0.6) + Vector3(cos(a) * 0.1, 0.12, sin(a) * 0.1) * tall, tall * 0.01, 0.0, 3, bark)


static func _poplar(l: LowPoly, at: Vector3, tall: float, rng: RandomNumberGenerator) -> void:
	l.prism(at + Vector3.DOWN * 0.5, at + Vector3.UP * tall * 0.3, tall * 0.022, tall * 0.018, 5, Color(0.3, 0.26, 0.2))
	var leaf := Color(0.24, 0.32, 0.12).lerp(Color(0.36, 0.38, 0.14), rng.randf())
	l.ovoid(at + Vector3.UP * tall * 0.46, Vector3(tall * 0.1, tall * 0.3, tall * 0.1), leaf, leaf.darkened(0.4), 5, 7)
	l.ovoid(at + Vector3.UP * tall * 0.78, Vector3(tall * 0.06, tall * 0.24, tall * 0.06), leaf.lightened(0.06), leaf.darkened(0.2), 4, 6)


static func pine(l: LowPoly, foot: Vector3, tall: float, rng: RandomNumberGenerator, far_off: bool) -> void:
	var lean := Vector3(rng.randf_range(-0.05, 0.05), 1.0, rng.randf_range(-0.05, 0.05)) * tall
	var bark := Color(0.2, 0.145, 0.1).lerp(Color(0.27, 0.2, 0.15), rng.randf())
	var leaf := Color(0.085, 0.165, 0.1).lerp(Color(0.15, 0.225, 0.1), rng.randf())
	l.prism(foot, foot + lean * 0.9, tall * 0.021, tall * 0.006, 4 if far_off else 5, bark)
	var tiers := 3 if far_off else 5
	var from := rng.randf_range(0.24, 0.42)
	for k in tiers:
		var t := lerpf(from, 0.86, float(k) / (tiers - 1))
		var wide := tall * lerpf(0.17, 0.055, float(k) / (tiers - 1)) * rng.randf_range(0.88, 1.12)
		var a := foot + lean * t
		var c := foot + lean * minf(1.0, t + lerpf(0.26, 0.15, float(k) / (tiers - 1)))
		var turn := rng.randf() * TAU
		var sides := 5 if far_off else 7
		for q in sides: # a skirt of boughs, its hem ragged
			var a0 := turn + TAU * q / sides
			var a1 := turn + TAU * (q + 1) / sides
			var droop := tall * 0.03 * (1.0 if q % 2 else -0.4)
			var p0 := a + Vector3(sin(a0) * wide, -droop, cos(a0) * wide)
			var p1 := a + Vector3(sin(a1) * wide, tall * 0.012 if q % 2 else -tall * 0.03, cos(a1) * wide)
			var low := leaf.darkened(0.34)
			var top := leaf.lightened(0.05 + 0.04 * k)
			l._tri_shaded(p0, p1, c, a, low, low, top)
			l._tri_shaded(p0, p1, a + Vector3.UP * tall * 0.03, c, leaf.darkened(0.6), leaf.darkened(0.6), leaf.darkened(0.7))


static func olive(l: LowPoly, foot: Vector3, tall: float, rng: RandomNumberGenerator) -> void:
	var top := foot + Vector3(rng.randf_range(-0.6, 0.6), tall * 0.55, rng.randf_range(-0.6, 0.6))
	l.prism(foot, top, tall * 0.09, tall * 0.05, 5, Color(0.28, 0.21, 0.15))
	for k in 3:
		var at := top + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, 0.3), rng.randf_range(-0.3, 0.3)) * tall
		l.ovoid(at, Vector3(0.36, 0.26, 0.36) * tall * rng.randf_range(0.8, 1.1), Color(0.3, 0.35, 0.2), Color(0.16, 0.2, 0.12), 3, 7)


## One of its kind, long dead: the shell on the ground, the ribs of the neck, the skull.
static func _skeleton(l: LowPoly, at: Vector3, turn: float, rng: RandomNumberGenerator) -> void:
	var was := l.base
	l.base = Transform3D(Basis(Vector3.UP, turn), at)
	var bone := Color(0.72, 0.68, 0.58)
	for k in 9: # its ribs, under what is left of the shell
		var z := -26.0 + k * 6.4
		var wide := 19.0 * sqrt(1.0 - pow((k - 4) / 5.2, 2.0))
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.14:
				continue
			var p := MapAstra.bend(Vector3(s * wide * 0.75, -1.5, z), Vector3(s * wide * 1.35, 15.0, z), Vector3(s * 1.2, 21.0 - absf(k - 4) * 0.9, z), 8)
			for q in p.size() - 1:
				l.prism(p[q], p[q + 1], lerpf(0.7, 1.3, q / 8.0), lerpf(0.7, 1.3, (q + 1) / 8.0), 6, bone.darkened(0.08 * (q % 2)))
	for k in 12:
		l.ovoid(Vector3(0, 21.2 - absf(k - 5.5) * 0.7, -30.0 + k * 5.4), Vector3(2.0, 1.7, 1.9), bone, bone.darkened(0.3), 4, 7)
		l.prism(Vector3(0, 22.0 - absf(k - 5.5) * 0.7, -30.0 + k * 5.4), Vector3(0, 26.0 - absf(k - 5.5) * 0.9, -29.0 + k * 5.4), 0.8, 0.1, 5, bone.darkened(0.1))
	for k in 8:
		l.ovoid(Vector3(k * 0.7, 14.0 - k * 1.7, -36.0 - k * 4.0), Vector3(1.9 - k * 0.08, 1.6 - k * 0.07, 1.9), bone.darkened(0.05), bone.darkened(0.35), 4, 7)
	l.ovoid(Vector3(6.4, 2.6, -70.0), Vector3(4.2, 3.6, 7.0), bone, bone.darkened(0.3), 6, 10)
	for s: float in [-1.0, 1.0]:
		l.ovoid(Vector3(6.4 + s * 3.4, 3.4, -71.0), Vector3(1.2, 1.3, 1.5), Color(0.1, 0.09, 0.1), Color(0.05, 0.05, 0.06), 4, 7)
		var p := MapAstra.bend(Vector3(6.4 + s * 3.0, 5.0, -67.0), Vector3(6.4 + s * 13.0, 11.0, -64.0), Vector3(6.4 + s * 9.5, 9.0, -76.0), 8)
		for q in p.size() - 1:
			l.prism(p[q], p[q + 1], lerpf(1.4, 0.15, q / 8.0), lerpf(1.4, 0.15, (q + 1) / 8.0), 7, bone.darkened(0.12 * (q % 2)))
	l.base = was

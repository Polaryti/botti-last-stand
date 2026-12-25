class_name TitleFleet
extends Node3D
## The title screen of Times of Conquest: the Navy under way at first light, over the sea of cloud, with Astravale
## and its broken star ahead of it (Mario, 23 Dec: "aircraft flying through the sky, something epic"). The whole
## fleet flies round the continent for ever, in formation about the flagship; the camera flies with it, and
## passes from one place among the ships to the next without a cut. Banks of cloud come at them and go by.

const ROUND := 300.0 # metres from the continent's middle
const HIGH := 58.0
const PACE := 13.0 # metres a second
const LEG := 13.0 # seconds from one of the camera's places to the next
## [kind, name, where it keeps (to starboard, up, ahead of the flagship)]
const SHIPS := [[Airship.KIND_FLAG, "Lauds", Vector3.ZERO], [Airship.KIND_GUN, "Matins", Vector3(38, -7, -20)], [Airship.KIND_GUN, "Compline", Vector3(-64, 9, -46)],
	[Airship.KIND_FERRY, "Vespers", Vector3(24, 13, -64)], [Airship.KIND_FERRY, "Nones", Vector3(-26, -13, -72)], [Airship.KIND_GUN, "Prime", Vector3(76, 4, -62)],
	[Airship.KIND_FERRY, "Terce", Vector3(-96, 16, -92)], [Airship.KIND_GUN, "Sext", Vector3(6, -4, -118)]]
## Where the camera flies and what it looks at, in the flagship's own metres (x to starboard, z ahead).
const SHOTS := [
	[Vector3(30, -3, 62), Vector3(4, 2, 0)], # ahead of the bow, looking back at all of them
	[Vector3(44, 9, 26), Vector3(0, 6, -10)],
	[Vector3(19, 3, -14), Vector3(2, 3, 26)], # along the flagship's side
	[Vector3(-14, 25, -62), Vector3(14, 6, 30)], # over the rear, the star and the land ahead
	[Vector3(-47, -12, -6), Vector3(24, 13, 4)], # from outside the ring: the flagship, and the star and the continent behind her
	[Vector3(-30, -16, 10), Vector3(8, 4, 4)], # under her keel
	[Vector3(-10, -9, 70), Vector3(10, 3, 0)],
]
const BANKS := 20
const BANK_FROM := 190.0
const BANK_TO := -170.0

var world: World
var daylight := true # (an airship asks: nobody lights its lamps by day)
var ships: Array[Airship] = []
var _banks: MultiMeshInstance3D
var _bank_at: Array[Vector4] = [] # to starboard, up, where along, how big
var _clock := 0.0


func _init(w: World) -> void:
	world = w
	name = "TitleFleet"


func _ready() -> void:
	for entry: Array in SHIPS:
		var ship := Airship.new(int(entry[0]), str(entry[1]), ships.size())
		var off: Vector3 = entry[2]
		var k := ships.size()
		ship.route = func(t: float) -> Transform3D: return keeps(t, off, k)
		add_child(ship)
		ships.append(ship)
		ship.place_at(0.0, 0.0)
	# The broken lands that float about the continent keep below the fleet's road.
	for land: Node in world.find_children("FarLand*", "MeshInstance3D", true, false):
		var box := (land as MeshInstance3D).get_aabb()
		var out := Vector2(box.get_center().x, box.get_center().z).length()
		if absf(out - ROUND) < 130.0 and box.end.y > HIGH - 38.0:
			(land as MeshInstance3D).position.y -= box.end.y - (HIGH - 38.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/cloud_bank.gdshader")
	look.set_shader_parameter("clouds", World.CLOUDS)
	quad.material = look
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = BANKS
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	for i in BANKS:
		var side := rng.randf_range(16.0, 120.0) * (1.0 if i % 2 == 0 else -1.0)
		var up := rng.randf_range(-34.0, 22.0)
		if i % 5 == 0: # one in five goes right through them
			side *= 0.3
		_bank_at.append(Vector4(side, up, BANK_TO + (BANK_FROM - BANK_TO) * i / BANKS, rng.randf_range(34.0, 70.0)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0, 0))
	_banks = MultiMeshInstance3D.new()
	_banks.multimesh = mm
	_banks.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0)
	_banks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_banks)


## Where the flagship is and which way it heads.
static func course(t: float) -> Transform3D:
	var a := t * PACE / ROUND + 0.9
	var at := Vector3(cos(a) * ROUND, HIGH + sin(t * 0.13) * 3.0, sin(a) * ROUND)
	return Transform3D(Basis.looking_at(-Vector3(-sin(a), 0, cos(a)), Vector3.UP), at)


## Where a ship of the formation is: its own place, never quite still in it. A ship's +Z is its bow.
static func keeps(t: float, off: Vector3, k: int) -> Transform3D:
	var c := course(t)
	var sway := Vector3(sin(t * 0.19 + k * 1.7) * 2.2, sin(t * 0.33 + k * 2.3) * 1.5, sin(t * 0.14 + k) * 3.0) * (0.35 if k == 0 else 1.0)
	c.origin += c.basis * (Vector3(-off.x, off.y, off.z) + sway) # (its left is +X with the bow at +Z)
	c.basis = c.basis * Basis.from_euler(Vector3(sin(t * 0.27 + k) * 0.016, sin(t * 0.17 + k * 2.0) * 0.03, sin(t * 0.31 + k * 1.3) * 0.035))
	return c


func fly(delta: float, camera: Camera3D) -> void:
	_clock += delta
	for ship in ships:
		ship.place_at(_clock, delta)
	var c := course(_clock)
	var n := SHOTS.size()
	var t := fmod(_clock / LEG, float(n))
	var i := int(t)
	var f := t - i
	f = lerpf(f, smoothstep(0.0, 1.0, f), 0.6) # it lingers at each
	var at := c * _starboard(_curve(i, f, 0))
	var look := c * _starboard(_curve(i, f, 1))
	camera.global_position = at
	camera.look_at(look, Vector3.UP)
	# The menu is down the left: what matters is kept to the right of the middle.
	camera.rotate_object_local(Vector3.UP, 0.2)
	camera.rotate_object_local(Vector3.BACK, sin(_clock * 0.21) * 0.02)
	for b in BANKS:
		var v := _bank_at[b]
		var along := BANK_TO + fposmod(v.z - BANK_TO - _clock * PACE * 1.9, BANK_FROM - BANK_TO)
		var show := smoothstep(0.0, 0.16, (along - BANK_TO) / (BANK_FROM - BANK_TO)) * smoothstep(1.0, 0.8, (along - BANK_TO) / (BANK_FROM - BANK_TO))
		_banks.multimesh.set_instance_transform(b, Transform3D(Basis.from_scale(Vector3(v.w * 1.7, v.w, show)), c * _starboard(Vector3(v.x, v.y, along))))


static func _starboard(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


## A smooth closed curve through the camera's places.
static func _curve(i: int, f: float, which: int) -> Vector3:
	var n := SHOTS.size()
	var p0: Vector3 = SHOTS[posmod(i - 1, n)][which]
	var p1: Vector3 = SHOTS[i % n][which]
	var p2: Vector3 = SHOTS[(i + 1) % n][which]
	var p3: Vector3 = SHOTS[(i + 2) % n][which]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)

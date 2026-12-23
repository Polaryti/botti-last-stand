class_name FarBattle
extends Node3D
## The battle beyond the players on Campanara (docs/CAMPANARA.md): phones cannot run hundreds of bodies,
## so the fighting along the front (CampanaWar.front_x) away from the players is drawn cheaply. Two ranks
## face each other across the island from north to south: the Brass Armada's blue coats and brass
## (muskets flashing along their line) and the tribes in their gods' colours, torches lit, surging at
## them; figures fall and others step up. Near the camera (NEAR_HIDE) nothing of it is drawn, where the
## real bodies fight. A distant din of battle comes from the front, louder the nearer you are to it.
## Every phone draws its own; nothing is sent.

const PER_SIDE := 56
const SPAN := 300.0 # metres of the front drawn, north to south, centred on the island
const LINE_GAP := 9.0 # between the two ranks
const NEAR_HIDE := 34.0
const UPDATE := 0.12
const FLASHES := 16
const ARMADA_COAT := Color(0.16, 0.22, 0.44)
const TRIBE_COATS := [Color(0.3, 0.38, 0.36), Color(0.42, 0.24, 0.5), Color(0.6, 0.44, 0.2), Color(0.3, 0.4, 0.22)]

var world: World
var war: CampanaWar
var _armada: MultiMeshInstance3D
var _tribes: MultiMeshInstance3D
var _flash: MultiMeshInstance3D
var _torches: MultiMeshInstance3D
var _since := 0.0
var _t := 0.0
var _jitter := PackedFloat32Array()
var _din: AudioStreamPlayer


func _init(owner_world: World, owner_war: CampanaWar) -> void:
	world = owner_world
	war = owner_war
	name = "FarBattle"


func _ready() -> void:
	_armada = _crowd(_figure_mesh(true), PER_SIDE)
	_tribes = _crowd(_figure_mesh(false), PER_SIDE)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flash_mat.billboard_keep_scale = true
	flash_mat.albedo_texture = load("res://assets/sprites/glow.png")
	flash_mat.albedo_color = Color(1.0, 0.75, 0.35, 0.9)
	flash_mat.disable_fog = true
	q.material = flash_mat
	_flash = _crowd(q, FLASHES)
	var tq := QuadMesh.new()
	tq.size = Vector2(1, 1)
	var torch_mat := flash_mat.duplicate() as StandardMaterial3D
	torch_mat.albedo_color = Color(1.0, 0.5, 0.2, 0.8)
	tq.material = torch_mat
	_torches = _crowd(tq, PER_SIDE / 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7070
	for i in PER_SIDE:
		_jitter.append(rng.randf())
	var loop: AudioStreamOggVorbis = load("res://assets/sounds/battle_far.ogg") if ResourceLoader.exists("res://assets/sounds/battle_far.ogg") else null
	if loop:
		loop.loop = true
		_din = AudioStreamPlayer.new()
		_din.stream = loop
		_din.bus = "Battle"
		Sfx.level("Battle", -40.0)
		add_child(_din)


func _crowd(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	add_child(mi)
	return mi


## A figure seen from afar: enough to read as a soldier or a warrior at a distance, no more.
static func _figure_mesh(armada: bool) -> Mesh:
	var l := LowPoly.new()
	if armada:
		l.box(Vector3(0, 0.45, 0), Vector3(0.36, 0.9, 0.26), ARMADA_COAT.darkened(0.3))
		l.box(Vector3(0, 1.15, 0), Vector3(0.5, 0.6, 0.32), ARMADA_COAT)
		l.box(Vector3(0, 1.3, 0.17), Vector3(0.36, 0.3, 0.04), CampanaBuilder.BRASS)
		l.ovoid(Vector3(0, 1.6, 0), Vector3(0.14, 0.16, 0.14), Color(0.8, 0.66, 0.54), Color(0.6, 0.48, 0.4), 3, 6)
		l.prism(Vector3(0, 1.74, 0), Vector3(0, 1.82, 0), 0.3, 0.3, 3, ARMADA_COAT.darkened(0.4))
		l.prism(Vector3(0.18, 1.2, 0.1), Vector3(0.22, 1.5, 0.9), 0.03, 0.03, 4, CampanaBuilder.OAK_DARK)
	else:
		l.box(Vector3(0, 0.45, 0), Vector3(0.36, 0.9, 0.26), Color(0.2, 0.18, 0.16))
		l.box(Vector3(0, 1.1, 0.05), Vector3(0.52, 0.62, 0.34), Color(0.36, 0.3, 0.26), Vector3(14, 0, 0))
		l.ovoid(Vector3(0, 1.55, 0.12), Vector3(0.16, 0.17, 0.16), Color(0.32, 0.3, 0.28), Color(0.2, 0.18, 0.16), 3, 6)
		l.prism(Vector3(-0.22, 1.0, 0.1), Vector3(-0.3, 1.9, 0.5), 0.03, 0.03, 4, CampanaBuilder.OAK_DARK)
	return l.commit()


func _process(delta: float) -> void:
	_t += delta
	_since += delta
	if _since < UPDATE:
		return
	_since = 0.0
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var front := war.front_x
	var mma := _armada.multimesh
	var mmt := _tribes.multimesh
	var mmf := _flash.multimesh
	var mmtorch := _torches.multimesh
	var hide := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -100, 0))
	var flashes := 0
	var nearest := INF
	for i in PER_SIDE:
		var j := _jitter[i]
		var z := -SPAN * 0.5 + (i + 0.5) * SPAN / PER_SIDE + (j - 0.5) * 2.5
		var ax := front - LINE_GAP * 0.5 - (i % 3) * 1.4 - j * 1.5
		# The tribes surge at the line and fall back, each knot in its own time.
		var surge := sin(_t * 0.6 + j * 9.0) * 2.0 + sin(_t * 1.7 + i) * 0.5
		var tx := front + LINE_GAP * 0.5 + (i % 4) * 1.5 + j * 2.0 + surge
		var ga := world.ground_at(Vector3(ax, 0, z))
		var gt := world.ground_at(Vector3(tx, 0, z))
		var a_at := Vector3(ax, ga + sin(_t * 5.0 + j * 7.0) * 0.04, z)
		var t_at := Vector3(tx, gt + absf(sin(_t * 6.0 + j * 11.0)) * 0.12, z)
		# Now and then one falls, lies a while, and another takes its place.
		var cycle := fmod(_t * 0.07 + j * 3.0, 1.0)
		var a_down := cycle > 0.93
		var t_down := fmod(_t * 0.09 + j * 5.0, 1.0) > 0.9
		nearest = minf(nearest, Vector2(eye.x - front, 0).length() if absf(eye.z - z) < 30.0 else INF)
		# Only on ground that can be stood on: never up the face of a tier's wall.
		var a_ok := ga > 0.6 and a_at.distance_to(eye) > NEAR_HIDE and world.terrain.is_walkable(ax, z)
		var t_ok := gt > 0.6 and t_at.distance_to(eye) > NEAR_HIDE and world.terrain.is_walkable(tx, z)
		mma.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5) * (Basis(Vector3(0, 0, 1), 1.4) if a_down else Basis.IDENTITY), a_at) if a_ok else hide)
		mmt.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -PI * 0.5) * (Basis(Vector3(0, 0, 1), -1.4) if t_down else Basis.IDENTITY), t_at) if t_ok else hide)
		if i % 3 == 0:
			var k := i / 3
			if k < mmtorch.instance_count:
				var flicker := 1.0 + 0.25 * sin(_t * 13.0 + j * 20.0)
				mmtorch.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.3 * flicker), t_at + Vector3(-0.3, 2.0, 0.4)) if t_ok and not t_down else hide)
		# Muskets going off down the Armada's line.
		if a_ok and not a_down and flashes < FLASHES and randf() < 0.09:
			mmf.set_instance_transform(flashes, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * randf_range(1.2, 2.0)), a_at + Vector3(0.9, 1.4, 0)))
			flashes += 1
	for k in range(flashes, FLASHES):
		mmf.set_instance_transform(k, hide)
	if _din:
		var away := absf(eye.x - front)
		var target := lerpf(-8.0, -30.0, clampf(away / 160.0, 0.0, 1.0)) if war._running() else -60.0
		Sfx.level("Battle", lerpf(Sfx.level_of("Battle"), target, 0.2))
		if not _din.playing and Sfx.music_is_playing():
			_din.play()

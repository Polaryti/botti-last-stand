class_name SelvaStampede
extends Node3D
## The Hunted: a spectral herd of the beasts Venadora has killed, running from the hunt for ever. It is
## on nobody's side: it runs a lane across Selvaria and tramples whatever stands in it, the dead too.
##
## The host picks the lane (pick_lane) and starts it on every phone (Net.selva_stampede); each phone runs
## its own herd from that moment. First, for WARN seconds, the ground rumbles, the lane is marked on the
## ground, and birds burst up out of the trees along it (BIRDS_AT); bots keep out of it from the start
## (World.ground_shunned). Then the herd runs it at SPEED. A beast that reaches a player throws them out
## of the lane, hurt (each phone tramples its own player; the host its bots); one that
## reaches one of the dead hurts it badly (on the host). Each is trampled at most once a stampede.

const WARN := 4.0
const BIRDS_AT := 1.2
const SPEED := 16.0
const WIDTH := 7.0
const LENGTH := 96.0
const TRAMPLE_REACH := 1.5
const TRAMPLE_DAMAGE := 25.0
const TRAMPLE_THROW := 9.0
const TRAMPLE_DEAD := 120.0 # what it does to one of the dead
const SEEN_REACH := 30.0 # how near it must pass for the Codex to know it
## The herd: each beast's kind, its place across the lane (-1 to 1) and how far behind the lead it runs.
const HERD := [["great_stag", 0.0, 0.0], ["stag", -0.55, 4.0], ["hind", 0.5, 3.0], ["hind", -0.2, 7.5],
	["stag", 0.7, 9.0], ["hind", 0.15, 11.5], ["boar", -0.65, 13.5], ["boar", 0.35, 15.0], ["boar", -0.1, 17.0]]

var world: World
var from := Vector3.ZERO
var to := Vector3.ZERO
var t := 0.0
var _dir := Vector3.FORWARD
var _side := Vector3.RIGHT
var _length := 0.0
var _lane: MeshInstance3D
var _lane_look: ShaderMaterial
var _look: StandardMaterial3D
var _beasts: Array[Node3D] = []
static var _lane_shader: Shader
const LANE_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float shown = 0.0;
uniform float clock = 0.0;
void fragment() {
	// Bands of light every 9 m running down the lane at a walking pace, quickening as the rumble builds.
	float band = smoothstep(0.65, 1.0, fract(UV.x / 9.0 - clock));
	ALBEDO = COLOR.rgb + vec3(0.2, 0.25, 0.3) * band;
	ALPHA = clamp(COLOR.a * (0.7 + 0.9 * band) * shown, 0.0, 1.0);
}
"""
var _birds: Array[BirdRig] = []
var _trampled := {} # instance ids already trampled
var _seen := false
var _hooves := 0.0


## Starts a stampede along from -> to on this phone (World.selva_stampede).
static func run(w: World, a: Vector3, b: Vector3) -> SelvaStampede:
	var s := SelvaStampede.new()
	s.world = w
	s.from = a
	s.to = b
	w.add_child(s)
	return s


## Whether `at` is in this lane while it is still to be run or being run (bots keep out of it).
func shuns(at: Vector3) -> bool:
	var along := (at - from).dot(_dir)
	var across := absf((at - from).dot(_side))
	return t < WARN + (_length + 20.0) / SPEED and along > -3.0 and along < _length + 3.0 and across < WIDTH * 0.5 + 1.5


## The nearest spot out of the lane, sideways.
func out_of(at: Vector3) -> Vector3:
	var across := (at - from).dot(_side)
	var out := at + _side * ((WIDTH * 0.5 + 4.0) * signf(across if absf(across) > 0.1 else 1.0) - across)
	out.y = world.ground_at(out)
	return out


func _ready() -> void:
	name = "Stampede"
	_dir = Vector3(to.x - from.x, 0, to.z - from.z)
	_length = _dir.length()
	_dir = _dir / maxf(_length, 0.01)
	_side = _dir.cross(Vector3.UP)
	_build_lane()
	_look = StandardMaterial3D.new()
	_look.vertex_color_use_as_albedo = true
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.disable_fog = true
	_look.albedo_color = Color(1, 1, 1, 0.0)
	for h: Array in HERD:
		var b := SelvaModels.beast(h[0], _look)
		b.visible = false
		add_child(b)
		_beasts.append(b)
	_play("hunted_rumble", _nearest_on_lane(), 4.0)
	if world.player and _nearest_on_lane().distance_to(world.player.global_position) < 45.0:
		world.player.say("The ground shakes: a stampede!")


func _exit_tree() -> void:
	world.stampedes.erase(self)


func _build_lane() -> void:
	# A pale band of light along the ground, brighter at its edges, every two metres following the ground;
	# pulses of light run down it the way the herd will come (LANE_SHADER: UV.x is metres along it).
	var m := SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(_length / 2.0) + 1
	var cols := [Color(0.72, 0.92, 1.0, 0.8), Color(0.72, 0.92, 1.0, 0.22), Color(0.72, 0.92, 1.0, 0.8)]
	var across := [-WIDTH * 0.5, 0.0, WIDTH * 0.5]
	var rows: Array = []
	for i in steps + 1:
		var along := minf(_length, i * 2.0)
		var row: Array[Vector3] = []
		for c in 3:
			var p := from + _dir * along + _side * float(across[c])
			p.y = world.ground_at(p) + 0.1
			row.append(p)
		rows.append(row)
	for i in steps:
		for c in 2:
			var a: Vector3 = rows[i][c]
			var b: Vector3 = rows[i][c + 1]
			var cc: Vector3 = rows[i + 1][c]
			var d: Vector3 = rows[i + 1][c + 1]
			var near := minf(_length, i * 2.0)
			var far := minf(_length, (i + 1) * 2.0)
			for v: Array in [[a, cols[c], near], [cc, cols[c], far], [b, cols[c + 1], near], [b, cols[c + 1], near], [cc, cols[c], far], [d, cols[c + 1], far]]:
				m.set_color(v[1])
				m.set_uv(Vector2(v[2], 0.0))
				m.add_vertex(v[0])
	_lane = MeshInstance3D.new()
	_lane.mesh = m.commit()
	if _lane_shader == null:
		_lane_shader = Shader.new()
		_lane_shader.code = LANE_SHADER
	_lane_look = ShaderMaterial.new()
	_lane_look.shader = _lane_shader
	_lane.material_override = _lane_look
	_lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lane)


func _process(delta: float) -> void:
	t += delta
	var run := t - WARN
	# The lane: fading in, pulsing as the rumble builds, gone once the herd has passed.
	var last := (run - float(HERD[-1][2]) / SPEED) * SPEED
	var shown := smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(_length * 0.5, _length + 10.0, last))
	_lane_look.set_shader_parameter("shown", shown)
	_lane_look.set_shader_parameter("clock", t * (0.6 + 1.2 * clampf(t / WARN, 0.0, 1.0)))
	if t >= BIRDS_AT and _birds.is_empty() and t < WARN:
		_raise_birds()
	_fly_birds(delta)
	if run >= 0.0 and run - delta < 0.0:
		_play("hunted_call", from, 2.0)
	for i in _beasts.size():
		var b := _beasts[i]
		var along := (run - float(HERD[i][2]) / SPEED) * SPEED
		b.visible = along > 0.0 and along < _length + 4.0
		if not b.visible:
			continue
		var at := from + _dir * along + _side * float(HERD[i][1]) * (WIDTH * 0.5 - 1.0) + _side * sin(t * 1.3 + i) * 0.3
		at.y = world.ground_at(at)
		b.global_position = at
		b.rotation.y = atan2(_dir.x, _dir.z)
		SelvaModels.gallop(b, t + i * 0.17)
		_trample(at)
	# The herd comes out of nothing and goes back into it.
	var lead := run * SPEED
	_look.albedo_color = Color(1, 1, 1, 0.72 * smoothstep(0.0, 6.0, lead) * (1.0 - smoothstep(_length - 2.0, _length + 4.0, last)))
	if run > 0.0 and lead < _length + float(HERD[-1][2]):
		_hooves -= delta
		if _hooves <= 0.0:
			_hooves = 0.45
			var mid := from + _dir * clampf(lead - 8.0, 0.0, _length)
			_play("hunted_gallop", mid, 0.0)
			if world.player and not _seen and mid.distance_to(world.player.global_position) < SEEN_REACH and not world.player.dead:
				_seen = true
				Game.note_killed("selva_hunted") # (it cannot be killed: seen is known)
	if run > 0.0 and last > _length + 6.0:
		queue_free()


func _trample(at: Vector3) -> void:
	for p: Player in world.local_players(): # this phone's player and its bots (LL-042)
		if not p.dead and not _trampled.has(p.get_instance_id()) and _near(p.global_position, at):
			_trampled[p.get_instance_id()] = true
			var pl := p as Player
			pl.hurt(TRAMPLE_DAMAGE, at - _dir)
			var across := (pl.global_position - from).dot(_side)
			pl.velocity += _side * signf(across if absf(across) > 0.05 else 1.0) * TRAMPLE_THROW + _dir * 4.0 + Vector3.UP * 5.0
			pl.say("Trampled!")
			_play("hunted_trample", pl.global_position, 0.0)
	if Net.is_client():
		return
	for z: Zombie in world.zombies:
		if z.is_alive() and not z.is_boss() and not _trampled.has(z.get_instance_id()) and _near(z.position, at):
			_trampled[z.get_instance_id()] = true
			z.next_hitter = -1 # (nobody's kill)
			z.take_damage(TRAMPLE_DEAD, _dir, 8.0, z.centre())
			_play("hunted_trample", z.position, -2.0)


func _near(p: Vector3, at: Vector3) -> bool:
	return absf(p.y - at.y) < 2.5 and Vector2(p.x - at.x, p.z - at.z).length() < TRAMPLE_REACH


func _nearest_on_lane() -> Vector3:
	if world.player == null:
		return from
	var along := clampf((world.player.global_position - from).dot(_dir), 0.0, _length)
	return from + _dir * along


## Ahead of the herd, wood pigeons burst up out of the trees along the lane, wings clattering.
func _raise_birds() -> void:
	for k in 7:
		var bird := BirdRig.new("woodpigeon")
		bird.moving = true
		bird.climbing = true
		var at := from + _dir * (_length * (0.15 + 0.12 * k)) + _side * randf_range(-WIDTH, WIDTH)
		at.y = world.ground_at(at) + randf_range(5.0, 9.0)
		add_child(bird)
		bird.global_position = at
		bird.set_meta("away", (_side * randf_range(-1.0, 1.0) + _dir * 0.4 + Vector3.UP * 0.8).normalized() * randf_range(7.0, 10.0))
		_birds.append(bird)
	_play("hunted_birds", from + _dir * _length * 0.4, 0.0)


func _fly_birds(delta: float) -> void:
	for bird in _birds:
		if not is_instance_valid(bird):
			continue
		var away: Vector3 = bird.get_meta("away")
		bird.global_position += away * delta
		bird.rotation.y = atan2(away.x, away.z)
		if t > WARN + 3.0:
			bird.queue_free()


## Each phone plays the herd's sounds itself: it runs its own herd.
func _play(sound: String, at: Vector3, volume: float) -> void:
	if world.player:
		Sfx.play_at(sound, at, world.player.global_position, volume)


## Picks a lane for a stampede across ground near `near`, crossing it, or [] if none fits: both ends on
## walkable ground, and never through the lit lodge (Selvaria's one refuge).
static func pick_lane(w: World, near: Vector3) -> Array:
	for attempt in 12:
		var yaw := randf() * TAU
		var dir := Vector3(sin(yaw), 0, cos(yaw))
		var side := dir.cross(Vector3.UP)
		var centre := near + side * randf_range(-3.0, 3.0) + dir * randf_range(-10.0, 10.0)
		var a := centre - dir * LENGTH * 0.5
		var b := centre + dir * LENGTH * 0.5
		if not w.terrain.is_walkable(a.x, a.z) or not w.terrain.is_walkable(b.x, b.z):
			continue
		if w.selva_hunt:
			var lodge := w.selva_hunt.lit_lodge()
			if not lodge.is_empty():
				var at: Vector3 = lodge["at"]
				var along := clampf((at - a).dot(dir), 0.0, LENGTH)
				if Vector2(a.x + dir.x * along - at.x, a.z + dir.z * along - at.z).length() < SelvaHunt.LODGE_REACH + WIDTH:
					continue
		a.y = w.ground_at(a)
		b.y = w.ground_at(b)
		return [a, b]
	return []

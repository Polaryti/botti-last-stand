class_name AstraBeam
extends Node3D
## A line of light that burns, as those of Astravale use it. Two kinds, the same on every phone; each phone
## hurts only the players it owns, and the host the Armada too:
##   a shot   (Lumen, Skyray, the Astrarch): drawn thin for `delay` seconds where it will burn, then it burns
##            once. It stops at whatever solid stands in it: step out of the line, or put a pillar in it.
##   a sweep  (the Astrarch): a low beam from a middle out to `reach`, turning for `time` seconds. It passes
##            under a jump, and stops at a planet or a pillar.

const BURN := 0.32
const SWEEP_AGAIN := 0.7 # seconds before the same sweep can burn the same one again
const SWEEP_HIGH := 1.0 # metres over the floor that a sweep burns up to
const SWEEP_DRAWN := 1.2 # seconds a sweep is drawn before it burns and turns

var world: World
var from := Vector3.ZERO
var to := Vector3.ZERO
var delay := 1.0
var width := 0.5
var damage := 10.0
var source := 0
var sweeps := false
var reach := 0.0
var yaw := 0.0
var turn := 0.0
var time := 0.0
var _t := 0.0
var _fired := false
var _line: MeshInstance3D
var _look: ShaderMaterial
static var _mesh: Mesh


## A shot, cast on the host or alone, shown everywhere.
static func shoot(z: Zombie, at: Vector3, goal: Vector3, wait: float, wide: float, amount: float) -> void:
	if Net.is_host():
		Net.astra_beam(at, goal, wait, wide, amount, z.net_id)
	create(z.world, at, goal, wait, wide, amount, z.net_id)


static func sweep(z: Zombie, at: Vector3, far: float, start: float, speed: float, seconds: float, amount: float) -> void:
	if Net.is_host():
		Net.astra_sweep(at, far, start, speed, seconds, amount, z.net_id)
	create_sweep(z.world, at, far, start, speed, seconds, amount, z.net_id)


static func create(w: World, at: Vector3, goal: Vector3, wait: float, wide: float, amount: float, who: int) -> AstraBeam:
	var b := AstraBeam.new()
	b.world = w
	b.from = at
	b.to = goal
	b.delay = wait
	b.width = wide
	b.damage = amount
	b.source = who
	w.add_child(b)
	hear(w, "beam_draw", at, 0.0)
	return b


static func create_sweep(w: World, at: Vector3, far: float, start: float, speed: float, seconds: float, amount: float, who: int) -> AstraBeam:
	var b := AstraBeam.new()
	b.sweeps = true
	b.world = w
	b.from = at
	b.reach = far
	b.yaw = start
	b.turn = speed
	b.time = seconds
	b.delay = SWEEP_DRAWN
	b.width = 0.7
	b.damage = amount
	b.source = who
	w.add_child(b)
	hear(w, "beam_draw", at, 4.0)
	return b


## A sound of something every phone shows for itself: heard on this one only.
static func hear(w: World, sound: String, at: Vector3, volume := 0.0) -> void:
	if w.player:
		Sfx.play_at(sound, at, w._player_camera_position(), volume)


func _ready() -> void:
	add_to_group("astra_beams")
	if _mesh == null: # a square rod a metre long, down -Z from its near end
		var l := LowPoly.new()
		l.box(Vector3(0, 0, -0.5), Vector3(1, 1, 1), Color.WHITE)
		_mesh = l.commit()
	_line = MeshInstance3D.new()
	_line.mesh = _mesh
	_look = ShaderMaterial.new()
	_look.shader = load("res://assets/shaders/astra_beam.gdshader")
	_line.material_override = _look
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.extra_cull_margin = 10.0
	add_child(_line)
	_place()


func way() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw)) if sweeps else (to - from).normalized()


## Where it ends: at the first solid thing in it.
func end_of() -> Vector3:
	var far := from + way() * reach if sweeps else to
	var q := PhysicsRayQueryParameters3D.create(from, far, 1 | Terrain.LAYER)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else far


func _place() -> void:
	var end := end_of()
	var span := end - from
	var long := maxf(span.length(), 0.1)
	var live := _t >= delay
	var thick := width * (1.0 if live else 0.07 + 0.1 * _t / maxf(delay, 0.01))
	if live and not sweeps:
		thick *= 1.0 - (_t - delay) / BURN * 0.7
	var dir := span / long
	_line.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT) * Basis.from_scale(Vector3(thick, thick, long)), from)
	_look.set_shader_parameter("live", 1.0 if live else 0.0)
	_look.set_shader_parameter("drawn", clampf(_t / maxf(delay, 0.01), 0.0, 1.0))


func _physics_process(delta: float) -> void:
	_t += delta
	if sweeps:
		if _t >= delay:
			if not _fired:
				_fired = true
				hear(world, "beam_burn", from, 6.0)
			yaw += turn * delta
			_burn(end_of())
		_place()
		if _t >= delay + time:
			queue_free()
		return
	if not _fired and _t >= delay:
		_fired = true
		var end := end_of()
		hear(world, "beam_burn", from.lerp(end, 0.5), 2.0)
		world.fx_impact(end)
		_burn(end)
	_place()
	if _t >= delay + BURN:
		queue_free()


func _burn(end: Vector3) -> void:
	var targets: Array = []
	targets.append_array(world.local_players())
	if not Net.active() or Net.is_host():
		targets.append_array(world.allies)
	var z := world.zombie_by_id(source)
	for target: Target in targets:
		if target.dead or target is Avatar:
			continue
		var feet := target.global_position
		var body := feet + Vector3.UP * 0.9
		var near := Geometry3D.get_closest_point_to_segment(body, from, end)
		if sweeps:
			var low := Vector2(feet.x - near.x, feet.z - near.z).length()
			if low > width * 0.5 + 0.35 or feet.y - (from.y - 0.6) > SWEEP_HIGH - 0.35:
				continue
			var key := "sweep_%d" % source
			if world.now - float(target.get_meta(key, -9.0)) < SWEEP_AGAIN:
				continue
			target.set_meta(key, world.now)
		else:
			var off := body - near
			if Vector2(off.x, off.z).length() > width * 0.5 + 0.35 or absf(off.y) > 1.15 + width * 0.5:
				continue
		target.hurt(damage, near - way() * 2.0, z)

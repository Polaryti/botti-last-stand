class_name FeastPips
extends MeshInstance3D
## Pipbursts leave sticky fruit. An Ovenback turns it into brittle ammunition.

const LIMIT := 5
enum Change { DROP, BAKE, BREAK }
const RADIUS := 1.65
const CRUST_COLOUR := Color("e6ad58")
const SHARD_RANGE := 7.0
const SHARD_DAMAGE := 52.0
static var _sticky_mesh: ArrayMesh
static var _crust_mesh: ArrayMesh

var world: World
var baked := false
var time_left := 14.0


static func change(w: World, event: int, at: Vector3, direction := Vector3.ZERO) -> void:
	if event == Change.DROP:
		add_patch(w, at)
		return
	var patch := find(w, at)
	if patch == null:
		return
	if event == Change.BAKE:
		patch.bake()
	elif event == Change.BREAK:
		patch.break_visual(direction)


static func find(w: World, at: Vector3) -> FeastPips:
	for patch: FeastPips in w.feast_pips:
		if patch.position.distance_squared_to(at) < 0.01:
			return patch
	return null


static func add_patch(w: World, at: Vector3) -> void:
	var existing := find(w, at)
	if existing:
		existing.remove_patch()
	elif w.feast_pips.size() >= LIMIT:
		w.feast_pips[0].remove_patch()
	var patch := FeastPips.new()
	patch.world = w
	w.add_child(patch)
	patch.position = at
	patch.mesh = _mesh(false)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.feast_pips.append(patch)


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		remove_patch()
		return
	if baked:
		return
	for p: Player in world.local_players():
		var offset := p.global_position - position
		if not p.dead and absf(offset.y) < 0.55 and Vector2(offset.x, offset.z).length_squared() < RADIUS * RADIUS:
			p.stands_in("slowed_left")
			p.slow_by_creature(0.35)


func remove_patch() -> void:
	world.feast_pips.erase(self)
	queue_free()


func bake() -> void:
	if baked:
		return
	baked = true
	time_left = 18.0
	mesh = _mesh(true)
	world.sfx_here("feast_bake", position)
	world.fx_gore(position + Vector3.UP * 0.4, CRUST_COLOUR)
	world.show_ring(position, RADIUS, CRUST_COLOUR)


func request_shatter(by: Player, ranged := false) -> void:
	if Net.is_client():
		Net.break_feast_pips(position, ranged)
	else:
		shatter(by)


func shatter(by: Target) -> void:
	if not baked or not world.feast_pips.has(self):
		return
	var away := position - by.global_position
	away.y = 0.0
	var direction := away.normalized() if away.length_squared() > 0.25 else Vector3.ZERO
	var at := position
	if Net.is_host():
		Net.feast_pips(Change.BREAK, at, direction)
	else:
		break_visual(direction)
	var centre := at + Vector3.UP * 0.55
	for z: Zombie in world.zombies.duplicate():
		if not z.is_alive() or z.is_boss() or z.is_miniboss() or z.def.get("fixture", false):
			continue
		var to := z.centre() - centre
		var along := Vector3(to.x, 0, to.z)
		if absf(to.y) > 2.5 or along.length_squared() > SHARD_RANGE * SHARD_RANGE:
			continue
		if direction != Vector3.ZERO and along.length_squared() > RADIUS * RADIUS and along.normalized().dot(direction) < 0.58:
			continue
		if not world.has_line_of_sight(centre, z.centre()):
			continue
		z.next_hitter = world.peer_of(by) if Net.active() else 0
		z.take_damage(SHARD_DAMAGE, along.normalized(), 2.0, z.centre())


func break_visual(direction: Vector3) -> void:
	var at := position + Vector3.UP * 0.4
	world.sfx_here("feast_shatter", at)
	world.fx_gore(at, CRUST_COLOUR)
	world.show_ring(position, RADIUS * 1.2, CRUST_COLOUR)
	for i in 5:
		var ray := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 5.0) if direction == Vector3.ZERO else direction.rotated(Vector3.UP, (i - 2) * 0.37)
		world.fx_spark(at, at + ray * (SHARD_RANGE * (0.7 + i % 2 * 0.17)), true)
	remove_patch()


static func _mesh(crust: bool) -> ArrayMesh:
	if crust and _crust_mesh:
		return _crust_mesh
	if not crust and _sticky_mesh:
		return _sticky_mesh
	var l := LowPoly.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 132
	for i in 18:
		var angle := i * 2.4
		var r := sqrt((i + 0.5) / 18.0) * (RADIUS - 0.24)
		var at := Vector3(cos(angle) * r, 0.11, sin(angle) * r)
		if crust:
			var size := rng.randf_range(0.23, 0.39)
			var col := CRUST_COLOUR.darkened(rng.randf_range(0.0, 0.34))
			l.prism(at - Vector3.UP * 0.10, at + Vector3.UP * 0.17, size, size * 0.84, 5, col)
			l.box(at + Vector3.UP * 0.176, Vector3(0.025, 0.018, size * 1.6), col.darkened(0.6), Vector3(0, i * 41, 0))
		else:
			l.ovoid(at, Vector3(0.15, 0.11, 0.21), Color("f49eac"), Color("8b294d"), 4, 6)
	var result := l.commit()
	if crust:
		_crust_mesh = result
	else:
		_sticky_mesh = result
	return result

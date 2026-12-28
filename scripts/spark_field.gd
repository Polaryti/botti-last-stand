class_name SparkField
extends Node3D
## Every Magitechian spark on this phone, in one place and drawn in one go: the ones fired here, which
## strike, and the ones other phones report, which are only seen. Their drones, saws and coils too.
## One spark is a few numbers; what it does when it lands is in MagitechianKit.

const MOST := 96 # sparks alive at once
const MOST_EACH := 64 # and for one player's
const ARC_LIFE := 0.13
const COIL_REACH := 18.0

class Spark:
	var p: Player # whose, or null for one only seen
	var rig: MagitechRig
	var at := Vector3.ZERO
	var from := Vector3.ZERO # where it was when it last looked for something to hit
	var vel := Vector3.ZERO
	var left := 0.0 # metres still to fly
	var flown := 0.0
	var dmg := 0.0
	var size := 0.15
	var pierce := 0
	var bounces := 0
	var bounced := 0
	var back := false # may still turn round
	var homeward := false
	var homing := 0.0
	var gen := 0 # 0 fired, 1 thrown off by another
	var attack := 0
	var orbit := 0.0 # seconds left circling its owner
	var angle := 0.0
	var orbit_r := 1.6
	var freeze := false
	var knot := false
	var scorch := false
	var star := false # calls a star down where it ends
	var full := false # carries a whole Static Charge
	var ghost := false
	var weave := 0.0
	var chains := true
	var foes := true # counts against other players (only a spark they fired themselves)
	var hit := {} # an enemy's id -> when it may be hit again
	var colour := Color.WHITE
	var arc := 0.0 # a flash of lightning: seconds it still shows; it goes nowhere and hits nothing
	var tail := Vector3.ZERO
	var soft := 1.0 # a flash that swells is fainter than a spark
	var disc := false # a toothed disc, not a light
	var lob := 0.0 # pulled down, this hard
	var hop := false # skips along the ground, bursting
	var whim: Array[String] = [] # the elements a Fickle Prism gave it
	var hunts := false # turns on its prey wherever that is
	var wisp := false # waits, circling, to be sent
	var kind := "wisp" # and what it is: a wisp, or an icicle
	var hammer := false # a Hammer Blow
	var fledged := false # has flown far enough for Fletching
	var traps := 0 # Trapdoors it has been through
	var shell := false # a mortar's: bursts where it ends
	var hang := 0.0 # a Moon Disc at the end of its reach: seconds it still hangs there
	var hung := false
	var ball := 0.0 # ball lightning: seconds to its next stroke, or 0 for what is no ball

var world: World
var sparks: Array[Spark] = []
var knots: Array = [] # {at, r, left, wait, p, rig, crush, zap}
var coils: Array = [] # {at, left, wait, p, rig, share, node}
var later: Array = [] # {z, left, dmg, r, kind, p}: what comes to an enemy a moment after it is hit
var mines: Array = [] # {at, r, dmg, left, arm, p, node}
var crews := {} # a body -> {drones, saws, colour}: whose drones and saws to draw
var struck := 0 # (for tests)
var greats: GreatShots # the big shots
var _bodies: Array[Zombie] = []
var _centres := PackedVector3Array()
var _wide := PackedFloat32Array()
var _odd := false
var _budget := 0 # bursts and leaps still allowed this tick
var _draw: MultiMesh
var _drone_draw: MultiMesh
var _saw_draw: MultiMesh
static var _shot_look: ShaderMaterial


func _init(w: World) -> void:
	world = w
	name = "SparkField"
	greats = GreatShots.new(self)
	add_child(greats)


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	if _shot_look == null:
		_shot_look = ShaderMaterial.new()
		_shot_look.shader = load("res://assets/shaders/spark.gdshader")
	quad.material = _shot_look
	_draw = _many(quad, MOST)
	_drone_draw = _many(MagitechLook.drone_mesh(), 24)
	_saw_draw = _many(MagitechLook.saw_mesh(), 24)


func _many(mesh: Mesh, most: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = most
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(node)
	return mm


func add(s: Spark) -> Spark:
	if s.p != null and s.gen > 0:
		var mine := 0
		for o in sparks:
			if o.p == s.p and o.arc <= 0.0:
				mine += 1
		if mine >= MOST_EACH:
			return null
	if sparks.size() >= MOST:
		if s.gen > 0 or s.arc > 0.0:
			return null
		sparks.pop_front() # what was just fired always flies
	s.from = s.at
	sparks.append(s)
	return s


## A leap of lightning, drawn for a moment in a few crooked pieces.
func arc(a: Vector3, b: Vector3, col: Color, thick := 0.07) -> void:
	var last := a
	for i in 3:
		var to := a.lerp(b, (i + 1) / 3.0)
		if i < 2:
			to += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * a.distance_to(b) * 0.09
		var s := Spark.new()
		s.at = last
		s.tail = to - last
		s.arc = ARC_LIFE
		s.size = thick
		s.colour = col.lerp(Color.WHITE, 0.3)
		add(s)
		last = to


func _physics_process(delta: float) -> void:
	_odd = not _odd
	_budget = 14
	if not sparks.is_empty():
		_look_about()
	var i := 0
	while i < sparks.size():
		var s := sparks[i]
		if _step(s, delta, (i % 2 == 0) == _odd):
			i += 1
		else:
			# (_step may have added sparks at the end, never taken any away)
			var place := sparks.find(s) # (a new one may have pushed the oldest out meanwhile)
			if place >= 0:
				sparks.remove_at(place)
	_tick_knots(delta)
	_tick_coils(delta)
	_tick_later(delta)
	_tick_mines(delta)
	_show()


func _look_about() -> void:
	_bodies.clear()
	_centres.clear()
	_wide.clear()
	for z in world.zombies:
		if z.is_alive() and not z.dormant:
			_bodies.append(z)
			_centres.append(z.centre())
			_wide.append(z.body_radius())


## Moves a spark. False when it is over.
func _step(s: Spark, delta: float, looks: bool) -> bool:
	if s.arc > 0.0:
		s.arc -= delta
		return s.arc > 0.0
	if s.p != null and (not is_instance_valid(s.p) or s.p.dead):
		return false
	if s.orbit > 0.0:
		s.orbit -= delta
		s.angle += delta * 4.2
		var round_at := s.p.global_position + Vector3(cos(s.angle) * s.orbit_r, 1.1 + sin(s.angle * 2.0) * 0.15, sin(s.angle) * s.orbit_r)
		s.vel = (round_at - s.at) / maxf(delta, 0.001)
		s.at = s.at.lerp(round_at, minf(1.0, delta * 14.0))
		if looks and not s.wisp:
			_strike(s, world.now)
			s.from = s.at
		return s.orbit > 0.0
	if s.hang > 0.0:
		var before := s.hang
		s.hang -= delta
		var beat := 1.0 / s.rig.v("moon_disc", "n")
		if floori(before / beat) != floori(s.hang / beat):
			s.hit.clear()
			_strike(s, world.now)
			s.hit.clear()
			if s.p != null and s.rig.alive("tidal_moon"):
				for z: Zombie in world.zombies_near(s.at - Vector3.UP * 0.9, s.rig.v("tidal_moon", "r"), 16):
					if not z.is_boss() and not z.is_miniboss():
						z.pull_to(Vector3(s.at.x, z.position.y, s.at.z))
		if s.hang <= 0.0:
			s.size /= MOON
		return true
	var pace := s.vel.length()
	if s.homeward and s.p != null:
		var home := s.p.eye_position() + Vector3.DOWN * 0.3 - s.at
		if home.length() < 1.0:
			if s.disc and s.gen == 0 and s.rig.alive("juggler"):
				s.rig.caught = true
			return _over(s, false)
		s.vel = s.vel.lerp(home.normalized() * maxf(pace, 18.0), minf(1.0, delta * 9.0))
	elif s.homing > 0.0 and looks and s.p != null:
		var prey := _nearest(s)
		if prey != Vector3.INF:
			var to := (prey - s.at).normalized()
			s.vel = (s.vel.normalized() + to * s.homing * delta * 2.0).normalized() * pace
	if s.lob > 0.0:
		s.vel.y -= s.lob * delta
	if s.ball > 0.0 and s.p != null:
		s.ball -= delta
		if s.ball <= 0.0:
			s.ball = 0.5
			MagitechianKit.ball_strikes(self, s)
	var go := s.vel * delta
	if s.weave > 0.0:
		var side := s.vel.cross(Vector3.UP).normalized()
		go += side * (sin((s.flown + pace * delta) * 0.9) - sin(s.flown * 0.9)) * s.weave
	s.at += go
	var step := pace * delta
	s.flown += step
	s.left -= step
	if s.p != null and not s.fledged and s.gen == 0 and s.rig.has("fletching") and s.flown >= s.rig.v("fletching", "far"):
		s.fledged = true
		s.pierce += int(s.rig.v("fletching", "n"))
	if looks or s.left <= 0.0:
		if not s.ghost and not _walls(s):
			return false
		if not _strike(s, world.now):
			return _over(s, true)
		s.from = s.at
		if not s.hit.is_empty() and not s.homeward and _hangs(s):
			return true
	if s.left <= 0.0:
		return _turn_or_end(s)
	return true


const MOON := 2.4 # how much a Moon Disc grows where it hangs

## A Moon Disc stops, once, over the first thing it strikes, or where its reach ends. Then it goes home.
func _hangs(s: Spark) -> bool:
	if not s.disc or s.hung or s.gen > 0 or s.rig == null or s.rig.evo != "moon_disc":
		return false
	s.hung = true
	s.hang = s.rig.v("moon_disc", "secs")
	s.size *= MOON
	s.vel = Vector3.ZERO
	s.left = 0.0
	s.from = s.at
	return true


## At the end of its reach: home again, round its owner, or out.
func _turn_or_end(s: Spark) -> bool:
	if s.back and not s.homeward:
		if _hangs(s):
			return true
		s.homeward = true
		s.back = false
		s.left = 60.0
		s.hit.clear()
		if s.rig and s.rig.alive("perpetual_saw"):
			s.dmg *= 1.0 + s.rig.v("perpetual_saw", "dmg") * 0.01
		return true
	return _over(s, true)


## Over. True if it goes on as something else (circling its owner).
func _over(s: Spark, spent: bool) -> bool:
	if s.p == null:
		return false
	return MagitechianKit.spark_ends(self, s, spent)


## Where whatever this spark would turn toward is: an enemy, or a player on the other side.
func _nearest(s: Spark) -> Vector3:
	var best := Vector3.INF
	var near := 81.0 if not s.hunts else 900.0
	for i in _bodies.size():
		if s.hit.has(_bodies[i].get_instance_id()):
			continue
		var to := _centres[i] - s.at
		var d := to.length_squared()
		if d < near and (s.hunts or to.dot(s.vel) > 0.0):
			near = d
			best = _centres[i]
	if s.p != null and s.foes and Net.pvp():
		for t: Target in world.players:
			if t.dead or s.hit.has(t.get_instance_id()) or not Net.bots_foes(s.p.net_id(), world.peer_of(t)) or t is Avatar and (t as Avatar).is_unseen():
				continue
			var at := t.global_position + Vector3.UP
			var to := at - s.at
			if to.length_squared() < near and (s.hunts or to.dot(s.vel) > 0.0):
				near = to.length_squared()
				best = at
	return best


## Walls and the ground: it bounces, turns round, or ends. False when it is over.
func _walls(s: Spark) -> bool:
	if s.homeward or s.from.is_equal_approx(s.at):
		return true
	var q := PhysicsRayQueryParameters3D.create(s.from, s.at, 1 | Terrain.LAYER)
	var met := get_world_3d().direct_space_state.intersect_ray(q)
	if met.is_empty():
		return true
	var n: Vector3 = met["normal"]
	s.at = (met["position"] as Vector3) + n * 0.06
	s.from = s.at
	if s.hop and n.y > 0.6:
		s.vel.y = 6.5
		MagitechianKit.skips(self, s)
		return true
	if s.bounces > 0:
		s.bounces -= 1
		s.bounced += 1
		s.vel = s.vel.bounce(n)
		s.left = maxf(s.left, 5.0)
		s.hit.clear()
		if s.rig and s.rig.alive("pinball"):
			s.dmg *= 1.0 + s.rig.v("pinball", "dmg") * 0.01
		if s.rig and s.gen == 0 and s.p and s.rig.alive("minefield"):
			lay_mine(s.p, s.at, s.rig.v("light_mine", "r"), s.rig.v("light_mine", "dmg") * (1.0 + s.rig.v("minefield", "dmg") * 0.01), s.rig.v("light_mine", "secs"))
		if s.p and s.p.bot_peer == 0 and s.gen == 0:
			world.sfx_here("spark_bounce", s.at, -14.0)
		return true
	if s.back:
		return _turn_or_end(s)
	return _over(s, true)


## Everything it passed since it last looked. False when it has nothing left to go through.
func _strike(s: Spark, now: float) -> bool:
	var run := s.at - s.from
	var long := run.length()
	var mid := s.from + run * 0.5
	for i in _bodies.size():
		var c := _centres[i]
		var far := long * 0.5 + _wide[i] + s.size + 1.0
		if c.distance_squared_to(mid) > far * far:
			continue
		var t := clampf((c - s.from).dot(run) / maxf(long * long, 0.0001), 0.0, 1.0)
		var near := s.from + run * t
		var off := c - near
		if Vector2(off.x, off.z).length() > _wide[i] + s.size or absf(off.y) > 1.05 * maxf(1.0, _wide[i] * 1.6) + s.size:
			continue
		var z := _bodies[i]
		var id := z.get_instance_id()
		if float(s.hit.get(id, -1.0)) > now or not is_instance_valid(z) or not z.is_alive():
			continue
		s.hit[id] = now + (0.45 if s.orbit > 0.0 else 99.0)
		if s.p != null:
			struck += 1
			MagitechianKit.land(self, s, z, near)
		if s.orbit <= 0.0:
			s.pierce -= 1
			if s.pierce < 0:
				s.at = near
				return false
	if s.p != null and s.foes and Net.pvp():
		for r: Target in world.rivals_near(s.at - Vector3.UP, 1.1 + s.size):
			var id := r.get_instance_id()
			if float(s.hit.get(id, -1.0)) > now:
				continue
			s.hit[id] = now + (0.9 if s.orbit > 0.0 else 99.0)
			MagitechianKit.land_on_rival(s, r)
			if s.orbit <= 0.0:
				s.pierce -= 1
				if s.pierce < 0:
					return false
	return true


func allow() -> bool:
	_budget -= 1
	return _budget >= 0


func tie_knot(at: Vector3, p: Player, r: float, secs: float, crush: float, zap := 0.0) -> void:
	if knots.size() >= 4:
		knots.pop_front()
	knots.append({"at": at, "r": r, "left": secs, "wait": 0.0, "p": p, "crush": crush, "zap": zap})
	world.fx_ring(at, r, Magitech.TAG_COLOURS["mist"])


func _tick_knots(delta: float) -> void:
	for k: Dictionary in knots.duplicate():
		k["left"] -= delta
		k["wait"] -= delta
		var p: Player = k["p"] if is_instance_valid(k["p"]) else null
		if p != null and k["wait"] <= 0.0:
			k["wait"] = 0.45
			world.show_ring(k["at"], float(k["r"]) * clampf(float(k["left"]), 0.4, 1.0), Magitech.TAG_COLOURS["mist"])
			var was := world.begin_act(p)
			for z: Zombie in world.zombies_near(k["at"], k["r"], 12):
				if not z.is_boss() and not z.is_miniboss():
					z.pull_to(k["at"])
				if k["zap"] > 0.0:
					arc((k["at"] as Vector3) + Vector3.UP * 2.6, z.centre(), Magitech.TAG_COLOURS["storm"])
					world.damage_zombie(z, k["zap"] * p.damage_multiplier(), Vector3.ZERO, 0.0, z.centre(), false)
			k["zap"] = 0.0
			world.end_act(was)
		if k["left"] <= 0.0:
			knots.erase(k)
			if p != null and k["crush"] > 0.0:
				MagitechianKit.burst(self, p, (k["at"] as Vector3) + Vector3.UP * 0.6, k["r"], k["crush"] * p.damage_multiplier(), Magitech.TAG_COLOURS["mist"], true)


## A Sentry Coil. On other phones it only stands there: its sparks come from its owner's.
func set_coil(p: Player, at: Vector3, secs: float, share: float) -> void:
	var mine := coils.filter(func(c: Dictionary) -> bool: return c["p"] == p and p != null)
	if p != null and mine.size() >= int(p.rig.v("coil", "most")) + (int(p.rig.v("blueprint", "n")) if p.rig.has("blueprint") else 0):
		(mine[0]["node"] as Node3D).queue_free()
		coils.erase(mine[0])
	var node := MeshInstance3D.new()
	node.mesh = MagitechLook.coil_mesh()
	node.position = Vector3(at.x, world.ground_at(at), at.z)
	add_child(node)
	coils.append({"at": node.position + Vector3.UP * 1.45, "left": secs, "wait": 0.5, "p": p, "share": share, "node": node, "age": 0.0})
	world.sfx_here("coil_set", at, -4.0)


func _tick_coils(delta: float) -> void:
	for c: Dictionary in coils.duplicate():
		c["left"] -= delta
		c["wait"] -= delta
		c["age"] += delta
		var node: Node3D = c["node"]
		node.scale = Vector3.ONE * minf(1.0, float(c["age"]) * 4.0) * clampf(float(c["left"]) * 3.0, 0.01, 1.0)
		node.rotation.y += delta * 1.6
		if c["left"] <= 0.0:
			node.queue_free()
			coils.erase(c)
			continue
		var p: Player = c["p"] if is_instance_valid(c["p"]) else null
		if p != null and not p.dead and c["wait"] <= 0.0:
			c["wait"] = 0.8
			var was := world.begin_act(p)
			var prey := world.prey_point(c["at"], COIL_REACH, true)
			world.end_act(was)
			if prey != Vector3.INF:
				MagitechianKit.volley(self, p, c["at"], (prey - (c["at"] as Vector3)).normalized(), {"share": float(c["share"]) * p.rig.helper_dmg, "helper": true})
				world.sfx_here("spark_shot", c["at"], -13.0)


## What comes to an enemy a moment after it was hit: a fuse burning down, thunder, or its doom.
func after(z: Zombie, secs: float, dmg: float, r: float, kind: String, p: Player) -> void:
	if later.size() < 64:
		later.append({"z": z, "left": secs, "dmg": dmg, "r": r, "kind": kind, "p": p, "at": z.centre()})


func _tick_later(delta: float) -> void:
	for l: Dictionary in later.duplicate():
		l["left"] -= delta
		var z: Zombie = l["z"] if is_instance_valid(l["z"]) else null
		if z != null and z.is_alive():
			l["at"] = z.centre()
		if l["left"] <= 0.0:
			later.erase(l)
			if is_instance_valid(l["p"]) and (l["p"] as Player).rig != null:
				MagitechianKit.comes_due(self, l, z if z != null and z.is_alive() else null)


const MOST_MINES := 10

## A mine of light on the ground: it waits for the first enemy to come near. What it returns may be told more about
## it: "toxic", or "snare" and for how long. Nothing if there is no ground to lie on.
func lay_mine(p: Player, at: Vector3, r: float, dmg: float, secs: float) -> Dictionary:
	var ground := world.ground_at(at + Vector3.UP * 0.4)
	if ground < at.y - 5.0 or ground < -20.0:
		return {}
	var mine := mines.filter(func(m: Dictionary) -> bool: return m["p"] == p)
	if mine.size() >= MOST_MINES:
		(mine[0]["node"] as Node3D).queue_free()
		mines.erase(mine[0])
	var node := MeshInstance3D.new()
	node.mesh = MagitechLook.mine_mesh()
	node.position = Vector3(at.x, ground + 0.03, at.z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	mines.append({"at": node.position, "r": r, "dmg": dmg, "left": secs, "arm": 0.4, "p": p, "node": node, "look": randf() * 0.2})
	return mines.back()


func _tick_mines(delta: float) -> void:
	for m: Dictionary in mines.duplicate():
		m["left"] -= delta
		m["arm"] -= delta
		m["look"] -= delta
		var node: Node3D = m["node"]
		node.rotation.y += delta * 1.2
		node.scale = Vector3.ONE * clampf(float(m["left"]) * 2.0, 0.01, 1.0)
		var p: Player = m["p"] if is_instance_valid(m["p"]) else null
		var gone: bool = m["left"] <= 0.0 or p == null or p.rig == null
		if not gone and m["arm"] <= 0.0 and m["look"] <= 0.0:
			m["look"] = 0.12
			if not world.zombies_near(m["at"], float(m["r"]) * 0.6, 1).is_empty():
				var was := world.begin_act(p)
				for z: Zombie in world.zombies_near(m["at"], float(m["r"]) + 0.6, 20):
					if m.has("toxic"):
						MagitechianKit.poison(p, z)
					if m.has("snare"):
						z.root(m["snare"], true)
						MagitechianKit.daze(p, z, m["snare"])
				world.end_act(was)
				MagitechianKit.burst(self, p, (m["at"] as Vector3) + Vector3.UP * 0.7, m["r"], float(m["dmg"]) * p.rig.helper_dmg * p.damage_multiplier(), Magitech.TAG_COLOURS["rust"] if m.has("toxic") else Color(1.0, 0.85, 0.5))
				world.sfx_here("spark_burst", m["at"], -6.0)
				gone = true
		if gone:
			node.queue_free()
			mines.erase(m)


## The wisps of a lantern, waiting round their owner.
func wisps_of(p: Player, kind := "wisp") -> Array[Spark]:
	var out: Array[Spark] = []
	for s in sparks:
		if s.p == p and s.wisp and s.kind == kind:
			out.append(s)
	return out


## The drones and saws a body carries. `body` is the player, or another phone's Avatar.
func crew(body: Node3D, drones: int, saws: int) -> void:
	if drones + saws == 0:
		crews.erase(body)
	else:
		crews[body] = {"drones": drones, "saws": saws}


func drone_at(body: Node3D, i: int, of: int) -> Vector3:
	var a := world.now * 0.9 + TAU * i / maxi(of, 1)
	return body.global_position + Vector3(cos(a) * 1.25, 2.05 + sin(world.now * 1.7 + i * 2.1) * 0.12, sin(a) * 1.25)


func saw_at(body: Node3D, i: int, of: int) -> Vector3:
	var a := -world.now * 3.6 + TAU * i / maxi(of, 1)
	return body.global_position + Vector3(cos(a) * 1.5, 0.95, sin(a) * 1.5)


func _show() -> void:
	var n := mini(sparks.size(), MOST)
	var w := 0
	for i in n:
		var s := sparks[i]
		var tail := s.tail
		if s.arc <= 0.0:
			tail = -s.vel * 0.028 if s.orbit <= 0.0 else -s.vel.limit_length(20.0) * 0.03
			tail = tail.limit_length(maxf(s.size * 9.0, 0.7))
		var wide := s.size * (1.45 if s.arc <= 0.0 else 1.0)
		if s.disc and w < _saw_draw.instance_count:
			_saw_draw.set_instance_transform(w, Transform3D(Basis(Vector3.UP, world.now * 30.0).scaled(Vector3.ONE * s.size * 2.6), s.at))
			_saw_draw.set_instance_color(w, Color.WHITE)
			w += 1
			wide *= 0.7
		_draw.set_instance_transform(i, Transform3D(Basis(Vector3(wide, 0, 0), Vector3(0, wide, 0), tail), s.at))
		_draw.set_instance_color(i, Color(s.colour, s.soft * clampf(s.arc / ARC_LIFE, 0.0, 1.0) if s.arc > 0.0 else 1.0))
	_draw.visible_instance_count = n
	var d := 0
	for body: Variant in crews.keys():
		if not is_instance_valid(body) or not (body as Node3D).is_inside_tree():
			crews.erase(body)
			continue
		if (body as Target).dead:
			continue
		var c: Dictionary = crews[body]
		for i in int(c["drones"]):
			if d < _drone_draw.instance_count:
				var at := drone_at(body, i, c["drones"])
				_drone_draw.set_instance_transform(d, Transform3D(Basis((body as Node3D).global_basis.get_rotation_quaternion()), at))
				_drone_draw.set_instance_color(d, Color.WHITE)
				d += 1
		for i in int(c["saws"]):
			if w < _saw_draw.instance_count:
				_saw_draw.set_instance_transform(w, Transform3D(Basis(Vector3.UP, world.now * 21.0), saw_at(body, i, c["saws"])))
				_saw_draw.set_instance_color(w, Color.WHITE)
				w += 1
	_drone_draw.visible_instance_count = d
	_saw_draw.visible_instance_count = w


## A flash of light where something burst: a round spark that swells and is gone.
func flash(at: Vector3, radius: float, col: Color) -> void:
	var s := Spark.new()
	s.at = at
	s.tail = Vector3(0, 0.001, 0)
	s.arc = ARC_LIFE * (1.0 if radius < 1.0 else 1.6)
	s.size = clampf(radius, 0.2, 7.0)
	s.colour = Color(col, 1.0)
	s.soft = lerpf(0.85, 0.4, clampf(radius / 3.0, 0.0, 1.0))
	add(s)


## Sparks somebody else fired, reported by their phone: seen, never felt.
func show_volley(from: Vector3, dirs: Array, speed: float, reach: float, size: float, col: Color, through: bool, disc := false) -> void:
	for dir: Vector3 in dirs:
		var s := Spark.new()
		s.at = from
		s.vel = dir * speed
		s.left = reach
		s.size = size
		s.colour = col
		s.pierce = 9 if through else 0
		s.disc = disc
		add(s)

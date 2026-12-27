class_name GreatShots
extends Node3D
## The big shots of the Magitechian's weapons (Magitech.GREATS, DEC-065), one for each. Their owner's phone says what
## they strike (MagitechianKit.smite); every other phone plays the same thing with nobody's name on it (`p` is null),
## and a pillar or a bubble finds its own way there: they go after the enemies each phone sees.

const GOLD := Color(1.0, 0.82, 0.46)
const SKY := Color(0.42, 0.9, 1.0)
const VIOLET := Color(0.7, 0.56, 1.0)
const LEAP := 9.0 # how far Crescendo leaps
const TIMES_EACH := 3 # and how often it may come back to the same enemy
const WALK := 3.6 # metres a second, the pillar
const ROLL := 4.6 # and the bubble
const FALL := 0.75 # seconds a meteor takes to come down
const RIVAL := 0.35 # of its damage, what it does to another player, and
const RIVAL_MOST := 45.0 # the most

var field: SparkField
var going: Array = [] # {what, p, at, dir, left, wait, node, light, r}
var struck := 0 # (for tests)
static var _shader: Shader
static var _shaft: CylinderMesh
static var _ball: SphereMesh
static var _hoop: TorusMesh


func _init(f: SparkField) -> void:
	field = f
	name = "GreatShots"
	_meshes()


# --- Firing one

var _k := 1.0 # how much of its damage the one at hand does (Offering, Shadow Twin): each keeps its own

func fire(p: Player, what: String, k := 1.0) -> void:
	_k = k
	var before := going.size()
	_let_go(p, what)
	for i in range(before, going.size()):
		going[i]["k"] = k
	_k = 1.0


func _let_go(p: Player, what: String) -> void:
	var v: Dictionary = Magitech.GREATS[what]["v"]
	var w := p.world
	var way := w.assist_aim(p.camera.global_position, -p.camera.global_basis.z, 30.0)
	var from := MagitechianKit.muzzle(p, way)
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	match what:
		"deadeye":
			going.append({"what": what, "p": p, "n": int(v["n"]), "i": 0, "wait": 0.0, "left": 3.0})
			return
		"crescendo":
			# At a player, all its leaps are one stroke.
			var rival := rival_ahead(p, 22.0)
			var struck_first := first_struck(p)
			if rival and (struck_first == null or rival.global_position.distance_to(from) < struck_first.position.distance_to(from)):
				var on := rival.global_position + Vector3.UP
				field.arc(from, on, Color(0.8, 0.96, 1.0), 0.2)
				if Net.active():
					Net.magi_arc(p.net_id(), from, on)
				field.flash(on, 1.1, SKY)
				w.sfx_here("chain_lightning", on, -2.0)
				_hit_rival(p, rival, float(v["dmg"]) * int(v["n"]))
				return
			going.append({"what": what, "p": p, "n": int(v["n"]), "i": 0, "wait": 0.0, "left": 3.0, "at": from, "on": first_struck(p), "met": {}})
			return
		"thunderclap":
			# (short of whoever is in the way: it is meant to land before them and not past them)
			var far := float(v["far"])
			for z: Zombie in w.zombies_near(p.global_position, far + 1.5, 40):
				var off := z.global_position - p.global_position
				off.y = 0.0
				if off.normalized().dot(flat) > 0.8:
					far = minf(far, maxf(0.0, off.length() - 1.5 - z.body_radius()))
			p.magitech_blink(far)
			_tell(p, what, p.global_position, p.global_position + flat)
		"horizon":
			var to := from + way * float(v["far"])
			var met := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | Terrain.LAYER))
			if not met.is_empty():
				to = met["position"]
			_tell(p, what, from, to)
		"fanfare":
			_tell(p, what, from, from + way * float(v["r"]))
		"great_saw", "noon", "meteor":
			_tell(p, what, from, spot(p, float(v["far"])))
		"great_bubble":
			_tell(p, what, p.global_position + flat * 1.6, p.global_position + flat * 2.6)


## Where one that comes down does so: at the feet of whoever is aimed at, or where the ground is.
static func spot(p: Player, far: float) -> Vector3:
	var eye := p.camera.global_position
	var ahead := -p.camera.global_basis.z
	var flat := Vector2(ahead.x, ahead.z).normalized()
	var best := Vector3.INF
	var best_of := 0.95 # about eighteen degrees to a side
	for z: Zombie in p.world.zombies_near(p.global_position, far, 60):
		var to := z.centre() - eye
		var good := Vector2(to.x, to.z).normalized().dot(flat) - to.length() * 0.0008
		if good > best_of and absf(to.normalized().y - ahead.y) < 0.4:
			best = z.global_position
			best_of = good
	for t: Target in _rivals(p, far):
		var to := t.global_position + Vector3.UP - eye
		var good := Vector2(to.x, to.z).normalized().dot(flat) - to.length() * 0.0008
		if good > best_of and absf(to.normalized().y - ahead.y) < 0.4:
			best = t.global_position
			best_of = good
	if best == Vector3.INF:
		return MagitechianKit._ahead(p, far)
	return Vector3(best.x, p.world.ground_at(best + Vector3.UP * 0.6), best.z)


## The players on the other side this near, who are in no list of enemies.
static func _rivals(p: Player, far: float) -> Array[Target]:
	var was := p.world.begin_act(p)
	var out := p.world.rivals_near(p.global_position, far)
	p.world.end_act(was)
	return out


## The one of them most in front, if any is.
static func rival_ahead(p: Player, far: float) -> Target:
	var eye := p.camera.global_position
	var best: Target = null
	var best_of := 0.8
	for t: Target in _rivals(p, far):
		var good := (t.global_position + Vector3.UP - eye).normalized().dot(-p.camera.global_basis.z)
		if good > best_of and not (t is Avatar and (t as Avatar).is_unseen()):
			best = t
			best_of = good
	return best


func _tell(p: Player, what: String, at: Vector3, to: Vector3) -> void:
	show_great(what, p, at, to)
	if Net.active():
		Net.magi_great(p.net_id(), what, at, to)


## Everything a big shot is but Deadeye and Crescendo, which are sparks and lightning already seen by all. `p` is who
## fired it, or null on every phone but theirs.
func show_great(what: String, p: Player, at: Vector3, to: Vector3) -> void:
	var v: Dictionary = Magitech.GREATS[what]["v"]
	var w := field.world
	match what:
		"thunderclap":
			w.show_ring(at, float(v["r"]), SKY)
			for k in 3: # the shock, rolling out along the ground
				_wait(k * 0.08, func() -> void:
					var wave := _make(_hoop, [Color(0.85, 0.97, 1.0), SKY, VIOLET][k], {"rim": 1.0})
					wave.position = at + Vector3.UP * (0.35 + 0.1 * k)
					wave.scale = Vector3(1.0, 5.0, 1.0)
					var wide := float(v["r"]) * 2.1
					wave.create_tween().tween_property(wave, "scale", Vector3(wide, 7.0, wide), 0.42).set_ease(Tween.EASE_OUT)
					_fade(wave, 0.5))
			for k in 9:
				var a := TAU * k / 9.0 + randf() * 0.4
				var out := at + Vector3(cos(a), 0.0, sin(a)) * float(v["r"]) * randf_range(0.65, 1.0)
				field.arc(out + Vector3.UP * 6.0, out, SKY if k % 2 == 0 else VIOLET, 0.13)
			w.flash_bolt(at + (to - at) * 2.5)
			w.sfx_here("thunder", at, -3.0)
			w.sfx_here("gauntlet", at, -1.0)
			if p != null:
				_hit_round(p, at, v["r"], v["dmg"], 6.0, func(z: Zombie) -> void: MagitechianKit.daze(p, z, v["secs"]))
		"horizon":
			var long := at.distance_to(to)
			var way := (to - at).normalized()
			var foot := at + way * 0.7
			if p != null: # out of the weapon, and not out of one's own eye
				foot += p.camera.global_basis.x * 0.12 - p.camera.global_basis.y * 0.16
			for k in 2:
				var beam := _make(_shaft, [Color(0.86, 0.98, 1.0), SKY][k], {"flow": 5.0, "waves": long * 0.16, "ends": Vector2([0.001, 0.02][k], 0.01)})
				_lay(beam, foot + way * minf([0.0, 1.6][k], long * 0.3), to, [0.26, 0.85][k])
				_fade(beam, [0.65, 0.5][k], true)
			field.flash(to, 1.6, SKY)
			for k in 5: # and it leaves rings in the air where it went by
				var hoop := _make(_hoop, VIOLET if k % 2 == 0 else SKY, {"rim": 1.0})
				hoop.position = foot + way * (2.6 + k * k * 1.5)
				if hoop.position.distance_to(foot) > long:
					hoop.queue_free()
					continue
				hoop.quaternion = Quaternion(Vector3.UP, way)
				hoop.scale = Vector3(0.6, 1.0, 0.6)
				hoop.create_tween().tween_property(hoop, "scale", Vector3(2.6, 1.6, 2.6), 0.55).set_ease(Tween.EASE_OUT)
				_fade(hoop, 0.6)
			w.sfx_here("coil_lance", at, 0.0)
			w.sfx_here("thunder", at, -7.0)
			if p != null:
				for z: Zombie in w.zombies.duplicate():
					if z.is_alive() and not z.dormant and Geometry3D.get_closest_point_to_segment(z.centre(), at, to).distance_to(z.centre()) < 0.75 + z.body_radius():
						_smite(p, z, v["dmg"], to - at, 5.0)
				if Net.pvp():
					for t: Target in w.rivals_near(at, long + 1.0):
						if Geometry3D.get_closest_point_to_segment(t.global_position + Vector3.UP, at, to).distance_to(t.global_position + Vector3.UP) < 1.1:
							_hit_rival(p, t, v["dmg"])
		"fanfare":
			var way := (to - at).normalized()
			for k in 4: # hoops of sound, each wider and further
				_wait(k * 0.06, func() -> void:
					var hoop := _make(_hoop, [GOLD, VIOLET][k % 2], {"rim": 1.0})
					hoop.position = at + way * 1.0
					hoop.quaternion = Quaternion(Vector3.UP, way)
					hoop.scale = Vector3(0.7, 1.4, 0.7)
					var t := hoop.create_tween().set_parallel()
					t.tween_property(hoop, "position", at + way * float(v["r"]), 0.38).set_ease(Tween.EASE_OUT)
					t.tween_property(hoop, "scale", Vector3(7.5, 5.0, 7.5), 0.38).set_ease(Tween.EASE_OUT)
					_fade(hoop, 0.38))
			var dirs: Array = []
			for k in 14:
				dirs.append(way.rotated(Vector3.UP, randf_range(-0.55, 0.55)).rotated(way.cross(Vector3.UP).normalized(), randf_range(-0.12, 0.2)))
			field.show_volley(at + way * 0.6, dirs, 30.0, float(v["r"]), 0.2, GOLD, true)
			w.sfx_here("war_horn", at, 0.0)
			w.sfx_here("scatter_horn", at, -2.0)
			if p != null:
				var flat := Vector3(way.x, 0.0, way.z).normalized()
				for z: Zombie in w.zombies_near(p.global_position, float(v["r"]) + 0.8, 40):
					var off := z.global_position - p.global_position
					off.y = 0.0
					if off.length() < 1.5 or off.normalized().dot(flat) > 0.72:
						MagitechianKit.chill(p, z, v["secs"])
						_smite(p, z, v["dmg"], flat, 12.0)
				if Net.pvp():
					for t: Target in w.rivals_near(p.global_position, float(v["r"])):
						if (t.global_position - p.global_position).normalized().dot(flat) > 0.72:
							_hit_rival(p, t, v["dmg"])
		"great_saw":
			var saw := MeshInstance3D.new()
			saw.mesh = MagitechLook.saw_mesh()
			saw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(saw)
			var haze := _make(_shaft, SKY, {"rim": 0.6, "flow": 1.0, "waves": 1.0, "ends": Vector2(0.2, 0.2)})
			haze.scale = Vector3(float(v["r"]) * 1.9, 0.5, float(v["r"]) * 1.9)
			saw.position = at
			saw.scale = Vector3.ONE * 1.5
			going.append({"what": what, "p": p, "at": to + Vector3.UP * 0.95, "left": float(v["secs"]), "wait": 0.0, "node": saw, "haze": haze, "age": 0.0, "from": at, "hum": 0.0, "lean": Vector3(to.x - at.x, 0.0, to.z - at.z).normalized()})
			w.sfx_here("disc", at, 0.0)
			w.sfx_here("saw_cut", at, -3.0)
		"noon":
			var shaft := _make(_shaft, GOLD, {"flow": -1.6, "waves": 5.0, "ends": Vector2(0.004, 0.55)})
			var heart := _make(_shaft, Color(1.0, 0.96, 0.82), {"flow": -2.4, "waves": 7.0, "ends": Vector2(0.004, 0.7)})
			going.append({"what": what, "p": p, "at": to, "left": float(v["secs"]), "wait": 0.0, "node": shaft, "haze": heart, "age": 0.0, "ring": 0.0, "fire": 0.0})
			w.sfx_here("synergy", to, -2.0)
			w.sfx_here("blast", to, -6.0)
		"meteor":
			var star := MeshInstance3D.new()
			star.mesh = MagitechForms.star_mesh()
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(star)
			var trail := _make(_shaft, Color(1.0, 0.6, 0.24), {"flow": 4.0, "waves": 2.0, "ends": Vector2(0.02, 0.8)})
			going.append({"what": what, "p": p, "at": to, "left": FALL, "wait": 0.0, "node": star, "haze": trail, "age": 0.0, "from": to + Vector3(to.x - at.x, 0.0, to.z - at.z).normalized().rotated(Vector3.UP, 0.35) * 26.0 + Vector3.UP * 17.0})
			w.show_ring(to, v["r"], GOLD)
			w.sfx_here("stars_fall", to, 0.0)
		"great_bubble":
			var ball := _make(_ball, SKY, {"rim": 1.0, "flow": 0.35, "waves": 1.6})
			var inner := _make(_ball, VIOLET, {"rim": 1.0, "flow": -0.3, "waves": 1.0, "show": 0.45})
			going.append({"what": what, "p": p, "at": at, "dir": (to - at).normalized(), "left": float(v["secs"]), "wait": 0.0, "node": ball, "haze": inner, "age": 0.0})
			w.sfx_here("mist_pipe", at, 0.0)
			w.sfx_here("well", at, -4.0)


# --- What goes on

func _physics_process(delta: float) -> void:
	for g: Dictionary in going.duplicate():
		if g["p"] != null and not is_instance_valid(g["p"]):
			g["p"] = null
			if g["what"] in ["deadeye", "crescendo"]:
				going.erase(g)
				continue
		g["left"] -= delta
		g["wait"] -= delta
		_k = g.get("k", 1.0)
		if not _tick(g, delta) or g["left"] <= 0.0:
			_end(g)
			going.erase(g)
		_k = 1.0


## One moment of it. False when it is over.
func _tick(g: Dictionary, delta: float) -> bool:
	var p: Player = g["p"]
	var w := field.world
	var v: Dictionary = Magitech.GREATS[g["what"]]["v"]
	if g.has("age"):
		g["age"] += delta
	match str(g["what"]):
		"deadeye":
			if p.dead or p.rig == null:
				return false
			if g["wait"] <= 0.0:
				g["wait"] = 0.075
				_one_of_deadeye(p, g["i"], v)
				g["i"] += 1
			return g["i"] < g["n"]
		"crescendo":
			if g["wait"] <= 0.0:
				g["wait"] = 0.085
				return _leap(p, g, v)
		"great_saw":
			var saw: MeshInstance3D = g["node"]
			var haze: MeshInstance3D = g["haze"]
			var out := clampf(float(g["age"]) / 0.45, 0.0, 1.0)
			var big := lerpf(1.5, float(v["r"]) / 0.24, out) * clampf(float(g["left"]) * 4.0, 0.05, 1.0)
			saw.position = (g["from"] as Vector3).lerp(g["at"], 1.0 - pow(1.0 - out, 2.0))
			# It leans toward whoever threw it, so that its face is seen and not its edge.
			var lean := Basis(((g["lean"] as Vector3) + Vector3(0, 0.0001, 0)).cross(Vector3.UP).normalized(), 0.85 * out)
			saw.basis = lean * Basis(Vector3.UP, w.now * 17.0).scaled(Vector3(big, big * 0.7, big))
			saw.position.y += 0.7 * out
			haze.transform = Transform3D(lean * Basis.from_scale(Vector3(float(v["r"]) * 1.9, 0.4, float(v["r"]) * 1.9)), saw.position)
			_show(haze, 0.75 * out * clampf(float(g["left"]) * 4.0, 0.0, 1.0))
			g["hum"] -= delta
			if g["hum"] <= 0.0:
				g["hum"] = 0.5
				w.sfx_here("saw_cut", saw.position, -8.0)
			if p != null and out >= 0.5 and g["wait"] <= 0.0:
				g["wait"] = 1.0 / float(v["n"])
				_hit_round(p, (g["at"] as Vector3) - Vector3.UP * 0.95, v["r"], v["dmg"], 0.4)
		"noon":
			var at: Vector3 = g["at"]
			var was := w.begin_act(p if p != null else w.player)
			var prey := w.prey_point(at + Vector3.UP, 13.0, false)
			w.end_act(was)
			if prey != Vector3.INF:
				var to := prey - at
				to.y = 0.0
				if to.length() > 0.4:
					at += to.normalized() * minf(WALK * delta, to.length())
					at.y = w.ground_at(at + Vector3.UP)
			g["at"] = at
			var on := clampf(float(g["age"]) * 5.0, 0.0, 1.0) * clampf(float(g["left"]) * 3.0, 0.0, 1.0)
			for k in 2:
				var part: MeshInstance3D = g[["node", "haze"][k]]
				var wide: float = [float(v["r"]) * 2.0, float(v["r"]) * 0.8][k] * (0.35 + 0.65 * on)
				part.position = at + Vector3.UP * 14.0
				part.scale = Vector3(wide, 28.0, wide)
				_show(part, on * [0.62, 0.9][k])
			g["ring"] -= delta
			if g["ring"] <= 0.0:
				g["ring"] = 0.4
				w.show_ring(at, float(v["r"]) * 1.1, GOLD)
				w.sfx_here("lens", at, -6.0)
			if p != null and g["wait"] <= 0.0:
				g["wait"] = 1.0 / float(v["n"])
				_hit_round(p, at, v["r"], v["dmg"], 0.2, func(z: Zombie) -> void: MagitechianKit.light(p, z))
		"meteor":
			var fallen := clampf(float(g["age"]) / FALL, 0.0, 1.0)
			var from: Vector3 = g["from"]
			var spot := from.lerp((g["at"] as Vector3) + Vector3.UP * 0.8, fallen * fallen)
			(g["node"] as Node3D).position = spot
			(g["node"] as Node3D).basis = Basis(Vector3(0.6, 1, 0.2).normalized(), w.now * 7.0).scaled(Vector3.ONE * 2.6)
			_lay(g["haze"], spot, spot + (from - spot).normalized() * minf(13.0, from.distance_to(spot) + 0.1), 3.4)
		"great_bubble":
			var at: Vector3 = g["at"]
			var next := at + (g["dir"] as Vector3) * ROLL * delta
			var space := get_world_3d().direct_space_state
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.3, next + (g["dir"] as Vector3) * 0.9 + Vector3.UP * 1.3, 1)).is_empty():
				at = next
				at.y = lerpf(at.y, w.ground_at(at + Vector3.UP * 1.2), minf(1.0, delta * 9.0))
			g["at"] = at
			var age: float = g["age"]
			var big := float(v["r"]) * 2.0 * minf(1.0, 0.25 + age * 3.2)
			for k in 2:
				var part: MeshInstance3D = g[["node", "haze"][k]]
				var sway := Vector3(1.0 + sin(age * 5.0 + k) * 0.05, 1.0 + sin(age * 6.1 + 2.0 + k) * 0.05, 1.0 + cos(age * 5.4) * 0.05)
				part.position = at + Vector3.UP * (float(v["r"]) * 0.72)
				part.scale = sway * big * [1.0, 0.8][k]
				_show(part, [0.95, 0.5][k])
			if p != null and g["wait"] <= 0.0:
				g["wait"] = 0.2
				var was := w.begin_act(p)
				for z: Zombie in w.zombies_near(at, float(v["r"]) + 0.3, 24):
					if not z.is_boss() and not z.is_miniboss():
						z.pull_to(at + (g["dir"] as Vector3) * ROLL * 0.35)
						MagitechianKit.daze(p, z, 0.4)
				w.end_act(was)
	return true


## Over: what it leaves, and what comes of it at the last.
func _end(g: Dictionary) -> void:
	var p: Player = g["p"]
	var w := field.world
	var v: Dictionary = Magitech.GREATS[g["what"]]["v"]
	for part: String in ["node", "haze"]:
		if g.has(part) and is_instance_valid(g[part]):
			(g[part] as Node).queue_free()
	match str(g["what"]):
		"great_saw":
			field.flash(g["at"], 1.8, SKY)
			w.sfx_here("spark_burst", g["at"], -3.0)
		"noon":
			field.flash((g["at"] as Vector3) + Vector3.UP, 2.4, GOLD)
		"meteor":
			var at: Vector3 = g["at"]
			field.flash(at + Vector3.UP * 1.2, float(v["r"]), GOLD)
			field.flash(at + Vector3.UP * 0.8, float(v["r"]) * 0.5, Color.WHITE)
			w.show_ring(at, float(v["r"]) * 1.2, Color(1.0, 0.6, 0.24))
			var dirs: Array = []
			for k in 12:
				dirs.append(Vector3(cos(TAU * k / 12.0), randf_range(0.2, 0.75), sin(TAU * k / 12.0)).normalized())
			field.show_volley(at + Vector3.UP * 0.7, dirs, 15.0, 5.0, 0.26, GOLD, true)
			w.sfx_here("star_strike", at, 2.0)
			w.sfx_here("blast", at, 0.0)
			if p != null:
				p.shake(0.6)
				_hit_round(p, at, v["r"], v["dmg"], 7.0, func(z: Zombie) -> void: MagitechianKit.light(p, z))
				var was := w.begin_act(p)
				for k in 5:
					var a := TAU * k / 4.0
					w.drop_poison(at + Vector3(cos(a), 0.0, sin(a)) * (2.3 if k < 4 else 0.0), true, 4.0)
				w.end_act(was)
		"great_bubble":
			var at: Vector3 = (g["at"] as Vector3) + Vector3.UP * 1.2
			field.flash(at, float(v["r"]) * 1.5, SKY)
			w.show_ring(g["at"], float(v["r"]) * 1.6, SKY)
			w.sfx_here("spark_burst", at, 1.0)
			w.sfx_here("tide_shell", at, -2.0)
			if p != null:
				_hit_round(p, g["at"], float(v["r"]) + 0.8, v["dmg"], 5.0)


# --- Deadeye and Crescendo

## One of its sparks, for the next enemy in front, the nearest first and then round again.
func _one_of_deadeye(p: Player, i: int, v: Dictionary) -> void:
	var ahead := -p.camera.global_basis.z
	var eye := p.camera.global_position
	var prey: Array = p.world.zombies_near(p.global_position, 30.0, 60).filter(func(z: Zombie) -> bool:
		return (z.centre() - eye).normalized().dot(ahead) > 0.45)
	prey.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.position.distance_squared_to(p.global_position) < b.position.distance_squared_to(p.global_position))
	var dir := ahead
	var rival := rival_ahead(p, 30.0)
	if rival and (prey.is_empty() or i % 2 == 0):
		dir = (rival.global_position + Vector3.UP - eye).normalized()
	elif not prey.is_empty():
		dir = ((prey[i % mini(prey.size(), int(v["n"]))] as Zombie).centre() - eye).normalized()
	var from := MagitechianKit.muzzle(p, ahead)
	MagitechianKit.volley(field, p, from, dir, {"count": 1, "share": float(v["times"]) * _k, "colour": GOLD, "attack": 0, "great": true})
	if not field.sparks.is_empty():
		field.sparks.back().pierce += 1 # (through whoever stands before the one it is for)
	field.flash(from + ahead * 0.35, 0.3, GOLD)
	p.sfx("spark_shot", -3.0, 0.8 + 0.06 * i)
	p.magitech_recoil(0.9)


## The first enemy lightning would strike: what is aimed at, or the nearest in front.
static func first_struck(p: Player) -> Zombie:
	var eye := p.camera.global_position
	var ahead := -p.camera.global_basis.z
	var best: Zombie = null
	var best_of := 0.0
	for z: Zombie in p.world.zombies_near(p.global_position, 22.0, 60):
		var to := z.centre() - eye
		var good := to.normalized().dot(ahead) - to.length() * 0.012
		if to.normalized().dot(ahead) > 0.55 and good > best_of:
			best = z
			best_of = good
	return best


func _leap(p: Player, g: Dictionary, v: Dictionary) -> bool:
	if p.rig == null or p.dead:
		return false
	var z: Zombie = g["on"] if is_instance_valid(g["on"]) else null
	if z == null or not z.is_alive():
		z = _next_from(p, g)
		if z == null:
			return false
	var at := z.centre()
	field.arc(g["at"], at, Color(0.8, 0.96, 1.0), 0.12 + 0.012 * g["i"])
	field.arc(g["at"], at, VIOLET, 0.09)
	if Net.active():
		Net.magi_arc(p.net_id(), g["at"], at)
	field.flash(at, 0.7 + 0.07 * g["i"], SKY)
	p.world.sfx_here("chain_lightning", at, -6.0 + 0.4 * g["i"])
	g["met"][z.get_instance_id()] = int(g["met"].get(z.get_instance_id(), 0)) + 1
	_smite(p, z, float(v["dmg"]) * (1.0 + float(v["per"]) * 0.01 * g["i"]), at - (g["at"] as Vector3), 1.0)
	g["at"] = at
	g["i"] += 1
	if g["i"] >= g["n"]:
		return false
	g["on"] = _next_from(p, g)
	return g["on"] != null


## Whoever it has struck least, and of those the nearest.
func _next_from(p: Player, g: Dictionary) -> Zombie:
	var best: Zombie = null
	var best_of := INF
	for z: Zombie in p.world.zombies_near((g["at"] as Vector3) - Vector3.UP, LEAP, 40):
		var times := int(g["met"].get(z.get_instance_id(), 0))
		var far := z.centre().distance_to(g["at"]) + times * 100.0 + (50.0 if z.centre().distance_to(g["at"]) < 0.05 else 0.0)
		if times < TIMES_EACH and far < best_of:
			best = z
			best_of = far
	return best


# --- Striking

func _smite(p: Player, z: Zombie, dmg: float, dir: Vector3, knock: float) -> void:
	struck += 1
	MagitechianKit.smite(p, z, dmg * _k, dir, knock)


func _hit_round(p: Player, at: Vector3, r: float, dmg: float, knock: float, also := Callable()) -> void:
	for z: Zombie in field.world.zombies_near(at, r + 0.4, 40):
		if also.is_valid():
			also.call(z)
		_smite(p, z, dmg, z.position - at, knock)
	if Net.pvp():
		for t: Target in field.world.rivals_near(at, r):
			_hit_rival(p, t, dmg)


func _hit_rival(p: Player, t: Target, dmg: float) -> void:
	var was := field.world.begin_act(p)
	field.world.hit_rival(t, minf(RIVAL_MOST, dmg * _k * RIVAL) * p.damage_multiplier(), p.global_position)
	field.world.end_act(was)


# --- Drawing

## The meshes and the material made while the map loads, not in the fight that first needs them.
func build_ahead(what: String) -> void:
	_meshes()
	if what == "meteor":
		MagitechForms.star_mesh()
	# Drawn once, too small and faint to see, so that its shader is ready.
	for mesh: Mesh in [_shaft, _ball]:
		var part := _make(mesh, SKY, {"show": 0.01})
		part.scale = Vector3.ONE * 0.05
		part.position = Vector3(0.0, 2.0, 0.0)
		_wait(1.5, part.queue_free)


static func _meshes() -> void:
	if _shader != null:
		return
	_shader = load("res://assets/shaders/great.gdshader")
	_shaft = CylinderMesh.new()
	_shaft.top_radius = 0.5
	_shaft.bottom_radius = 0.5
	_shaft.height = 1.0
	_shaft.radial_segments = 20
	_shaft.rings = 0
	_shaft.cap_top = false
	_shaft.cap_bottom = false
	_ball = SphereMesh.new()
	_ball.radius = 0.5
	_ball.height = 1.0
	_ball.radial_segments = 28
	_ball.rings = 14
	_hoop = TorusMesh.new()
	_hoop.inner_radius = 0.44
	_hoop.outer_radius = 0.5
	_hoop.rings = 28
	_hoop.ring_segments = 6


func _make(mesh: Mesh, col: Color, how := {}) -> MeshInstance3D:
	_meshes()
	var part := MeshInstance3D.new()
	part.mesh = mesh if mesh != null else _shaft
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := ShaderMaterial.new()
	look.shader = _shader
	look.set_shader_parameter("colour", col)
	for k: String in how:
		look.set_shader_parameter(k, how[k])
	part.material_override = look
	add_child(part)
	return part


## A shaft laid from one place to another.
func _lay(part: MeshInstance3D, a: Vector3, b: Vector3, wide: float) -> void:
	var way := b - a
	var up := way.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.98 else Vector3.RIGHT).normalized()
	part.transform = Transform3D(Basis(side * wide, way, side.cross(up) * wide), (a + b) * 0.5)


func _show(part: MeshInstance3D, much: float) -> void:
	(part.material_override as ShaderMaterial).set_shader_parameter("show", much)


func _fade(part: MeshInstance3D, secs: float, thins := false) -> void:
	var t := part.create_tween().set_parallel()
	t.tween_method(func(x: float) -> void: _show(part, x), 1.0, 0.0, secs).set_ease(Tween.EASE_IN)
	if thins:
		var b := part.basis
		t.tween_method(func(x: float) -> void: part.basis = Basis(b.x * x, b.y, b.z * x), 1.0, 0.15, secs)
	t.chain().tween_callback(part.queue_free)


func _wait(secs: float, what: Callable) -> void:
	if secs <= 0.0:
		what.call()
		return
	var t := create_tween()
	t.tween_interval(secs)
	t.tween_callback(what)

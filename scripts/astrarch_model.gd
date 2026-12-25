class_name AstrarchModel
## The Astrarch (AstraMind), the last ruler of Astravale, who became the thing that keeps its order: a
## sovereign of porcelain three times a man's height who no longer touches the ground, night for a robe, four
## arms, its face split down the middle by the light that ate it, the heavens in small turning for a crown
## and the broken star's own shards standing behind it. By acts (the health it has left, so every phone
## knows): whole; then its mask open and its shards loose; then hardly a body, the plates gone and the star
## itself showing.

const PORCELAIN := AstraModels.PORCELAIN
const SHADE := AstraModels.SHADE
const GOLD := AstraModels.GOLD
const ROBE := Color(0.1, 0.09, 0.28)
const ROBE_PALE := Color(0.24, 0.2, 0.5)
const STAR := Color(1.0, 0.7, 0.42)
const HEAT := AstraModels.HEAT


static func act_of(z: Zombie) -> int:
	var left := z.hp / maxf(z.max_hp, 1.0)
	return 0 if left > AstraMind.ACT_TWO else 1 if left > AstraMind.ACT_THREE else 2


static func build(root: Node3D) -> void:
	var body := AstraModels._pivot(root, Vector3(0, 2.9, 0), "Body")
	AstraModels._part(body, "a_body", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.45, 0), 0.26, 0.2, 9, ROBE)
		l.ovoid(Vector3(0, 0.95, 0), Vector3(0.4, 0.5, 0.3), ROBE_PALE, ROBE, 6, 10)
		l.prism(Vector3(0, 1.45, 0), Vector3(0, 1.85, 0), 0.12, 0.1, 7, ROBE)
		l.prism(Vector3(0, -0.02, 0), Vector3(0, 0.08, 0), 0.32, 0.3, 12, GOLD)
		for s: float in [-1.0, 1.0]:
			MagitechLook.vane(l, [Vector3(s * 0.1, 0.05, 0.28), Vector3(s * 0.34, 0.7, 0.36), Vector3(s * 0.52, 1.4, 0.1), Vector3(s * 0.95, 1.95, -0.25)], 0.07, GOLD)
			MagitechLook.vane(l, [Vector3(s * 0.12, 0.1, -0.24), Vector3(s * 0.4, 0.9, -0.42), Vector3(s * 0.7, 1.8, -0.6)], 0.06, GOLD)
		pass)
	var plates := AstraModels._pivot(body, Vector3.ZERO, "Plates")
	AstraModels._part(plates, "a_plates", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.26, 1.02, 0.1), Vector3(0.3, 0.46, 0.34), PORCELAIN, SHADE, 7, 10)
			l.ovoid(Vector3(s * 0.62, 1.38, 0.0), Vector3(0.34, 0.2, 0.32), PORCELAIN, SHADE, 5, 10)
			l.prism(Vector3(s * 0.62, 1.24, 0.0), Vector3(s * 0.62, 1.19, 0.0), 0.34, 0.31, 10, GOLD)
		l.ovoid(Vector3(0, 0.25, 0.08), Vector3(0.26, 0.22, 0.26), PORCELAIN, SHADE, 5, 9))
	AstraModels._part(body, "a_core", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, 0.95, 0.3), Vector3.UP, 0.95, 0.16, STAR)
		for k in 4:
			MagitechLook.gem(l, Vector3(0, 0.95, 0.24), Vector3(cos(k * PI * 0.5 + 0.78), sin(k * PI * 0.5 + 0.78), 0.2), 0.6, 0.07, STAR, 4)
		pass, "crystal", Vector3.ZERO, "Core")
	var head := AstraModels._pivot(body, Vector3(0, 1.88, 0.03), "Head")
	for s: float in [-1.0, 1.0]:
		var half := AstraModels._pivot(head, Vector3.ZERO, "MaskL" if s > 0.0 else "MaskR")
		AstraModels._part(half, "a_mask%d" % int(s), func(l: LowPoly) -> void:
			l.ovoid(Vector3(s * 0.1, 0.32, 0.02), Vector3(0.17, 0.4, 0.25), PORCELAIN, SHADE, 8, 9)
			l.box(Vector3(s * 0.12, 0.36, 0.25), Vector3(0.12, 0.018, 0.04), GOLD, Vector3(0, 0, s * -8))
			MagitechLook.vane(l, [Vector3(s * 0.05, 0.66, 0.16), Vector3(s * 0.2, 0.95, 0.05), Vector3(s * 0.34, 1.35, -0.2)], 0.05, GOLD)
			MagitechLook.vane(l, [Vector3(s * 0.15, 0.6, 0.05), Vector3(s * 0.38, 0.76, -0.05), Vector3(s * 0.6, 1.05, -0.25)], 0.045, GOLD))
	AstraModels._part(head, "a_light", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.32, 0.0), Vector3(0.13, 0.34, 0.2), Color(1.0, 0.97, 0.88), STAR, 6, 9), "crystal", Vector3.ZERO, "FaceLight")
	# The heavens in small, over its head.
	var crown := AstraModels._pivot(head, Vector3(0, 1.25, -0.05), "Crown")
	for k in 3:
		var hoop := AstraModels._pivot(crown, Vector3.ZERO, "Hoop%d" % k)
		hoop.rotation = Vector3(0.5 * k - 0.4, k * 1.0, 0.35 - 0.3 * k)
		AstraModels._part(hoop, "a_hoop%d" % k, func(l: LowPoly) -> void:
			MagitechLook.ring(l, Vector3.ZERO, Vector3.UP, 0.62 + k * 0.2, 0.024, GOLD, 30)
			l.ovoid(Vector3(0.62 + k * 0.2, 0, 0), Vector3.ONE * (0.1 + 0.025 * k), [Color(0.42, 0.72, 0.95), Color(0.92, 0.56, 0.38), Color(0.6, 0.45, 0.9)][k], ROBE, 5, 8))
	AstraModels._part(crown, "a_small_star", func(l: LowPoly) -> void:
		for k in 8:
			var way := Vector3(sin(k * 2.4), cos(k * 1.7), sin(k * 0.9 + 1.0)).normalized()
			MagitechLook.gem(l, way * 0.08, way, 0.36, 0.06, STAR, 4)
		pass, "crystal")
	# The robe: three rows of long petals, night with stars in it, porcelain at their hems.
	for ring in 3:
		var count := [9, 9, 7][ring] as int
		for k in count:
			var a := TAU * (k + ring * 0.5) / count
			var petal := AstraModels._pivot(body, Vector3(sin(a), 0, cos(a)) * (0.28 - ring * 0.06) + Vector3.UP * (0.02 - ring * 0.1), "Robe%d_%d" % [ring, k])
			petal.set_meta("yaw", a)
			petal.rotation = Vector3(-0.2, a, 0)
			AstraModels._part(petal, "a_petal%d" % ring, func(l: LowPoly) -> void:
				var long := [1.5, 2.1, 2.6][ring] as float
				var wide := [0.3, 0.32, 0.26][ring] as float
				var top := ROBE_PALE if ring == 0 else ROBE
				l.gable(Vector3(-wide * 0.4, 0, 0), Vector3(wide * 0.4, 0, 0), Vector3(-wide, -long * 0.55, 0.12), top)
				l.gable(Vector3(wide * 0.4, 0, 0), Vector3(wide, -long * 0.55, 0.12), Vector3(-wide, -long * 0.55, 0.12), top.darkened(0.08))
				l.gable(Vector3(-wide, -long * 0.55, 0.12), Vector3(wide, -long * 0.55, 0.12), Vector3(0, -long, 0.02), ROBE)
				l.prism(Vector3(-wide, -long * 0.55, 0.13), Vector3(0, -long, 0.03), 0.03, 0.012, 4, GOLD)
				l.prism(Vector3(wide, -long * 0.55, 0.13), Vector3(0, -long, 0.03), 0.03, 0.012, 4, GOLD)
				for q in 5:
					l.box(Vector3(sin(q * 2.1 + ring) * wide * 0.55, -long * (0.18 + q * 0.12), 0.1 + q * 0.01), Vector3.ONE * 0.035, STAR, Vector3(0, 0, 45))
				pass)
	AstraModels._part(body, "a_flame", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, -1.0, 0), Vector3.DOWN, 2.4, 0.2, STAR), "crystal", Vector3.ZERO, "Flame")
	# Four arms: two that command, two that hold.
	for n in 4:
		var s := 1.0 if n % 2 == 0 else -1.0
		var low := n >= 2
		var arm := AstraModels._pivot(body, Vector3(s * (0.62 if not low else 0.42), 1.3 if not low else 0.75, 0.0), "Arm%d" % n)
		AstraModels._part(arm, "a_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3(0.11, 0.11, 0.11), GOLD, GOLD.darkened(0.3), 5, 8)
			l.prism(Vector3(0, -0.06, 0), Vector3(0, -0.8, 0), 0.075, 0.055, 7, ROBE)
			l.ovoid(Vector3(0, -0.45, 0.01), Vector3(0.1, 0.3, 0.1), PORCELAIN, SHADE, 5, 8))
		var fore := AstraModels._pivot(arm, Vector3(0, -0.84, 0), "Fore")
		AstraModels._part(fore, "a_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3(0.08, 0.08, 0.08), GOLD, GOLD.darkened(0.3), 4, 7)
			l.prism(Vector3(0, -0.05, 0), Vector3(0, -0.72, 0), 0.06, 0.1, 8, PORCELAIN)
			l.prism(Vector3(0, -0.72, 0), Vector3(0, -0.77, 0), 0.12, 0.1, 8, GOLD)
			l.box(Vector3(0, -0.85, 0), Vector3(0.12, 0.16, 0.06), PORCELAIN)
			for q in 4:
				l.prism(Vector3((q - 1.5) * 0.035, -0.92, 0), Vector3((q - 1.5) * 0.06, -1.24 + absf(q - 1.5) * 0.05, 0.05), 0.016, 0.004, 4, GOLD)
			pass)
	# Behind it, the shards of the star, standing in a broken ring.
	var glory := AstraModels._pivot(body, Vector3(0, 1.35, -0.75), "Glory")
	for k in 9:
		var a := TAU * k / 9.0
		var ray := AstraModels._pivot(glory, Vector3.ZERO, "Ray%d" % k)
		ray.rotation.z = a
		AstraModels._part(ray, "a_ray%d" % (k % 3), func(l: LowPoly) -> void:
			MagitechLook.gem(l, Vector3(0, 1.75, 0), Vector3.UP, [1.5, 1.0, 1.2][k % 3], [0.2, 0.14, 0.17][k % 3], STAR.lerp(Color(0.8, 0.6, 1.0), 0.35 * (k % 3)), 5)
			l.box(Vector3(0, 1.1, 0), Vector3(0.1, 0.16, 0.05), GOLD), "crystal")


static func pose(z: Zombie, root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var act := act_of(z)
	var k := minf(1.0, delta * 5.0)
	var body := root.get_node("Body") as Node3D
	var gather := state == "m_howl"
	var rise := smoothstep(0.0, 1.0, act_t / 3.0) if state == "m_rise" else 1.0
	var float_y := 2.9 + sin(t * 1.1) * 0.14 + (0.9 if gather and warning else 0.0) + (0.7 if state == "m_sweep" else 0.0) - (0.9 if state == "m_stag" else 0.0) - (0.3 if act == 2 else 0.0)
	body.position.y = lerpf(body.position.y, lerpf(-3.4, float_y, rise), k if state != "m_rise" else 1.0)
	var lean := Vector3(clampf(speed / 9.0, 0.0, 0.5), 0, sin(t * 0.7) * 0.03)
	# Arms, as [turn, bend] for each of the four.
	var arms := [[Vector3(-0.5, 0.2, 0.7), Vector3(-1.0, 0, 0.0)], [Vector3(-0.5, -0.2, -0.7), Vector3(-1.0, 0, 0.0)],
		[Vector3(-0.75, -0.55, 0.25), Vector3(-1.25, 0, 0)], [Vector3(-0.75, 0.55, -0.25), Vector3(-1.25, 0, 0)]]
	match state:
		"m_cast": # calling the stars down
			arms[0] = [Vector3(-2.9, 0, 0.5), Vector3(-0.2, 0, 0)] if warning else [Vector3(-0.8, 0, 0.9), Vector3(-0.2, 0, 0)]
			arms[1] = [Vector3(-2.9, 0, -0.5), Vector3(-0.2, 0, 0)] if warning else [Vector3(-0.8, 0, -0.9), Vector3(-0.2, 0, 0)]
			lean.x += -0.2 if warning else 0.25
		"m_sweep": # the long beam, out of its open hands
			arms[0] = [Vector3(-1.5, -0.3, 0.1), Vector3(-0.1, 0, 0)]
			arms[1] = [Vector3(-1.5, 0.3, -0.1), Vector3(-0.1, 0, 0)]
			arms[2] = [Vector3(-1.3, -0.4, 0.2), Vector3(-0.2, 0, 0)]
			arms[3] = [Vector3(-1.3, 0.4, -0.2), Vector3(-0.2, 0, 0)]
		"m_howl": # the star gathered in, then let go
			var open := 0.0 if warning else 1.0
			for n in 4:
				var s := 1.0 if n % 2 == 0 else -1.0
				arms[n] = [Vector3(-1.2 + n * 0.1, -0.9 * s * (1.0 - open), s * lerpf(0.2, 1.6 - n * 0.2, open)), Vector3(lerpf(-1.6, -0.1, open), 0, 0)]
			lean.x += -0.45 * open + 0.3 * (1.0 - open)
		"m_pull": # turning which way is down
			var way := sin(t * 0.8) * 0.3
			for n in 4:
				var s := 1.0 if n % 2 == 0 else -1.0
				arms[n] = [Vector3(-0.3, 0, s * (1.5 - (n / 2) * 0.55) + way), Vector3(-0.35, 0, 0)]
			lean.z = 0.4 * signf(sin(t * 0.25))
		"m_throw":
			arms[0] = [Vector3(-2.7, 0, 0.3), Vector3(-0.9, 0, 0)] if warning else [Vector3(-0.7, -0.4, 0.0), Vector3(0, 0, 0)]
			arms[2] = [Vector3(-2.2, 0, 0.3), Vector3(-0.9, 0, 0)] if warning else [Vector3(-0.7, -0.4, 0.0), Vector3(0, 0, 0)]
			lean.x += -0.25 if warning else 0.4
		"m_charge":
			for n in 4:
				var s := 1.0 if n % 2 == 0 else -1.0
				arms[n] = [Vector3(0.9, 0, s * (0.5 + 0.3 * (n / 2))), Vector3(-0.2, 0, 0)]
			lean.x = 0.9
		"m_stag":
			for n in 4:
				var s := 1.0 if n % 2 == 0 else -1.0
				arms[n] = [Vector3(-0.1, 0, s * 0.15), Vector3(-0.3, 0, 0)]
			lean = Vector3(0.55, 0, sin(act_t * 21.0) * 0.05)
	AstraModels._ease(body, lean, k)
	for n in 4:
		var arm := body.get_node("Arm%d" % n) as Node3D
		AstraModels._ease(arm, (arms[n][0] as Vector3) + Vector3(sin(t * 0.9 + n * 1.4) * 0.07, 0, 0), minf(1.0, delta * 7.0))
		AstraModels._ease(arm.get_node("Fore") as Node3D, arms[n][1], minf(1.0, delta * 7.0))
	var head := body.get_node("Head") as Node3D
	AstraModels._ease(head, Vector3(-lean.x * 0.8, sin(t * 0.4) * 0.12, 0), k)
	# The mask opens with the acts, and wide as it lets the star go.
	var open := [0.03, 0.3, 0.62][act] as float + (0.35 if gather and not warning else 0.0)
	for s: float in [-1.0, 1.0]:
		var half := head.get_node("MaskL" if s > 0.0 else "MaskR") as Node3D
		half.position = half.position.lerp(Vector3(s * open * 0.32, 0, 0), k)
		half.rotation.y = lerpf(half.rotation.y, s * open * 0.8, k)
	(head.get_node("FaceLight") as Node3D).scale = Vector3.ONE * (0.8 + act * 0.25 + 0.06 * sin(t * 9.0))
	(body.get_node("Core") as Node3D).scale = Vector3.ONE * lerpf((body.get_node("Core") as Node3D).scale.x, 1.0 + act * 0.4 + (1.4 if gather and warning else 0.0) + 0.05 * sin(t * 7.0), k)
	(body.get_node("Plates") as Node3D).visible = act < 2
	var crown := head.get_node("Crown") as Node3D
	for q in 3:
		(crown.get_node("Hoop%d" % q) as Node3D).rotate_object_local(Vector3.UP, delta * (0.7 + 0.4 * q) * (1.0 + act * 1.6) * (1.0 if q % 2 == 0 else -1.0))
	for ring in 3:
		var count := [9, 9, 7][ring] as int
		for q in count:
			var petal := body.get_node("Robe%d_%d" % [ring, q]) as Node3D
			var swing := 0.16 + ring * 0.05 + sin(t * 1.3 + q * 0.8 + ring * 1.1) * 0.07 + (0.5 if gather and not warning else 0.0) + clampf(speed / 8.0, 0.0, 1.0) * 0.3
			petal.rotation = Vector3(lerpf(petal.rotation.x, -swing, k), float(petal.get_meta("yaw")), 0)
	var glory := body.get_node("Glory") as Node3D
	glory.rotation.z += delta * (0.08 + 0.3 * act + (1.6 if gather and warning else 0.0))
	for q in 9:
		var ray := glory.get_node("Ray%d" % q) as Node3D
		var out := 0.0 + act * (0.35 + 0.25 * sin(t * 1.7 + q * 1.9)) + (-0.8 if gather and warning else 1.1 if gather else 0.0)
		ray.position = ray.position.lerp(Vector3(-sin(ray.rotation.z), cos(ray.rotation.z), 0) * out, k)


static func begin_death(_z: Zombie, root: Node3D) -> void:
	root.set_meta("death", {})


## Its heavens slow and stop, its plates come off one after another and hang there, and what is left of the
## star goes home: up, out of its open face, to the rest of it.
static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	var body := root.get_node_or_null("Body") as Node3D
	if body == null:
		return
	body.position.y = lerpf(body.position.y, 3.4 + k * 0.25, minf(1.0, delta * 1.5))
	AstraModels._ease(body, Vector3(-0.35, 0, 0), minf(1.0, delta * 1.5))
	for n in 4:
		var s := 1.0 if n % 2 == 0 else -1.0
		AstraModels._ease(body.get_node("Arm%d" % n) as Node3D, Vector3(-0.4, 0, s * (1.3 - (n / 2) * 0.4)), minf(1.0, delta * 2.0))
	var crown := body.get_node("Head/Crown") as Node3D
	var turn := maxf(0.0, 1.0 - k / 2.0)
	for q in 3:
		(crown.get_node("Hoop%d" % q) as Node3D).rotate_object_local(Vector3.UP, delta * 2.0 * turn)
	var i := 0
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("fused"):
			continue
		var due := 1.2 + fmod(i * 0.61, 2.4)
		i += 1
		if mi.name in ["Core", "FaceLight", "Flame"]:
			mi.scale = Vector3.ONE * (1.0 + smoothstep(1.0, 4.2, k) * 2.6) * (1.0 - smoothstep(4.4, 5.2, k))
			continue
		if k > due:
			mi.position += Vector3(sin(i * 2.4), -0.35 + (k - due) * -0.6, cos(i * 1.7)) * delta * 0.7
			mi.rotate_object_local(Vector3(0.4, 1, 0.2).normalized(), delta * 0.6)
			mi.scale = mi.scale.lerp(Vector3.ONE * 0.01, smoothstep(due + 1.0, due + 2.6, k) * minf(1.0, delta * 6.0))
	if k > 4.2 and not (root.get_meta("death", {}) as Dictionary).has("gone"):
		root.set_meta("death", {"gone": true})
		z.world.fx_ring(z.position + Vector3.UP * 0.3, 18.0, STAR)
		z.world.fx_mist(z.position + Vector3.UP * 4.0, 5.0)
		AstraBeam.hear(z.world, "astrarch_end", z.position, 6.0)

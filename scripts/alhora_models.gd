class_name AlhoraModels
extends RefCounted
## Alhora's own creatures (docs/ALHORA.md), built from parts on pivots like GelmarModels' and facing +Z:
##   tile_scorpion  a scorpion of glazed tile and sand, that swims under the ground and stands up out of it.
##   hour_eater     what gnaws at the clock: a hound of brass as big as a horse, a mouth of teeth and cogs in a
##                  collar of hours, and hands where its eyes should be. It is in both times.
##   last_queen     the Queen of the last night. Two bodies in one, by the act she is in (AlhoraNight.act): herself,
##                  with her sword; and what the sand made of her, a colossus of dunes, walls and tile.

const KINDS := ["tile_scorpion", "hour_eater", "last_queen"]
const DEATH_TIMES := {"tile_scorpion": 1.8, "hour_eater": 3.0, "last_queen": 6.0}
const TILE := Color(0.07, 0.3, 0.46)
const TILE_DARK := Color(0.03, 0.15, 0.25)
const TILE_PALE := Color(0.2, 0.56, 0.64)
const WHITE := Color(0.82, 0.82, 0.78)
const GOLD := Color(0.86, 0.62, 0.24)
const BRASS := Color(0.55, 0.38, 0.16)
const BRASS_DARK := Color(0.28, 0.18, 0.08)
const SAND := Color(0.58, 0.44, 0.28)
const SAND_DARK := Color(0.36, 0.26, 0.17)
const LIME := Color(0.7, 0.64, 0.54)
const SKIN := Color(0.46, 0.29, 0.19)
const SKIN_DARK := Color(0.3, 0.18, 0.12)
const ROBE := Color(0.82, 0.79, 0.72)
const ROBE_DARK := Color(0.5, 0.46, 0.4)
const SHADOW := Color(0.03, 0.03, 0.04)
const EMBER := Color(1.0, 0.72, 0.32)
const AZURE := Color(0.4, 0.9, 1.0)


static func _part(parent: Node3D, key: String, build: Callable, look := "", at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MesenllaModels._part(parent, MesenllaModels._mesh("alh_" + key, build), at)
	match look:
		"glow": mi.material_override = MesenllaModels.glow_material()
		"crystal": mi.material_override = MagitechLook.crystal_material()
	return mi


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"tile_scorpion": _scorpion(root)
		"hour_eater": _eater(root)
		"last_queen":
			var queen := BigRig.pivot(root, Vector3.ZERO, "Queen")
			_queen(queen)
			var colossus := BigRig.pivot(root, Vector3.ZERO, "Colossus")
			_colossus(colossus)
			colossus.visible = false
	return root


# --- The Tile Scorpion -----------------------------------------------------------------------------------

const TAIL := 6

static func _scorpion(root: Node3D) -> void:
	var body := BigRig.pivot(root, Vector3(0, 0.62, 0), "Body")
	_part(body, "sc_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.35), Vector3(0.52, 0.27, 0.55), SAND, SAND_DARK, 5, 10)
		for k in 5: # plates of tile down its back, each with its star
			var z := 0.62 - k * 0.36
			var w := 0.98 - absf(k - 1.2) * 0.13
			l.turned_box(Vector3(0, 0.23 - k * 0.012, z), Vector3(w, 0.1, 0.38), TILE if k % 2 else TILE_PALE, Basis(Vector3.RIGHT, -0.12))
			for s: float in [-1.0, 1.0]:
				l.turned_box(Vector3(s * w * 0.56, 0.12 - k * 0.012, z), Vector3(0.22, 0.09, 0.36), TILE_DARK if k % 2 else TILE, Basis(Vector3.BACK, s * -0.75))
			for q in 2:
				l.turned_box(Vector3(0, 0.285 - k * 0.012, z), Vector3(0.18, 0.03, 0.18), WHITE if q else GOLD, Basis(Vector3.UP, q * PI * 0.25) * Basis(Vector3.RIGHT, -0.12))
		l.ovoid(Vector3(0, 0.0, -0.5), Vector3(0.42, 0.22, 0.5), SAND, SAND_DARK, 5, 9)
		l.box(Vector3(0, 0.06, 0.88), Vector3(0.5, 0.2, 0.2), TILE_DARK)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.13, -0.05, 0.9), Vector3(s * 0.08, -0.16, 1.1), 0.07, 0.02, 5, GOLD))
	_part(body, "sc_eyes", func(l: LowPoly) -> void:
		for k in 6:
			l.ovoid(Vector3(-0.2 + k * 0.08, 0.12 + 0.05 * (k % 2), 0.985), Vector3(0.03, 0.025, 0.02), EMBER, EMBER, 3, 5), "glow")
	for s: float in [1.0, -1.0]:
		var side := "L" if s > 0.0 else "R"
		var arm := BigRig.pivot(body, Vector3(s * 0.42, 0.0, 0.72), "Arm" + side)
		_part(arm, "sc_arm" + side, func(l: LowPoly) -> void:
			l.prism(Vector3.ZERO, Vector3(s * 0.42, 0.1, 0.3), 0.1, 0.09, 6, SAND)
			l.ovoid(Vector3(s * 0.42, 0.1, 0.3), Vector3(0.13, 0.13, 0.13), TILE, TILE_DARK, 4, 7))
		var claw := BigRig.pivot(arm, Vector3(s * 0.42, 0.1, 0.3), "Claw")
		_part(claw, "sc_claw", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0.36), Vector3(0.23, 0.17, 0.4), TILE_PALE, TILE_DARK, 5, 9)
			for k in 3:
				l.turned_box(Vector3(0, 0.16, 0.18 + k * 0.17), Vector3(0.24, 0.05, 0.13), GOLD if k == 1 else TILE, Basis.IDENTITY)
			l.prism(Vector3(-0.1, 0, 0.62), Vector3(-0.13, 0.0, 1.1), 0.11, 0.0, 5, TILE))
		var thumb := BigRig.pivot(claw, Vector3(0.12, 0, 0.58), "Thumb")
		_part(thumb, "sc_thumb", func(l: LowPoly) -> void: l.prism(Vector3.ZERO, Vector3(-0.02, 0.0, 0.5), 0.09, 0.0, 5, TILE_PALE))
		for k in 4:
			var leg := BigRig.pivot(body, Vector3(s * 0.4, -0.05, 0.45 - k * 0.3), "Leg%s%d" % [side, k])
			var knee := BigRig.pivot(leg, Vector3(s * 0.52, 0.36, 0), "Knee")
			_part(leg, "sc_leg" + side, func(l: LowPoly) -> void:
				l.prism(Vector3.ZERO, Vector3(s * 0.52, 0.36, 0), 0.085, 0.06, 5, SAND)
				l.turned_box(Vector3(s * 0.3, 0.26, 0), Vector3(0.36, 0.06, 0.12), TILE, Basis(Vector3.BACK, s * 0.6)))
			_part(knee, "sc_shin" + side, func(l: LowPoly) -> void:
				l.ovoid(Vector3.ZERO, Vector3(0.09, 0.09, 0.09), TILE_PALE, TILE, 3, 6)
				l.prism(Vector3.ZERO, Vector3(s * 0.34, -0.92, 0), 0.065, 0.0, 5, TILE_DARK))
	var joint := BigRig.pivot(body, Vector3(0, 0.08, -0.92), "Tail")
	for k in TAIL:
		var thick := 0.24 - k * 0.022
		_part(joint, "sc_tail%d" % k, func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, -0.17), Vector3(thick, thick * 0.9, 0.25), SAND, SAND_DARK, 4, 8)
			l.turned_box(Vector3(0, thick * 0.75, -0.17), Vector3(thick * 1.5, 0.07, 0.3), TILE if k % 2 else TILE_PALE, Basis.IDENTITY)
			if k == TAIL - 1: # the sting
				l.ovoid(Vector3(0, 0, -0.42), Vector3(0.2, 0.2, 0.24), GOLD, BRASS, 5, 8)
				l.prism(Vector3(0, -0.02, -0.58), Vector3(0, -0.34, -0.86), 0.1, 0.0, 6, WHITE))
		joint = BigRig.pivot(joint, Vector3(0, 0, -0.33), "Tail")
	# The sand it shoulders aside.
	_part(root, "sc_ripple", func(l: LowPoly) -> void:
		for k in 9:
			var a := TAU * k / 9.0
			l.ovoid(Vector3(sin(a) * 0.75, 0.0, cos(a) * 1.0), Vector3(0.42, 0.26 + 0.08 * (k % 3), 0.42), SAND, SAND_DARK, 4, 8)).name = "Ripple"


static func _pose_scorpion(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var body := root.get_node("Body") as Node3D
	var ripple := root.get_node("Ripple") as Node3D
	var under := state == "m_sink"
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * speed / 1.5, 1.0)
	root.set_meta("step", step)
	var pace := clampf(speed / 3.0, 0.0, 1.0)
	var k := minf(1.0, delta * 9.0)
	var down := -1.7 if under else 0.62 + sin(step * TAU * 2.0) * 0.03 * pace
	body.position.y = lerpf(body.position.y, down, minf(1.0, delta * (4.5 if under else 7.0)))
	body.visible = body.position.y > -1.55
	ripple.visible = body.position.y < 0.25
	ripple.scale = Vector3.ONE * (0.8 + 0.12 * sin(t * 11.0))
	ripple.rotation.y = t * 1.6
	var raise := 0.0
	var strike := 0.0
	var open := 0.35 + 0.12 * sin(t * 2.3)
	match state:
		"m_rise": raise = -0.5 * (1.0 - smoothstep(0.3, 0.9, act_t))
		"m_slam": # the sting: drawn up and over, and driven down
			strike = -0.18 if warning else 0.5 - 0.4 * smoothstep(0.25, 0.7, act_t)
			raise = 0.12 if warning else -0.1
			k = minf(1.0, delta * (9.0 if warning else 26.0))
		"m_swipe": # a claw
			open = 0.75 if warning else 0.0
			k = minf(1.0, delta * (10.0 if warning else 24.0))
	AstraModels._ease(body, Vector3(raise, 0, sin(step * TAU) * 0.03 * pace), k)
	var joint := body.get_node("Tail") as Node3D
	for n in TAIL:
		var bend := 0.33 + strike * (0.28 + n * 0.05) + sin(t * 1.4 + n * 0.6) * 0.03 # (over its back)
		AstraModels._ease(joint, Vector3(bend if n > 0 else 0.75 + strike * 0.6, sin(t * 0.9 + n * 0.5) * 0.05, 0), k)
		joint = joint.get_node_or_null("Tail") as Node3D
	for side: String in ["L", "R"]:
		var s := 1.0 if side == "L" else -1.0
		var arm := body.get_node("Arm" + side) as Node3D
		var reach := 0.0
		if state == "m_swipe" and side == "R":
			reach = 0.75 if warning else -0.7
		AstraModels._ease(arm, Vector3(-0.15, s * 0.12 + reach * -1.0, 0), k)
		AstraModels._ease(arm.get_node("Claw") as Node3D, Vector3(0.1, s * -0.5, 0), k)
		AstraModels._ease(arm.get_node("Claw/Thumb") as Node3D, Vector3(0, open, 0), k)
		for n in 4:
			var phase := step + n * 0.25 + (0.5 if s > 0.0 else 0.0)
			var leg := body.get_node("Leg%s%d" % [side, n]) as Node3D
			leg.rotation = Vector3(0, s * (0.5 - n * 0.34) * -1.0 + sin(phase * TAU) * 0.32 * pace * s, maxf(0.0, cos(phase * TAU)) * 0.26 * pace * s)


# --- The Hour-Eater ---------------------------------------------------------------------------------------

static func _cog(l: LowPoly, at: Vector3, r: float, teeth: int, thick: float, col: Color, turn := Basis.IDENTITY) -> void:
	l.prism(at - turn.z * thick * 0.5, at + turn.z * thick * 0.5, r, r, teeth * 2, col)
	for k in teeth:
		var a := TAU * k / teeth
		l.turned_box(at + turn * Vector3(sin(a) * (r + 0.05), cos(a) * (r + 0.05), 0), Vector3(r * 2.6 / teeth, 0.16, thick), col, turn * Basis(Vector3.BACK, -a))


static func _eater(root: Node3D) -> void:
	var body := BigRig.pivot(root, Vector3(0, 1.55, 0), "Body")
	_part(body, "he_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.08, 0.62), Vector3(0.66, 0.74, 0.8), BRASS, BRASS_DARK, 7, 12)
		l.ovoid(Vector3(0, -0.02, -0.45), Vector3(0.5, 0.52, 0.8), BRASS, BRASS_DARK, 6, 11)
		l.ovoid(Vector3(0, 0.0, -1.1), Vector3(0.52, 0.56, 0.5), BRASS, BRASS_DARK, 6, 11)
		for k in 7: # ribs of gold round it, and the works showing between
			var z := 0.3 - k * 0.22
			var r := 0.6 - 0.05 * k + 0.02 * k * k * 0.3
			for q in 12:
				var a := TAU * q / 12.0
				if cos(a) < -0.6: continue
				l.turned_box(Vector3(sin(a) * r, 0.0 + cos(a) * r, z), Vector3(0.36, 0.07, 0.08), GOLD, Basis(Vector3.BACK, -a))
		for k in 9: # a crest of clock hands along its spine
			var z := 0.95 - k * 0.27
			l.prism(Vector3(0, 0.62 - absf(k - 1.0) * 0.03, z), Vector3(0, 1.22 - absf(k - 2.0) * 0.07, z - 0.3), 0.07, 0.0, 4, SHADOW if k % 2 else GOLD)
		for s: float in [-1.0, 1.0]:
			_cog(l, Vector3(s * 0.62, 0.1, 0.62), 0.36, 10, 0.12, GOLD, Basis(Vector3.UP, PI * 0.5))
			_cog(l, Vector3(s * 0.5, 0.02, -1.05), 0.3, 9, 0.12, GOLD, Basis(Vector3.UP, PI * 0.5)))
	_part(body, "he_heart", func(l: LowPoly) -> void:
		for k in 6:
			for s: float in [-1.0, 1.0]:
				l.ovoid(Vector3(s * (0.58 - k * 0.022), -0.06, 0.2 - k * 0.22), Vector3(0.05, 0.13, 0.05), EMBER, EMBER, 3, 5), "glow")
	var neck := BigRig.pivot(body, Vector3(0, 0.32, 1.25), "Neck")
	_part(neck, "he_neck", func(l: LowPoly) -> void:
		for k in 4:
			l.prism(Vector3(0, k * 0.02, k * 0.2 - 0.1), Vector3(0, k * 0.02, k * 0.2 + 0.06), 0.42 - k * 0.02, 0.4 - k * 0.02, 10, BRASS if k % 2 else BRASS_DARK))
	var head := BigRig.pivot(neck, Vector3(0, 0.08, 0.72), "Head")
	_part(head, "he_head", func(l: LowPoly) -> void:
		# The collar of hours: twelve marks round the mouth.
		_cog(l, Vector3.ZERO, 0.66, 16, 0.22, GOLD)
		l.prism(Vector3(0, 0, 0.1), Vector3(0, 0, 0.17), 0.58, 0.56, 24, WHITE)
		for k in 12:
			var a := TAU * k / 12.0
			l.turned_box(Vector3(sin(a) * 0.5, cos(a) * 0.5, 0.18), Vector3(0.05, 0.13 if k % 3 else 0.2, 0.03), SHADOW, Basis(Vector3.BACK, -a))
		l.prism(Vector3(0, 0, 0.12), Vector3(0, 0, 0.2), 0.38, 0.38, 20, SHADOW)
		for s: float in [-1.0, 1.0]: # ears like the hands of a clock
			l.turned_box(Vector3(s * 0.42, 0.82, -0.12), Vector3(0.12, 0.62, 0.06), SHADOW, Basis(Vector3.BACK, s * -0.4))
			l.prism(Vector3(s * 0.54, 1.08, -0.12), Vector3(s * 0.68, 1.42, -0.12), 0.11, 0.0, 4, SHADOW))
	for n in 2:
		var jaw := BigRig.pivot(head, Vector3(0, 0, 0.14), "Teeth%d" % n)
		_part(jaw, "he_teeth%d" % n, func(l: LowPoly) -> void:
			for k in 8:
				var a := TAU * (k + n * 0.5) / 8.0
				var r := 0.36 - n * 0.1
				var from := Vector3(sin(a) * r, cos(a) * r, 0.02 + n * 0.03)
				l.prism(from, from * Vector3(0.35, 0.35, 1.0) + Vector3(0, 0, 0.26), 0.07, 0.0, 4, WHITE if n else GOLD))
	_part(head, "he_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.34, 0.62, 0.1), Vector3(0.1, 0.075, 0.05), EMBER, EMBER, 4, 7)
		l.ovoid(Vector3(0, 0, 0.12), Vector3(0.16, 0.16, 0.04), EMBER, Color(1.0, 0.4, 0.1), 4, 9), "glow")
	for n in 4:
		var front := n < 2
		var s := 1.0 if n % 2 == 0 else -1.0
		var leg := BigRig.pivot(root, Vector3(s * 0.46, 1.5, 0.72 if front else -1.05), "Leg%d" % n)
		var knee := BigRig.pivot(leg, Vector3(0, -0.72, 0), "Knee")
		_part(leg, "he_thigh", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.2, 0), Vector3(0.24, 0.5, 0.32), BRASS, BRASS_DARK, 5, 8)
			_cog(l, Vector3(0, -0.72, 0), 0.17, 8, 0.24, GOLD, Basis(Vector3.UP, PI * 0.5)))
		_part(knee, "he_shin", func(l: LowPoly) -> void:
			l.prism(Vector3.ZERO, Vector3(0, -0.66, 0), 0.14, 0.09, 7, BRASS_DARK)
			l.prism(Vector3(0, -0.12, -0.12), Vector3(0, -0.6, -0.05), 0.035, 0.03, 5, GOLD)
			l.ovoid(Vector3(0, -0.72, 0.08), Vector3(0.17, 0.09, 0.24), BRASS, BRASS_DARK, 4, 8)
			for k in 3:
				l.prism(Vector3((k - 1) * 0.1, -0.72, 0.26), Vector3((k - 1) * 0.12, -0.78, 0.44), 0.045, 0.0, 4, WHITE))
	var tail := BigRig.pivot(body, Vector3(0, 0.22, -1.5), "Tail")
	for k in 5: # a pendulum for a tail
		_part(tail, "he_tail", func(l: LowPoly) -> void: l.prism(Vector3.ZERO, Vector3(0, 0, -0.3), 0.055, 0.045, 5, GOLD))
		if k == 4:
			_part(tail, "he_bob", func(l: LowPoly) -> void:
				l.prism(Vector3(-0.05, 0, -0.42), Vector3(0.05, 0, -0.42), 0.22, 0.22, 14, GOLD)
				l.prism(Vector3(-0.06, 0, -0.42), Vector3(0.06, 0, -0.42), 0.13, 0.13, 10, TILE))
		tail = BigRig.pivot(tail, Vector3(0, 0, -0.29), "Tail")


static func _pose_eater(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * speed / 3.4, 1.0)
	root.set_meta("step", step)
	var pace := clampf(speed / 3.0, 0.0, 1.0)
	var run := clampf((speed - 5.0) / 6.0, 0.0, 1.0)
	var k := minf(1.0, delta * 9.0)
	var body := root.get_node("Body") as Node3D
	var neck := body.get_node("Neck") as Node3D
	var head := neck.get_node("Head") as Node3D
	var high := 1.55 + sin(step * TAU * 2.0) * 0.05 * pace
	var pitch := sin(step * TAU) * 0.12 * run
	var nod := 0.1 + sin(t * 1.3) * 0.04
	var gape := 0.25 + 0.1 * sin(t * 2.0)
	var spin := 0.6
	match state:
		"m_charge": # crouched, its teeth turning, and gone
			if warning:
				high = 1.22
				pitch = 0.16
				nod = -0.12
				spin = 9.0
			else:
				nod = 0.02
				gape = 1.0
				spin = 12.0
		"m_swipe": # a bite
			nod = -0.5 if warning else 0.45
			gape = 1.0 if warning else 0.0
			spin = 7.0
			k = minf(1.0, delta * (9.0 if warning else 26.0))
		"m_throw", "m_call": # it coughs up hours
			nod = -0.65 if warning else 0.3
			gape = 1.0
			spin = 14.0
			k = minf(1.0, delta * (8.0 if warning else 20.0))
	body.position = body.position.lerp(Vector3(0, high, 0), k)
	AstraModels._ease(body, Vector3(pitch, 0, sin(step * TAU) * 0.03 * pace), k)
	AstraModels._ease(neck, Vector3(nod * 0.5, sin(t * 0.7) * 0.12, 0), k)
	AstraModels._ease(head, Vector3(nod * 0.6, sin(t * 0.5) * 0.08, 0), k)
	for n in 2:
		var teeth := head.get_node("Teeth%d" % n) as Node3D
		teeth.rotation.z += delta * spin * (1.0 if n else -1.0)
		var wide := lerpf(0.72, 1.12, gape)
		teeth.scale = teeth.scale.lerp(Vector3(wide, wide, 1.0), k)
	for n in 4:
		var front := n < 2
		var phase: float = step + [0.0, 0.5, 0.5, 0.0][n] * (1.0 - run) + ([0.0, 0.1, 0.5, 0.6][n]) * run
		var leg := root.get_node("Leg%d" % n) as Node3D
		leg.position.y = 1.5 + (body.position.y - 1.55) - pitch * (0.7 if front else -0.9)
		var foot := AstraModels.stride(phase, lerpf(1.1, 1.9, run) * pace, 0.26 + 0.2 * run)
		var d := Vector2(foot.x, foot.y - leg.position.y + 0.09)
		var far := clampf(d.length(), 0.3, 1.45)
		var lean := atan2(d.x, -d.y)
		var hip := acos(clampf((0.72 * 0.72 + far * far - 0.75 * 0.75) / (2.0 * 0.72 * far), -1.0, 1.0))
		var bend := acos(clampf((0.72 * 0.72 + 0.75 * 0.75 - far * far) / (2.0 * 0.72 * 0.75), -1.0, 1.0))
		var way := -1.0 if front else 1.0
		AstraModels._ease(leg, Vector3(-(lean + hip * -way), 0, 0), minf(1.0, delta * 18.0))
		AstraModels._ease(leg.get_node("Knee") as Node3D, Vector3((PI - bend) * -way, 0, 0), minf(1.0, delta * 18.0))
	var tail := body.get_node("Tail") as Node3D
	for n in 5:
		AstraModels._ease(tail, Vector3((-0.5 if n == 0 else 0.22), sin(t * 2.6 - n * 0.45) * 0.24, 0), minf(1.0, delta * 8.0))
		tail = tail.get_node_or_null("Tail") as Node3D


# --- The Last Queen ----------------------------------------------------------------------------------------

const QUEEN := {"hip": 1.42, "thigh": 0.7, "shank": 0.68, "stance": 0.17, "chest": 0.38, "head": 0.72, "head_on": 0.03, "shoulder": Vector2(0.42, 0.55), "upper": 0.56, "fore": 0.54, "weight": 1.3, "sole": 0.04}
const COLOSSUS := {"hip": 2.9, "thigh": 1.42, "shank": 1.4, "stance": 0.62, "chest": 0.95, "head": 1.85, "head_on": 0.2, "shoulder": Vector2(1.5, 1.35), "upper": 1.5, "fore": 1.4, "weight": 7.0, "sole": 0.05}

static func _queen(root: Node3D) -> void:
	BigRig.build(root, QUEEN)
	_part(BigRig.at(root, "hips"), "qu_hips", func(l: LowPoly) -> void:
		# A long robe in panels, open before the knee, hemmed in tile and gold.
		for k in 14:
			var a := TAU * k / 14.0
			if k in [0, 1, 13]:
				continue
			for n in 3:
				var r0 := 0.26 + n * 0.12
				var y := -0.02 - n * 0.42
				l.turned_box(Vector3(sin(a) * (r0 + 0.06), y - 0.2, cos(a) * (r0 * 0.9 + 0.06)), Vector3(0.17 + n * 0.06, 0.46, 0.03), ROBE.darkened(0.06 * (k % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.27))
			l.turned_box(Vector3(sin(a) * 0.63, -1.25, cos(a) * 0.58), Vector3(0.3, 0.1, 0.04), TILE if k % 2 else TILE_PALE, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.27))
			l.turned_box(Vector3(sin(a) * 0.65, -1.33, cos(a) * 0.6), Vector3(0.31, 0.04, 0.04), GOLD, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.27))
		CultGear._band(l, 0.16, -0.06, Vector2(0.27, 0.22), Vector2(0.31, 0.27), GOLD, BRASS)
		for k in 7: # a girdle of tile stars
			var a := (k - 3) * 0.42
			l.turned_box(Vector3(sin(a) * 0.32, 0.03, cos(a) * 0.27), Vector3(0.12, 0.12, 0.03), TILE, Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.25))
		for k in 4:
			l.turned_box(Vector3(-0.02 + 0.05 * (k % 2), -0.18 - k * 0.24, 0.32 + k * 0.05), Vector3(0.16, 0.27, 0.025), TILE if k % 2 else GOLD, Basis(Vector3.RIGHT, -0.18)))
	_part(BigRig.at(root, "chest"), "qu_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0), Vector3(0.25, 0.32, 0.2), ROBE, ROBE_DARK, 5, 10)
		l.ovoid(Vector3(0, 0.38, 0.02), Vector3(0.36, 0.3, 0.25), TILE, TILE_DARK, 6, 12)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.15, 0.4, 0.235), Vector3(0.27, 0.2, 0.05), GOLD, Basis(Vector3.UP, s * 0.34) * Basis(Vector3.RIGHT, 0.12)) # a breastplate in leaves
			l.turned_box(Vector3(s * 0.12, 0.26, 0.225), Vector3(0.22, 0.14, 0.05), TILE_PALE, Basis(Vector3.UP, s * 0.34) * Basis(Vector3.RIGHT, 0.2))
			for q in 3: # shoulders like the leaves of a dome
				l.ovoid(Vector3(s * (0.4 + q * 0.07), 0.6 - q * 0.06, 0), Vector3(0.2 - q * 0.025, 0.09, 0.22 - q * 0.02), GOLD if q % 2 else TILE, BRASS, 4, 9)
			l.prism(Vector3(s * 0.44, 0.64, -0.04), Vector3(s * 0.62, 0.98, -0.12), 0.05, 0.0, 5, GOLD)
		l.turned_box(Vector3(0, 0.22, 0.24), Vector3(0.15, 0.15, 0.04), WHITE, Basis(Vector3.BACK, PI * 0.25))
		CultGear._band(l, 0.66, 0.56, Vector2(0.15, 0.13), Vector2(0.26, 0.21), GOLD, BRASS)
		# A mantle to the ground, white, lined with night.
		for k in 7:
			var a := PI + (k - 3) * 0.3
			for n in 4:
				l.turned_box(Vector3(sin(a) * (0.34 + n * 0.1), 0.34 - n * 0.52, cos(a) * (0.26 + n * 0.13)), Vector3(0.2 + n * 0.05, 0.56, 0.03), ROBE.darkened(0.05 * (k % 2)) if n < 3 else TILE, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.22)))
	_part(BigRig.at(root, "head"), "qu_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.08, 0.01), 0.1, 0.085, 8, SKIN)
		l.ovoid(Vector3(0, 0.24, 0.02), Vector3(0.17, 0.22, 0.19), SKIN, SKIN_DARK, 7, 12)
		# Half of her face is tile: she wore it so that nobody could tell which half was afraid.
		l.ovoid(Vector3(0.045, 0.25, 0.045), Vector3(0.14, 0.2, 0.18), TILE, TILE_DARK, 7, 12)
		l.prism(Vector3(-0.015, 0.42, 0.2), Vector3(-0.02, 0.08, 0.215), 0.014, 0.014, 4, GOLD)
		l.prism(Vector3(0, 0.27, 0.2), Vector3(0, 0.2, 0.25), 0.02, 0.035, 5, SKIN)
		l.box(Vector3(-0.07, 0.13, 0.196), Vector3(0.09, 0.022, 0.03), Color(0.4, 0.1, 0.09))
		for k in 11: # black hair, long, bound in gold
			var a := PI + (k - 5) * 0.32
			var from := Vector3(sin(a) * 0.16, 0.34, 0.0 + cos(a) * 0.17)
			l.prism(from, from + Vector3(sin(a) * 0.1, -0.66 - 0.1 * (k % 3), cos(a) * 0.12), 0.055, 0.02, 5, SHADOW)
			l.prism(from + Vector3(sin(a) * 0.05, -0.32, cos(a) * 0.06), from + Vector3(sin(a) * 0.055, -0.36, cos(a) * 0.065), 0.052, 0.052, 5, GOLD)
		l.ovoid(Vector3(0, 0.36, -0.03), Vector3(0.185, 0.14, 0.195), SHADOW, SHADOW, 4, 10)
		# The crown: her city's skyline.
		CultGear._band(l, 0.47, 0.38, Vector2(0.185, 0.2), Vector2(0.18, 0.195), GOLD, BRASS)
		for k in 9:
			var a := (k - 4) * 0.36
			var tall := 0.34 - absf(k - 4) * 0.045 + (0.1 if k == 4 else 0.0)
			var foot := Vector3(sin(a) * 0.185, 0.46, cos(a) * 0.2)
			l.turned_box(foot + Vector3(0, tall * 0.4, 0), Vector3(0.075, tall * 0.8, 0.04), GOLD if k % 2 == 0 else TILE_PALE, Basis(Vector3.UP, a))
			l.prism(foot + Vector3(0, tall * 0.8, 0), foot + Vector3(0, tall * 1.25, 0), 0.05, 0.0, 6, GOLD))
	_part(BigRig.at(root, "head"), "qu_eyes", func(l: LowPoly) -> void:
		l.ovoid(Vector3(-0.07, 0.28, 0.2), Vector3(0.03, 0.017, 0.012), EMBER, EMBER, 3, 6)
		l.ovoid(Vector3(0.08, 0.28, 0.215), Vector3(0.034, 0.02, 0.012), AZURE, AZURE, 3, 6)
		l.ovoid(Vector3(0, 0.55, 0.235), Vector3(0.035, 0.05, 0.02), AZURE, AZURE, 4, 7), "glow")
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), "qu_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.24, 0), Vector3(0.09, 0.32, 0.09), SKIN, SKIN_DARK, 5, 8)
			l.prism(Vector3(0, -0.3, 0), Vector3(0, -0.38, 0), 0.1, 0.1, 9, GOLD))
		_part(BigRig.at(root, "fore_" + side), "qu_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.2, 0), Vector3(0.075, 0.3, 0.075), SKIN, SKIN_DARK, 5, 8)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, -0.46, 0), 0.1, 0.08, 8, GOLD)
			for k in 3:
				l.prism(Vector3(0, -0.24 - k * 0.08, 0), Vector3(0, -0.27 - k * 0.08, 0), 0.105, 0.1, 8, TILE)
			l.turned_box(Vector3(0, -0.36, -0.12), Vector3(0.24, 0.62, 0.02), ROBE, Basis(Vector3.RIGHT, 0.35)))
		_part(BigRig.at(root, "hand_" + side), "qu_hand", func(l: LowPoly) -> void:
			l.box(Vector3(0, -0.07, 0.01), Vector3(0.09, 0.13, 0.1), SKIN))
		_part(BigRig.at(root, "thigh_" + side), "qu_thigh", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.32, 0), Vector3(0.13, 0.42, 0.14), SKIN, SKIN_DARK, 5, 8))
		_part(BigRig.at(root, "shank_" + side), "qu_shank", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.05, 0), Vector3(0, -0.6, 0), 0.11, 0.075, 8, GOLD)
			l.ovoid(Vector3(0, 0.02, 0.07), Vector3(0.1, 0.12, 0.06), TILE, TILE_DARK, 4, 8))
		_part(BigRig.at(root, "foot_" + side), "qu_foot", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.01, 0.08), Vector3(0.08, 0.06, 0.18), GOLD, BRASS, 4, 7))
	var sword := _part(BigRig.at(root, "hand_r"), "qu_sword", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.08, -0.16), Vector3(0, -0.08, 0.16), 0.03, 0.03, 6, TILE)
		l.box(Vector3(0, -0.08, 0.18), Vector3(0.06, 0.26, 0.05), GOLD)
		var last := Vector3(0, -0.08, 0.2)
		for q in 10:
			var t := (q + 1) / 10.0
			var p := Vector3(0, -0.08 + t * t * 0.42, 0.2 + t * 1.55)
			l.turned_box((last + p) * 0.5, Vector3(0.022, 0.13 + 0.07 * sin(t * PI) - 0.09 * smoothstep(0.8, 1.0, t), last.distance_to(p) + 0.03), Color(0.92, 0.94, 0.97) if q % 3 else GOLD, Basis(Vector3.RIGHT, -atan2(p.y - last.y, p.z - last.z)))
			last = p)
	sword.name = "Sword"
	_part(BigRig.at(root, "hand_r"), "qu_edge", func(l: LowPoly) -> void:
		var last := Vector3(0, -0.2, 0.3)
		for q in 9:
			var t := (q + 1) / 9.0
			var p := Vector3(0, -0.2 + t * t * 0.42, 0.3 + t * 1.5)
			l.prism(last, p, 0.012, 0.012, 3, AZURE)
			last = p, "glow")


static func _colossus(root: Node3D) -> void:
	BigRig.build(root, COLOSSUS)
	var wall := func(l: LowPoly, at: Vector3, size: Vector3, turn: Basis, k: int) -> void:
		l.turned_box(at, size, LIME.darkened(0.08 * (k % 3)), turn)
		l.turned_box(at + turn * Vector3(0, size.y * 0.3, 0), Vector3(size.x * 1.03, size.y * 0.16, size.z * 1.03), TILE, turn)
	_part(BigRig.at(root, "hips"), "co_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.1, 0), Vector3(0.95, 0.62, 0.72), SAND, SAND_DARK, 6, 11)
		for k in 9: # skirts of broken wall
			var a := TAU * k / 9.0
			wall.call(l, Vector3(sin(a) * 0.95, -0.25 - 0.1 * (k % 2), cos(a) * 0.76), Vector3(0.62, 0.95, 0.26), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.2), k))
	_part(BigRig.at(root, "chest"), "co_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.0, 0.05), Vector3(0.95, 0.85, 0.8), SAND, SAND_DARK, 6, 11)
		l.ovoid(Vector3(0, 0.95, 0.0), Vector3(1.45, 0.95, 0.95), SAND, SAND_DARK, 7, 13)
		MapAlhora.arch(l, Vector3(0, -0.25, 0.88), 1.25, 0.55, 0.36, LIME, Color(0.5, 0.25, 0.15), 0.26) # a doorway in its breast, with her light in it
		for s: float in [-1.0, 1.0]:
			wall.call(l, Vector3(s * 1.0, 0.95, 0.78), Vector3(0.75, 1.05, 0.3), Basis(Vector3.UP, s * 0.4) * Basis(Vector3.BACK, s * 0.12), 1)
			wall.call(l, Vector3(s * 0.72, -0.12, 0.72), Vector3(0.5, 0.6, 0.24), Basis(Vector3.UP, s * 0.5), 2)
			# On its shoulders, a tower each: one whole, one broken.
			l.prism(Vector3(s * 1.35, 1.45, -0.1), Vector3(s * 1.5, 2.35 if s > 0 else 1.95, -0.15), 0.42, 0.36, 8, LIME)
			l.prism(Vector3(s * 1.36, 1.6, -0.1), Vector3(s * 1.39, 1.76, -0.11), 0.46, 0.45, 8, TILE)
			if s > 0:
				l.ovoid(Vector3(1.52, 2.35, -0.15), Vector3(0.4, 0.42, 0.4), TILE_PALE, TILE, 5, 10)
				l.prism(Vector3(1.53, 2.72, -0.15), Vector3(1.55, 3.1, -0.15), 0.05, 0.0, 5, GOLD)
			else:
				for k in 3:
					l.prism(Vector3(-1.5 + sin(k * 2.1) * 0.22, 1.9, -0.15 + cos(k * 2.1) * 0.22), Vector3(-1.52 + sin(k * 2.1) * 0.25, 2.2 + 0.12 * k, -0.15 + cos(k * 2.1) * 0.25), 0.14, 0.05, 4, LIME.darkened(0.12))
		for k in 7:
			var a := PI + (k - 3) * 0.36
			wall.call(l, Vector3(sin(a) * 1.25, 0.75 + 0.2 * (k % 2), cos(a) * 0.9), Vector3(0.55, 1.2, 0.26), Basis(Vector3.UP, a), k))
	_part(BigRig.at(root, "chest"), "co_heart", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.12, 0.82), Vector3(1.0, 1.0, 0.04), EMBER)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.65, 0.5, 0.86), Vector3(s * 1.0, 1.4, 0.72), 0.035, 0.02, 4, EMBER)
			l.prism(Vector3(s * 1.0, 1.4, 0.72), Vector3(s * 1.4, 1.2, 0.5), 0.03, 0.0, 4, EMBER)
			l.prism(Vector3(s * 0.6, -0.2, 0.8), Vector3(s * 0.95, -0.7, 0.6), 0.035, 0.0, 4, EMBER), "glow")
	_part(BigRig.at(root, "head"), "co_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.4, -0.05), Vector3(0, 0.05, 0), 0.5, 0.42, 9, SAND_DARK)
		l.ovoid(Vector3(0, 0.42, 0.02), Vector3(0.62, 0.62, 0.6), SAND, SAND_DARK, 6, 11)
		# Her mask, as wide as a door, and the crown of towers.
		for k in 2:
			l.turned_box(Vector3(0, 0.38, 0.56 + k * 0.02), Vector3(0.82, 0.82, 0.12), TILE if k else TILE_PALE, Basis(Vector3.BACK, k * PI * 0.25))
		l.turned_box(Vector3(0, 0.38, 0.65), Vector3(0.5, 0.5, 0.06), WHITE, Basis(Vector3.BACK, PI * 0.25))
		l.prism(Vector3(-0.28, 0.72, 0.68), Vector3(0.0, 0.36, 0.7), 0.02, 0.035, 3, SHADOW)
		l.prism(Vector3(0.0, 0.36, 0.7), Vector3(0.2, 0.0, 0.68), 0.035, 0.015, 3, SHADOW)
		CultGear._band(l, 0.98, 0.76, Vector2(0.6, 0.6), Vector2(0.64, 0.64), GOLD, BRASS)
		for k in 9:
			var a := TAU * k / 9.0
			var tall := 0.5 + 0.22 * ((k * 5) % 3)
			var foot := Vector3(sin(a) * 0.58, 0.92, cos(a) * 0.58)
			l.turned_box(foot + Vector3(0, tall * 0.5, 0), Vector3(0.26, tall, 0.2), LIME if k % 2 else GOLD, Basis(Vector3.UP, a))
			l.prism(foot + Vector3(0, tall, 0), foot + Vector3(0, tall + 0.34, 0), 0.18, 0.0, 6, TILE))
	_part(BigRig.at(root, "head"), "co_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(s * 0.2, 0.45, 0.69), Vector3(0.2, 0.09, 0.04), EMBER if s < 0 else AZURE), "glow")
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), "co_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.1, 0), Vector3(0.62, 0.6, 0.62), SAND, SAND_DARK, 5, 9)
			l.ovoid(Vector3(0, -0.8, 0), Vector3(0.42, 0.85, 0.42), SAND, SAND_DARK, 5, 9)
			wall.call(l, Vector3(0, -0.6, 0.36), Vector3(0.6, 0.9, 0.26), Basis.IDENTITY, 0))
		_part(BigRig.at(root, "fore_" + side), "co_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0), Vector3(0.44, 0.44, 0.44), SAND_DARK, SAND_DARK, 4, 8)
			l.prism(Vector3(0, -0.1, 0), Vector3(0, -1.3, 0), 0.4, 0.56, 8, SAND)
			for k in 4: # a column for a forearm
				l.prism(Vector3(0, -0.35 - k * 0.27, 0), Vector3(0, -0.48 - k * 0.27, 0), 0.5 + k * 0.04, 0.52 + k * 0.04, 9, TILE if k % 2 else LIME))
		_part(BigRig.at(root, "hand_" + side), "co_hand", func(l: LowPoly) -> void:
			l.box(Vector3(0, -0.28, 0.0), Vector3(0.85, 0.7, 0.8), LIME)
			l.box(Vector3(0, -0.1, 0.0), Vector3(0.9, 0.16, 0.85), TILE)
			for k in 3:
				l.turned_box(Vector3(0.06, -0.72, -0.24 + k * 0.25), Vector3(0.42, 0.42, 0.21), LIME.darkened(0.1 * k), Basis(Vector3.BACK, 0.2)))
		_part(BigRig.at(root, "thigh_" + side), "co_thigh", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.6, 0), Vector3(0.52, 0.95, 0.55), SAND, SAND_DARK, 5, 9)
			wall.call(l, Vector3(0, -0.6, 0.46), Vector3(0.62, 0.9, 0.24), Basis.IDENTITY, 2))
		_part(BigRig.at(root, "shank_" + side), "co_shank", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0.1), Vector3(0.42, 0.4, 0.42), TILE_PALE, TILE_DARK, 4, 8)
			l.prism(Vector3(0, -0.1, 0), Vector3(0, -1.3, 0), 0.4, 0.62, 8, SAND)
			for k in 2:
				l.prism(Vector3(0, -0.6 - k * 0.4, 0), Vector3(0, -0.78 - k * 0.4, 0), 0.56 + k * 0.06, 0.6 + k * 0.06, 9, LIME))
		_part(BigRig.at(root, "foot_" + side), "co_foot", func(l: LowPoly) -> void:
			l.box(Vector3(0, 0.0, 0.18), Vector3(0.95, 0.36, 1.35), LIME.darkened(0.1))
			l.box(Vector3(0, 0.12, 0.18), Vector3(0.99, 0.1, 1.39), TILE))


# --- How they move and fall ---------------------------------------------------------------------------------

static func _act(z: Zombie) -> int:
	return (z.world.land as AlhoraNight).act if z.world and z.world.land is AlhoraNight else 1


static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	var state := z._current_anim
	var warning := z.is_warning()
	var speed := moving if moving > 0.05 else 0.0
	match z.model_id:
		"tile_scorpion": _pose_scorpion(root, state, warning, act_t, t, speed, delta)
		"hour_eater": _pose_eater(root, state, warning, act_t, t, speed, delta)
		"last_queen":
			var big := _act(z) == 2
			var queen := root.get_node("Queen") as Node3D
			var colossus := root.get_node("Colossus") as Node3D
			# Sand closes over her and stands up; and falls from her again.
			var up := move_toward(float(root.get_meta("grown", 0.0)), 1.0 if big else 0.0, delta / 1.6)
			root.set_meta("grown", up)
			colossus.visible = up > 0.02
			queen.visible = up < 0.98
			colossus.scale = Vector3(1.0, maxf(0.05, smoothstep(0.0, 1.0, up)), 1.0)
			if colossus.visible:
				BigRig.pose(colossus, state, warning, act_t, t, speed if big else 0.0, delta)
			if queen.visible:
				BigRig.pose(queen, state, warning, act_t, t, speed, delta)


static func death_time(id: String) -> float:
	return DEATH_TIMES[id]


static func begin_death(_z: Zombie, _root: Node3D) -> void:
	pass


static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	var f := clampf(k / death_time(z.model_id), 0.0, 1.0)
	match z.model_id:
		"tile_scorpion":
			_pose_scorpion(root, "", false, k, 0.0, 0.0, delta)
			root.rotation.z = smoothstep(0.05, 0.45, f) * PI
			root.position.y = sin(smoothstep(0.05, 0.45, f) * PI) * 0.7 + smoothstep(0.05, 0.45, f) * 0.95 - smoothstep(0.7, 1.0, f) * 1.8
			for side: String in ["L", "R"]:
				for n in 4: # its legs draw in
					(root.get_node("Body/Leg%s%d" % [side, n]) as Node3D).rotation.z = (1.0 if side == "L" else -1.0) * smoothstep(0.4, 0.75, f) * 1.1
		"hour_eater":
			_pose_eater(root, "", false, k, 0.0, 0.0, delta * maxf(0.0, 1.0 - f * 1.6)) # it winds down
			var over := smoothstep(0.35, 0.62, f)
			root.rotation.z = over * 1.45
			root.position.y = over * 0.35 - smoothstep(0.82, 1.0, f) * 1.6
			if over > 0.9 and not root.has_meta("landed"):
				root.set_meta("landed", true)
				z.world.fx_dust(z.position, 2.2)
		"last_queen":
			# On her knees; and then she goes to sand, from the crown down, and to light.
			var queen := root.get_node("Queen") as Node3D
			(root.get_node("Colossus") as Node3D).visible = false
			queen.visible = true
			BigRig.pose(queen, "m_kneel", false, 1.0, z.world.now, 0.0, delta)
			var gone := smoothstep(0.55, 1.0, f)
			queen.scale = Vector3(1.0 - gone * 0.4, 1.0 - gone * 0.97, 1.0 - gone * 0.4)
			if int(k * 6.0) != int((k - delta) * 6.0) and f > 0.4:
				z.world.fx_rise(z.position + Vector3(randf_range(-0.6, 0.6), 0.4 + randf() * 1.6 * (1.0 - gone), randf_range(-0.6, 0.6)), Color(1.0, 0.84, 0.5))


static func restore(root: Node3D) -> void:
	root.rotation = Vector3.ZERO
	root.position = Vector3.ZERO
	for key: StringName in [&"landed", &"grown"]:
		if root.has_meta(key):
			root.remove_meta(key)
	for one: String in ["Queen", "Colossus"]:
		if root.has_node(one):
			BigRig.restore(root.get_node(one) as Node3D)
			(root.get_node(one) as Node3D).scale = Vector3.ONE
			(root.get_node(one) as Node3D).visible = one == "Queen"

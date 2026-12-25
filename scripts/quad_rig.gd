class_name QuadRig
extends RefCounted
## A body on four legs, on pivots, facing +Z (docs/RODAMON.md; as BigRig is for those on two). Whoever builds one
## hangs its pieces on the nodes made here; how it walks, runs, lowers its head, rears, leaps, climbs and falls is the
## same for all, by its measures. Its feet are put where the stride wants them, so none slides.
##   Rig / Body / Neck / Head / Jaw;  Body / Tail0 / Tail1 …;  Rig / Leg0..3 / Shank / Foot (0, 1 before; even on the left)

## `d`: tall (its hips over the ground), fore and hind (where its legs stand along it), stance (half its width there),
## thigh, shank, neck (Vector3, from the body), head (Vector3, from the neck), tail (how many pieces), tail_at,
## tail_long, stride (metres), weight (1 a goat, 3 a bull).
static func build(root: Node3D, d: Dictionary) -> void:
	root.set_meta("quad", d)
	var rig := BigRig.pivot(root, Vector3.ZERO, "Rig")
	var body := BigRig.pivot(rig, Vector3(0, d["tall"], 0), "Body")
	var neck := BigRig.pivot(body, d["neck"], "Neck")
	var head := BigRig.pivot(neck, d["head"], "Head")
	BigRig.pivot(head, d.get("jaw", Vector3(0, -0.12, 0.05)), "Jaw")
	var parent := body
	for k in int(d.get("tail", 1)):
		parent = BigRig.pivot(parent, d["tail_at"] if k == 0 else Vector3(0, 0, -float(d["tail_long"])), "Tail%d" % k)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var leg := BigRig.pivot(rig, Vector3(side * float(d["stance"]), d["tall"], d["fore"] if i < 2 else d["hind"]), "Leg%d" % i)
		var shank := BigRig.pivot(leg, Vector3(0, -float(d["thigh"]), 0), "Shank")
		BigRig.pivot(shank, Vector3(0, -float(d["shank"]), 0), "Foot")


static func body(root: Node3D) -> Node3D:
	return root.get_node("Rig/Body")


static func head(root: Node3D) -> Node3D:
	return root.get_node("Rig/Body/Neck/Head")


static func leg(root: Node3D, i: int) -> Node3D:
	return root.get_node("Rig/Leg%d" % i)


static func _held(state: String, warning: bool, a: float, t: float) -> Dictionary:
	# pitch of the body (nose up +), its height, neck, head, jaw, forelegs up, all legs drawn up, claws at a wall
	var h := {"pitch": 0.0, "low": 0.0, "neck": 0.0, "head": 0.0, "jaw": 0.06 + 0.04 * sin(t * 2.0), "rear": 0.0, "tuck": 0.0, "climb": 0.0, "on": 0.0}
	match state:
		"m_swipe": # a bite, or a toss of the head
			if warning:
				h.merge({"neck": -0.45, "head": -0.3, "jaw": 0.5, "low": 0.06, "on": -0.12}, true)
			else:
				var s := smoothstep(0.0, 0.14, a) * (1.0 - smoothstep(0.35, 0.7, a))
				h.merge({"neck": 0.55 * s - 0.1, "head": 0.35 * s, "jaw": 0.5 * (1.0 - s), "on": 0.4 * s}, true)
		"m_charge": # head down; pawing, and then away
			h.merge({"neck": 0.62, "head": 0.55, "low": 0.1, "pitch": -0.08, "jaw": 0.02, "on": (0.06 * sin(a * 16.0) if warning else 0.0)}, true)
		"m_slam": # up on its hind legs, and down
			var s := smoothstep(0.0, 0.5, a) if warning else 1.0 - smoothstep(0.0, 0.16, a)
			h.merge({"pitch": 0.72 * s - (0.0 if warning else 0.1 * (1.0 - s)), "rear": s, "neck": -0.2 * s + (0.0 if warning else 0.4 * (1.0 - s)), "head": 0.3 * s, "jaw": 0.4}, true)
		"m_lunge":
			h.merge({"tuck": 1.0, "pitch": 0.22 - 0.4 * smoothstep(0.3, 1.0, a), "neck": -0.1}, true)
		"Raise": # up a leg, a ladder or a rope: hand over hand
			h.merge({"climb": 1.0, "pitch": 1.12, "neck": -0.5, "head": -0.2}, true)
		"m_roar":
			var s := smoothstep(0.0, 0.4, a)
			h.merge({"neck": -0.7 * s, "head": -0.5 * s, "jaw": 0.7 * s, "pitch": 0.1 * s}, true)
	return h


static func pose(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var d: Dictionary = root.get_meta("quad")
	var tall: float = d["tall"]
	var weight: float = d.get("weight", 1.5)
	var long: float = d["stride"]
	var run := clampf((speed - 3.0) / 4.0, 0.0, 1.0)
	var h := _held(state, warning, act_t, t)
	var climbing: float = h["climb"]
	var pace := clampf(speed / 1.6, 0.0, 1.0)
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * (speed / (long * lerpf(1.7, 2.6, run)) if climbing < 0.5 else 1.5), 1.0)
	root.set_meta("step", step)
	var k := minf(1.0, delta * (16.0 if state in ["m_swipe", "m_slam", "m_lunge"] and not warning else 9.0 / sqrt(weight)))
	var body := body(root)
	var bounce := (absf(sin(step * TAU)) * 0.05 * (1.0 - run) + sin(step * TAU) * 0.09 * run) * pace
	var goal := Vector3(0, tall * (1.0 - float(h["low"]) + bounce) + float(h["rear"]) * tall * 0.24, float(h["on"]) * tall)
	body.position = body.position.lerp(goal, k)
	var gallop := sin(step * TAU + 0.9) * 0.13 * run * pace
	AstraModels._ease(body, Vector3(-float(h["pitch"]) - gallop, 0, sin(step * TAU) * 0.03 * pace * (1.0 - run)), k)
	var breath := sin(t * 1.7 / sqrt(weight)) * 0.03
	AstraModels._ease(root.get_node("Rig/Body/Neck"), Vector3(float(h["neck"]) + gallop * 0.8 + breath, sin(t * 0.7) * 0.06 * (1.0 - pace), 0), k)
	AstraModels._ease(head(root), Vector3(float(h["head"]) - breath, sin(t * 0.9 + 1.0) * 0.08 * (1.0 - pace), 0), k)
	AstraModels._ease(root.get_node("Rig/Body/Neck/Head/Jaw"), Vector3(float(h["jaw"]), 0, 0), minf(1.0, delta * 14.0))
	var tail := body
	for n in int(d.get("tail", 1)):
		tail = tail.get_node("Tail%d" % n)
		tail.rotation = Vector3((float(d.get("tail_down", 0.5)) if n == 0 else 0.1) - 0.5 * run * pace, sin(t * 2.4 + step * TAU - n * 0.8) * (0.16 + 0.1 * pace), 0)
	for i in 4:
		var fore := i < 2
		var at := leg(root, i)
		var hip := body.transform * Vector3(at.position.x if at.has_meta("x") else (1.0 if i % 2 == 0 else -1.0) * float(d["stance"]), 0, d["fore"] if fore else d["hind"])
		at.position = hip
		var phase := step + (([0.0, 0.5, 0.5, 0.0][i] as float) if run < 0.5 else ([0.0, 0.12, 0.55, 0.67][i] as float))
		var s := AstraModels.stride(phase, long * (0.5 + 0.5 * pace) if speed > 0.1 else 0.0, 0.2 * tall * pace)
		var foot := Vector3(hip.x, s.y, (float(d["fore"]) if fore else float(d["hind"])) + s.x)
		if fore and float(h["rear"]) > 0.0:
			foot = foot.lerp(hip + Vector3(0, -tall * 0.42, tall * (0.42 + 0.1 * sin(t * 9.0 + i))), h["rear"])
		if float(h["tuck"]) > 0.0:
			foot = foot.lerp(hip + Vector3(0, -tall * 0.62, tall * (0.4 if fore else -0.42)), h["tuck"])
		if climbing > 0.0:
			var reach := sin((step + 0.5 * (i % 2) + (0.25 if fore else 0.0)) * TAU)
			foot = hip + Vector3(0, tall * (0.32 * reach + (0.5 if fore else -0.55)), tall * 0.62)
		if state == "m_charge" and warning and i == 0: # it paws the ground
			foot += Vector3(0, absf(sin(act_t * 8.0)) * 0.24 * tall, -absf(cos(act_t * 8.0)) * 0.2 * tall)
		var was: Vector3 = at.get_meta("foot", foot)
		foot = was.lerp(foot, 1.0 if speed > 0.1 and climbing < 0.5 and float(h["tuck"]) <= 0.0 else minf(1.0, delta * 11.0))
		at.set_meta("foot", foot)
		_reach(at, foot - hip, d["thigh"], d["shank"], 1.0 if fore else -1.0, s.z * pace)


## Bends a leg so that its foot is at `to` (from its hip). `knee`: which way it bends.
static func _reach(at: Node3D, to: Vector3, thigh: float, shank: float, knee: float, toe: float) -> void:
	var drop := Vector2(to.z, to.y)
	var far := clampf(drop.length(), absf(thigh - shank) + 0.02, thigh + shank - 0.004)
	var lean := atan2(drop.x, -drop.y)
	var at_hip := acos(clampf((thigh * thigh + far * far - shank * shank) / (2.0 * thigh * far), -1.0, 1.0))
	var at_knee := acos(clampf((thigh * thigh + shank * shank - far * far) / (2.0 * thigh * shank), -1.0, 1.0))
	at.rotation = Vector3(-(lean + knee * at_hip), 0, 0)
	var low := at.get_node("Shank") as Node3D
	low.rotation.x = knee * (PI - at_knee)
	(low.get_node("Foot") as Node3D).rotation.x = -(at.rotation.x + low.rotation.x) + toe * 0.8


## Struck down: its forelegs go, it rolls on its side, and sinks. `k` from 0 to 1 over its death.
static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	var d: Dictionary = root.get_meta("quad")
	pose(root, "", false, 1.0, z.world.now, 0.0, delta * 0.4)
	var rig := root.get_node("Rig") as Node3D
	var kneel := smoothstep(0.0, 0.25, k)
	var roll := smoothstep(0.22, 0.52, k)
	rig.rotation = Vector3(0.3 * kneel * (1.0 - roll), 0, float(root.get_meta("side", 1.0)) * roll * roll * 1.42)
	rig.position.y = -float(d["tall"]) * 0.26 * kneel * (1.0 - roll) + float(d["stance"]) * 0.6 * roll - smoothstep(0.8, 1.0, k) * float(d["tall"]) * 1.1
	(root.get_node("Rig/Body/Neck") as Node3D).rotation.x = lerpf(0.0, 0.5, roll)
	if roll > 0.95 and not root.has_meta("landed"):
		root.set_meta("landed", true)
		z.world.fx_dust(z.position, float(d["tall"]) * 1.5)
		if float(d.get("weight", 1.0)) > 2.0:
			z.world.sfx_at("earth_slam", z.position, 0.0)


static func restore(root: Node3D) -> void:
	var rig := root.get_node("Rig") as Node3D
	rig.rotation = Vector3.ZERO
	rig.position = Vector3.ZERO
	if root.has_meta("landed"):
		root.remove_meta("landed")
	for i in 4:
		var at := leg(root, i)
		if at.has_meta("foot"):
			at.remove_meta("foot")

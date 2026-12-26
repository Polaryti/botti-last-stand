class_name BigRig
extends RefCounted
## A tall two-legged body on pivots, for the giants of Times of Conquest: Gelmar's Frost Giant and Winter King
## (GelmarModels), Alhora's Hour-Eater and Last Queen (AlhoraModels). Whoever builds one hangs its pieces on
## the nodes made here; how it stands, walks, strikes, throws, calls and falls is the same for all, by its
## size and `weight`. Its feet are put where the stride wants them (AstraModels.reach_leg), so none slides.
##   Hips / Chest / Head, ArmL, ArmR / Fore / Hand;  ThighL, ThighR / Shank / Foot

static func pivot(parent: Node3D, at: Vector3, label: String) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.name = label
	parent.add_child(n)
	return n


## `d`: hip, thigh, shank, stance (half the width between the feet), chest (over the hips), head (over the
## chest), shoulder (Vector2: out, up over the chest), upper and fore (the arm's two lengths), weight (1 a man).
static func build(root: Node3D, d: Dictionary) -> void:
	root.set_meta("dims", d)
	var hips := pivot(root, Vector3(0, d["hip"], 0), "Hips")
	var chest := pivot(hips, Vector3(0, d["chest"], 0), "Chest")
	pivot(chest, Vector3(0, d["head"], d.get("head_on", 0.0)), "Head")
	for s: float in [1.0, -1.0]:
		var side := "L" if s > 0.0 else "R"
		var arm := pivot(chest, Vector3(s * (d["shoulder"] as Vector2).x, (d["shoulder"] as Vector2).y, 0), "Arm" + side)
		var fore := pivot(arm, Vector3(0, -float(d["upper"]), 0), "Fore")
		pivot(fore, Vector3(0, -float(d["fore"]), 0), "Hand")
		var thigh := pivot(root, Vector3(s * float(d["stance"]), d["hip"], 0), "Thigh" + side)
		var shank := pivot(thigh, Vector3(0, -float(d["thigh"]), 0), "Shank")
		pivot(shank, Vector3(0, -float(d["shank"]), 0), "Foot")


static func at(root: Node3D, path: String) -> Node3D:
	return root.get_node({"hips": "Hips", "chest": "Hips/Chest", "head": "Hips/Chest/Head", "arm_l": "Hips/Chest/ArmL", "arm_r": "Hips/Chest/ArmR",
		"fore_l": "Hips/Chest/ArmL/Fore", "fore_r": "Hips/Chest/ArmR/Fore", "hand_l": "Hips/Chest/ArmL/Fore/Hand", "hand_r": "Hips/Chest/ArmR/Fore/Hand",
		"thigh_l": "ThighL", "thigh_r": "ThighR", "shank_l": "ThighL/Shank", "shank_r": "ThighR/Shank", "foot_l": "ThighL/Shank/Foot", "foot_r": "ThighR/Shank/Foot"}[path]) as Node3D


## How it holds itself: [arm L, fore L, arm R, fore R, lean, turn, crouch (of its hip), split (of its hip)].
static func _held(state: String, warning: bool, act_t: float, t: float, step: float, pace: float) -> Array:
	var swing := sin(step * TAU)
	var out := [Vector3(swing * 0.42 * pace - 0.05, 0, 0.16), Vector3(-0.32 - 0.2 * pace, 0, 0), Vector3(-swing * 0.42 * pace - 0.05, 0, -0.16), Vector3(-0.32 - 0.2 * pace, 0, 0),
		0.06 + 0.1 * pace, swing * -0.12 * pace, 0.03 + 0.02 * pace, 0.0]
	match state:
		"m_swipe": # a blow across, from its right
			if warning:
				out = [Vector3(-0.7, 0.2, 0.5), Vector3(-0.8, 0, 0), Vector3(-1.1, -1.0, -1.2), Vector3(-0.9, 0, 0), -0.04, -0.75, 0.09, 0.2]
			else:
				var s := smoothstep(0.0, 0.26, act_t)
				out = [Vector3(-0.2, 0.0, 0.8), Vector3(-0.6, 0, 0), Vector3(lerpf(-1.1, -1.0, s), lerpf(-1.0, 1.05, s), lerpf(-1.2, -0.1, s)), Vector3(lerpf(-0.9, -0.12, s), 0, 0), 0.26, lerpf(-0.75, 0.8, s), 0.14, 0.3]
		"m_slam": # both arms up and over, and down
			if warning:
				var s := smoothstep(0.0, 0.45, act_t)
				out = [Vector3(lerpf(-0.6, -2.75, s), 0.12, 0.2), Vector3(-0.55, 0, 0), Vector3(lerpf(-0.6, -2.75, s), -0.12, -0.2), Vector3(-0.55, 0, 0), lerpf(0.0, -0.3, s), 0.0, 0.02, 0.18]
			else:
				var s := smoothstep(0.0, 0.16, act_t)
				out = [Vector3(lerpf(-2.75, -0.95, s), 0.1, 0.1), Vector3(-0.12, 0, 0), Vector3(lerpf(-2.75, -0.95, s), -0.1, -0.1), Vector3(-0.12, 0, 0), lerpf(-0.3, 0.62, s), 0.0, lerpf(0.02, 0.24, s), 0.26]
		"m_throw": # what it holds back over its right shoulder, and away
			if warning:
				out = [Vector3(-1.25, 0.25, 0.25), Vector3(-0.35, 0, 0), Vector3(-2.2, -0.5, -0.75), Vector3(-1.6, 0, 0), -0.26, -0.55, 0.07, -0.26]
			else:
				var s := smoothstep(0.0, 0.2, act_t)
				out = [Vector3(0.3, 0, 0.5), Vector3(-0.6, 0, 0), Vector3(lerpf(-2.2, -0.7, s), lerpf(-0.5, 0.45, s), -0.1), Vector3(lerpf(-1.6, -0.1, s), 0, 0), lerpf(-0.26, 0.42, s), lerpf(-0.55, 0.5, s), 0.12, 0.3]
		"m_roar": # arms wide, head back
			var s := smoothstep(0.0, 0.5, act_t)
			out = [Vector3(-0.7 * s, 0, 1.35 * s), Vector3(-0.35, 0, 0), Vector3(-0.7 * s, 0, -1.35 * s), Vector3(-0.35, 0, 0), -0.24 * s, sin(t * 9.0) * 0.02, 0.05, 0.16]
		"m_charge":
			out = [Vector3(-1.2, 0.1, 0.35), Vector3(-0.8, 0, 0), Vector3(-1.2, -0.1, -0.35), Vector3(-0.8, 0, 0), 0.5, swing * -0.2, 0.12, 0.0]
		"m_stag": # giddy: it sways, its arms out for balance
			out = [Vector3(-0.3, 0, 1.0 + sin(t * 5.0) * 0.3), Vector3(-0.5, 0, 0), Vector3(-0.3, 0, -1.0 + sin(t * 5.0 + 1.0) * 0.3), Vector3(-0.5, 0, 0), 0.16 + sin(t * 4.0) * 0.12, sin(t * 3.1) * 0.3, 0.09, 0.2]
		"m_kneel", "m_sink":
			out = [Vector3(-0.35, 0, 0.3), Vector3(-0.7, 0, 0), Vector3(-0.85, 0, -0.15), Vector3(-0.6, 0, 0), 0.42, 0.0, 0.42, 0.34]
		"m_float": # borne up, its arms trailing (the Last Queen)
			out = [Vector3(0.25, 0, 0.7 + sin(t * 1.3) * 0.08), Vector3(-0.3, 0, 0), Vector3(-1.5 + sin(t * 1.1) * 0.06, 0, -0.25), Vector3(-0.35, 0, 0), 0.08, sin(t * 0.6) * 0.06, -0.02, 0.1]
	return out


static func pose(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var d: Dictionary = root.get_meta("dims")
	var hip: float = d["hip"]
	var weight: float = d.get("weight", 2.0)
	var long := hip * 1.15 # of a stride
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * speed / (long * 1.72), 1.0)
	root.set_meta("step", step)
	var pace := clampf(speed / (hip * 1.6), 0.0, 1.0)
	var h := _held(state, warning, act_t, t, step, pace)
	# What its hands hold, where that says how they are held (FerralModels): a joint -> how it is turned.
	var own: Dictionary = root.get_meta("holds", {})
	if not own.is_empty():
		for n in 4:
			h[n] = own.get(["arm_l", "fore_l", "arm_r", "fore_r"][n], h[n])
		h[4] = own.get("lean", h[4])
	var quick: bool = not warning and state in ["m_swipe", "m_slam", "m_throw"]
	var k := minf(1.0, delta * (22.0 if quick else 9.0 / sqrt(weight)))
	var hips := at(root, "hips")
	var chest := at(root, "chest")
	var fall := absf(sin(step * TAU)) * 0.05 * pace # its weight comes down on each foot
	hips.position = hips.position.lerp(Vector3(sin(step * TAU) * 0.06 * hip * pace, hip * (1.0 - float(h[6]) - fall), 0), k)
	var breath := sin(t * 1.5 / sqrt(weight)) * 0.025
	AstraModels._ease(hips, Vector3(float(h[4]) * 0.4, float(h[5]) * 0.4 + sin(step * TAU) * 0.1 * pace, sin(step * TAU) * 0.05 * pace), k)
	AstraModels._ease(chest, Vector3(float(h[4]) * 0.6 + breath, float(h[5]) * 0.6, -sin(step * TAU) * 0.04 * pace), k)
	AstraModels._ease(at(root, "head"), own.get("head", Vector3.ZERO) + Vector3(-float(h[4]) * (0.7 if state != "m_roar" else 1.6), -float(h[5]) * 0.75, sin(t * 0.6) * 0.03), k)
	AstraModels._ease(at(root, "arm_l"), h[0], k)
	AstraModels._ease(at(root, "fore_l"), h[1], k)
	AstraModels._ease(at(root, "arm_r"), h[2], k)
	AstraModels._ease(at(root, "fore_r"), h[3], k)
	for n in 2:
		var side := "L" if n == 0 else "R"
		var thigh := root.get_node("Thigh" + side) as Node3D
		thigh.position = Vector3(thigh.position.x, hips.position.y, 0)
		var foot := AstraModels.stride(step + 0.5 * n, minf(speed / 1.72 * 1.0, 1.0) * long, 0.16 * hip) if speed > 0.12 else Vector3((0.06 + float(h[7])) * hip * (1.0 if n == 0 else -1.0), 0, 0)
		if state == "m_float":
			foot = Vector3(-0.12 * hip * (n + 1), 0.1 * hip, 0.7)
		var was: Vector3 = root.get_meta("foot" + side, foot)
		foot = was.lerp(foot, 1.0 if speed > 0.12 else minf(1.0, delta * 8.0))
		root.set_meta("foot" + side, foot)
		AstraModels.reach_leg(root, side, Vector2(foot.x, foot.y + float(d.get("sole", 0.04)) * hip), foot.z, hip, d["thigh"], d["shank"])


## Struck down: its knees go, it hangs a moment, and it topples forward, the ground shaking when it lands.
## `k` from 0 to 1 over its death.
static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	var d: Dictionary = root.get_meta("dims")
	pose(root, "m_kneel", false, 1.0, z.world.now, 0.0, delta)
	var over := smoothstep(0.34, 0.62, k)
	root.rotation.x = over * over * 1.42
	root.position.y = -0.1 * over - smoothstep(0.84, 1.0, k) * float(d["hip"]) * 0.9
	if over > 0.93 and not root.has_meta("landed"):
		root.set_meta("landed", true)
		z.world.fx_dust(z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * float(d["hip"]) * 1.2, float(d["hip"]) * 0.9)
		z.world.sfx_at("earth_slam", z.position, 0.0)


static func restore(root: Node3D) -> void:
	root.rotation.x = 0.0
	root.position.y = 0.0
	for key: StringName in [&"landed", &"footL", &"footR"]:
		if root.has_meta(key):
			root.remove_meta(key)

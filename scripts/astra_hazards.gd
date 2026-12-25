class_name AstraHazards
extends Node3D
## What Astravale's regions do by themselves, on every phone: each moves and hurts the players it owns, and
## the host the guardians and the Armada.
##   The Foundry's hammers of light fall by the match's clock, each marked HAMMER_TELL before. They hurt
##     whoever is under them; once the Foundry is yours, only what is against you.
##   Its moving floors carry whoever stands on them.
##   The Orchard's trees ring when struck and burst: what is against you nearby is cut and reels. The crown
##     grows back.
##   The Observatory's well lifts whoever steps in it to its floors.
##   Over the Mirror Lake you jump three times as high.

const HAMMER_EVERY: Array[float] = [9.0, 6.5, 6.5, 7.5, 7.5]
const HAMMER_TELL := 1.3
const HAMMER_HURT := 30.0
const HAMMER_BREAKS := 130.0 # to a guardian
const BELT_SPEED := 3.4
const TREE_REACH := 4.6
const TREE_HURTS := 55.0
const TREE_STUN := 1.3
const TREE_BACK := 28.0
const TREE_TOUCH := 1.5 # how near a shot or a blow must land to strike one
const LIFT_SPEED := 9.0
const JUMP_HIGHER := 3.0 # times

var world: World
var war: AstraWar
var _hammers: Array[Dictionary] = []
var _belts: Array[Dictionary] = []
var _swung := {} # player -> attacks seen


func _init(w: World, owner_war: AstraWar) -> void:
	world = w
	war = owner_war


func _ready() -> void:
	for n in AstraLand.HAMMERS.size():
		var h := AstraLand.HAMMERS[n]
		var at := AstraLand.spot(AstraLand.FOUNDRY, h.x, h.y)
		at.y = world.terrain.ground_height(at.x, at.z)
		var high := 11.5 if n == 0 else 6.4
		var node := Node3D.new()
		node.position = at + Vector3.UP * high
		add_child(node)
		var size := h.z
		var l := MagitechLook.fine()
		var glow := MagitechLook.fine()
		l.prism(Vector3(0, 0.0, 0), Vector3(0, size * 0.35, 0), size * 0.52, size * 0.42, 8, MapAstra.GOLD)
		l.prism(Vector3(0, size * 0.35, 0), Vector3(0, size * 0.95, 0), size * 0.16, size * 0.12, 7, MapAstra.PORCELAIN)
		for k in 4:
			var a := TAU * k / 4.0
			MagitechLook.vane(l, [Vector3(cos(a), 0.1, sin(a)) * size * 0.5, Vector3(cos(a) * size * 0.62, size * 0.4, sin(a) * size * 0.62), Vector3(cos(a) * size * 0.2, size * 0.9, sin(a) * size * 0.2)], size * 0.05, MapAstra.GOLD)
		glow.prism(Vector3(0, -size * 0.28, 0), Vector3(0, 0, 0), size * 0.6, size * 0.54, 8, Color(1.0, 0.62, 0.3))
		glow.prism(Vector3(0, -size * 0.3, 0), Vector3(0, -size * 0.27, 0), size * 0.48, size * 0.6, 8, Color(1.0, 0.85, 0.6))
		for part: Array in [[l, null], [glow, MagitechLook.crystal_material()]]:
			var mi := MeshInstance3D.new()
			mi.mesh = (part[0] as LowPoly).commit()
			mi.material_override = part[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 160.0
			node.add_child(mi)
		var mark := MeshInstance3D.new()
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE * size * 2.0
		mark.mesh = disc
		mark.position = at + Vector3.UP * 0.18
		var look := ShaderMaterial.new()
		look.shader = load("res://assets/shaders/hold_ring.gdshader")
		look.set_shader_parameter("hue", Vector3(1.0, 0.45, 0.25))
		mark.material_override = look
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visible = false
		add_child(mark)
		_hammers.append({"at": at, "node": node, "high": high, "reach": size, "mark": mark, "look": look, "beat": -1})
	for belt: Array in AstraLand.BELTS:
		var a := AstraLand.flat(AstraLand.FOUNDRY, belt[0].x, belt[0].y)
		var e := AstraLand.flat(AstraLand.FOUNDRY, belt[1].x, belt[1].y)
		_belts.append({"a": a, "along": (e - a).normalized(), "long": a.distance_to(e)})


# --- The Foundry -----------------------------------------------------------------------------------------

func _tick_hammers() -> void:
	var t := world.director.elapsed
	for n in _hammers.size():
		var h := _hammers[n]
		var every := HAMMER_EVERY[n]
		var due := t + n * 1.37
		var beat := floori(due / every)
		var into := fmod(due, every)
		# Up for most of its time; shaking as it is about to fall; down in a tenth of a second; up again.
		var up := 1.0
		var fall_at := every - 0.12
		if into > fall_at:
			up = 1.0 - (into - fall_at) / 0.12
		elif into < 1.6:
			up = smoothstep(0.35, 1.6, into)
		var warn := into > every - HAMMER_TELL
		var node: Node3D = h["node"]
		var at: Vector3 = h["at"]
		var low := float(h["reach"]) * 0.32
		node.position = Vector3(at.x + (sin(t * 47.0) * 0.05 if warn else 0.0), at.y + lerpf(low, float(h["high"]), up), at.z)
		var mark: MeshInstance3D = h["mark"]
		mark.visible = warn and not war.owned[AstraLand.FOUNDRY]
		if mark.visible:
			(h["look"] as ShaderMaterial).set_shader_parameter("done", 1.0 - (every - into) / HAMMER_TELL)
		if int(h["beat"]) < 0:
			h["beat"] = beat
		elif beat != int(h["beat"]):
			h["beat"] = beat
			_struck(at, float(h["reach"]), n == 0)


func _struck(at: Vector3, reach: float, great: bool) -> void:
	if world.view_at.distance_to(at) < 90.0:
		world.fx_impact(at + Vector3.UP * 0.3)
		world.show_ring(at + Vector3.UP * 0.1, reach * 1.2, Color(1.0, 0.7, 0.4))
		AstraBeam.hear(world, "rune_hammer", at, 4.0 if great else -1.0)
	var ours := war.owned[AstraLand.FOUNDRY]
	if not ours:
		for p: Player in world.local_players():
			if not p.dead and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < reach and absf(p.global_position.y - at.y) < 3.0:
				p.hit_by = "a hammer of light"
				p.hurt(HAMMER_HURT, at, null)
				p.apply_status(Net.Status.STUN, 0.6)
	if not war.deciding():
		return
	for z: Zombie in world.zombies:
		if z.is_alive() and not z.flies and z.type_id != "ward_stone" and Vector2(z.position.x - at.x, z.position.z - at.z).length() < reach:
			z.next_hitter = -1
			z.take_damage(HAMMER_BREAKS, Vector3.UP, 0.0, z.centre())
	if not ours:
		for a: Ally in world.allies:
			if not a.dead and a.remote_owner == 0 and Vector2(a.position.x - at.x, a.position.z - at.z).length() < reach:
				a.hurt(HAMMER_HURT, at)


func belt_push(at: Vector3) -> Vector3:
	for belt in _belts:
		var off := Vector2(at.x, at.z) - (belt["a"] as Vector2)
		var along: Vector2 = belt["along"]
		var run := off.dot(along)
		if run > 0.0 and run < float(belt["long"]) and absf(off.dot(along.orthogonal())) < AstraLand.BELT_HALF:
			return Vector3(along.x, 0, along.y) * BELT_SPEED
	return Vector3.ZERO


# --- The Orchard -----------------------------------------------------------------------------------------

## Something has struck here (a shot, a blow): the tree it struck, if any, bursts.
func struck_at(at: Vector3, touch := TREE_TOUCH) -> void:
	if AstraLand.region_at(at, 0.0) != AstraLand.ORCHARD:
		return
	for n in world.astra_trees.size():
		var tree := world.astra_trees[n]
		var foot: Vector3 = tree["at"]
		if world.now >= float(tree["back_at"]) and Vector2(at.x - foot.x, at.z - foot.z).length() < touch and at.y - foot.y < float(tree["high"]) * 1.3:
			if Net.is_client():
				Net.astra_tree(n)
			else:
				burst(n)
			return


func burst(n: int) -> void:
	if n < 0 or n >= world.astra_trees.size() or world.now < float(world.astra_trees[n]["back_at"]):
		return
	if Net.is_host():
		Net.astra_burst(n)
	burst_shown(n)
	var at: Vector3 = world.astra_trees[n]["at"]
	for z: Zombie in world.zombies:
		if z.is_alive() and z.position.distance_to(at) < TREE_REACH and z.type_id != "ward_stone":
			z.next_hitter = -1
			var away := z.position - at
			away.y = 0.0
			z.take_damage(TREE_HURTS, away.normalized() if away.length() > 0.1 else Vector3.FORWARD, 5.0, z.centre())
			if z.is_alive():
				z.stun(TREE_STUN)


func burst_shown(n: int) -> void:
	if n < 0 or n >= world.astra_trees.size():
		return
	var tree := world.astra_trees[n]
	tree["back_at"] = world.now + TREE_BACK
	var at: Vector3 = tree["at"]
	var top := at + Vector3.UP * float(tree["high"]) * 0.75
	(tree["crown"] as Node3D).visible = false
	for k in 3:
		world.fx_gore(top + Vector3(sin(k * 2.1), 0.2 * k, cos(k * 2.1)) * 0.8, tree["hue"])
	world.fx_ring(at + Vector3.UP * 0.4, TREE_REACH, tree["hue"])
	AstraBeam.hear(world, "crystal_burst", top, 3.0)


func _tick_trees() -> void:
	for tree in world.astra_trees:
		var back := world.now - float(tree["back_at"])
		var crown: Node3D = tree["crown"]
		if back < 0.0 or float(tree["back_at"]) <= 0.0:
			continue
		if not crown.visible:
			crown.visible = true
		if back < 2.5:
			crown.scale = Vector3.ONE * smoothstep(0.0, 2.4, back)
		elif crown.scale != Vector3.ONE:
			crown.scale = Vector3.ONE


# --- The Lake and the well --------------------------------------------------------------------------------

## How much harder someone springs off the ground here.
func spring(at: Vector3) -> float:
	if world.astra_lake == Vector3.INF:
		return 1.0
	return sqrt(JUMP_HIGHER) if Vector2(at.x - world.astra_lake.x, at.z - world.astra_lake.z).length() < AstraLand.LAKE_R + 1.5 else 1.0


func in_well(at: Vector3) -> bool:
	return world.astra_well != Vector3.INF and Vector2(at.x - world.astra_well.x, at.z - world.astra_well.z).length() < AstraLand.WELL_R and at.y > world.astra_well.y - 1.0 and at.y < world.astra_well.y + AstraLand.TOWER_FLOORS[1] + 3.0


## What the land does to someone's way, each step (Player, before it moves).
func move(p: Player, delta: float) -> void:
	var at := p.global_position
	if in_well(at):
		var left := world.astra_well.y + AstraLand.TOWER_FLOORS[1] + 0.9 - at.y
		p.velocity.y = move_toward(p.velocity.y, clampf(left * 5.0, -2.0, LIFT_SPEED), delta * 60.0)
	if p.is_on_floor():
		var push := belt_push(at)
		if push != Vector3.ZERO:
			p.move_and_collide(push * delta)
		if war.slide() != Vector3.ZERO and AstraLand.region_at(at, 0.0) == AstraLand.ORRERY:
			p.move_and_collide(war.slide() * delta)


func _physics_process(delta: float) -> void:
	if not world.director.running and not world.director.sandbox:
		return
	_tick_hammers()
	_tick_trees()
	# A blow swung at a tree.
	for p: Player in world.local_players():
		if p.dead:
			continue
		var seen := int(_swung.get(p, p.attack_count))
		if p.attack_count != seen and AstraLand.region_at(p.global_position, 0.0) == AstraLand.ORCHARD:
			var ahead := -p.global_basis.z
			struck_at(p.global_position + ahead * 1.5 + Vector3.UP, 1.7)
		_swung[p] = p.attack_count
	if war.deciding():
		for z: Zombie in world.zombies:
			if z.is_alive() and not z.flies and z.type_id != "ward_stone":
				var push := belt_push(z.position)
				if push != Vector3.ZERO:
					z.position += push * delta
					z.position.y = world.ground_at(z.position)

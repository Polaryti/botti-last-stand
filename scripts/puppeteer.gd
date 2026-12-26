class_name Puppeteer
extends RefCounted
## The one the light stopped on (PuppetNight): what a player can do with the threads instead of a class. Held up
## from the great cross, they fly to where they look and hang there; throw needles; call the troupe down; change
## places with a puppet; tangle somebody up; and change the scene. While a knot holds they cannot be killed, only
## hauled away for a while. With the cross down they are on their own two feet.
## It runs on that player's phone, or on the host's for a bot; the host does what it asks (PuppetNight.asked).

const HP := 420.0
const HP_EACH := 150.0 # and this for each hero
const HP_LAST := 0.55 # once the cross is down, this much of it, for good
const WALK := 5.6
const DRIFT := 4.4 # hanging
const LEAP_UP := 6.6
const FLOATS := 7.5 # they fall no faster than this, while they are strung
const ZIP_SPEED := 27.0
const ZIP_REACH := 26.0
const ZIP_CHARGES := 2
const ZIP_EVERY := 4.0
const NEEDLE_DAMAGE := 34.0
const NEEDLE_EVERY := 0.58
const NEEDLE_REACH := 42.0
const NEEDLE_WIDE := 0.62
const THREAD := 100.0
const THREAD_BACK := 8.5 # a second, on their feet
const THREAD_HUNG := 4.6 # and hanging
const THREAD_FELL := 25.0 # for each of them who falls
const COSTS := {"pull_troupe": 38.0, "pull_swap": 12.0, "pull_tangle": 26.0, "pull_scene": 0.0, "pull_zip": 0.0}
const WAITS := {"pull_troupe": 3.0, "pull_swap": 7.0, "pull_tangle": 11.0, "pull_scene": 38.0}
const TROUPE_REACH := 34.0
const TANGLE_FAR := 28.0
const TANGLE_AIM := 0.3 # radians off the middle
const SWAP_FAR := 44.0
const SWAP_AIM := 0.32
const HAULED := 11.0
const ENTRANCE := 3.4
const BACK_WITH := 0.7 # of their health, after being hauled away
const MENDS_AFTER := 7.0
const MENDS := 0.025 # of their health a second
const DAZED := 2.4 # on the floor, when the scissors cut their thread
const SNIP_AGAIN := 6.0
const TOP := Vector3(0.0, 11.5, 0.5) # before the great arch, over the house
const IDS: Array[String] = ["pull_zip", "pull_troupe", "pull_tangle", "pull_swap", "pull_scene"]
const LOOKS := {"pull_zip": ["thread_zip", "Fly"], "pull_troupe": ["troupe", "Troupe"], "pull_tangle": ["tangle", "Tangle"], "pull_swap": ["swap_places", "Swap"], "pull_scene": ["scene_blackout", "Blackout"]}

var p: Player
var night: PuppetNight
var thread := 60.0
var hanging := false
var hauled := 0.0
var dazed := 0.0
var open := false # a hero's blow is landing: nothing else hurts them
var next_scene := 0
var charges := ZIP_CHARGES
var _zip_wait := 0.0
var _zip_left := 0.0
var _zip_to := Vector3.ZERO
var _zip_floor := false
var _wait := {"pull_troupe": 2.0, "pull_swap": 0.0, "pull_tangle": 5.0, "pull_scene": 15.0}
var _since_hurt := 99.0
var _snipped := -99.0
var _flying: Array[Dictionary] = []
var _lost := false # the cross is down
var _hands: Node3D
var _flick := 0.0
var _pull := 0.0
var _out_before := 0


func _init(who: Player, rule: PuppetNight) -> void:
	p = who
	night = rule


## The threads take them: out of their class, and up.
func begin() -> void:
	p.leave_class()
	p.hp = max_hp()
	hauled = ENTRANCE
	if p.bot_peer == 0:
		_make_hands()


## Asked of the host in the Puppeteer's own name, which on the host may be a bot's.
func _ask(what: String, args: Array = []) -> void:
	if night.rules():
		night.asked(what, args, p.net_id())
	else:
		night.ask(what, args)


func max_hp() -> float:
	return (HP + HP_EACH * night.hero_count()) * (HP_LAST if _lost else 1.0)


func strung() -> bool:
	return night.strung() and not _lost and dazed <= 0.0


## The cross is down.
func cut_loose() -> void:
	_lost = true
	hanging = false
	_zip_left = 0.0
	hauled = 0.0
	p.hp = max_hp()


# --- Being hurt ---------------------------------------------------------------------------------------------

func struck(amount: float, from: Vector3, by: int) -> void:
	if hauled > 0.0 or p.dead or night.phase == PuppetNight.Phase.OVER:
		return
	if night.lit_left > 0.0:
		amount *= PuppetNight.LIGHT_HURTS
	if by != 0 and by == night.armed and (hanging or _zip_left > 0.0 or not p.is_on_floor()) and p.world.now - _snipped > SNIP_AGAIN:
		_snipped = p.world.now
		dazed = DAZED
		hanging = false
		_zip_left = 0.0
		p.say("Your thread is cut!")
		_ask("snipped")
	_since_hurt = 0.0
	open = true
	p.hurt(amount, from)
	open = false


## At the end of their strength: hauled away, while there is a knot left to haul them. True if so.
func spared() -> bool:
	if not night.strung() or _lost:
		return false
	hauled = HAULED
	hanging = false
	dazed = 0.0
	_zip_left = 0.0
	p.hp = max_hp() * BACK_WITH
	p.burn_time = 0.0
	p.poison_left = 0.0
	p.bleed_left = 0.0
	thread = maxf(thread, 45.0)
	p.say("Hauled away!")
	_ask("hauled", [HAULED])
	return true


# --- Moving -------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	var w := p.world
	if hauled > 0.0:
		hauled -= delta
		p.global_position = p.global_position.lerp(TOP, minf(1.0, delta * 3.2))
		p.velocity = Vector3.ZERO
		p.input_jump = false
		hanging = true
		if hauled <= 0.0:
			p.say("Back on")
		return
	dazed = maxf(0.0, dazed - delta)
	if _zip_left > 0.0:
		_zip_left -= delta
		var way := _zip_to - p.global_position
		var was := p.global_position
		p.velocity = way.normalized() * minf(ZIP_SPEED, way.length() / maxf(delta, 0.001))
		p.move_and_slide()
		if way.length() < 0.7 or _zip_left <= 0.0 or p.global_position.distance_to(was) < ZIP_SPEED * delta * 0.12:
			_zip_left = 0.0
			hanging = strung() and not _zip_floor
			p.velocity *= 0.2
		p.input_jump = false
		_keep_in()
		return
	var dir := Vector3.ZERO if dazed > 0.0 else p.global_basis * Vector3(p.input_move.x, 0, p.input_move.y)
	var slow := (0.6 if p.slowed_left > 0.0 else 1.0) * (0.0 if p.rooted_left > 0.0 else 1.0)
	if hanging and strung():
		if p.input_jump:
			hanging = false
			p.velocity.y = 1.5
		else:
			var goal := dir * DRIFT * slow
			p.velocity = p.velocity.lerp(Vector3(goal.x, sin(w.now * 2.2) * 0.25, goal.z), minf(1.0, delta * 5.0))
	else:
		hanging = false
		var pace := WALK * slow * (lerpf(1.0, Player.BACK_SPEED, p.input_move.normalized().y) if p.input_move.y > 0.0 else 1.0)
		p.velocity.x = lerpf(p.velocity.x, dir.x * pace, minf(1.0, delta * 11.0))
		p.velocity.z = lerpf(p.velocity.z, dir.z * pace, minf(1.0, delta * 11.0))
		if p.is_on_floor():
			if p.input_jump and dazed <= 0.0:
				p.velocity.y = LEAP_UP
				p.sfx("thread_zip", -10.0, 1.4)
		else:
			p.velocity.y -= Player.GRAVITY * delta
			if strung():
				p.velocity.y = maxf(p.velocity.y, -FLOATS)
				if p.input_jump: # in the air again: caught by the thread
					hanging = true
					p.velocity.y = 0.0
	p.input_jump = false
	p.move_and_slide()
	_keep_in()


func _keep_in() -> void:
	var at := TitellaLand.keep_in(p.global_position, 0.8)
	at.y = clampf(at.y, p.world.ground_at(at) - 0.4, TitellaLand.SKY)
	p.global_position = at


# --- Time ---------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_since_hurt += delta
	_flick = move_toward(_flick, 0.0, delta * 3.6)
	_pull = move_toward(_pull, 0.0, delta * 1.5)
	for id: String in _wait:
		_wait[id] = maxf(0.0, float(_wait[id]) - delta)
	if charges < ZIP_CHARGES:
		_zip_wait -= delta
		if _zip_wait <= 0.0:
			charges += 1
			_zip_wait = ZIP_EVERY
	thread = minf(THREAD, thread + (THREAD_HUNG if hanging else THREAD_BACK) * (1.0 + 0.15 * night.act()) * delta)
	var fell := 0
	for peer: int in Net.roster:
		if peer != night.boss:
			fell += int(Net.roster[peer]["deaths"])
	if fell > _out_before:
		thread = minf(THREAD, thread + THREAD_FELL * (fell - _out_before))
	_out_before = fell
	if _since_hurt > MENDS_AFTER and not _lost and p.hp < max_hp():
		p.hp = minf(max_hp(), p.hp + max_hp() * MENDS * delta)
	_fly(delta)
	_pose_hands(delta)


# --- Needles ------------------------------------------------------------------------------------------------

func fire() -> void:
	if not p.input_fire or p._cooldown > 0.0 or hauled > 0.0 or dazed > 0.0 or p.frozen_left > 0.0 or p.hoisted_left > 0.0:
		return
	p._cooldown = NEEDLE_EVERY
	p.attack_count += 1
	_flick = 1.0
	var eye := p.eye_position()
	var dir := p.look_direction()
	var from := eye + dir * 0.5 + p.global_basis.x * 0.22 + Vector3.DOWN * 0.16
	# To where they look, not beside it.
	dir = (eye + dir * 24.0 - from).normalized()
	_flying.append({"at": from, "from": from, "dir": dir, "left": NEEDLE_REACH})
	p.sfx("needle_throw", -4.0, 1.0, 0.05)
	night.stage.needle(from, dir, p.net_id(), true)
	_ask("needle", [from, dir, p.net_id()] if p.bot_peer == 0 else [from, dir, 0])


func _fly(delta: float) -> void:
	for n: Dictionary in _flying.duplicate():
		var step_ := PuppetStage.NEEDLE_SPEED * delta
		var at: Vector3 = n["at"]
		var next := at + (n["dir"] as Vector3) * step_
		var hit: Target = null
		for t: Target in night.heroes():
			if t.dead:
				continue
			var body := t.global_position + Vector3.UP * 0.9
			var near := Geometry3D.get_closest_point_to_segment(body, at, next)
			if Vector2(near.x - body.x, near.z - body.z).length() < NEEDLE_WIDE and absf(near.y - body.y) < 1.15:
				hit = t
				next = near
				break
		n["left"] = float(n["left"]) - step_
		if p.world.walled(at, next, 1 | Terrain.LAYER):
			_flying.erase(n)
			continue
		if hit:
			_flying.erase(n)
			night.stage.needle_stops(n["from"])
			var was := p.world.begin_act(p)
			p.world.hit_rival(hit, NEEDLE_DAMAGE, n["from"])
			p.world.end_act(was)
			p.on_hit(false)
			continue
		if float(n["left"]) <= 0.0:
			_flying.erase(n)
		n["at"] = next


# --- The five things they can do ----------------------------------------------------------------------------

func icon(id: String) -> String:
	return PuppetNight.SCENE_ICONS[next_scene] if id == "pull_scene" else str(LOOKS[id][0])


func words(id: String) -> String:
	return PuppetNight.SCENE_WORDS[next_scene] if id == "pull_scene" else str(LOOKS[id][1])


func wait(id: String) -> Vector2:
	if id == "pull_zip":
		return Vector2(_zip_wait, ZIP_EVERY) if charges <= 0 else Vector2.ZERO
	return Vector2(float(_wait[id]), float(WAITS[id]))


## Why it cannot be done now, besides the wait; "" if it can.
func missing(id: String) -> String:
	if thread < float(COSTS[id]):
		return "%d/%d" % [int(thread), int(COSTS[id])]
	return ""


func may(id: String) -> bool:
	if hauled > 0.0 or dazed > 0.0 or p.dead or p.frozen_left > 0.0 or night.phase == PuppetNight.Phase.OVER:
		return false
	if id == "pull_zip" and not strung():
		return false
	if id == "pull_swap" and night.lit_left > 0.0:
		return false
	return wait(id).x <= 0.0 and missing(id) == ""


func press(id: String) -> bool:
	if not may(id):
		if p.bot_peer == 0 and hauled <= 0.0:
			p.say("You cannot fly now" if id == "pull_zip" and not strung() else "Not in the spotlight" if id == "pull_swap" and night.lit_left > 0.0 else "Not enough thread" if missing(id) != "" else "Not ready")
		return false
	var done := false
	match id:
		"pull_zip": done = _zip()
		"pull_troupe": done = _call_troupe()
		"pull_tangle": done = _tangle()
		"pull_swap": done = _swap()
		"pull_scene": done = _change_scene()
	if done and id != "pull_zip":
		thread -= float(COSTS[id])
		_wait[id] = WAITS[id]
		_pull = 1.0
	return done


## What they look at: [where, on a floor].
func _looked_at(reach: float) -> Array:
	var eye := p.eye_position()
	var to := eye + p.look_direction() * reach
	var query := PhysicsRayQueryParameters3D.create(eye, to, 1 | Terrain.LAYER)
	query.exclude = [p.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return [to, false]
	var normal: Vector3 = hit["normal"]
	return [(hit["position"] as Vector3) + normal * (0.08 if normal.y > 0.6 else 0.75) + (Vector3.ZERO if normal.y > 0.6 else Vector3.DOWN * 0.9), normal.y > 0.6]


func _zip() -> bool:
	var seen := _looked_at(ZIP_REACH)
	var to := TitellaLand.keep_in(seen[0], 0.9)
	to.y = clampf(to.y, p.world.ground_at(to) + 0.05, TitellaLand.SKY)
	_zip_to = to
	_zip_floor = seen[1]
	_zip_left = p.global_position.distance_to(to) / ZIP_SPEED + 0.12
	hanging = false
	if charges == ZIP_CHARGES:
		_zip_wait = ZIP_EVERY
	charges -= 1
	_pull = 1.0
	p.sfx("thread_zip", -3.0, 1.0, 0.05)
	return true


func _call_troupe() -> bool:
	if night.troupe() >= night.cap():
		p.say("The stage is full")
		return false
	var at: Vector3 = _looked_at(TROUPE_REACH)[0]
	at.y = p.world.ground_at(at)
	_ask("raise", [at])
	return true


func _in_view(at: Vector3, far: float, wide: float) -> float:
	var way := at - p.eye_position()
	if way.length() > far or way.length() < 0.3:
		return INF
	var off := p.look_direction().angle_to(way)
	return off if off < maxf(wide, 1.2 / way.length()) else INF


func _tangle() -> bool:
	var best: Target = null
	var least := INF
	for t: Target in night.heroes():
		if t.dead or night.hung.has(p.world.peer_of(t)):
			continue
		var at := t.global_position + Vector3.UP
		var off := _in_view(at, TANGLE_FAR, TANGLE_AIM)
		if off < least and p.world.has_line_of_sight(p.eye_position(), t.eye_position()):
			least = off
			best = t
	if best == null:
		p.say("Look at somebody")
		return false
	_ask("tangle", [p.world.peer_of(best)])
	return true


func _swap() -> bool:
	var best: Zombie = null
	var least := INF
	for z: Zombie in p.world.zombies:
		if z.is_alive() and z.type_id in PuppetMind.KINDS and z.type_id != "string_knot":
			var off := _in_view(z.centre(), SWAP_FAR, SWAP_AIM)
			if off < least:
				least = off
				best = z
	if best == null:
		p.say("Look at one of the troupe")
		return false
	var here := p.global_position
	var there := best.position
	_ask("swap", [best.net_id, here])
	p.global_position = Vector3(there.x, p.world.ground_at(there) + 0.05, there.z)
	p.velocity = Vector3.ZERO
	hanging = false
	_zip_left = 0.0
	return true


func _change_scene() -> bool:
	if night.scene_left > 0.0:
		p.say("The scene is still on")
		return false
	_ask("scene", [next_scene])
	next_scene = (next_scene + 1) % 3
	return true


func draw_thread(h: Hud, r: Rect2) -> void:
	h._bar(r, thread / THREAD, PuppetNight.THREAD_TONE.darkened(0.15))
	for id: String in ["pull_swap", "pull_tangle", "pull_troupe"]: # what each costs, marked along it
		var x := r.position.x + r.size.x * float(COSTS[id]) / THREAD
		h.pen.draw_rect(Rect2(x - 1.0, r.position.y, 2.0, r.size.y), Color(0, 0, 0, 0.55))
	h._text("Thread: %d" % int(thread), r.position + Vector2(8, 15), h.HUD_SMALL - 1, Color.WHITE)


# --- Their hands, as they see them --------------------------------------------------------------------------

func _make_hands() -> void:
	_hands = Node3D.new()
	_hands.name = "Hands"
	for s: float in [-1.0, 1.0]:
		var hand := Node3D.new()
		hand.name = "L" if s < 0.0 else "R"
		var mi := MeshInstance3D.new()
		var l := MagitechLook.fine()
		const COAT := Color(0.3, 0.04, 0.09)
		l.prism(Vector3(0, -0.02, 0.62), Vector3(0, 0, 0.13), 0.07, 0.056, 12, COAT)
		l.prism(Vector3(0, 0, 0.145), Vector3(0, 0, 0.125), 0.063, 0.063, 12, PuppetModels.GOLD)
		l.prism(Vector3(0, 0, 0.125), Vector3(0, 0, 0.07), 0.054, 0.057, 12, PuppetModels.WHITE.darkened(0.08))
		l.ovoid(Vector3(0, 0.056, 0.17), Vector3(0.012, 0.01, 0.012), PuppetModels.GOLD, PuppetModels.GOLD, 3, 6)
		l.prism(Vector3(0, 0, 0.07), Vector3(0, 0.004, 0.0), 0.05, 0.045, 9, PuppetModels.WHITE)
		l.ovoid(Vector3(0, 0.0, -0.05), Vector3(0.052, 0.03, 0.072), PuppetModels.WHITE, PuppetModels.WHITE.darkened(0.25), 6, 10)
		for k in 5: # too long, and one joint too many
			var x := (-0.046 + k * 0.023) * (1.0 if s > 0.0 else -1.0)
			var thumb := k == 0
			var a := Vector3(x, 0.004, -0.09 if not thumb else -0.03)
			var b := Vector3(x * (1.5 if not thumb else 2.0), 0.03, -0.17 - 0.012 * (2 - absi(k - 2)) if not thumb else -0.09)
			var c := Vector3(x * (1.8 if not thumb else 2.3), 0.012, -0.25 - 0.02 * (2 - absi(k - 2)) if not thumb else -0.15)
			var d := Vector3(x * (1.9 if not thumb else 2.3), -0.03, -0.31 - 0.02 * (2 - absi(k - 2)) if not thumb else -0.19)
			for part: Array in [[a, b, 0.0125], [b, c, 0.0112], [c, d, 0.0095]]:
				l.prism(part[0], part[1], part[2], float(part[2]) * 0.86, 6, PuppetModels.WHITE)
				l.ovoid(part[1], Vector3.ONE * float(part[2]) * 1.12, PuppetModels.GOLD, PuppetModels.GOLD_DARK, 4, 6)
		mi.mesh = l.commit()
		mi.layers = 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		HeldLook.dress(mi)
		hand.add_child(mi)
		_hands.add_child(hand)
	p.camera.add_child(_hands)


func _pose_hands(delta: float) -> void:
	if _hands == null:
		return
	_hands.visible = not p.dead
	var t := p.world.now
	var on := minf(1.0, delta * 16.0)
	var sway := Vector3(sin(t * 1.6) * 0.008, cos(t * 1.9) * 0.01, 0) + Vector3(0, absf(sin(t * 6.0)) * 0.012 * clampf(p.velocity.length() / 5.0, 0.0, 1.0) if p.is_on_floor() else 0.0, 0)
	for s: float in [-1.0, 1.0]:
		var hand := _hands.get_node("L" if s < 0.0 else "R") as Node3D
		var at := Vector3(s * 0.33, -0.27, -0.58) + sway * Vector3(s, 1, 1)
		var turn := Vector3(0.28, -s * 0.16, s * 0.3)
		if s > 0.0 and _flick > 0.0: # a needle, off the ends of the fingers
			var k := 1.0 - _flick
			at += Vector3(-0.06, 0.1 * sin(k * PI), -0.2 * sin(k * PI))
			turn += Vector3(lerpf(0.9, 0.0, k), 0.2, 0.0)
		if _pull > 0.0: # and what a thread does: both hands up, or drawn down
			at += Vector3(-s * 0.05, 0.17 * sin(_pull * PI), 0.03)
			turn += Vector3(0.75 * sin(_pull * PI), 0, 0)
		if hanging: # held by them
			at += Vector3(s * 0.04, 0.035, 0.0)
			turn += Vector3(0.16, 0, s * 0.12)
		if hauled > 0.0:
			at.y -= 0.3
		hand.position = hand.position.lerp(at, on)
		hand.rotation = hand.rotation.lerp(turn, on)


# --- With nobody behind the mask: what a bot does -----------------------------------------------------------

var _think := 0.0
var _goal := Vector3.ZERO
var _mark: Target
var _off := Vector2.ZERO
var _roam := 0.0


func think(delta: float, smart: Dictionary) -> void:
	p.input_fire = false
	p.input_jump = false
	p.input_move = Vector2.ZERO
	if hauled > 0.0 or dazed > 0.0 or night.phase == PuppetNight.Phase.PROLOGUE:
		return
	_think -= delta
	_roam -= delta
	var up := night.heroes().filter(func(t: Target) -> bool: return not t.dead)
	if up.is_empty():
		return
	if _think <= 0.0 or _mark == null or not is_instance_valid(_mark) or _mark.dead:
		_think = maxf(0.35, float(smart["think"]) * 2.0)
		_mark = null
		var near := INF
		for t: Target in up: # the nearest, and rather one it can see
			var d := t.global_position.distance_to(p.global_position) + (0.0 if p.world.has_line_of_sight(p.eye_position(), t.eye_position()) else 14.0)
			if d < near:
				near = d
				_mark = t
		var a := float(smart["aim"]) * 1.4
		_off = Vector2(randf_range(-a, a), randf_range(-a, a) * 0.6)
		_scheme(smart)
	var to := _mark.global_position + Vector3.UP * 1.1 + _mark.velocity * p.global_position.distance_to(_mark.global_position) / PuppetStage.NEEDLE_SPEED
	var way := to - p.eye_position()
	_turn(atan2(-way.x, -way.z) + _off.x, atan2(way.y, Vector2(way.x, way.z).length()) + _off.y, delta)
	var sees := p.world.has_line_of_sight(p.eye_position(), _mark.eye_position())
	if sees and way.length() < NEEDLE_REACH * 0.8 and p.look_direction().angle_to(way) < 0.3:
		p.input_fire = p._cooldown <= -NEEDLE_EVERY * (float(smart["pace"]) - 0.6)
	# Round them, not at them.
	var flat := Vector2(way.x, way.z)
	var want := Vector2(sin(p.world.now * 0.7 + p.bot_peer), 0.0)
	if flat.length() > 15.0:
		want.y = -1.0
	elif flat.length() < 7.0:
		want.y = 1.0
	p.input_move = want.limit_length(1.0)
	if strung() and not hanging and p.is_on_floor() and _since_hurt < 1.5:
		p.input_jump = true
	elif strung() and not hanging and not p.is_on_floor() and p.velocity.y < 0.5:
		p.input_jump = true


func _turn(yaw: float, pitch: float, delta: float) -> void:
	p.yaw = lerp_angle(p.yaw, yaw, minf(1.0, delta * 9.0))
	p.pitch = lerpf(p.pitch, clampf(pitch, -1.3, 1.3), minf(1.0, delta * 9.0))
	p.rotation.y = p.yaw
	p.head.rotation.x = p.pitch


## What to do besides throwing needles, now and then.
func _scheme(smart: Dictionary) -> void:
	if randf() > float(smart["skills"]):
		return
	var far := _mark.global_position.distance_to(p.global_position)
	if may("pull_scene") and night.scene_left <= 0.0 and randf() < 0.3:
		press("pull_scene")
	elif may("pull_tangle") and far < TANGLE_FAR and _in_view(_mark.global_position + Vector3.UP, TANGLE_FAR, TANGLE_AIM) < INF and randf() < 0.5:
		press("pull_tangle")
	elif may("pull_troupe") and night.troupe() < night.cap() - 2:
		press("pull_troupe")
	elif may("pull_swap") and _since_hurt < 2.0 and p.hp < max_hp() * 0.45:
		press("pull_swap")
	elif may("pull_zip") and _roam <= 0.0 and (far > 18.0 or far < 6.0 or _since_hurt < 1.5):
		_roam = randf_range(2.0, 4.5)
		# To somewhere above them, a little to one side.
		var a := randf() * TAU
		var goal := TitellaLand.keep_in(_mark.global_position + Vector3(sin(a) * 10.0, randf_range(5.0, 8.5), cos(a) * 10.0), 1.5)
		var way := goal - p.eye_position()
		var was := [p.yaw, p.pitch]
		_turn(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()), 9.0)
		press("pull_zip")
		_turn(was[0], was[1], 9.0)

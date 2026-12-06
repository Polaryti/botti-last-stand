class_name SelvaMind
extends VaelMind
## What Venadora's hunt does on Selvaria (docs/SELVARIA.md), worked out on the host (or alone). Bodies
## with bones: their tells are poses every phone is sent, and what lands is a MistSeal, so each phone
## moves its own player:
##   Beater: Beaters come in a line (a Drive, raised by Director._tick_selvaria), side by side SPACING
##     apart, and walk the forest together towards the hunt's quarry, turning slowly after it. Whoever is
##     in front of one when it lifts its rattle (SHOVE_TELL) is driven on ahead of it and out of cover
##     (MistSeal.Style.DRIVE). When one falls, a gap opens; the others close it after CLOSE_AFTER.
##     When the line has passed its quarry by DRIVE_PAST, or after DRIVE_TIME, it breaks up and each
##     fights as any of the dead do.
##   Springbough: lies bent beside a trail, its noose on the path LOOP_AHEAD in front of its knot; it creaks
##     when someone comes within CREAK_REACH. Whoever steps within LOOP_REACH of the noose is caught: it
##     springs upright and hangs them by an ankle (MistSeal.Style.HOIST, each phone lifting its own
##     player) for HOIST_TIME, unless someone else's blow lands on it first and cuts them down (on_hurt),
##     or it dies. While it holds someone it lashes about it (LASH_TELL, LASH_EVERY), at whoever comes to
##     cut them down. Let go, it stands spent for SPENT_TIME, then bends itself back down.

##   Glowcap: shuffles after the nearest player like any of the dead; within SWELL_REACH it stops and swells
##     (SWELL_TIME, a ring of BURST_RADIUS marked round it), then bursts in a cloud of spores
##     (MistSeal.Style.SPORE) and is gone. Struck, it puffs a smaller cloud (PUFF_RADIUS, PUFF_EVERY);
##     killed, it bursts all the same. Whoever the spores coat glows for SPORE_TIME: a player counts as
##     lit (no thicket hides them, and the dead see them from further), and an enemy shows through the
##     undergrowth to every phone.

const HUNT := ["selva_beater", "springbough", "glowcap"] # (VaelMind has KINDS)
const SPACING := 3.0
const MARCH := 2.0 # how fast the line comes on, in metres a second
const TURN := 0.35 # how fast it turns after its quarry, in radians a second
const STRAGGLE := 4.0 # the line waits while its Beaters are this far behind their places, on average
const CLOSE_AFTER := 4.0
const DRIVE_PAST := 24.0
const DRIVE_TIME := 75.0
const SHOVE_REACH := 2.4 # how near in front someone must be
const SHOVE_TELL := 0.6
const SHOVE_AHEAD := 1.3
const SHOVE_RADIUS := 1.8
const SHOVE_EVERY := 2.5
const SHOVE_POWER := 0.5 # of its damage
const SHOVE_KNOCK := 7.5 # how hard it drives you on (MistSeal)
const LOOP_AHEAD := 2.4 # where its noose lies, in front of its knot
const LOOP_REACH := 1.1
const CREAK_REACH := 6.0
const HOIST_TIME := 5.0
const HANG_AHEAD := 1.5 # where the snared hang, in front of its knot, out from under its crown (SelvaModels)
const HANG_HIGH := 1.0 # how high their feet hang
const LASH_EVERY := 2.4
const LASH_TELL := 0.7
const LASH_REACH := 3.4
const LASH_POWER := 1.0 # of its damage
const LASH_KNOCK := 6.0
const SPENT_TIME := 12.0
const SWELL_REACH := 2.8
const SWELL_TIME := 1.3
const BURST_RADIUS := 5.0
const PUFF_RADIUS := 2.6
const PUFF_EVERY := 1.6
const SPORE_TIME := 12.0

var drive: Drive
var held: Target # the one its noose holds, or null
var _creaked := false
var _burst := false # (a Glowcap has let its spores go: its death sends no second cloud)


static func handles(id: String) -> bool:
	return id in HUNT


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(0.5, SHOVE_EVERY)
	if kind == "springbough":
		phase = "set" # it thinks every frame, never waiting its turn to strike like the dead do
	elif kind == "glowcap":
		phase = "stalk" # (the same: it chooses its own moment to burst)
		cooldown_b = 0.0


## A line of Beaters, shared by the minds of all of them. It moves once a frame, whichever of them asks.
class Drive extends RefCounted:
	var world: World
	var places: Array = [] # its Beaters in their places along the line, left to right; a fallen one keeps its place a while
	var centre := Vector3.ZERO
	var heading := Vector3.FORWARD
	var started := 0.0
	var done := false
	var _frame := -1
	var _close_at := -1.0

	func _init(w: World, at: Vector3, facing: Vector3) -> void:
		world = w
		centre = at
		heading = Vector3(facing.x, 0, facing.z).normalized()
		started = w.now

	## Where its quarry is: the hunt's quarry if it can be found, else whoever is nearest the line.
	func quarry() -> Target:
		var hunt := world.selva_hunt
		if hunt and hunt.quarry != 0:
			for p: Target in world.players:
				if not p.dead and world.peer_of(p) == hunt.quarry:
					return p
		return world.nearest_player(centre)

	func side() -> Vector3:
		return Vector3(-heading.z, 0, heading.x)

	## Where a Beater belongs in the line right now.
	func place_of(z: Zombie) -> Vector3:
		var i := places.find(z)
		var at := centre + side() * (i - (places.size() - 1) * 0.5) * SPACING
		at.y = world.ground_at(at)
		return at

	func advance(delta: float) -> void:
		if done or Engine.get_physics_frames() == _frame:
			return
		_frame = Engine.get_physics_frames()
		var standing := places.filter(func(z: Zombie) -> bool: return is_instance_valid(z) and z.is_alive())
		if standing.is_empty() or world.now - started > DRIVE_TIME:
			done = true
			return
		if _close_at > 0.0 and world.now >= _close_at:
			places = standing
			_close_at = -1.0
		var after := quarry()
		if after:
			var to := after.global_position - centre
			to.y = 0.0
			if to.dot(heading) < -DRIVE_PAST:
				done = true
				return
			if to.length() > 0.5:
				var want := to.normalized()
				var turn := clampf(heading.signed_angle_to(want, Vector3.UP), -TURN * delta, TURN * delta)
				heading = heading.rotated(Vector3.UP, turn).normalized()
		# Nobody runs ahead of the line: it waits for whoever the trees held back.
		var lag := 0.0
		for z: Zombie in standing:
			lag += Vector2(z.position.x - place_of(z).x, z.position.z - place_of(z).z).length()
		if lag / standing.size() < STRAGGLE:
			centre += heading * MARCH * delta

	func lost(z: Zombie) -> void:
		if places.has(z):
			_close_at = world.now + CLOSE_AFTER


func tick(z: Zombie, target: Target, _to: Vector3, _dist: float, delta: float) -> bool:
	cooldown -= delta
	if kind == "springbough":
		return _springbough(z, delta)
	if kind == "glowcap":
		return _glowcap(z, target, delta)
	if drive == null or drive.done:
		if phase == "march":
			phase = ""
		return false # the line has broken up: it fights as any of the dead do
	drive.advance(delta)
	if phase == "rattle":
		left -= delta
		z.velocity = Vector3.ZERO
		_face(z, z.position + drive.heading, delta, 8.0)
		if left <= 0.0:
			phase = "march"
			z.mesenlla_warning = false
			z._current_anim = ""
		return true
	phase = "march"
	if cooldown <= 0.0 and z._stun <= 0.0:
		for p: Target in z.world.players:
			if p.dead:
				continue
			var to := p.global_position - z.position
			to.y = 0.0
			if to.length() < SHOVE_REACH and to.normalized().dot(drive.heading) > 0.2:
				phase = "rattle"
				left = SHOVE_TELL
				cooldown = SHOVE_EVERY
				z.mesenlla_warning = true
				_pose(z, "Raise", 1.4)
				z.world.sfx_at("beater_rattle", z.position, 0.0)
				MistSeal.cast(z, z.position + drive.heading * SHOVE_AHEAD, SHOVE_RADIUS, SHOVE_TELL, z._damage * SHOVE_POWER, 0.0, MistSeal.Style.DRIVE)
				return true
	var place := drive.place_of(z)
	var gap := Vector2(place.x - z.position.x, place.z - z.position.z).length()
	if gap > 0.6:
		z.state = Zombie.State.INVESTIGATE
		z._direct = false
		if not z._has_goal or z._goal.distance_to(place) > 1.0:
			z._set_goal(place)
		z._move(target, place - z.position, gap, delta)
	else:
		z.velocity = Vector3.ZERO
		_face(z, z.position + drive.heading, delta, 6.0)
		_pose(z, "Idle")
	return true


func on_death(z: Zombie) -> void:
	if kind == "springbough":
		_let_go(z, "The snare breaks!")
	if kind == "glowcap" and not _burst:
		_burst = true
		MistSeal.cast(z, z.position, BURST_RADIUS, 0.05, 0.0, 0.0, MistSeal.Style.SPORE)
	phase = ""
	if drive:
		drive.lost(z)


# --- Springbough ---------------------------------------------------------------------------------

## Where its noose lies on the path.
static func loop_at(z: Zombie) -> Vector3:
	var at := z.position + z.global_basis.z * LOOP_AHEAD
	at.y = z.world.ground_at(at)
	return at


func _springbough(z: Zombie, delta: float) -> bool:
	z.velocity = Vector3.ZERO
	match phase:
		"set":
			var loop := loop_at(z)
			var near := false
			for p: Target in z.world.players:
				if p.dead:
					continue
				var d := Vector2(p.global_position.x - loop.x, p.global_position.z - loop.z).length()
				if d < LOOP_REACH and p.global_position.y < loop.y + 0.8:
					_spring(z, p, loop)
					return true
				near = near or d < CREAK_REACH
			if near and not _creaked:
				z.world.sfx_at("springbough_creak", z.position, -2.0)
			_creaked = near
		"hold":
			left -= delta
			if held == null or not is_instance_valid(held) or held.dead or left <= 0.0:
				# Struggled loose (each phone counts its own player's time down too), or gone.
				held = null
				_stand_spent(z)
				return true
			if phase == "hold" and z.mesenlla_warning:
				cooldown_b -= delta
				if cooldown_b <= 0.0:
					z.mesenlla_warning = false
					z._current_anim = "m_swipe" # the whip itself
			elif cooldown <= 0.0 and z._stun <= 0.0 and _anyone_near(z, LASH_REACH + 1.0):
				cooldown = LASH_EVERY
				cooldown_b = LASH_TELL
				z.mesenlla_warning = true
				z._current_anim = "m_swipe"
				z.world.sfx_at("springbough_creak", z.position, 0.0)
				MistSeal.cast(z, z.position, LASH_REACH, LASH_TELL, z._damage * LASH_POWER, 0.0, MistSeal.Style.LASH)
		"spent":
			left -= delta
			if left <= 0.0:
				phase = "reset"
				left = SelvaModels.RESET_TIME
				z._current_anim = "m_reset"
				z.world.sfx_at("springbough_creak", z.position, -4.0)
		"reset":
			left -= delta
			if left <= 0.0:
				phase = "set"
				z._current_anim = ""
	return true


func _spring(z: Zombie, p: Target, loop: Vector3) -> void:
	phase = "hold"
	left = HOIST_TIME
	held = p
	cooldown = 1.0
	z._current_anim = "m_spring"
	z.mesenlla_warning = false
	z.world.sfx_at("springbough_snap", z.position, 2.0)
	MistSeal.cast(z, loop, LOOP_REACH + 0.3, 0.05, 0.0, 0.0, MistSeal.Style.HOIST)


func _stand_spent(z: Zombie) -> void:
	phase = "spent"
	left = SPENT_TIME
	z.mesenlla_warning = false
	if z._current_anim not in ["m_spring", "m_swipe"]:
		z._current_anim = "m_spring" # (already upright: it stays as it stands)


func _anyone_near(z: Zombie, reach: float) -> bool:
	for p: Target in z.world.players:
		if not p.dead and p != held and Vector2(p.global_position.x - z.position.x, p.global_position.z - z.position.z).length() < reach:
			return true
	return false


# --- Glowcap ------------------------------------------------------------------------------------

func _glowcap(z: Zombie, target: Target, delta: float) -> bool:
	cooldown_b -= delta
	match phase:
		"stalk":
			if target == null or target.dead or z._stun > 0.0 or z._frozen > 0.0:
				return false
			var to := target.global_position - z.position
			if Vector2(to.x, to.z).length() > SWELL_REACH or absf(to.y) > 2.0:
				return false # (shuffling after them like any of the dead)
			phase = "swell"
			left = SWELL_TIME
			z.velocity = Vector3.ZERO
			z.mesenlla_warning = true
			z._current_anim = "m_swell"
			z.world.sfx_at("glowcap_swell", z.position, 0.0)
			MistSeal.cast(z, z.position, BURST_RADIUS, SWELL_TIME, z._damage, 0.0, MistSeal.Style.SPORE)
			return true
		"swell":
			z.velocity = Vector3.ZERO
			left -= delta
			if left <= 0.0:
				# Its spores are gone with the ring that has just landed: it is spent.
				_burst = true
				z.mesenlla_warning = false
				z.next_hitter = -1 # (nobody's kill)
				z.take_damage(z.hp + 1.0, Vector3.ZERO, 0.0, z.centre())
			return true
	return false


## Someone else's blow on it while it holds someone: the cord is cut, and they drop. A Glowcap struck
## puffs a little cloud of its spores.
func on_hurt(z: Zombie) -> void:
	super(z)
	if kind == "glowcap" and phase == "stalk" and cooldown_b <= 0.0 and z.is_alive():
		cooldown_b = PUFF_EVERY
		z.world.sfx_at("glowcap_puff", z.position, -2.0)
		MistSeal.cast(z, z.position, PUFF_RADIUS, 0.05, 0.0, 0.0, MistSeal.Style.SPORE)
	if kind != "springbough" or phase != "hold" or held == null:
		return
	var by := z.last_hitter
	if by != 0 and by != z.world.peer_of(held):
		_let_go(z, "Cut down!")
		_stand_spent(z)


## A stun stops a lash it is drawing back for; the snare itself holds.
func interrupt(z: Zombie) -> void:
	if kind == "glowcap":
		return # (once it swells, nothing stops the burst)
	if kind != "springbough":
		super(z)
		return
	if phase == "hold" and z.mesenlla_warning:
		z.mesenlla_warning = false
		z._current_anim = "m_spring"


## Lets its snared one drop: on the host's own phone at once, on theirs by a word from the host.
func _let_go(z: Zombie, why: String) -> void:
	if held == null or not is_instance_valid(held):
		held = null
		return
	if held is Player:
		(held as Player).unhoist(why)
	elif Net.active():
		Net.selva_unhoist(z.world.peer_of(held), why)
	held = null

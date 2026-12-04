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

const HUNT := ["selva_beater"] # (VaelMind has KINDS)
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

var drive: Drive


static func handles(id: String) -> bool:
	return id in HUNT


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(0.5, SHOVE_EVERY)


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
	phase = ""
	if drive:
		drive.lost(z)

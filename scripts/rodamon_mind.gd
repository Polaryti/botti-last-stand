class_name RodamonMind
extends LandMind
## What those who hunt Rodamón do (docs/RODAMON.md), worked out on the host or alone. Everyone first comes up by a
## way RodamonWalk gives them (take_way): up a leg, the long ladder, a rope, a leap, over the edge, over a bridge.
##   drover        up, and at the nearest of you with his goad.
##   hookclimber   stops half way up a leg and hacks at it until that side gives out.
##   bough_raider  in by a rope. Throws knives from a distance, and draws one when you are near.
##   salt_baron    throws sacks of salt that burst; near, his cane. His mirrors turn half of what is shot at his front.
##   herdmistress  calls the lightning down on whoever she sees, and the storm's bulls to her side.
##   ram_rider     lowers his lance and rides you down in a straight line; near, the ram tosses its head.
##   ibex_king     the same, further, twice in a row; and he rears, and the shell shakes.
##   mudback       slow, and hard to kill from the front. Spits mud that slows; its bite is wide.
##   marrow_hound  comes in threes, and leaps at you.
##   thunder_bull  charges from a long way off. Struck down, the lightning goes out of it: stand clear.
##   bonepicker    circles, picks somebody, and dives; for a while it walks about the deck, and can be reached.
##   great_drover  hooks you to him, sweeps, stamps, and whistles for hounds. Each whole chain holds him up.

const KINDS := ["drover", "hookclimber", "bough_raider", "salt_baron", "herdmistress", "ram_rider", "ibex_king", "mudback", "marrow_hound", "thunder_bull", "bonepicker", "great_drover"]
const HACK_AT := 0.52 # how far up the leg a Hookclimber stops
const KNIFE_EVERY := 3.6
const KNIFE_REACH := 24.0
const KNIFE_NEAR := 5.5
const RUSH_TELL := 1.0
const RUSH_SPEED := 14.0
const RUSH := {"ram_rider": Vector2(7.0, 19.0), "ibex_king": Vector2(8.0, 26.0), "thunder_bull": Vector2(8.0, 30.0)} # from how near to how far
const RUSH_WIDE := {"ram_rider": 1.5, "ibex_king": 2.1, "thunder_bull": 1.9}
const RUSH_EVERY := {"ram_rider": 7.5, "ibex_king": 7.5, "thunder_bull": 6.0}
const TOSS_REACH := {"ram_rider": 2.7, "ibex_king": 4.0, "mudback": 3.6, "marrow_hound": 0.0, "thunder_bull": 3.4, "bonepicker": 4.4}
const SPIT_EVERY := 7.0
const SPIT_REACH := 20.0
const SPIT_RADIUS := 2.4
const LEAP_EVERY := 4.2
const LEAP := Vector2(3.4, 9.0)
const LEAP_TIME := 0.62
const BURST_RADIUS := 3.4 # a Thunder Bull's end
const BURST_TELL := 1.0
const SALT_EVERY := 6.0
const SALT_RADIUS := 2.6
const SALT_REACH := 26.0
const THUNDER_EVERY := 8.5
const THUNDER_RADIUS := 2.6
const BULLS_EVERY := 24.0
const ALOFT := 15.0 # how high a Bonepicker circles
const CIRCLES := 7.5 # seconds between two dives
const DIVE_TELL := 1.5
const DIVE_RADIUS := 3.2
const WALKS := 8.0 # seconds it stays down
const HOOK_EVERY := 9.0
const HOOK_NEAR := 6.5
const HOOK_REACH := 26.0
const SWEEP_REACH := 5.0
const STAMP_EVERY := 11.0
const STAMP_RADIUS := 6.5
const CALL_EVERY := 26.0
const CHAIN_HOLDS := 0.16 # of every blow, for each chain still whole

var line := {}
var _k := 0.0 # how far along its way
var _hacks := 0.0
var _rush_from := Vector3.ZERO
var _rush_to := Vector3.ZERO
var _again := false
var _turn := randf() * TAU
var _dir := 1.0 if randf() < 0.5 else -1.0
var _walks := 0.0


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(0.8, 3.0)
	cooldown_b = randf_range(3.0, 6.0)
	if id == "great_drover":
		cooldown_b = 5.0
	elif id == "bonepicker":
		phase = "circle"
		left = CIRCLES * 0.6
	elif id == "herdmistress":
		cooldown_b = 7.0


# --- On its way up ----------------------------------------------------------------------------------------------

func take_way(z: Zombie, way: Dictionary) -> void:
	line = way
	phase = "come"
	_k = 0.0
	z.position = (z.world.land as RodamonWalk).line_at(line, 0.0)
	z.reset_physics_interpolation()


## Its way decides where it is: not to be thrown back on the ledge, nor counted as fallen.
func held() -> bool:
	return phase == "come" or kind == "bonepicker"


## Which side's leg it is on, or -1.
func on_leg() -> int:
	return int(line["side"]) if phase == "come" and line.get("on", "") == "leg" else -1


func fall_off(z: Zombie) -> void:
	z.take_damage(99999.0, Vector3.ZERO, 0.0, z.centre())


func _come(z: Zombie, delta: float) -> void:
	var land := z.world.land as RodamonWalk
	if land == null:
		phase = ""
		return
	var stops: bool = kind == "hookclimber" and line["on"] == "leg" and _k >= HACK_AT and land.kneel <= 0.0 and land.legs[int(line["side"])] > 0.0
	if stops:
		var side: int = line["side"]
		land.hacking[side] += 1
		_hacks -= delta
		if _hacks <= 0.0:
			_hacks = 0.85
			z._current_anim = ""
			z._play("Overhead", 1.5, 0.08)
			z.world.sfx_at("hook_catch", z.position, -4.0)
	else:
		_k = minf(1.0, _k + delta / float(line["secs"]))
	var was := z.position
	z.position = land.line_at(line, _k)
	_still(z)
	var way := z.position - was
	if line["on"] == "leg":
		var out := 1.0 if int(line["side"]) == 0 else -1.0 # it faces the leg
		_face(z, z.position + (Vector3(out, 0, 0) if _k < 0.84 else (line["in"] as Vector3) - z.position), delta, 12.0)
	elif Vector2(way.x, way.z).length() > 0.004:
		_face(z, z.position + way * Vector3(1, 0, 1), delta, 12.0)
	elif line.has("p"):
		_face(z, (line["p"] as Array).back(), delta, 12.0)
	if not stops:
		var anim: String = line.get("anim", "")
		if z._custom:
			_show(z, "Raise" if anim == "Raise" else "m_lunge" if kind != "bonepicker" else "")
		elif anim != "":
			z._play(anim, 1.9 if anim == "Raise" else 1.2)
	if _k >= 1.0:
		phase = "circle" if kind == "bonepicker" else ""
		if kind == "bonepicker":
			left = CIRCLES * 0.5
			return
		z.position.y = z.world.ground_at(z.position)
		z.world.fx_dust(z.position, 1.6 if z._custom else 0.8)
		if z._custom:
			_show(z, "")
			if float(z.def.get("radius", 0.4)) > 0.8:
				z.world.sfx_at("earth_slam", z.position, -2.0)
		else:
			z._play("Idle")


func tick(z: Zombie, target: Target, to: Vector3, dist: float, delta: float) -> bool:
	if phase == "come":
		_come(z, delta)
		return true
	cooldown -= delta
	cooldown_b -= delta
	match kind:
		"bough_raider": return _raider(z, target, dist, delta)
		"salt_baron": return _baron(z, target, dist, delta)
		"herdmistress": return _mistress(z, target, dist, delta)
		"ram_rider", "ibex_king", "thunder_bull": return _rusher(z, target, dist, delta)
		"mudback": return _mudback(z, target, dist, delta)
		"marrow_hound": return _hound(z, target, dist, delta)
		"bonepicker": return _picker(z, target, delta)
		"great_drover": return _master(z, target, to, dist, delta)
	return false


# --- What they have in common ---------------------------------------------------------------------------------------

## A blow it has shown, and what comes after it: true while it lasts.
func _busy(z: Zombie, delta: float, turn := 5.0, after := 0.7) -> bool:
	match phase:
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, turn)
			if left <= 0.0:
				if z._custom:
					_show(z, z._current_anim, false)
				z.mesenlla_warning = false
				phase = "after"
				left = after
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				if z._custom:
					_show(z, "")
			return true
	return false


func _tell(z: Zombie, at: Vector3, secs: float, pose: String) -> void:
	phase = "tell"
	left = secs
	aim = at
	if z._custom:
		_show(z, pose, true)
	else:
		z.mesenlla_warning = true
		z._current_anim = ""
		z._play(pose, 1.0 / maxf(secs, 0.4), 0.12)


static func _level(z: Zombie, target: Target, most := 2.6) -> bool:
	return absf(target.global_position.y - z.position.y) < most


static func _ahead(z: Zombie, far: float) -> Vector3:
	return z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * far


## A toss, a bite or a peck in front of it, shown by its ring.
func _toss(z: Zombie, target: Target, dist: float, style: int, amount := 1.0, secs := 0.75) -> bool:
	if target == null or cooldown_b > 0.0 or dist > float(TOSS_REACH.get(kind, 3.0)) or not _level(z, target):
		return false
	cooldown_b = 2.6
	_tell(z, target.global_position, secs, "m_swipe")
	var reach: float = TOSS_REACH[kind]
	MistSeal.cast(z, _ground(z, z.position + (target.global_position - z.position).limit_length(reach * 0.6)), reach * 0.62, secs + 0.05, z._damage * amount, 0.0, style)
	z.world.sfx_at(z._voice(), z.position, 0.0)
	return true


# --- The Drovers' own ----------------------------------------------------------------------------------------------------

func _raider(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta, 9.0, 0.35):
		return true
	if target == null or dist < KNIFE_NEAR or cooldown > 0.0:
		return false
	var who := _mark(z, KNIFE_REACH, 1.6)
	if who == null:
		return false
	cooldown = KNIFE_EVERY * randf_range(0.85, 1.3)
	_tell(z, who.global_position, 0.45, "Throw")
	z.mesenlla_warning = false # (it is a knife, not a blow: nothing to wait for)
	var hand := z.position + Vector3.UP * 1.6
	z.world.spawn_enemy_arrow(hand, who.eye_position() + Vector3.DOWN * 0.3, z._damage * 0.6, KNIFE_REACH + 6.0, false, z.type_id)
	z.world.sfx_at("chakram_throw", z.position, -2.0)
	return true


func _baron(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta):
		return true
	if target == null or cooldown > 0.0 or dist < 4.0:
		return false
	var who := _mark(z, SALT_REACH, 2.2)
	if who == null:
		return false
	cooldown = SALT_EVERY * randf_range(0.9, 1.15)
	_tell(z, who.global_position, 1.0, "Throw")
	z.world.sfx_at(z._voice(), z.position, 2.0)
	for k in 3: # one at you, and one either side of where you would run
		var a := TAU * k / 3.0 + randf()
		var at := who.global_position + (Vector3.ZERO if k == 0 else Vector3(sin(a), 0, cos(a)) * 3.6)
		MistSeal.cast(z, _ground(z, at), SALT_RADIUS, 1.15 + k * 0.3, z._damage * 0.7, 0.0, MistSeal.Style.SALT)
	return true


func _mistress(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta):
		return true
	if cooldown_b <= 0.0:
		cooldown_b = BULLS_EVERY
		if z.world.count_type("thunder_bull") < 1 + z.world.players.size():
			_tell(z, _ahead(z, 3.0), 1.3, "Raise")
			z.world.sfx_at(z._voice(), z.position, 4.0)
			for n in 8:
				var a := randf() * TAU
				var at := z.position + Vector3(sin(a), 0, cos(a)) * randf_range(4.0, 7.0)
				if z.world.grid.is_free(z.world.grid.to_cell(at)) and not RodamonLand.void_at(at):
					(z.world.land as RodamonWalk).say("bolt", [_ground(z, at), true]) if z.world.land is RodamonWalk else z.world.spawn_zombie("thunder_bull", _ground(z, at))
					break
			return true
	if target == null or cooldown > 0.0 or dist < 3.4:
		return false
	var any := false
	for p: Target in z.world.players:
		if not p.dead and p.global_position.distance_to(z.position) < 40.0:
			any = true
			for k in 2:
				var a := randf() * TAU
				MistSeal.cast(z, _ground(z, p.global_position + Vector3(sin(a), 0, cos(a)) * (3.4 * k)), THUNDER_RADIUS, 1.3 + k * 0.35, z._damage * 0.75, 0.0, MistSeal.Style.STORM)
	if any:
		cooldown = THUNDER_EVERY * randf_range(0.9, 1.15)
		_tell(z, target.global_position, 1.1, "Raise")
	return any


# --- On four legs ------------------------------------------------------------------------------------------------------------

func _rusher(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"lower": # head down, along the line its rings have marked
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 12.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / RUSH_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("ram_charge" if kind != "thunder_bull" else "bull_charge", z.position, 2.0)
			return true
		"charge":
			left -= delta
			var way := (_rush_to - _rush_from).normalized()
			var was := z.position
			z.velocity = way * RUSH_SPEED * z._tick_every
			z.move_and_slide()
			z.velocity = way * RUSH_SPEED
			z.position.y = z.world.ground_at(z.position)
			if left <= 0.0 or was.distance_to(z.position) < RUSH_SPEED * delta * 0.2:
				phase = "after"
				left = 0.9
				_still(z)
				_show(z, "", false)
				z.world.fx_dust(z.position + way, 1.6)
				if kind == "ibex_king" and not _again and target:
					_again = true
					phase = ""
					cooldown = 0.25
			return true
	if _busy(z, delta):
		return true
	if target == null:
		return false
	var span: Vector2 = RUSH[kind]
	if cooldown <= 0.0 and dist > span.x * (0.5 if _again else 1.0) and dist < span.y and _level(z, target, 1.6) and _rush(z, target):
		if kind != "ibex_king" or _again:
			cooldown = float(RUSH_EVERY[kind]) * randf_range(0.85, 1.2)
			_again = false
		return true
	if kind == "ibex_king" and cooldown_b <= 0.0 and dist < 6.0 and _level(z, target):
		cooldown_b = 5.0
		_tell(z, target.global_position, 1.0, "m_slam")
		z.world.sfx_at(z._voice(), z.position, 3.0)
		MistSeal.cast(z, _ground(z, _ahead(z, 1.6)), 5.2, 1.05, z._damage * 1.1, 0.0, MistSeal.Style.QUAKE)
		return true
	return _toss(z, target, dist, MistSeal.Style.KICK)


## Marks the line it will take, past whoever it is at, if nothing stands on it and it does not end over an edge.
func _rush(z: Zombie, target: Target) -> bool:
	var way := Vector3(target.global_position.x - z.position.x, 0, target.global_position.z - z.position.z)
	var far := way.length() + 4.5
	way = way.normalized()
	while far > 5.0 and (not RodamonLand.holds(z.position + way * (far + 1.0)) if z.world.land is RodamonWalk else false):
		far -= 1.0
	if far <= 5.0 or not z.world.grid.line_is_open(z.position, z.position + way * minf(far, way.length() + 2.0)):
		return false
	_rush_from = z.position
	_rush_to = z.position + way * far
	phase = "lower"
	left = RUSH_TELL
	_show(z, "m_charge", true)
	z.world.sfx_at(z._voice(), z.position, 3.0)
	var wide: float = RUSH_WIDE[kind]
	var step := wide * 1.35
	var yaw := atan2(way.x, way.z)
	var n := 0
	while n * step < far:
		var at := z.position + way * (1.0 + n * step)
		MistSeal.cast(z, _ground(z, at), wide, RUSH_TELL + (1.0 + n * step) / RUSH_SPEED, z._damage * 1.15, 0.0, MistSeal.Style.CHARGE, yaw)
		n += 1
	return true


func _mudback(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta, 3.0, 0.9):
		return true
	if target == null:
		return false
	if _toss(z, target, dist, MistSeal.Style.BITE, 1.25, 0.9):
		return true
	if cooldown <= 0.0 and dist > 5.0:
		var who := _mark(z, SPIT_REACH, 1.0)
		if who:
			cooldown = SPIT_EVERY * randf_range(0.85, 1.25)
			_tell(z, who.global_position, 1.0, "m_roar")
			z.world.sfx_at("mudback_spit", z.position, 2.0)
			MistSeal.cast(z, _ground(z, who.global_position), SPIT_RADIUS, 1.35, z._damage * 0.6, 0.0, MistSeal.Style.MUD)
			return true
	return false


func _hound(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, 12.0)
			if left <= 0.0:
				phase = "leap"
				left = LEAP_TIME
				_rush_from = z.position
				_show(z, "m_lunge", false)
			return true
		"leap":
			left -= delta
			var k := clampf(1.0 - left / LEAP_TIME, 0.0, 1.0)
			z.position = _rush_from.lerp(_rush_to, k)
			z.position.y = maxf(z.world.ground_at(z.position), lerpf(_rush_from.y, _rush_to.y, k)) + sin(k * PI) * 1.5
			_still(z)
			if k >= 1.0:
				z.position.y = z.world.ground_at(z.position)
				phase = "after"
				left = 0.55
				_show(z, "", false)
			return true
	if _busy(z, delta):
		return true
	if target == null or cooldown > 0.0 or dist < LEAP.x or dist > LEAP.y or not _level(z, target, 1.6):
		return false
	if not z.world.grid.line_is_open(z.position, target.global_position):
		return false
	cooldown = LEAP_EVERY * randf_range(0.8, 1.3)
	var way := (target.global_position - z.position) * Vector3(1, 0, 1)
	_rush_to = _ground(z, z.position + way.normalized() * (way.length() - 0.4))
	phase = "tell"
	left = 0.5
	aim = target.global_position
	_show(z, "m_slam", true)
	z.world.sfx_at(z._voice(), z.position, 0.0)
	MistSeal.cast(z, _rush_to, 1.7, left + LEAP_TIME, z._damage, 0.0, MistSeal.Style.LUNGE)
	return true


# --- The Bonepicker ------------------------------------------------------------------------------------------------------------

func _picker(z: Zombie, target: Target, delta: float) -> bool:
	match phase:
		"circle":
			left -= delta
			_turn += delta * 0.42 * _dir
			var by := target.global_position if target else z.position
			var middle := Vector3(clampf(by.x, -12.0, 12.0), 0, clampf(by.z, -26.0, 26.0)) if z.world.land is RodamonWalk else by * Vector3(1, 0, 1)
			var at := middle + Vector3(sin(_turn), 0, cos(_turn)) * 17.0
			at.y = maxf(z.world.ground_at(by), by.y) + ALOFT + sin(_turn * 2.0) * 1.5
			_soar(z, at, 11.0, delta)
			if left <= 0.0 and target and z.position.y > by.y + ALOFT * 0.6 and z.world.has_line_of_sight(z.position, target.eye_position()):
				phase = "stoop"
				left = DIVE_TELL
				aim = _ground(z, target.global_position)
				_show(z, "m_roar", true)
				z.world.sfx_at("vulture_scream", z.position, 7.0)
				MistSeal.cast(z, aim, DIVE_RADIUS, DIVE_TELL + 0.75, z._damage * 1.3, 0.0, MistSeal.Style.POUNCE)
			return true
		"stoop": # it hangs there, and one sees at whom
			left -= delta
			_still(z)
			_face(z, aim, delta, 4.0)
			if left <= 0.0:
				phase = "dive"
				left = 0.75
				_rush_from = z.position
				_show(z, "m_dive", false)
				z.world.sfx_at("vulture_wings", z.position, 4.0)
			return true
		"dive":
			left -= delta
			var k := clampf(1.0 - left / 0.75, 0.0, 1.0)
			z.position = _rush_from.lerp(aim, k * k)
			_still(z)
			_face(z, aim, delta, 12.0)
			if k >= 1.0:
				phase = "after"
				left = 1.0
				_walks = WALKS
				z.position.y = z.world.ground_at(z.position)
				_show(z, "", false)
				z.world.fx_dust(z.position, 2.6)
			return true
		"rise":
			left -= delta
			_soar(z, z.position + Vector3(0, 6.0, 0) + _ahead(z, 3.0) - z.position, 9.0, delta)
			if left <= 0.0:
				phase = "circle"
				left = CIRCLES * randf_range(0.8, 1.2)
				_turn = atan2(z.position.x, z.position.z)
			return true
	if _busy(z, delta, 6.0, 0.5):
		return true
	_walks -= delta
	if _walks <= 0.0:
		# Up again; and the wind of its wings throws back whoever is about it.
		phase = "rise"
		left = 2.0
		_show(z, "", false)
		z.world.sfx_at("vulture_wings", z.position, 5.0)
		MistSeal.cast(z, _ground(z, z.position), 5.0, 0.45, z._damage * 0.4, 0.0, MistSeal.Style.GUST)
		return true
	if target == null:
		return true
	var flat := Vector2(target.global_position.x - z.position.x, target.global_position.z - z.position.z).length()
	if _toss(z, target, flat, MistSeal.Style.BITE, 1.0, 0.65):
		cooldown_b = 1.7
		return true
	if flat > 3.0:
		_walk(z, target.global_position, z._speed, delta, 6.0)
	else:
		_still(z)
		_face(z, target.global_position, delta, 6.0)
	return true


func _soar(z: Zombie, at: Vector3, pace: float, delta: float) -> void:
	var way := at - z.position
	z.velocity = way.limit_length(pace)
	z.position += z.velocity * delta
	_face(z, z.position + z.velocity * Vector3(1, 0, 1), delta, 3.0)


# --- The Great Drover ----------------------------------------------------------------------------------------------------------------

func _master(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	if _busy(z, delta, 4.0, 0.8):
		return true
	if target == null:
		return false
	if dist < SWEEP_REACH and cooldown_b <= 0.0 and _level(z, target):
		cooldown_b = 3.4
		_tell(z, target.global_position, 0.85, "m_swipe")
		z.world.sfx_at(z._voice(), z.position, 2.0)
		MistSeal.cast(z, _ground(z, _ahead(z, 2.0)), 4.8, 0.9, z._damage * 1.1, 0.0, MistSeal.Style.SWEEP)
		return true
	if cooldown <= 0.0:
		_again = not _again
		if _again and dist > HOOK_NEAR:
			var who := _mark(z, HOOK_REACH, 2.8)
			if who and _level(z, who, 4.0):
				cooldown = HOOK_EVERY * 0.6
				_tell(z, who.global_position, 1.15, "m_throw")
				z.world.sfx_at(z._voice(), z.position, 4.0)
				MistSeal.cast(z, _ground(z, who.global_position), 2.0, 1.2, z._damage * 0.6, 0.0, MistSeal.Style.HOOK)
				return true
		cooldown = STAMP_EVERY * 0.6
		if dist < STAMP_RADIUS + 1.0:
			_tell(z, target.global_position, 1.1, "m_slam")
			MistSeal.cast(z, _ground(z, z.position), STAMP_RADIUS, 1.2, z._damage, 0.0, MistSeal.Style.QUAKE)
			return true
		if randf() < 0.5 and z.world.count_type("marrow_hound") < 3 + z.world.players.size():
			_tell(z, target.global_position, 1.2, "m_roar")
			z.world.sfx_at("horn_drovers", z.position, 5.0)
			for n in 2 + z.world.players.size() / 2:
				var a := randf() * TAU
				var at := z.position + Vector3(sin(a), 0, cos(a)) * randf_range(3.0, 6.0)
				if z.world.grid.is_free(z.world.grid.to_cell(at)) and not RodamonLand.void_at(at):
					z.world.spawn_zombie("marrow_hound", _ground(z, at))
			return true
	return false


# --- When it is struck -------------------------------------------------------------------------------------------------------------------

func absorb(z: Zombie, amount: float, from_dir: Vector3) -> float:
	if amount > 5000.0:
		return amount
	match kind:
		"great_drover":
			var land := z.world.land as RodamonWalk
			if land:
				var whole := land.chains.filter(func(c: float) -> bool: return c < 1.0).size()
				return amount * (1.0 - CHAIN_HOLDS * whole)
		"salt_baron":
			var look := Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
			var away := -from_dir * Vector3(1, 0, 1)
			if away.length_squared() > 0.001 and look.dot(away.normalized()) > 0.45 and phase != "after":
				z.world.sfx_at("block", z.position, -4.0)
				return amount * 0.5
	return amount


func interrupt(z: Zombie) -> void:
	if phase in ["", "come", "circle", "rise", "dive", "leap"]:
		return
	phase = "circle" if phase == "stoop" else ""
	left = CIRCLES * 0.6
	z.mesenlla_warning = false
	if z._custom:
		_show(z, "")
	MistSeal.break_from(z.world, z.net_id)


## Struck from where it hung, it falls: past the galleries, and the road takes it away.
func on_death(z: Zombie) -> void:
	var ground := z.world.ground_at(z.position)
	var over_nothing := z.world.land is RodamonWalk and not RodamonLand.holds(z.position)
	if phase == "come" or kind == "bonepicker" or over_nothing:
		if over_nothing:
			ground = RodamonLand.GROUND
			z.weapon_id = "" # (nobody could pick it up)
		if z.position.y > ground + 0.5:
			z.create_tween().tween_property(z, "position:y", ground, sqrt(2.0 * (z.position.y - ground) / 9.8)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	elif kind == "thunder_bull":
		MistSeal.cast(z, _ground(z, z.position), BURST_RADIUS, BURST_TELL, z._damage * 0.9, 0.0, MistSeal.Style.STORM)
	phase = ""

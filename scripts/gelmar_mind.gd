class_name GelmarMind
extends LandMind
## What the armies under Gelmar's ice do (docs/GELMAR.md), worked out on the host or alone:
##   legionary    marches in a square of its fellows (Squad), slow and shut behind their shields, until they
##                stand before their gate or somebody gets among them; then each fights on its own.
##   legate       walks behind the squares. While he stands, blows on those near him are halved (guarded).
##   steppe_rider gallops in from the ice, up the ramp, past its gate and down again, loosing arrows at whoever is
##   steppe_khan  on the walls, or at the gate; and in with the sabre once it is down. The Khan comes in with the sabre between passes.
##   draugr, jarl over the wall by a longship's rope (climb), and down inside (leap).
##   frost_thrall fights like any other; where it falls the cold bursts out of it.
##   frost_giant  stands off and throws ice at whoever is on the walls, or at the gate. Slams who comes near.
##   mammoth      walks to its gate and drives its brow into it.
##   ice_borer    comes up inside the walls; hurt, it goes under and comes up somewhere else.
##   winter_king  the last captain: sweeps, rings of cold, and calls the fallen up again.

const KINDS := ["legionary", "legate", "steppe_rider", "steppe_khan", "draugr", "jarl", "frost_thrall", "frost_giant", "mammoth", "ice_borer", "winter_king"]
const MARCH := 0.72 # of a legionary's pace, in the square
const BREAK_NEAR := 6.0 # somebody outside this near breaks the square
const GATE_NEAR := 7.0 # and so does the gate
const ROW := 4
const GAP := Vector2(1.15, 1.35)
const GUARD := 9.0 # how far the Legate's shelter reaches
const GUARDED := 0.5 # of a blow, under it
const SHOOT_EVERY := 3.4
const SHOOT_REACH := 36.0
const GATE_ARROW := 11.0 # what an arrow does to a gate
const KHAN_CHARGE := 11.0
const CLIMB_TIME := 3.4
const LEAP_TIME := 0.75
const CHILL_RADIUS := 2.2
const CHILL_TELL := 0.8
const THROW_EVERY := 5.6
const THROW_REACH := 46.0
const THROW_TELL := 1.35
const THROW_RADIUS := 3.0
const THROW_GATE := 46.0
const GIANT_STANDS := 27.0 # from the wall
const SLAM_NEAR := 5.2
const RAM_EVERY := 3.4
const RAM_TELL := 1.0
const RAM_GATE := 95.0
const TRAMPLE := 3.2
const DIVE_AT := 0.5 # of its health
const DIVE_TIME := 2.4
const DRILL_TELL := 0.7
const KING_SWEEP := 4.2
const KING_COLD := 9.0
const KING_CALL := 21.0
const KING_RAISES := 4

var squad := {} # shared by its members: {"men": Array[Zombie], "gate": int}
var arc := 0.0
var dir := 1.0
var shoot := 0.0
var leg := -1 # of the riders' round (PASS)
var at_gate := randf() < 0.5
var loop := 0.0 # which way along behind the ridges, while it waits
var lane := randf_range(-1.0, 1.0) # so that no two ride in one line
var rope: Dictionary = {} # {"foot", "top", "in", "ship"}
var climb := 0.0
var _from := Vector3.ZERO
var _rumble := 0.0
var _dived := 0
var _hold_t := 0.0


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	dir = 1.0 if randf() < 0.5 else -1.0
	shoot = randf_range(0.6, SHOOT_EVERY)
	match id:
		"steppe_rider", "steppe_khan": phase = "ride"
		"ice_borer":
			phase = "rise"
			left = 1.0
		"winter_king":
			cooldown = 4.0
			cooldown_b = 12.0


func start(z: Zombie) -> void:
	if kind == "ice_borer":
		_show(z, "m_rise")


func tick(z: Zombie, target: Target, to: Vector3, dist: float, delta: float) -> bool:
	match kind:
		"legionary": return _legionary(z, target, dist, delta)
		"steppe_rider", "steppe_khan": return _rider(z, target, dist, delta)
		"draugr", "jarl": return _climber(z, delta)
		"frost_giant": return _giant(z, target, dist, delta)
		"mammoth": return _mammoth(z, target, dist, delta)
		"ice_borer": return _borer(z, target, dist, delta)
		"winter_king": return _king(z, target, to, dist, delta)
	return false


static func _outside(z: Zombie, p: Target) -> bool:
	return z.world.fort == null or not z.world.fort.inside(p.global_position) and not z.world.fort.on_wall(p.global_position)


## Whether two places are on the same side of the walls (anywhere without walls, they are).
static func _same_side(z: Zombie, a: Vector3, b: Vector3) -> bool:
	return z.world.fort == null or z.world.fort.inside(a) == z.world.fort.inside(b)


func _gate(z: Zombie) -> Dictionary:
	return z.world.fort.gate_for(z)


# --- The Bronze Legion -------------------------------------------------------------------------------------

func _legionary(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if phase != "march":
		return false
	var men: Array = squad.get("men", [])
	while not men.is_empty() and (not is_instance_valid(men[0]) or not (men[0] as Zombie).is_alive() or (men[0] as Zombie).mesenlla_mind == null or (men[0] as Zombie).mesenlla_mind.phase != "march"):
		men.pop_front()
	if men.is_empty():
		phase = ""
		return false
	var lead: Zombie = men[0]
	var g := _gate(lead)
	var front := z.world.fort.gate_front(g, lead.position)
	if (target and dist < BREAK_NEAR and _outside(z, target)) or lead.position.distance_to(front) < GATE_NEAR or not g["closed"]:
		for man: Variant in men:
			if is_instance_valid(man) and (man as Zombie).mesenlla_mind:
				(man as Zombie).mesenlla_mind.phase = ""
		return false
	z.fort_gate = lead.fort_gate
	var pace := z._speed * MARCH
	if z == lead:
		_walk(z, front, pace, delta, 3.0)
	else:
		var n := men.find(z)
		var col := n % ROW
		var row := n / ROW
		var slot := lead.global_basis * Vector3((col - (ROW - 1) * 0.5) * GAP.x + 0.55, 0, -row * GAP.y)
		var at := lead.position + slot
		var away := Vector2(at.x - z.position.x, at.z - z.position.z).length()
		if away > 7.0 or not z.world.grid.line_is_open(z.position, at):
			_walk(z, lead.position, pace * 1.5, delta)
		else:
			_step(z, at, pace * clampf(0.6 + away * 0.8, 0.6, 1.7), delta, 2.0)
			z.rotation.y = lerp_angle(z.rotation.y, lead.rotation.y, minf(1.0, delta * 6.0))
	z._play("Walking_A", 1.05)
	return true


## What a blow is worth on someone the Legate shelters.
static func guarded(z: Zombie, amount: float) -> float:
	if z.type_id != "legionary":
		return amount
	for other: Zombie in z.world.zombies:
		if other.type_id == "legate" and other.is_alive() and other.position.distance_to(z.position) < GUARD:
			return amount * GUARDED
	return amount


# --- The Horse Lords -----------------------------------------------------------------------------------------

## In from the ice, up the ramp, past the gate along the level rock and down again on the other side: the places
## of one pass, told from its gate (how far out, how far along).
const PASS: Array[Vector2] = [Vector2(80, 13), Vector2(63, 11), Vector2(51, 9.5), Vector2(42, 5), Vector2(40, -1), Vector2(43, -7), Vector2(52, -10), Vector2(64, -11), Vector2(80, -12), Vector2(85, 0)]


func _gallop(z: Zombie, gate: int, frozen: bool, delta: float) -> void:
	var count := PASS.size()
	if leg < 0: # joining: the nearest place of the round that is still before it
		leg = 0 if frozen else 3
	for tries in count:
		var p := PASS[leg]
		if not frozen and p.x > GelmarLand.FIELD_NEAR - 4.0:
			leg = 2 if leg > 5 else leg + 1 if leg < 2 else 2 # the ice is gone: round and round upon the rock
			continue
		var goal := GelmarLand.by_gate(gate, p.x + lane * (3.0 if p.x > 60.0 else 1.6), p.y * dir * (1.0 + 0.12 * lane), 0.0)
		if Vector2(goal.x - z.position.x, goal.z - z.position.z).length() > 4.5:
			_step(z, goal, z._speed, delta, 3.4)
			return
		leg = (leg + 1) % count


func _rider(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var busy := _ride(z, target, dist, delta)
	if busy and z._mounted:
		z._tick_mount(delta, z.velocity.length())
	return busy


func _ride(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if not z._mounted:
		phase = ""
		return false # brought down: on foot, with the sabre
	if kind == "steppe_khan" and phase == "ride":
		cooldown_b -= delta
		if cooldown_b <= -KHAN_CHARGE and target and _outside(z, target) and dist < 40.0:
			phase = "charge"
			left = 5.0
	if phase == "raid":
		return false
	if phase == "charge":
		left -= delta
		if left <= 0.0 or target == null or not _outside(z, target):
			phase = "ride"
			cooldown_b = 0.0
			return true
		return false # as any rider charges (Zombie._tick_rider)
	if not z.world.land is GelmarSiege:
		return _ride_round(z, target, dist, delta)
	var g := _gate(z)
	var gate := int(g["i"])
	if not g["closed"] or z.world.fort.inside(z.position):
		phase = "raid" # the way is open: in, with the sabre
		return false
	var far := Vector2(z.position.x, z.position.z).length()
	var frozen: bool = not z.world.gelmar_ice.open[gate]
	if not frozen and GelmarLand.third(z.position) == gate and far > GelmarLand.FIELD_NEAR - 3.0 or GelmarLand.third(z.position) != gate:
		# Open water before it, or not yet before its own gate: along behind the ridges, and there it waits, riding a
		# long loop over the ice (out one way, back the other further off).
		var off := angle_difference(GelmarLand.GATES[gate], GelmarLand.bearing_of(z.position))
		if absf(off) > 0.42 or loop == 0.0:
			loop = -signf(off) if off != 0.0 else dir
		_step(z, GelmarLand.at(GelmarLand.bearing_of(z.position) + loop * 0.14, 100.5 + loop * 4.5), z._speed, delta, 4.0)
	else:
		_gallop(z, gate, frozen, delta)
	far = Vector2(z.position.x, z.position.z).length()
	shoot -= delta
	if z._attack_left > 0.0:
		z._attack_left -= delta
	if shoot <= 0.0 and far < 74.0:
		shoot = SHOOT_EVERY * randf_range(0.85, 1.3) * (0.7 if kind == "steppe_khan" else 1.0)
		var bow := z.position + Vector3.UP * 2.3
		at_gate = not at_gate # one arrow for whoever it sees, the next for the gate
		var who := _mark(z, SHOOT_REACH, 2.3) if not at_gate else null
		if who:
			z.world.spawn_enemy_arrow(bow, who.eye_position() + Vector3.DOWN * 0.35, z._damage * (0.55 if kind == "steppe_khan" else 1.0), SHOOT_REACH + 8.0, false, z.type_id)
		else:
			var gate_at: Vector3 = (g["at"] as Vector3) + Vector3.UP * 2.2
			z.world.spawn_enemy_arrow(bow, gate_at, 0.0, SHOOT_REACH + 8.0, false, z.type_id)
			if g["closed"]:
				z.world.fort.hit_gate(g, GATE_ARROW, z.position)
		z._current_anim = ""
		z._play("HorseBow", 1.3, 0.08)
		z._attack_left = 0.9
	elif z._attack_left <= 0.0:
		z._play("Ride", 1.0, 0.25)
	return true


## Away from Gelmar (the Sandbox): round whoever it hunts, a bowshot off.
func _ride_round(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if target == null:
		return false
	var off := z.position - target.global_position
	var a := atan2(off.x, off.z) + dir * 0.35
	var goal := _ground(z, target.global_position + Vector3(sin(a), 0, cos(a)) * 15.0)
	if not z.world.grid.is_free(z.world.grid.to_cell(goal)) or not z.world.grid.line_is_open(z.position, goal):
		dir = -dir
		goal = target.global_position
	_walk(z, goal, z._speed, delta, 4.0)
	shoot -= delta
	z._attack_left = maxf(0.0, z._attack_left - delta)
	if shoot <= 0.0 and dist < SHOOT_REACH:
		shoot = SHOOT_EVERY * randf_range(0.85, 1.3)
		z.world.spawn_enemy_arrow(z.position + Vector3.UP * 2.3, target.eye_position() + Vector3.DOWN * 0.35, z._damage, SHOOT_REACH + 8.0, false, z.type_id)
		z._current_anim = ""
		z._play("HorseBow", 1.3, 0.08)
		z._attack_left = 0.9
	elif z._attack_left <= 0.0:
		z._play("Ride", 1.0, 0.25)
	return true


# --- The Longships --------------------------------------------------------------------------------------------

## Told to climb this rope: its foot on the ice, its top on the wall, and where it comes down inside.
func take_rope(line: Dictionary) -> void:
	rope = line
	phase = "climb"
	climb = 0.0


func _climber(z: Zombie, delta: float) -> bool:
	match phase:
		"climb":
			climb = minf(1.0, climb + delta / CLIMB_TIME)
			var foot: Vector3 = rope["foot"]
			var top: Vector3 = rope["top"]
			z.position = foot.lerp(top, climb)
			_still(z)
			_face(z, top + (top - foot) * Vector3(1, 0, 1), delta, 12.0)
			z._play("Raise", 1.8)
			if climb >= 1.0:
				phase = "leap"
				climb = 0.0
				_from = z.position
			return true
		"leap":
			climb = minf(1.0, climb + delta / LEAP_TIME)
			var land: Vector3 = rope["in"]
			z.position = _from.lerp(land, climb) + Vector3.UP * sin(climb * PI) * 1.5
			_still(z)
			_face(z, land, delta, 12.0)
			z._play("Overhead", 1.0)
			if climb >= 1.0:
				phase = ""
				z.position = land
				z.world.fx_dust(land, 0.9)
				z._play("Idle")
			return true
	return false


# --- The Winter King's --------------------------------------------------------------------------------------

func _giant(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	match phase:
		"tell_slam", "tell_throw":
			left -= delta
			_still(z)
			_face(z, aim, delta, 5.0)
			if left <= 0.0:
				_show(z, z._current_anim, false)
				phase = "after"
				left = 0.7
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if target and dist < SLAM_NEAR and cooldown_b <= 0.0 and absf(target.global_position.y - z.position.y) < 3.0:
		phase = "tell_slam"
		left = 1.0
		aim = target.global_position
		cooldown_b = 4.5
		_show(z, "m_slam", true)
		MistSeal.cast(z, _ground(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 2.6), 4.4, 1.05, z._damage * 1.3, 0.0, MistSeal.Style.QUAKE)
		return true
	var fort := z.world.fort
	var g := _gate(z) if fort else {}
	if cooldown <= 0.0:
		var who := _mark(z, THROW_REACH, 4.2)
		var at := Vector3.INF
		if who:
			at = who.global_position
		elif fort and g["closed"] and z.position.distance_to(g["at"]) < THROW_REACH:
			at = fort.gate_front(g, z.position)
		if at != Vector3.INF:
			cooldown = THROW_EVERY * randf_range(0.9, 1.2)
			phase = "tell_throw"
			left = THROW_TELL
			aim = at
			_show(z, "m_throw", true)
			z.world.sfx_at("giant_grunt", z.position, 2.0)
			MistSeal.cast(z, at, THROW_RADIUS, THROW_TELL + 0.55, z._damage, 0.0, MistSeal.Style.BOULDER)
			if who == null:
				z.world.get_tree().create_timer(THROW_TELL + 0.55).timeout.connect(func() -> void:
					if is_instance_valid(z.world) and is_instance_valid(fort):
						fort.hit_gate(g, THROW_GATE, at))
			return true
	# It comes on until it is in reach of the walls, and no nearer unless the gate is down.
	if fort == null or fort.inside(z.position) or not g["closed"]:
		return false
	if fort.outside_by(z.position) > GIANT_STANDS:
		_walk(z, fort.gate_front(g, z.position), z._speed, delta, 3.0)
	else:
		_still(z)
		_face(z, g["at"], delta, 2.0)
	return true


func _mammoth(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	_rumble -= delta
	match phase:
		"tell_ram", "tell_slam":
			left -= delta
			_still(z)
			_face(z, aim, delta, 3.0)
			if left <= 0.0:
				var ram := phase == "tell_ram"
				_show(z, z._current_anim, false)
				phase = "after"
				left = 0.9
				if ram:
					var g := _gate(z)
					if g["closed"]:
						z.world.fort.hit_gate(g, RAM_GATE, z.position)
					z.world.sfx_at("ram_crash", g["at"], 3.0)
					z.world.fx_dust(aim, 2.4)
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if target and dist < TRAMPLE + 1.6 and cooldown_b <= 0.0 and absf(target.global_position.y - z.position.y) < 2.5:
		phase = "tell_slam"
		left = 1.05
		aim = target.global_position
		cooldown_b = 5.5
		_show(z, "m_slam", true)
		z.world.sfx_at("mammoth_call", z.position, 3.0)
		MistSeal.cast(z, _ground(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 2.2), 5.0, 1.1, z._damage, 0.0, MistSeal.Style.QUAKE)
		return true
	var fort := z.world.fort
	if fort == null: # (away from a fort it goes for whoever is there)
		if target:
			_walk(z, target.global_position, z._speed, delta, 2.0)
		return target != null
	var g := _gate(z)
	if fort.inside(z.position) or not g["closed"]:
		_walk(z, fort.heart_at, z._speed, delta, 2.0)
		if Vector2(z.position.x - fort.heart_at.x, z.position.z - fort.heart_at.z).length() < fort.heart_reach + 2.4 and cooldown <= 0.0:
			cooldown = RAM_EVERY
			_show(z, "m_charge", false)
			fort.hit_heart(RAM_GATE)
	else:
		var front: Vector3 = (g["at"] as Vector3) + (g["dir"] as Vector3) * 4.6
		if Vector2(z.position.x - front.x, z.position.z - front.z).length() > 0.9:
			_walk(z, front, z._speed, delta, 2.0)
		else:
			_still(z)
			_face(z, g["at"], delta, 3.0)
			if cooldown <= 0.0:
				cooldown = RAM_EVERY
				phase = "tell_ram"
				left = RAM_TELL
				aim = g["at"]
				_show(z, "m_charge", true)
	if _rumble <= 0.0 and z.velocity.length() > 0.4:
		_rumble = 1.3
		z.world.sfx_at("mammoth_step", z.position, 1.0)
	return true


func _borer(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	cooldown -= delta
	match phase:
		"rise":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
		"under":
			left -= delta
			_still(z)
			if left <= 0.0:
				var by := target.global_position if target else z.position
				for n in 12:
					var a := randf() * TAU
					var at := by + Vector3(sin(a), 0, cos(a)) * randf_range(3.5, 7.0)
					if _same_side(z, at, z.position) and z.world.grid.is_free(z.world.grid.to_cell(at)):
						z.position = _ground(z, at)
						break
				phase = "rise"
				left = 1.0
				_show(z, "m_rise")
				MistSeal.cast(z, z.position, 2.6, 0.55, z._damage, 0.0, MistSeal.Style.FROST)
				z.world.sfx_at("borer_rise", z.position, 2.0)
			return true
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, 9.0)
			if left <= 0.0:
				_show(z, "m_swipe", false)
				phase = "after"
				left = 0.55
				if target and dist < 3.4 and absf(target.global_position.y - z.position.y) < 2.2:
					target.hurt(z._damage, z.position, z)
			return true
		"after":
			left -= delta
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if target and dist < 2.9 and cooldown <= 0.0 and absf(target.global_position.y - z.position.y) < 2.2:
		phase = "tell"
		left = DRILL_TELL
		aim = target.global_position
		cooldown = 2.6
		_show(z, "m_swipe", true)
		z.world.sfx_at("borer_drill", z.position, 0.0)
		return true
	return false


func _king(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	_hold_t -= delta
	match phase:
		"tell_sweep", "tell_cold", "call":
			left -= delta
			_still(z)
			if target and phase != "call":
				_face(z, target.global_position, delta, 3.5)
			if left <= 0.0:
				_show(z, z._current_anim, false)
				if phase == "call":
					_raise(z)
				phase = "after"
				left = 0.8
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if cooldown_b <= 0.0:
		cooldown_b = KING_CALL
		phase = "call"
		left = 1.7
		_show(z, "m_call", true)
		z.world.sfx_at("winter_king_call", z.position, 5.0)
		return true
	if target and dist < KING_SWEEP and _hold_t <= 0.0 and absf(target.global_position.y - z.position.y) < 2.6:
		_hold_t = 3.2
		phase = "tell_sweep"
		left = 0.85
		_show(z, "m_swipe", true)
		z.world.sfx_at("winter_king_voice", z.position, 1.0)
		MistSeal.cast(z, _ground(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 1.8), 4.4, 0.9, z._damage * 1.2, 0.0, MistSeal.Style.FROST)
		return true
	if cooldown <= 0.0:
		cooldown = KING_COLD * randf_range(0.85, 1.15)
		var struck_any := false
		for p: Target in z.world.players:
			if not p.dead and p.global_position.distance_to(z.position) < 45.0:
				struck_any = true
				for k in 3:
					var a := TAU * k / 3.0 + randf()
					MistSeal.cast(z, p.global_position + Vector3(sin(a), 0, cos(a)) * (0.0 if k == 0 else 3.2), 2.4, 1.25 + k * 0.28, z._damage * 0.75, 0.0, MistSeal.Style.FROST)
		if struck_any:
			phase = "tell_cold"
			left = 1.1
			_show(z, "m_slam", true)
			return true
	return false


## Those lying nearest stand up again, in ice.
func _raise(z: Zombie) -> void:
	for n in KING_RAISES:
		var a := TAU * n / KING_RAISES + randf()
		var at := z.position + Vector3(sin(a), 0, cos(a)) * randf_range(3.0, 5.5)
		if z.world.grid.is_free(z.world.grid.to_cell(at)) and _same_side(z, at, z.position):
			z.world.spawn_zombie("frost_thrall", _ground(z, at))
			z.world.fx_mist(at + Vector3.UP * 0.4, 1.4)


# --- When it is struck ---------------------------------------------------------------------------------------

func on_hurt(z: Zombie) -> void:
	if kind == "ice_borer" and _dived == 0 and phase in ["", "after"] and z.hp < z.max_hp * DIVE_AT:
		_dived = 1
		phase = "under"
		left = DIVE_TIME
		_show(z, "m_sink")
		z.world.fx_mist(z.position, 1.4)


func interrupt(z: Zombie) -> void:
	if phase in ["tell_slam", "tell_throw", "tell_ram", "tell_sweep", "tell_cold", "tell"]:
		phase = ""
		_show(z, "")
		if kind != "mammoth":
			MistSeal.break_from(z.world, z.net_id)


## Cut off the rope, or shot from it: it falls to the ice.
func on_death(z: Zombie) -> void:
	if phase in ["climb", "leap"]:
		var ground := z.world.ground_at(z.position)
		if z.position.y > ground + 0.5:
			z.create_tween().tween_property(z, "position:y", ground, sqrt(2.0 * (z.position.y - ground) / 9.8)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	elif kind == "frost_thrall":
		MistSeal.cast(z, _ground(z, z.position), CHILL_RADIUS, CHILL_TELL, z._damage * 0.5, 0.0, MistSeal.Style.FROST)
	phase = ""

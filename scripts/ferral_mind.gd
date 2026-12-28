class_name FerralMind
extends LandMind
## What the Ferrals of Tornada do (docs/TORNADA.md, FerralModels). They hunt as a pack: whoever is near enough to you is
## given a place round you, and only the first few of them come in at a time while the rest go round behind; a Boar goes
## first with its shield, a Hare stays out of reach, a Wolf's howl puts heart into all of them. Everything any of them does
## to you is shown first, by its body (BeastMoves) and, where it lands on the ground, by a ring or a line (MistSeal).
## Worked out on the host.

const KINDS := FerralModels.KINDS
const FIXED := ["ferral_gun", "ferral_pylon", "overture_boiler"]
const PACK := ["hyena_grenadier", "boar_bulwark", "ox_breacher", "wolf_reaver", "badger_engineer"] # those who come to grips
const COME_IN := 2 # of a pack at once, and one more for every other who hunts the same one, up to:
const COME_IN_MOST := 4
const PLACES := [2.5, -2.5, 1.6, -1.6, 3.1, 0.9, -0.9] # round whoever is hunted, from the way they look (radians)
# The Hyena
const BOMB_EVERY := 5.5
const BOMB_FAR := Vector2(8.0, 24.0)
const BOMB_TELL := 0.6
const BOMB_AIR := 1.05
const BOMB_REACH := 2.3
const POUNCE := Vector2(4.0, 10.5)
const POUNCE_EVERY := 6.0
const POUNCE_TELL := 0.7
const POUNCE_AIR := 0.4
const POUNCE_REACH := 2.0
const HOP_EVERY := 4.5
# The Boar
const SHIELD_TAKES := 0.2 # of a blow from in front, while it is up
const VENT_EVERY := 11.0
const VENT_TIME := 2.4
const VENT_MORE := 1.3 # and of any blow while it lets off steam
const STEAM_REACH := 3.4
const STEAM_TELL := 0.95
# The Hare
const SHOT_EVERY := 4.0
const SHOT_WAIT := 1.2
const SHOT_FAR := 50.0
const HARE_KEEP := Vector2(9.0, 32.0)
const HARE_HOP := 6.5
# The Badger
const BUILD_EVERY := 13.0
const BUILD_TIME := 2.2
const GUNS_EACH := 1 # to a badger at once
const MEND := 0.05 # of its health a second
const MEND_NEAR := 14.0
const TORCH_EVERY := 6.0
const TORCH_REACH := 7.5
const TORCH_TELL := 0.7
const TORCH_TIME := 1.6
# The Weasel
const FUSE := 0.85
const FUSE_NEAR := 2.8
const KEG_REACH := 3.6
const KEG_FALLEN := 2.6 # and where it was killed first
const KEG_LATE := 0.9
# The Ox
const RAM_EVERY := 6.5
const RAM := Vector2(5.0, 26.0)
const RAM_TELL := 0.95
const RAM_SPEED := 15.0
const RAM_WIDE := 1.7
const GIDDY := 2.2
const GIDDY_MORE := 1.4 # of any blow while it is giddy
# The Wolf
const RIDE_EVERY := 4.2
const RIDE := Vector2(6.0, 22.0)
const RIDE_TELL := 0.7
const RIDE_SPEED := 18.0
const RIDE_WIDE := 1.3
const HEART_EVERY := 19.0
const HEART_NEAR := 18.0
const HEART_TIME := 6.0
const HEART_SPEED := 1.3
# The Rook
const DROP_EVERY := 5.0
const DROP_NEAR := 6.0
const DROP_REACH := 2.0
const GUN_EVERY := 2.6
const GUN_FAR := 27.0
const GUN_WAIT := 0.75
# The Land-Crawler
const SHELL_EVERY := 5.0
const SHELL_FAR := 50.0
const SHELL_TELL := 1.45
const SHELL_REACH := 3.4
const SHELLS := 3
const RUN_EVERY := 9.0
const RUN_SPEED := 11.0
const RUN_WIDE := 2.4
const MAW_EVERY := 8.0
const MAW_REACH := 10.0
const CREW_OUT := 0.5
# The Quartermistress
const CANNON_EVERY := 4.6
const CANNON_SHOTS := 5
const CANNON_REACH := 2.5
const STAMP_EVERY := 7.0
const STAMP_REACH := 5.4
const HANDS_EVERY := 20.0
const RAGE := 0.5
const BEAR_SPEED := 14.0
const BEAR_WIDE := 2.2
const BEAR_EVERY := 9.0
# Marshal Karrag
const ACT_TWO := 0.66
const ACT_THREE := 0.33
const HAMMER_EVERY := 3.2
const HAMMER_REACH := 5.4
const HORN_EVERY := 10.0
const HORN_SPEED := 22.0
const HORN_WIDE := 2.5
const HORN_TELL := 0.95
const ORDER_EVERY := 13.0
const ORDER_SHELLS := 6
const VALVES_EVERY := 13.0
const VALVES := 3 # rings of steam, one outside another
const CALL_EVERY := 22.0
const CHANGE_TIME := 2.6
const LEAP_EVERY := 12.0
const LEAP_REACH := 6.0
const LEAP_AIR := 0.75
const FURNACE_EVERY := 12.0
const FURNACE_REACH := 14.0
const FURNACE_TIME := 2.8

## A blow at arm's length: how it looks, how long it is shown, how far it reaches and how wide (degrees), how hard, how
## far it steps into it, and how long it stands there afterwards.
const CLAW_R := ["m_swipe", 0.42, 2.7, 130.0, 0.85, 0.9, 0.34]
const CLAW_L := ["m_sweep", 0.3, 2.7, 130.0, 0.85, 0.9, 0.34]
const BITE := ["m_bite", 0.4, 2.9, 60.0, 1.2, 1.3, 0.7]
const BASH := ["m_pull", 0.45, 3.0, 90.0, 0.9, 1.6, 0.45]
const CLUB := ["m_swipe", 0.42, 3.0, 120.0, 1.0, 0.8, 0.6]
const FISTS := ["m_slam", 0.65, 3.6, 110.0, 1.25, 0.9, 0.9]
const TOSS := ["m_gore", 0.5, 3.4, 80.0, 1.1, 1.4, 0.8]
const OX_R := ["m_swipe", 0.5, 3.5, 130.0, 0.9, 1.0, 0.45]
const BLADE_R := ["m_swipe", 0.34, 3.2, 140.0, 0.8, 1.3, 0.24]
const BLADE_L := ["m_sweep", 0.24, 3.2, 140.0, 0.8, 1.3, 0.24]
const THRUST := ["m_gore", 0.42, 3.1, 45.0, 1.0, 1.6, 0.6]
const TORCH_BUTT := ["m_sweep", 0.45, 2.6, 110.0, 1.1, 0.7, 0.6]
const PAW := ["m_sweep", 0.6, 5.0, 130.0, 0.95, 1.6, 0.5]

static var _packs := {} # whom they hunt -> [Zombie]: those near enough, nearest first
static var _packed := -1.0
static var _heart := {} # net id -> until when a howl has put heart into it

var act := 0
var _rush_from := Vector3.ZERO
var _rush_to := Vector3.ZERO
var _c := PackedFloat32Array([5.0, 9.0, 12.0, 7.0, 8.0, 10.0])
var _out := false # the Crawler's crew; and whether the Quartermistress has lost her temper
var _dashes := 0
var _gone_off := false
var _prey := 0
var _blow: Array = []
var _next: Array = []
var _hit_in := -1.0
var _stepped := 0.0
var _stung := -9.0 # when it was last struck
var _hop_at := 0.0
var _go := Vector3.ZERO
var _beat := 0.0
var _place := 0
var _loose := 0.0 # how long it has been waiting its turn


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(1.0, 3.2)
	cooldown_b = randf_range(1.5, 4.5)


func start(z: Zombie) -> void:
	if kind == "marshal_karrag":
		phase = "enter"
		left = 3.0
		_show(z, "m_roar", true)
	elif kind == "land_crawler":
		z._visual.set_meta("aim", 0.0)


# --- Blows it takes ---------------------------------------------------------------------------------------------------------

## How much of a blow lands (Zombie.take_damage).
func absorb(z: Zombie, amount: float, from_dir: Vector3) -> float:
	if amount > 5000.0:
		return amount
	_stung = z.world.now
	match kind:
		"boar_bulwark":
			if phase in ["vent", "valve"]:
				return amount * VENT_MORE
			var away := -from_dir
			away.y = 0.0
			if away.length_squared() > 0.001 and Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)).dot(away.normalized()) > 0.25 and z._stun <= 0.0:
				z.world.sfx_at("block", z.position, -4.0)
				return amount * SHIELD_TAKES
		"ox_breacher":
			if phase == "after" and z._current_anim == "m_sink":
				return amount * GIDDY_MORE
		"marshal_karrag":
			if phase in ["enter", "change"]:
				z.world.sfx_at("block", z.position, -3.0)
				return 0.0
			if phase == "valve": # his suit is open
				return amount * VENT_MORE
	return amount


func interrupt(z: Zombie) -> void:
	if kind in FIXED or kind == "marshal_karrag" or phase == "":
		return
	phase = ""
	_next.clear()
	z.mesenlla_warning = false
	_show(z, "")
	MistSeal.break_from(z.world, z.net_id)


func after(z: Zombie) -> void:
	if phase == "" and kind in FerralModels.BEASTS and kind != "marshal_karrag":
		_show(z, "m_swipe" if z._attack_left > 0.0 else "", z.mesenlla_warning)


func on_death(z: Zombie) -> void:
	var war := z.world.astra_war as TornadaWar
	if kind == "weasel_sapper" and not _gone_off:
		MistSeal.cast(z, _ground(z, z.position), KEG_FALLEN, KEG_LATE, z._damage * 0.6, 0.0, MistSeal.Style.BOMB)
	_heart.erase(z.net_id)
	if war == null:
		return
	match kind:
		"ferral_pylon": war.ward_broken(z)
		"overture_boiler": war.boiler_broken(z)
		"marshal_karrag": war.marshal_fell()


# --- The pack ----------------------------------------------------------------------------------------------------------------

static func _count_packs(w: World) -> void:
	if w.now >= _packed and w.now < _packed + 0.35:
		return
	_packed = w.now
	_packs.clear()
	for o: Zombie in w.zombies:
		if o.is_alive() and o.mesenlla_mind is FerralMind and o.type_id in PACK:
			var who := (o.mesenlla_mind as FerralMind)._prey
			if who == 0:
				continue
			if not _packs.has(who):
				_packs[who] = []
			_packs[who].append(o)
	for who: int in _packs:
		var t := instance_from_id(who) as Target
		if t == null:
			continue
		var at := t.global_position
		(_packs[who] as Array).sort_custom(func(a: Zombie, b: Zombie) -> bool:
			return a.position.distance_squared_to(at) - (40.0 if a.type_id == "boar_bulwark" else 0.0) - (90.0 if a.mesenlla_mind.phase != "" else 0.0) < b.position.distance_squared_to(at) - (40.0 if b.type_id == "boar_bulwark" else 0.0) - (90.0 if b.mesenlla_mind.phase != "" else 0.0))


## Whether it is its turn to come in at `target`.
func _my_turn(z: Zombie, target: Target) -> bool:
	_count_packs(z.world)
	var pack: Array = _packs.get(target.get_instance_id(), [])
	var i := pack.find(z)
	_place = maxi(0, i)
	if i < 0 or not (target is Player or target is Avatar):
		return true
	return i < mini(COME_IN_MOST, COME_IN + pack.size() / 3) or _loose > 7.0


func _pace(z: Zombie) -> float:
	return z._speed * (HEART_SPEED if float(_heart.get(z.net_id, -1.0)) > z.world.now else 1.0)


## A step toward `to`, looking at `look`: how it goes round you.
func _drift(z: Zombie, to: Vector3, look: Vector3, pace: float, delta: float) -> void:
	var d := (to - z.position) * Vector3(1, 0, 1)
	var speed := minf(pace * (0.5 if z._slow > 0.0 else 1.0), d.length() * 4.0)
	z.velocity = d.normalized() * speed * z._tick_every if d.length() > 0.15 else Vector3.ZERO
	z.move_and_slide()
	z.velocity /= maxf(1.0, z._tick_every)
	z.position.y = z.world.ground_at(z.position)
	_face(z, look, delta, 6.0)


## Not its turn: round to its place, out of reach, and behind you if it can.
func _prowl(z: Zombie, target: Target, delta: float, near := 6.0) -> void:
	_loose += delta
	var look := target.look_direction() if target is Player or target is Avatar else Vector3.BACK
	var a := atan2(look.x, look.z) + float(PLACES[_place % PLACES.size()]) + sin(z.world.now * 0.4 + z.net_id) * 0.3
	var far := near + (_place % 3) * 1.3
	var at := target.global_position + Vector3(sin(a), 0, cos(a)) * far
	# Round, not across: never nearer than it stands.
	var from := (z.position - target.global_position) * Vector3(1, 0, 1)
	var now_a := atan2(from.x, from.z)
	var turn := clampf(angle_difference(now_a, a), -0.9, 0.9)
	at = target.global_position + Vector3(sin(now_a + turn), 0, cos(now_a + turn)) * lerpf(from.length(), far, 0.4)
	var grid := z.world.grid
	if grid.is_free(grid.to_cell(at)) and grid.line_is_open(z.position, at):
		_drift(z, at, target.global_position, _pace(z) * 0.72, delta)
	else:
		_drift(z, z.position + from.normalized() * (0.8 if from.length() < near else -0.8), target.global_position, _pace(z) * 0.5, delta)


# --- Blows it gives ----------------------------------------------------------------------------------------------------------

## One blow after another (CLAW_R and the rest), as long as there is somebody to land them on.
func _begin(z: Zombie, blows: Array) -> void:
	_next = blows.duplicate()
	_loose = 0.0
	_wind(z)


func _wind(z: Zombie) -> void:
	_blow = _next.pop_front()
	phase = "wind"
	left = float(_blow[1])
	_show(z, _blow[0], true)


func _hit(z: Zombie, reach: float, wide: float, power: float, burn := 0.0) -> bool:
	var any := false
	var ahead := Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
	for p: Target in z.world.players:
		if p.dead or absf(p.global_position.y - z.position.y) > maxf(2.4, reach * 0.6):
			continue
		var to := (p.global_position - z.position) * Vector3(1, 0, 1)
		if to.length() > reach + 0.35 or (to.length() > 0.7 and rad_to_deg(ahead.angle_to(to)) > wide * 0.5):
			continue
		p.hurt(z._damage * power, z.position, z)
		if burn > 0.0:
			p.ignite(burn)
		any = true
	return any


## True while a blow of its own has it.
func _fighting(z: Zombie, target: Target, delta: float, turn := 7.0) -> bool:
	match phase:
		"wind":
			left -= delta
			_still(z)
			if left > 0.12: # and then it is committed
				_face(z, target.global_position, delta, turn)
			if left <= 0.0:
				phase = "blow"
				left = float(_blow[6]) + 0.12
				_hit_in = 0.07
				_stepped = float(_blow[5])
				_show(z, _blow[0], false)
				z.world.sfx_at("swing", z.position, 0.0)
			return true
		"blow":
			left -= delta
			if _stepped > 0.0:
				var on := minf(_stepped, delta * float(_blow[5]) / 0.13)
				_stepped -= on
				var close := (target.global_position - z.position) * Vector3(1, 0, 1)
				z.velocity = Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * (on / maxf(delta, 0.001) if close.length() > (1.6 if kind != "ox_breacher" else 2.0) else 0.0)
				z.move_and_slide()
				z.position.y = z.world.ground_at(z.position)
			else:
				_still(z)
			if _hit_in > 0.0:
				_hit_in -= delta
				if _hit_in <= 0.0 and _hit(z, _blow[2], _blow[3], _blow[4]):
					z.world.sfx_at("attack", z.position, 0.0)
			if left <= 0.0:
				if not _next.is_empty() and target.global_position.distance_to(z.position) < float(_next[0][2]) + 2.2 and not target.dead:
					_wind(z)
				else:
					_next.clear()
					phase = ""
					_show(z, "")
			return true
		"crouch": # and through the air
			left -= delta
			_still(z)
			_face(z, _go, delta, 12.0)
			if left <= 0.0:
				phase = "fly"
				left = _beat
				_show(z, "m_lunge", false)
			return true
		"fly":
			left -= delta
			var on := (_go - z.position) * Vector3(1, 0, 1)
			z.velocity = on / maxf(left + delta, 0.03)
			z.velocity = z.velocity.limit_length(34.0)
			z.move_and_slide()
			z.position.y = z.world.ground_at(z.position)
			if left <= 0.0:
				phase = "land"
				left = 0.45
				_still(z)
				z.world.fx_dust(z.position, 0.8 if kind != "marshal_karrag" else 4.0)
			return true
		"land":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
				if kind != "marshal_karrag" and target.global_position.distance_to(z.position) < 3.2 and randf() < 0.6:
					_begin(z, [CLAW_L, BITE])
			return true
		"hop":
			left -= delta
			z.velocity = _go
			z.move_and_slide()
			z.position.y = z.world.ground_at(z.position)
			if left <= 0.0:
				phase = "rest"
				left = 0.2
			return true
		"rest":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
		"breath_in":
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, turn)
			if left <= 0.0:
				phase = "breath"
				left = _beat
				_hit_in = 0.0
				_show(z, "m_breath", false)
				z.world.sfx_at("fire_breath", z.position, 5.0 if kind != "badger_engineer" else 1.0)
			return true
		"breath":
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, 1.5)
			_hit_in -= delta
			if _hit_in <= 0.0:
				_hit_in = 0.22
				_hit(z, _go.x, _go.y, _go.z, 1.6)
			if left <= 0.0:
				phase = "rest"
				left = 0.5
				_show(z, "")
			return true
	return false


## Down on whoever it is, from where it stands: the ring shows where.
func _pounce(z: Zombie, at: Vector3, tell_: float, air: float, reach: float, power: float, style: int) -> void:
	var way := (at - z.position) * Vector3(1, 0, 1)
	_go = z.position + way * maxf(0.0, 1.0 - 0.9 / maxf(way.length(), 0.9))
	phase = "crouch"
	left = tell_
	_beat = air
	_show(z, "m_lunge", true)
	MistSeal.cast(z, _ground(z, _go), reach, tell_ + air, z._damage * power, 0.0, style)


## Out of the way, or back out of reach.
func _hop(z: Zombie, way: Vector3, far: float, secs := 0.4) -> bool:
	var dir := _back_way(z, way)
	if dir == Vector3.ZERO:
		return false
	_go = dir * far / secs
	phase = "hop"
	left = secs
	_hop_at = z.world.now + HOP_EVERY * randf_range(0.8, 1.4)
	_show(z, "m_spring", false)
	return true


func _breathe(z: Zombie, tell_: float, secs: float, reach: float, wide: float, power: float) -> void:
	phase = "breath_in"
	left = tell_
	_beat = secs
	_go = Vector3(reach, wide, power)
	_show(z, "m_breath", true)


# --- Each of them -------------------------------------------------------------------------------------------------------------

func tick(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	_prey = target.get_instance_id() if dist < 26.0 else 0
	match kind:
		"ferral_pylon", "overture_boiler":
			_still(z)
			return true
		"ferral_gun": return _gun(z, delta)
		"iron_rook": return _rook(z, target)
		"weasel_sapper": return _weasel(z, target, dist, delta)
		"hare_marksman": return _hare(z, target, dist, delta)
		"land_crawler": return _crawler(z, target, dist, delta)
		"quartermistress": return _mistress(z, target, dist, delta)
		"marshal_karrag": return _marshal(z, target, dist, delta)
	if _fighting(z, target, delta, 5.0 if kind == "ox_breacher" else 8.0):
		return true
	var busy := false
	match kind:
		"hyena_grenadier": busy = _hyena(z, target, dist, delta)
		"boar_bulwark": busy = _boar(z, target, dist, delta)
		"badger_engineer": busy = _badger(z, target, dist, delta)
		"ox_breacher": busy = _ox(z, target, dist, delta)
		"wolf_reaver": busy = _wolf(z, target, dist, delta)
	if busy or not z._sees or not _level(z, target) or dist > 9.0:
		return busy
	# At grips: in, if it is its turn; and if not, round.
	if not _my_turn(z, target):
		_prowl(z, target, delta)
		return true
	var reach := 3.3 if kind == "ox_breacher" else 2.8
	if dist < reach:
		if z.world.attack_open(z, target):
			_begin(z, _combo())
		else: # somebody else has the opening: a step back, and round
			_prowl(z, target, delta, 3.9)
		return true
	if z.world.grid.line_is_open(z.position, target.global_position):
		_drift(z, target.global_position, target.global_position, _pace(z) * 1.1, delta)
		return true
	return false


func _combo() -> Array:
	match kind:
		"hyena_grenadier": return [[CLAW_R, CLAW_L], [CLAW_R, CLAW_L, BITE], [BITE]].pick_random()
		"boar_bulwark": return [[BASH, CLUB], [CLUB, BASH], [CLUB, FISTS]].pick_random()
		"ox_breacher": return [[OX_R, FISTS], [TOSS], [OX_R, TOSS]].pick_random()
		"wolf_reaver": return [[BLADE_R, BLADE_L, BLADE_R], [BLADE_R, BLADE_L, BITE], [BLADE_L, BITE]].pick_random()
	return [TORCH_BUTT]


## A blow it has just taken, and room to get out of the next one.
func _dodges(z: Zombie, target: Target, far: float) -> bool:
	if z.world.now - _stung > 0.25 or z.world.now < _hop_at:
		return false
	var away := (z.position - target.global_position) * Vector3(1, 0, 1)
	return _hop(z, away.rotated(Vector3.UP, [1.3, -1.3, 0.4, -0.4].pick_random()), far)


func _hyena(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta, 7.0, 0.5):
		return true
	if dist < 14.0 and _dodges(z, target, 3.6):
		return true
	if cooldown <= 0.0 and dist > BOMB_FAR.x and dist < BOMB_FAR.y and z.world.attack_open(z, target):
		var who := _mark(z, BOMB_FAR.y, 1.7)
		if who:
			cooldown = BOMB_EVERY * randf_range(0.85, 1.25)
			_tell(z, who.global_position, BOMB_TELL, "m_throw")
			z.world.sfx_at("hyena_laugh", z.position, 1.0)
			var going := who.velocity * Vector3(1, 0, 1)
			var side := (going.normalized() if going.length() > 1.0 else Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))).cross(Vector3.UP)
			for k in 3:
				var at: Vector3 = who.global_position + going * 0.45 * (1.0 if k > 0 else 0.0) + side * [0.0, 3.4, -3.4][k]
				MistSeal.cast(z, _ground(z, at), BOMB_REACH, BOMB_TELL + BOMB_AIR + k * 0.22, z._damage, 0.0, MistSeal.Style.BOMB)
			return true
	if cooldown_b <= 0.0 and dist > POUNCE.x and dist < POUNCE.y and _level(z, target, 1.8) and z._sees and z.world.attack_open(z, target) and z.world.grid.line_is_open(z.position, target.global_position):
		cooldown_b = POUNCE_EVERY * randf_range(0.8, 1.3)
		z.world.sfx_at("hyena_laugh", z.position, 3.0)
		_pounce(z, target.global_position + target.velocity * Vector3(0.35, 0, 0.35), POUNCE_TELL, POUNCE_AIR, POUNCE_REACH, 1.1, MistSeal.Style.POUNCE)
		return true
	if dist < 9.0 and dist > 4.5 and z._sees and fposmod(z.world.now + z.net_id * 1.7, 9.0) < 1.1 and not _my_turn(z, target): # it finds this very funny
		_still(z)
		_face(z, target.global_position, delta, 6.0)
		if z._current_anim != "m_howl":
			z.world.sfx_at("hyena_laugh", z.position, 0.0)
		_show(z, "m_howl")
		return true
	if z._current_anim == "m_howl":
		_show(z, "")
	return false


func _boar(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"vent": # its valves open: steam all round, and then nothing between it and you
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = "valve"
				left = VENT_TIME
				_show(z, "m_swell", false)
			return true
		"valve":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if cooldown <= 0.0 and dist < 7.0 and z.world.attack_open(z, target):
		cooldown = VENT_EVERY * randf_range(0.9, 1.25)
		phase = "vent"
		left = STEAM_TELL
		_show(z, "m_swell", true)
		z.world.sfx_at("steam_hiss", z.position, 2.0)
		MistSeal.cast(z, _ground(z, z.position), STEAM_REACH, STEAM_TELL, z._damage * 0.8, 0.0, MistSeal.Style.STEAM)
		return true
	_face(z, target.global_position, delta, 3.2)
	return false


func _hare(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"aim":
			left -= delta
			_still(z)
			_face(z, aim, delta, 12.0)
			if left <= 0.0:
				phase = "shot"
				left = 0.6
				_show(z, "m_sting", false)
				z.world.sfx_at("hare_shot", z.position, 4.0)
			return true
		"shot":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
				# Never twice from the same place.
				var side := (target.global_position - z.position).cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
				_hop(z, side, 4.0, 0.45)
			return true
	if _fighting(z, target, delta, 9.0):
		return true
	if dist < 3.0 and z._sees and _level(z, target) and z.world.attack_open(z, target):
		_begin(z, [THRUST])
		return true
	if dist < HARE_KEEP.x and z.world.now > _hop_at:
		if _hop(z, z.position - target.global_position, HARE_HOP, 0.55):
			cooldown = minf(cooldown, 0.5)
			return true
	if cooldown <= 0.0 and dist > 5.0:
		var who := _mark(z, SHOT_FAR, 1.8)
		if who:
			cooldown = SHOT_EVERY * randf_range(0.85, 1.3)
			phase = "aim"
			left = SHOT_WAIT
			aim = who.global_position
			_show(z, "m_cast", true)
			z.world.sfx_at("hare_cock", z.position, 0.0)
			var from := z.position + Vector3.UP * 1.62
			var goal := who.eye_position() - Vector3.UP * 0.35
			AstraBeam.shoot(z, from, from + (goal - from).normalized() * (from.distance_to(goal) + 14.0), SHOT_WAIT, 0.34, z._damage)
			return true
	if dist < HARE_KEEP.x:
		var way := _back_way(z, z.position - target.global_position)
		if way != Vector3.ZERO:
			var was := z.position
			_drift(z, z.position + way * 2.5, target.global_position, _pace(z), delta)
			_backed(z, was, _pace(z) * delta)
			return true
	if dist < HARE_KEEP.y and z._sees:
		_still(z)
		_face(z, target.global_position, delta, 5.0)
		return true
	return false


func _guns_near(z: Zombie) -> int:
	var n := 0
	for o: Zombie in z.world.zombies:
		if o.is_alive() and o.type_id == "ferral_gun" and o.position.distance_to(z.position) < 26.0:
			n += 1
	return n


func _badger(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"build":
			left -= delta
			_still(z)
			_face(z, aim, delta, 9.0)
			if left <= 0.0:
				phase = "after"
				left = 0.5
				_show(z, "")
				if _guns_near(z) < 3 and z.world.count_living() < Game.max_live_zombies() + 8:
					var at := _ground(z, aim)
					if z.world.spawn_zombie("ferral_gun", at):
						var gun: Zombie = z.world.zombies.back()
						gun.position = at
						gun.rotation.y = z.rotation.y
						gun.astra_march = z.astra_march
						z.world.fx_dust(at, 1.0)
			return true
		"mend":
			left -= delta
			_still(z)
			_face(z, aim, delta, 9.0)
			for o: Zombie in z.world.zombies:
				if o.is_alive() and o.type_id in ["ferral_pylon", "ferral_gun"] and o.position.distance_to(z.position) < 3.4 and o.hp < o.max_hp:
					o.hp = minf(o.max_hp, o.hp + o.max_hp * MEND * delta)
			if left <= 0.0:
				phase = ""
				_show(z, "")
				cooldown = randf_range(1.0, 2.5)
			return true
	if _busy(z, delta):
		return true
	_c[0] -= delta
	if _c[0] <= 0.0 and dist < TORCH_REACH - 1.0 and z._sees and _level(z, target) and z.world.attack_open(z, target):
		_c[0] = TORCH_EVERY * randf_range(0.85, 1.25)
		_breathe(z, TORCH_TELL, TORCH_TIME, TORCH_REACH, 30.0, 0.3)
		return true
	if cooldown_b <= 0.0 and dist < 26.0 and dist > 5.0 and _guns_near(z) < GUNS_EACH + z.world.players.size() / 2:
		var at := _ahead(z, 1.6)
		if z.world.grid.is_free(z.world.grid.to_cell(at)) and not TornadaLand.on_track(at):
			cooldown_b = BUILD_EVERY * randf_range(0.9, 1.3)
			phase = "build"
			left = BUILD_TIME
			aim = at
			_show(z, "m_paw", true)
			z.world.sfx_at("badger_build", z.position, 2.0)
			return true
	if cooldown <= 0.0 and dist > 4.0:
		for o: Zombie in z.world.zombies:
			if o.is_alive() and o.type_id == "ferral_pylon" and o.hp < o.max_hp * 0.96 and o.position.distance_to(z.position) < MEND_NEAR:
				if o.position.distance_to(z.position) > 3.0:
					_walk(z, o.position, z._speed * 1.2, delta)
				else:
					phase = "mend"
					left = 2.0
					aim = o.position
					_show(z, "m_paw", false)
					z.world.sfx_at("badger_build", z.position, 0.0)
				return true
	return false


func _weasel(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if phase == "fuse":
		left -= delta
		_still(z)
		if left <= 0.0:
			_gone_off = true
			z.next_hitter = -1
			z.take_damage(99999.0, Vector3.UP, 0.0, z.centre())
		return true
	if dist < FUSE_NEAR and _level(z, target):
		phase = "fuse"
		left = FUSE
		_show(z, "m_slam", true)
		z.world.sfx_at("weasel_fuse", z.position, 4.0)
		MistSeal.cast(z, _ground(z, z.position), KEG_REACH, FUSE - 0.05, z._damage, 0.0, MistSeal.Style.BOMB)
		return true
	if dist < 15.0 and z._sees and z.world.grid.line_is_open(z.position, target.global_position): # never straight at you
		var way := ((target.global_position - z.position) * Vector3(1, 0, 1)).normalized()
		var weave := way.rotated(Vector3.UP, sin(z.world.now * 4.2 + z.net_id) * lerpf(0.0, 0.95, clampf((dist - 2.5) / 5.0, 0.0, 1.0)))
		_step(z, z.position + weave * 3.0, _pace(z) * 1.1, delta, 12.0)
		return true
	return false


func _rush(z: Zombie, speed: float, delta: float, giddy: float, after_: float, past_wall := true) -> int:
	left -= delta
	var way := (_rush_to - _rush_from).normalized()
	var was := z.position
	z.velocity = way * speed * z._tick_every
	z.move_and_slide()
	z.velocity = way * speed
	z.position.y = z.world.ground_at(z.position)
	var met := was.distance_to(z.position) < speed * delta * 0.2
	if left > 0.0 and not met:
		return 0
	phase = "after"
	left = giddy if met and past_wall else after_
	_still(z)
	_show(z, "m_sink" if met and past_wall else "", false)
	if met:
		z.world.fx_dust(z.position + way * 1.2, 1.8)
		z.world.sfx_at("boulder_impact", z.position, 2.0)
	return 2 if met else 1


func _ox(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 9.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / RAM_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("ox_charge", z.position, 5.0)
			return true
		"charge":
			_rush(z, RAM_SPEED, delta, GIDDY, 0.7)
			return true
	if _busy(z, delta, 5.0, 0.8):
		return true
	if cooldown <= 0.0 and dist > RAM.x and dist < RAM.y and _level(z, target, 1.8) and z.world.attack_open(z, target) and _line(z, target, RAM_SPEED, RAM_WIDE, RAM_TELL, 5.0, 1.15, true):
		cooldown = RAM_EVERY * randf_range(0.85, 1.25)
		phase = "lower"
		left = RAM_TELL
		_show(z, "m_charge", true)
		z.world.sfx_at("ox_bellow", z.position, 4.0)
		return true
	return false


## Marks the line it will take, past whoever it is at. `walls`: it does not mind what stands at the end of it.
func _line(z: Zombie, target: Target, speed: float, wide: float, tell_: float, past: float, power: float, walls := false) -> bool:
	var way := Vector3(target.global_position.x - z.position.x, 0, target.global_position.z - z.position.z)
	var far := way.length() + past
	if not z.world.grid.line_is_open(z.position, target.global_position):
		return false
	way = way.normalized()
	while not walls and far > 5.0 and not z.world.grid.line_is_open(z.position, z.position + way * far):
		far -= 1.0
	_rush_from = z.position
	_rush_to = z.position + way * far
	var yaw := atan2(way.x, way.z)
	var step := wide * 1.35
	var n := 0
	while n * step < far:
		var at := z.position + way * (1.0 + n * step)
		if absf(z.world.ground_at(at) - z.position.y) > 2.6:
			break
		MistSeal.cast(z, _ground(z, at), wide, tell_ + (1.0 + n * step) / speed, z._damage * power, 0.0, MistSeal.Style.CHARGE, yaw)
		n += 1
	return true


func _wolf(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 11.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / RIDE_SPEED + 0.05
				_show(z, "m_charge", false)
			return true
		"charge":
			_rush(z, RIDE_SPEED, delta, 1.6, 0.15)
			return true
		"howl":
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, 3.0)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if _busy(z, delta, 9.0, 0.15):
		return true
	if dist < 12.0 and _dodges(z, target, 4.2):
		return true
	_c[1] -= delta
	if _c[1] <= 0.0 and dist < 24.0 and dist > 6.0 and z._sees:
		var near: Array[Zombie] = []
		for o: Zombie in z.world.zombies:
			if o.is_alive() and o != z and o.type_id in FerralModels.BEASTS and o.position.distance_to(z.position) < HEART_NEAR:
				near.append(o)
		if near.size() >= 2:
			_c[1] = HEART_EVERY * randf_range(0.9, 1.2)
			for o in near + ([z] as Array[Zombie]):
				_heart[o.net_id] = z.world.now + HEART_TIME
			phase = "howl"
			left = 1.3
			_show(z, "m_howl", false)
			z.world.sfx_at("howl", z.position, 5.0)
			return true
	if cooldown <= 0.0 and dist > RIDE.x and dist < RIDE.y and _level(z, target, 1.8) and z.world.attack_open(z, target) and _line(z, target, RIDE_SPEED, RIDE_WIDE, RIDE_TELL, 6.0, 1.0):
		cooldown = RIDE_EVERY * randf_range(0.85, 1.4)
		phase = "lower"
		left = RIDE_TELL
		_show(z, "m_charge", true)
		z.world.sfx_at("marrow_snarl", z.position, 3.0)
		return true
	if dist < 16.0 and z._sees and _level(z, target, 1.8) and not _my_turn(z, target): # round you at a run, until it has its line
		var from := (z.position - target.global_position) * Vector3(1, 0, 1)
		var a := atan2(from.x, from.z) + (0.5 if z.net_id % 2 == 0 else -0.5)
		var at := target.global_position + Vector3(sin(a), 0, cos(a)) * 10.0
		var grid := z.world.grid
		_loose += delta
		_walk(z, grid.to_world(grid.nearest_free(grid.to_cell(at))), _pace(z), delta, 7.0)
		return true
	return false


func _rook(z: Zombie, target: Target) -> bool:
	if cooldown <= 0.0 and Vector2(target.global_position.x - z.position.x, target.global_position.z - z.position.z).length() < DROP_NEAR and z._dive <= 0.0:
		cooldown = DROP_EVERY * randf_range(0.8, 1.4)
		z.world.sfx_at("rook_call", z.position, 0.0)
		MistSeal.cast(z, _ground(z, target.global_position + target.velocity * Vector3(0.4, 0, 0.4)), DROP_REACH, 1.15, z._damage * 0.9, 0.0, MistSeal.Style.BOMB)
	return false


func _gun(z: Zombie, delta: float) -> bool:
	_still(z)
	if phase == "aim":
		left -= delta
		_face(z, aim, delta, 5.0)
		if left <= 0.0:
			phase = "shot"
			left = 0.4
			_show(z, "m_throw", false)
			z.world.sfx_at("gun_burst", z.position, 2.0)
		return true
	if phase == "shot":
		left -= delta
		if left <= 0.0:
			phase = ""
			_show(z, "")
		return true
	var who := _mark(z, GUN_FAR, 1.2)
	if who == null:
		return true
	_face(z, who.global_position, delta, 3.2)
	if cooldown <= 0.0:
		cooldown = GUN_EVERY * randf_range(0.9, 1.2)
		phase = "aim"
		left = GUN_WAIT
		aim = who.global_position
		_show(z, "m_throw", true)
		var from := z.position + Vector3.UP * 1.15
		var goal := who.eye_position() - Vector3.UP * 0.5
		AstraBeam.shoot(z, from, from + (goal - from).normalized() * (from.distance_to(goal) + 6.0), GUN_WAIT, 0.3, z._damage)
	return true


# --- The two captains -------------------------------------------------------------------------------------------------------

func _crawler(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var turn := angle_difference(z.rotation.y, atan2(target.global_position.x - z.position.x, target.global_position.z - z.position.z))
	z._visual.set_meta("aim", turn)
	_c[0] -= delta
	if not _out and z.hp < z.max_hp * CREW_OUT:
		_out = true
		z.world.director.show_banner("[danger]Its crew gets out to fight[/danger]", 3.0)
		for one: String in ["boar_bulwark", "badger_engineer", "hyena_grenadier", "wolf_reaver"].slice(0, 2 + mini(2, z.world.players.size())):
			var at := z.world.spawn_point_near(z.position, 2.6, 5.5)
			if at != Vector3.INF and z.world.spawn_zombie(one, at):
				(z.world.zombies.back() as Zombie).astra_march = z.astra_march
	match phase:
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 5.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / RUN_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("crawler_run", z.position, 6.0)
			return true
		"charge":
			_rush(z, RUN_SPEED, delta, 1.2, 0.5, false)
			if phase == "after" and _dashes > 0: # and back over you
				_dashes -= 1
				if _line(z, target, RUN_SPEED, RUN_WIDE, 1.0, 4.0, 1.2):
					phase = "lower"
					left = 1.0
					_show(z, "m_charge", true)
			return true
	if _fighting(z, target, delta, 1.6):
		return true
	if _busy(z, delta, 0.8, 0.6):
		return true
	if _c[0] <= 0.0 and dist < MAW_REACH and absf(turn) < 0.7 and _level(z, target): # its throat
		_c[0] = MAW_EVERY * randf_range(0.85, 1.2)
		z.world.sfx_at("crawler_run", z.position, 2.0)
		_breathe(z, 0.9, 1.9, MAW_REACH, 44.0, 0.28)
		return true
	if cooldown <= 0.0 and dist > 6.0:
		var who := _mark(z, SHELL_FAR, 2.4)
		if who:
			cooldown = SHELL_EVERY * randf_range(0.85, 1.2) * (0.75 if _out else 1.0)
			_tell(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 4.0, 0.6, "m_throw")
			z.world.sfx_at("crawler_shell", z.position, 6.0)
			for k in SHELLS: # where you are, where you are going, and where you would turn back to
				var at: Vector3 = who.global_position + who.velocity * Vector3(1, 0, 1) * [0.0, 0.9, -0.5][k] + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.0 if k == 0 else 2.0)
				MistSeal.cast(z, _ground(z, at), SHELL_REACH, SHELL_TELL + 0.35 * k, z._damage * 0.9, 0.0, MistSeal.Style.SHELL)
			return true
	if cooldown_b <= 0.0 and dist > 4.0 and dist < 24.0 and _level(z, target, 1.6) and _line(z, target, RUN_SPEED, RUN_WIDE, 1.1, 5.0, 1.2):
		cooldown_b = RUN_EVERY * randf_range(0.85, 1.2)
		_dashes = 1 if _out else 0
		phase = "lower"
		left = 1.1
		_show(z, "m_charge", true)
		z.world.sfx_at("crawler_run", z.position, 3.0)
		return true
	return false


func _mistress(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	for k in 4:
		_c[k] -= delta
	match phase:
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 9.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / BEAR_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("ox_charge", z.position, 6.0)
			return true
		"charge":
			if _rush(z, BEAR_SPEED, delta, 2.0, 0.3) == 1 and target.global_position.distance_to(z.position) < 6.0:
				_stamp(z, 0.7) # and up on her hind legs at the end of it
			return true
		"guns": # shell after shell out of the arm
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, 2.0)
			if left <= 0.0:
				phase = "rest"
				left = 0.5
				_show(z, "")
			return true
	if _fighting(z, target, delta, 4.0):
		return true
	if _busy(z, delta, 3.0, 0.7):
		if phase == "after" and z._current_anim == "m_cast": # it goes off
			phase = "guns"
			left = 0.24 * CANNON_SHOTS
			_show(z, "m_sting", false)
		return true
	if not _out and z.hp < z.max_hp * RAGE:
		_out = true
		_tell(z, target.global_position, 1.8, "m_roar")
		z.world.sfx_at("mistress_voice", z.position, 9.0)
		z.world.director.show_banner("[danger]The Quartermistress has stopped counting[/danger]", 3.0)
		_c[2] = 0.0
		return true
	if _c[2] <= 0.0 and dist > 7.0 and dist < 26.0 and _level(z, target, 2.0) and _line(z, target, BEAR_SPEED, BEAR_WIDE, 1.0, 4.0, 1.1, true):
		_c[2] = BEAR_EVERY * (0.75 if _out else 1.3)
		phase = "lower"
		left = 1.0
		_show(z, "m_charge", true)
		z.world.sfx_at("mistress_voice", z.position, 6.0)
		return true
	if _c[0] <= 0.0 and dist < STAMP_REACH + 0.6:
		_c[0] = STAMP_EVERY * (0.7 if _out else 1.0)
		_stamp(z, 1.0)
		return true
	if dist < 5.4 and z._sees and z.world.attack_open(z, target) and cooldown_b <= 0.0:
		cooldown_b = 1.6
		_begin(z, [PAW, ["m_bite", 0.5, 4.6, 70.0, 1.1, 1.8, 0.7]] if _out else [PAW])
		return true
	if _c[1] <= 0.0 and z.world.count_living() < Game.max_live_zombies():
		_c[1] = HANDS_EVERY
		_tell(z, target.global_position, 1.2, "m_roar")
		z.world.sfx_at("horn_ferrals", z.position, 6.0)
		for k in 2 + z.world.players.size():
			var at := z.world.spawn_point_near(z.position, 4.0, 10.0)
			if at != Vector3.INF and z.world.spawn_zombie(["weasel_sapper", "hyena_grenadier", "boar_bulwark", "wolf_reaver"][k % 4], at):
				(z.world.zombies.back() as Zombie).astra_march = z.astra_march
		return true
	if cooldown <= 0.0 and dist > 4.0:
		var who := _mark(z, 38.0, 2.8)
		if who: # shell by shell, from her feet up to yours and past them; and once she is angry, three ways at once
			cooldown = CANNON_EVERY * randf_range(0.9, 1.25)
			_tell(z, who.global_position, 0.9, "m_cast")
			var way := (who.global_position - z.position) * Vector3(1, 0, 1)
			for fan: float in ([0.0, 0.42, -0.42] if _out else [0.0]):
				var on := way.normalized().rotated(Vector3.UP, fan)
				for k in CANNON_SHOTS:
					MistSeal.cast(z, _ground(z, z.position + on * lerpf(minf(5.0, way.length() * 0.5), way.length() + 3.5, k / (CANNON_SHOTS - 1.0))), CANNON_REACH, 0.95 + 0.24 * k, z._damage * 0.85, 0.0, MistSeal.Style.SHELL)
			z.world.sfx_at("mistress_cannon", z.position, 6.0)
			return true
	return false


func _stamp(z: Zombie, secs: float) -> void:
	_tell(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 3.0, secs, "m_slam")
	z.world.sfx_at("mistress_voice", z.position, 5.0)
	MistSeal.cast(z, _ground(z, _ahead(z, 1.4)), STAMP_REACH, secs + 0.1, z._damage * 1.1, 0.0, MistSeal.Style.QUAKE)


# --- Marshal Karrag -----------------------------------------------------------------------------------------------------------

func _marshal(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	for k in _c.size():
		_c[k] -= delta
	match phase:
		"enter", "change":
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, 2.0)
			if left <= 0.0:
				phase = ""
				_show(z, "", false)
			return true
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 14.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / HORN_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("ox_charge", z.position, 8.0)
			return true
		"charge":
			if act == 2 and fposmod(left, 0.16) < delta: # what he runs over burns
				MistSeal.cast(z, _ground(z, z.position), 1.9, 0.9, z._damage * 0.5, 0.0, MistSeal.Style.FIRE)
			if _rush(z, HORN_SPEED, delta, GIDDY + 0.6, 0.35) > 0:
				_dashes -= 1
				if phase == "after" and left > 1.0:
					_dashes = 0 # a wall ends it
				if _dashes <= 0:
					left = maxf(left, 1.2)
					if left < 2.0:
						_show(z, "")
			return true
		"valve":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			elif left < VALVES * 0.75 + 1.4 and z.mesenlla_warning:
				_show(z, "m_swell", false)
			return true
	var part := z.hp / maxf(1.0, z.max_hp)
	var now_act := 2 if part < ACT_THREE else 1 if part < ACT_TWO else 0
	if now_act > act:
		act = now_act
		phase = "change"
		left = CHANGE_TIME
		_next.clear()
		MistSeal.break_from(z.world, z.net_id)
		_show(z, "m_roar", true)
		z.world.sfx_at("karrag_voice", z.position, 9.0)
		_c[2] = 1.0
		_c[3] = 2.0
		_c[1] = 5.0
		_c[5] = 3.5
		var war := z.world.astra_war as TornadaWar
		if war:
			war.boss_act(act, z)
		return true
	if _fighting(z, target, delta, 4.5 if act < 2 else 6.0):
		return true
	if _busy(z, delta, 5.0, 0.4 if not _next.is_empty() else 0.65):
		if phase == "" and not _next.is_empty(): # one hammer blow leads to another
			if target.global_position.distance_to(z.position) < HAMMER_REACH + 5.0 and not target.dead:
				_hammer(z, target, _next.pop_front(), 0.62)
			else:
				_next.clear()
		return true
	if _dashes > 0:
		if _line(z, target, HORN_SPEED, HORN_WIDE, HORN_TELL * 0.85, 7.0, 1.05, true):
			phase = "lower"
			left = HORN_TELL * 0.85
			_show(z, "m_charge", true)
			return true
		_dashes = 0
	if act >= 1 and _c[3] <= 0.0 and dist < 17.0: # every valve at once: rings of steam, one outside another
		_c[3] = VALVES_EVERY * (0.85 if act == 2 else 1.0)
		phase = "valve"
		left = 1.1 + VALVES * 0.75 + 1.4
		_show(z, "m_swell", true)
		z.world.sfx_at("karrag_steam", z.position, 8.0)
		for ring in VALVES:
			var r := 3.0 + ring * 4.4
			var n := 1 if ring == 0 else 6 + ring * 5
			for k in n:
				var a := TAU * k / n + ring * 0.3
				var at := z.position + (Vector3.ZERO if ring == 0 else Vector3(sin(a), 0, cos(a)) * r)
				MistSeal.cast(z, _ground(z, at), 3.4 if ring == 0 else 2.3, 1.1 + ring * 0.75, z._damage * 0.75, 0.0, MistSeal.Style.STEAM)
		return true
	if act >= 1 and _c[2] <= 0.0:
		_c[2] = CALL_EVERY
		_tell(z, target.global_position, 1.2, "m_roar")
		z.world.sfx_at("horn_ferrals", z.position, 8.0)
		var war := z.world.astra_war as TornadaWar
		if war:
			war.train_sends(2 + z.world.players.size() + act)
		return true
	if _c[4] <= 0.0 and dist > 6.0 and dist < 20.0 and _level(z, target, 3.0): # all of him, from above
		_c[4] = LEAP_EVERY * (0.75 if act == 2 else 1.0) * randf_range(0.9, 1.2)
		z.world.sfx_at("karrag_voice", z.position, 7.0)
		_pounce(z, target.global_position + target.velocity * Vector3(0.5, 0, 0.5), 1.0, LEAP_AIR, LEAP_REACH, 1.2, MistSeal.Style.QUAKE)
		return true
	if act >= 1 and _c[5] <= 0.0 and dist < FURNACE_REACH and _level(z, target): # his furnace, by way of his mouth
		_c[5] = FURNACE_EVERY * randf_range(0.9, 1.2)
		z.world.sfx_at("karrag_steam", z.position, 5.0)
		_breathe(z, 1.0, FURNACE_TIME, FURNACE_REACH, 40.0, 0.24)
		return true
	if _c[1] <= 0.0 and dist > 7.0 and _level(z, target, 2.0) and _line(z, target, HORN_SPEED, HORN_WIDE, HORN_TELL, 7.0, 1.1, true):
		_c[1] = HORN_EVERY * randf_range(0.9, 1.15)
		_dashes = 3 if act == 2 else 1
		phase = "lower"
		left = HORN_TELL
		_show(z, "m_charge", true)
		z.world.sfx_at("karrag_voice", z.position, 6.0)
		return true
	if _c[0] <= 0.0 and dist > 5.0: # an order, and the train's guns see to it
		_c[0] = ORDER_EVERY * (0.8 if act > 0 else 1.0)
		_tell(z, target.global_position, 0.9, "m_cast")
		z.world.sfx_at("karrag_voice", z.position, 5.0)
		for p: Target in z.world.players:
			if p.dead or p.global_position.distance_to(z.position) > 60.0:
				continue
			for k in ORDER_SHELLS:
				var a := TAU * k / (ORDER_SHELLS - 1.0) + randf() * 0.6
				var at := p.global_position + (Vector3.ZERO if k == 0 else Vector3(sin(a), 0, cos(a)) * randf_range(3.6, 5.4))
				MistSeal.cast(z, _ground(z, at), 2.6, 1.4 + 0.2 * k, z._damage * 0.8, 0.0, MistSeal.Style.SHELL)
		return true
	if dist < HAMMER_REACH + 1.6 and cooldown_b <= 0.0 and _level(z, target, 4.0):
		cooldown_b = HAMMER_EVERY * (0.8 if act == 2 else 1.0)
		_next = [["m_swipe"], ["m_swipe", "m_slam"], ["m_swipe", "m_slam", "m_gore"]][act].duplicate() if randf() < 0.7 else ["m_slam"]
		_hammer(z, target, _next.pop_front(), 0.95)
		return true
	return false


## The hammer round, the hammer down, or the horn up: each with its own ring.
func _hammer(z: Zombie, target: Target, how: String, secs: float) -> void:
	_tell(z, target.global_position, secs, how)
	z.world.sfx_at("karrag_hammer", z.position, 5.0)
	match how:
		"m_slam": MistSeal.cast(z, _ground(z, _ahead(z, 3.2)), HAMMER_REACH, secs + 0.09, z._damage * 1.1, 0.0, MistSeal.Style.QUAKE)
		"m_gore": MistSeal.cast(z, _ground(z, _ahead(z, 3.8)), HAMMER_REACH * 0.8, secs + 0.09, z._damage * 1.15, 0.0, MistSeal.Style.SWEEP)
		_: MistSeal.cast(z, _ground(z, _ahead(z, 1.4)), HAMMER_REACH + 1.2, secs + 0.08, z._damage, 0.0, MistSeal.Style.SWEEP)

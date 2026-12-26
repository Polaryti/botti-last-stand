class_name FerralMind
extends LandMind
## What the Ferrals do (docs/TORNADA.md), worked out on the host or alone. None of it is magic: it is all thrown, fired,
## built or run into you, and all of it is shown before it comes.
##   hyena_grenadier  laughs, then throws three: where you are, and either side of where you are going.
##   boar_bulwark     nothing much gets past its shield from in front. Every so often it has to let off steam.
##   hare_marksman    a red thread, then the shot down it. Runs from whoever comes near.
##   badger_engineer  puts up guns, mends dampers and guns. Always the first to go for.
##   weasel_sapper    runs at you with a keg alight. It goes off where the Weasel falls, too.
##   ox_breacher      down a line, head first; if it meets a wall it stands there giddy.
##   otter_rider      line after line, and round you between one and the next.
##   iron_rook        stoops as every bird does, and lets a bomb go over you.
##   ferral_gun, ferral_pylon, overture_boiler   stand where they were put.
##   land_crawler     shells from afar, runs down whoever is in its way. Half broken, its crew get out and fight.
##   quartermistress  walks her fire up to you, and calls for more hands.
##   marshal_karrag   the boss: a hammer, a horn and a whistle; his suit opens its valves, and then it burns.

const KINDS := FerralModels.KINDS
const FIXED := ["ferral_gun", "ferral_pylon", "overture_boiler"]
const BOMB_EVERY := 5.0
const BOMB_FAR := Vector2(4.5, 22.0)
const BOMB_TELL := 0.6
const BOMB_AIR := 1.15
const BOMB_REACH := 2.3
const SHIELD_TAKES := 0.25 # of a blow from in front, while it is up
const VENT_EVERY := 8.0
const VENT_TIME := 2.6
const VENT_MORE := 1.3 # and of any blow while it lets off steam
const STEAM_REACH := 3.2
const STEAM_TELL := 1.0
const SHOT_EVERY := 4.6
const SHOT_WAIT := 1.4
const SHOT_FAR := 46.0
const HARE_KEEP := Vector2(9.0, 30.0)
const BUILD_EVERY := 13.0
const BUILD_TIME := 2.4
const GUNS_EACH := 1 # to a badger at once
const MEND := 0.045 # of its health a second
const MEND_NEAR := 14.0
const FUSE := 0.95
const FUSE_NEAR := 2.8
const KEG_REACH := 3.4
const KEG_FALLEN := 2.6 # and where it was killed first
const KEG_LATE := 0.9
const RAM_EVERY := 6.5
const RAM := Vector2(5.0, 24.0)
const RAM_TELL := 1.1
const RAM_SPEED := 13.0
const RAM_WIDE := 1.7
const GIDDY := 2.2
const RIDE_EVERY := 3.4
const RIDE := Vector2(6.0, 24.0)
const RIDE_TELL := 0.75
const RIDE_SPEED := 17.0
const RIDE_WIDE := 1.25
const DROP_EVERY := 6.0
const DROP_NEAR := 6.0
const DROP_REACH := 2.0
const GUN_EVERY := 2.6
const GUN_FAR := 27.0
const GUN_WAIT := 0.75
## The two captains.
const SHELL_EVERY := 5.2
const SHELL_FAR := 48.0
const SHELL_TELL := 1.55
const SHELL_REACH := 3.6
const RUN_EVERY := 11.0
const RUN_SPEED := 9.0
const RUN_WIDE := 2.3
const CREW_OUT := 0.45
const CANNON_EVERY := 4.8
const CANNON_SHOTS := 4
const CANNON_REACH := 2.5
const STAMP_EVERY := 7.0
const STAMP_REACH := 4.8
const HANDS_EVERY := 22.0
## The Marshal.
const ACT_TWO := 0.66
const ACT_THREE := 0.33
const HAMMER_EVERY := 3.6
const HAMMER_REACH := 5.0
const HORN_EVERY := 10.0
const HORN_SPEED := 21.0
const HORN_WIDE := 2.4
const HORN_TELL := 1.0
const ORDER_EVERY := 14.0
const ORDER_SHELLS := 5
const VALVES_EVERY := 13.0
const VALVES := 3 # rings of steam, one outside another
const CALL_EVERY := 24.0
const CHANGE_TIME := 2.6

var act := 0
var _rush_from := Vector3.ZERO
var _rush_to := Vector3.ZERO
var _c := PackedFloat32Array([5.0, 9.0, 12.0, 7.0])
var _round := randf() * TAU # which way an Otter goes round you
var _out := false # the Crawler's crew
var _dashes := 0
var _gone_off := false


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(1.2, 3.6)
	cooldown_b = randf_range(2.0, 5.0)


func start(z: Zombie) -> void:
	if kind == "marshal_karrag":
		phase = "enter"
		left = 3.0
		_show(z, "m_roar", true)
	elif kind == "land_crawler":
		z._visual.set_meta("aim", 0.0)


# --- Blows ------------------------------------------------------------------------------------------------------------------

## How much of a blow lands (Zombie.take_damage).
func absorb(z: Zombie, amount: float, from_dir: Vector3) -> float:
	if amount > 5000.0:
		return amount
	match kind:
		"boar_bulwark":
			if phase in ["vent", "valve"]:
				return amount * VENT_MORE
			var away := -from_dir
			away.y = 0.0
			if away.length_squared() > 0.001 and Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)).dot(away.normalized()) > 0.25 and z._stun <= 0.0:
				z.world.sfx_at("block", z.position, -4.0)
				return amount * SHIELD_TAKES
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
	z.mesenlla_warning = false
	_show(z, "")
	MistSeal.break_from(z.world, z.net_id)


func after(z: Zombie) -> void:
	if phase == "" and kind in ["hyena_grenadier", "boar_bulwark", "badger_engineer", "ox_breacher", "quartermistress"]:
		_show(z, "m_swipe" if z._attack_left > 0.0 else "", z.mesenlla_warning)


func on_death(z: Zombie) -> void:
	var war := z.world.astra_war as TornadaWar
	if kind == "weasel_sapper" and not _gone_off:
		MistSeal.cast(z, _ground(z, z.position), KEG_FALLEN, KEG_LATE, z._damage * 0.6, 0.0, MistSeal.Style.BOMB)
	if war == null:
		return
	match kind:
		"ferral_pylon": war.ward_broken(z)
		"overture_boiler": war.boiler_broken(z)
		"marshal_karrag": war.marshal_fell()


# --- Each of them -----------------------------------------------------------------------------------------------------------

func tick(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	match kind:
		"ferral_pylon", "overture_boiler":
			_still(z)
			return true
		"ferral_gun": return _gun(z, delta)
		"hyena_grenadier": return _hyena(z, target, dist, delta)
		"boar_bulwark": return _boar(z, target, dist, delta)
		"hare_marksman": return _hare(z, target, dist, delta)
		"badger_engineer": return _badger(z, target, dist, delta)
		"weasel_sapper": return _weasel(z, target, dist, delta)
		"ox_breacher": return _ox(z, target, dist, delta)
		"otter_rider": return _otter(z, target, dist, delta)
		"iron_rook": return _rook(z, target)
		"land_crawler": return _crawler(z, target, dist, delta)
		"quartermistress": return _mistress(z, target, dist, delta)
		"marshal_karrag": return _marshal(z, target, dist, delta)
	return false


func _hyena(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta, 7.0, 0.55):
		return true
	if cooldown <= 0.0 and dist > BOMB_FAR.x and dist < BOMB_FAR.y:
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
	if dist < 9.0 and dist > 4.0 and cooldown > 0.6: # it would rather not come nearer
		_still(z)
		_face(z, target.global_position, delta, 6.0)
		if z._sees and phase == "" and fposmod(z.world.now + z.net_id, 7.0) < 1.3:
			_show(z, "m_laugh")
		else:
			_show(z, "")
		return z._sees
	return false


func _boar(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"vent": # its valves open: steam all round, and then nothing between it and you
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = "valve"
				left = VENT_TIME
				_show(z, "m_vent", false)
			return true
		"valve":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if cooldown <= 0.0 and dist < 9.0:
		cooldown = VENT_EVERY * randf_range(0.9, 1.25)
		phase = "vent"
		left = STEAM_TELL
		_show(z, "m_vent", true)
		z.world.sfx_at("steam_hiss", z.position, 2.0)
		MistSeal.cast(z, _ground(z, z.position), STEAM_REACH, STEAM_TELL, z._damage * 0.8, 0.0, MistSeal.Style.STEAM)
		return true
	_face(z, target.global_position, delta, 2.6)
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
				_show(z, "m_shot", false)
				z.world.sfx_at("hare_shot", z.position, 4.0)
			return true
		"shot":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if cooldown <= 0.0 and dist > 5.0:
		var who := _mark(z, SHOT_FAR, 1.8)
		if who:
			cooldown = SHOT_EVERY * randf_range(0.85, 1.3)
			phase = "aim"
			left = SHOT_WAIT
			aim = who.global_position
			_show(z, "m_aim", true)
			z.world.sfx_at("hare_cock", z.position, 0.0)
			var from := z.position + Vector3.UP * 1.62
			var goal := who.eye_position() - Vector3.UP * 0.35
			AstraBeam.shoot(z, from, from + (goal - from).normalized() * (from.distance_to(goal) + 14.0), SHOT_WAIT, 0.34, z._damage)
			return true
	if dist < HARE_KEEP.x:
		var way := _back_way(z, z.position - target.global_position)
		if way != Vector3.ZERO:
			var was := z.position
			_step(z, z.position + way * 2.5, z._speed * 1.25, delta, 10.0)
			_backed(z, was, z._speed * 1.25 * delta)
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
	if cooldown_b <= 0.0 and dist < 26.0 and dist > 5.0 and _guns_near(z) < GUNS_EACH + z.world.players.size() / 2:
		var at := _ahead(z, 1.6)
		if z.world.grid.is_free(z.world.grid.to_cell(at)):
			cooldown_b = BUILD_EVERY * randf_range(0.9, 1.3)
			phase = "build"
			left = BUILD_TIME
			aim = at
			_show(z, "m_mend", true)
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
					_show(z, "m_mend", false)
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
	_show(z, "m_stag" if met and past_wall else "", false)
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
			_rush(z, RAM_SPEED, delta, GIDDY, 1.0)
			return true
	if _busy(z, delta, 5.0, 0.8):
		return true
	if cooldown <= 0.0 and dist > RAM.x and dist < RAM.y and _level(z, target, 1.8) and _line(z, target, RAM_SPEED, RAM_WIDE, RAM_TELL, 5.0, 1.15, true):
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


func _otter(z: Zombie, target: Target, dist: float, delta: float) -> bool:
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
			if _rush(z, RIDE_SPEED, delta, 1.8, 0.1) > 0:
				_round = atan2(z.position.x - target.global_position.x, z.position.z - target.global_position.z)
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if cooldown <= 0.0 and dist > RIDE.x and dist < RIDE.y and _level(z, target, 1.8) and _line(z, target, RIDE_SPEED, RIDE_WIDE, RIDE_TELL, 9.0, 1.0):
		cooldown = RIDE_EVERY * randf_range(0.85, 1.4)
		phase = "lower"
		left = RIDE_TELL
		_show(z, "m_charge", true)
		z.world.sfx_at("otter_rev", z.position, 3.0)
		return true
	# Round and round, at a gallop, until it sees its line.
	_round += delta * z._speed / 13.0
	var at := target.global_position + Vector3(sin(_round), 0, cos(_round)) * 13.0
	var cell := z.world.grid.nearest_free(z.world.grid.to_cell(at))
	_walk(z, z.world.grid.to_world(cell), z._speed, delta, 5.0)
	return true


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
	if not _out and z.hp < z.max_hp * CREW_OUT:
		_out = true
		z.world.director.show_banner("[danger]Its crew gets out to fight[/danger]", 3.0)
		for one: String in ["boar_bulwark", "badger_engineer", "hyena_grenadier"].slice(0, 1 + mini(2, z.world.players.size())):
			var at := z.world.spawn_point_near(z.position, 2.6, 5.5)
			if at != Vector3.INF and z.world.spawn_zombie(one, at):
				(z.world.zombies.back() as Zombie).astra_march = z.astra_march
	match phase:
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 4.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / RUN_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("crawler_run", z.position, 6.0)
			return true
		"charge":
			_rush(z, RUN_SPEED, delta, 1.4, 0.8, false)
			return true
	if _busy(z, delta, 0.8, 0.7):
		return true
	if cooldown <= 0.0 and dist > 6.0:
		var who := _mark(z, SHELL_FAR, 2.4)
		if who:
			cooldown = SHELL_EVERY * randf_range(0.85, 1.2) * (0.75 if _out else 1.0)
			_tell(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 4.0, 0.6, "m_throw")
			z.world.sfx_at("crawler_shell", z.position, 6.0)
			MistSeal.cast(z, _ground(z, who.global_position + who.velocity * Vector3(0.6, 0, 0.6)), SHELL_REACH, SHELL_TELL, z._damage, 0.0, MistSeal.Style.SHELL)
			return true
	if cooldown_b <= 0.0 and dist > 4.0 and dist < 22.0 and _level(z, target, 1.6) and _line(z, target, RUN_SPEED, RUN_WIDE, 1.2, 4.0, 1.2):
		cooldown_b = RUN_EVERY * randf_range(0.85, 1.2)
		phase = "lower"
		left = 1.2
		_show(z, "m_charge", true)
		z.world.sfx_at("crawler_run", z.position, 3.0)
		return true
	return false


func _mistress(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	for k in 2:
		_c[k] -= delta
	if _busy(z, delta, 3.0, 0.8):
		return true
	if _c[0] <= 0.0 and dist < STAMP_REACH + 0.6:
		_c[0] = STAMP_EVERY
		_tell(z, target.global_position, 1.15, "m_slam")
		z.world.sfx_at("mistress_voice", z.position, 5.0)
		MistSeal.cast(z, _ground(z, _ahead(z, 1.4)), STAMP_REACH, 1.25, z._damage * 1.1, 0.0, MistSeal.Style.QUAKE)
		return true
	if _c[1] <= 0.0 and z.world.count_living() < Game.max_live_zombies():
		_c[1] = HANDS_EVERY
		_tell(z, target.global_position, 1.2, "m_roar")
		z.world.sfx_at("horn_ferrals", z.position, 6.0)
		for k in 1 + z.world.players.size():
			var at := z.world.spawn_point_near(z.position, 4.0, 10.0)
			if at != Vector3.INF and z.world.spawn_zombie(["weasel_sapper", "hyena_grenadier", "boar_bulwark"][k % 3], at):
				(z.world.zombies.back() as Zombie).astra_march = z.astra_march
		return true
	if cooldown <= 0.0 and dist > 4.0:
		var who := _mark(z, 36.0, 2.8)
		if who: # shell by shell, from her feet up to yours and past them
			cooldown = CANNON_EVERY * randf_range(0.9, 1.25)
			_tell(z, who.global_position, 0.95, "m_aim")
			var way := (who.global_position - z.position) * Vector3(1, 0, 1)
			for k in CANNON_SHOTS:
				MistSeal.cast(z, _ground(z, z.position + way.normalized() * lerpf(minf(5.0, way.length() * 0.5), way.length() + 3.0, k / (CANNON_SHOTS - 1.0))), CANNON_REACH, 1.0 + 0.24 * k, z._damage * 0.85, 0.0, MistSeal.Style.SHELL)
			z.world.sfx_at("mistress_cannon", z.position, 6.0)
			return true
	return false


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
					left = maxf(left, 1.5)
					_show(z, "m_kneel" if left < 2.0 else "m_stag")
			return true
		"valve":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	var part := z.hp / maxf(1.0, z.max_hp)
	var now_act := 2 if part < ACT_THREE else 1 if part < ACT_TWO else 0
	if now_act > act:
		act = now_act
		phase = "change"
		left = CHANGE_TIME
		MistSeal.break_from(z.world, z.net_id)
		_show(z, "m_roar", true)
		z.world.sfx_at("karrag_voice", z.position, 9.0)
		_c[2] = 1.0
		_c[3] = 2.0
		_c[1] = 5.0
		var war := z.world.astra_war as TornadaWar
		if war:
			war.boss_act(act, z)
		return true
	if _busy(z, delta, 5.0, 0.65):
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
		_show(z, "m_roar", true)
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
			war.train_sends(1 + z.world.players.size() + act)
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
		_tell(z, target.global_position, 0.9, "m_aim")
		z.world.sfx_at("karrag_voice", z.position, 5.0)
		for p: Target in z.world.players:
			if p.dead or p.global_position.distance_to(z.position) > 60.0:
				continue
			for k in ORDER_SHELLS:
				var a := TAU * k / (ORDER_SHELLS - 1.0) + randf() * 0.6
				var at := p.global_position + (Vector3.ZERO if k == 0 else Vector3(sin(a), 0, cos(a)) * randf_range(3.6, 5.4))
				MistSeal.cast(z, _ground(z, at), 2.6, 1.45 + 0.2 * k, z._damage * 0.8, 0.0, MistSeal.Style.SHELL)
		return true
	if dist < HAMMER_REACH + 1.6 and cooldown_b <= 0.0 and _level(z, target, 4.0):
		cooldown_b = HAMMER_EVERY * (0.8 if act == 2 else 1.0)
		var over := randf() < 0.5
		_tell(z, target.global_position, 1.0, "m_slam" if over else "m_swipe")
		z.world.sfx_at("karrag_hammer", z.position, 5.0)
		if over:
			MistSeal.cast(z, _ground(z, _ahead(z, 3.2)), HAMMER_REACH, 1.08, z._damage * 1.1, 0.0, MistSeal.Style.QUAKE)
		else:
			MistSeal.cast(z, _ground(z, _ahead(z, 1.4)), HAMMER_REACH + 1.2, 1.05, z._damage, 0.0, MistSeal.Style.SWEEP)
		return true
	return false

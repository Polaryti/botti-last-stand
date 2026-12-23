class_name AstraMind
extends MesenllaMind
## What those who hold Astravale do (docs/ASTRAVALE.md), worked out on the host or alone. The state other
## phones see is Zombie._current_anim and its warning, as for every creature on these rigs; what they cannot
## tell from that (a shield broken, a Prism stepping apart, a Colossus climbing together) goes as a sign
## (Net.astra_sign, read back in `sign_shown`).
##   warden    walks up behind its shield, which takes SHIELD_KEEPS of what comes from in front until it has
##             taken SHIELD_HP; then it breaks, and the Warden reels. Plants it to send a wave along the ground.
##   lumen     keeps its distance, and burns a line it has drawn a second before (AstraBeam).
##   glasswing flies as every flock does; what it strikes, it shatters against.
##   prism     steps apart into three round whoever it fights: it is one of them, and only it casts a shadow.
##   cantor    never fights. It sings, and those broken near it stand up again.
##   colossus  slams, sweeps and throws what it is made of. Its joints take JOINT_MORE; the rest of it, little.
##   skyray    circles the flagship and burns lines across its deck.
##   ward_stone holds a region. It does nothing but stand there.
##   astrarch  the boss, in three acts (ACT_TWO, ACT_THREE of its health).

const KINDS := ["warden", "lumen", "glasswing", "prism", "cantor", "colossus", "skyray", "ward_stone", "astrarch"]
const SHIELD_HP := 70.0
const SHIELD_KEEPS := 0.9
const SHIELD_FRONT := 0.35 # how square to its front a blow must come to meet the shield
const REEL_TIME := 1.5
const WAVE_EVERY := 8.0
const WAVE_TELL := 0.75
const WAVE_STEP := 2.3
const WAVE_COUNT := 5
const LUMEN_EVERY := 3.1
const LUMEN_TELL := 1.0
const LUMEN_KEEP := Vector2(11.0, 24.0)
const LUMEN_REACH := 34.0
const LUMEN_WIDTH := 0.55
const SPLIT_EVERY := 9.0
const SPLIT_TIME := 6.0
const SPLIT_FAR := 4.6
const SONG_EVERY := 8.0
const SONG_TIME := 3.0
const SONG_REACH := 16.0
const SONG_RAISES := 2
const SONG_HP := 0.6 # of its health, for whoever is sung back up
const JOINT_MORE := 1.5
const STONE_KEEPS := 0.55 # of a blow anywhere else on a Colossus
const JOINT_REACH := 0.95
## Its joints, in its own frame at rest (AstraModels._build_colossus).
const JOINTS: Array[Vector3] = [Vector3(0, 3.05, 0.1), Vector3(0.1, 4.45, 1.1), Vector3(1.75, 4.7, 0), Vector3(-1.75, 4.7, 0), Vector3(1.87, 3.2, 0.2), Vector3(-1.87, 3.2, 0.2),
	Vector3(0.62, 2.35, 0), Vector3(-0.62, 2.35, 0), Vector3(0.62, 1.2, 0.2), Vector3(-0.62, 1.2, 0.2)]
const RISE_TIME := 2.6
const SMASH_RADIUS := 5.6
const SMASH_TELL := 1.05
const HURL_RADIUS := 2.8
const HURL_TELL := 1.25
const ARM_RADIUS := 4.4
const ARM_TELL := 0.75
const SKYRAY_ORBIT := 24.0
const SKYRAY_LAND := Vector2(11.0, 4.5) # over the land: how far round whoever it hunts, and how high
const SKYRAY_EVERY := 4.2
const SKYRAY_TELL := 1.35
## The Astrarch.
const ACT_TWO := 0.66
const ACT_THREE := 0.33
const STARS_EVERY := 5.4
const STARS_TELL := 1.25
const STARS_RADIUS := 2.5
const SWEEP_EVERY := 13.0
const SWEEP_TIME := 5.2
const SWEEP_SPEED := 0.62 # radians a second
const NOVA_EVERY := 26.0
const NOVA_TELL := 4.6
const NOVA_REACH := 40.0
const NOVA_POWER := 2.6 # of its damage, to whoever has no planet between them and it
const PLANET_FAR := 13.0
const FAN_EVERY := 4.2
const FAN_TELL := 1.0
const DASH_EVERY := 5.0
const DASH_TELL := 0.85
const DASH_SPEED := 26.0
const DASH_FAR := 22.0
const HURL_EVERY := 7.5
const BURST_EVERY := 14.0
const BURST_RADIUS := 9.0
const BURST_TELL := 1.8
const CHANGE_TIME := 3.0

var shield := SHIELD_HP
var raised := false # sung back up once already
var _pivot_at := Vector3.ZERO
var _act := 0
var _c := PackedFloat32Array([3.0, 8.0, 14.0, 5.0])
var _dash_from := Vector3.ZERO
var _dash_to := Vector3.ZERO
var _dashes := 0
var _home := Vector3.ZERO
var _spin := 1.0


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	_orbit = randf() * TAU
	if id == "cantor":
		cooldown = randf_range(4.0, 6.0)
	elif id == "prism":
		cooldown = randf_range(2.0, 4.0)
	elif id == "warden":
		cooldown = randf_range(5.0, 9.0)


## As it takes the field.
func start(z: Zombie) -> void:
	_home = z.position
	match kind:
		"colossus":
			phase = "rise"
			left = RISE_TIME
			_show(z, "m_sink")
			tell(z, "rise")
		"astrarch":
			phase = "enter"
			left = 4.0
			_show(z, "m_rise")
		"warden":
			shield = SHIELD_HP * Game.enemy_health()


## Something about `z` that its pose does not say, on every phone.
static func tell(z: Zombie, what: String, at := Vector3.ZERO) -> void:
	if Net.is_host():
		Net.astra_sign(z.net_id, what, at)
	sign_shown(z, what, at)


static func sign_shown(z: Zombie, what: String, at: Vector3) -> void:
	var root := z._visual
	if root == null:
		return
	match what:
		"rise":
			for n in root.find_children("*", "MeshInstance3D", true, false):
				if not n.has_meta("at") and not n.has_meta("fused"):
					n.set_meta("at", (n as MeshInstance3D).position)
			root.set_meta("rise", 0.0)
			AstraBeam.hear(z.world, "colossus_rise", z.position, 6.0)
		"bare":
			root.set_meta("bare", true)
			z.world.fx_ring(z.position + Vector3.UP * 0.9, 2.2, AstraModels.HEAT.lightened(0.3))
			AstraBeam.hear(z.world, "ward_break", z.position, 3.0)
		"struck":
			root.set_meta("struck", 1.0)
		"split":
			root.set_meta("images", {"at": at, "until": z.world.now + SPLIT_TIME})
			for n in 3:
				var place := at + Basis(Vector3.UP, TAU * n / 3.0) * (z.position - at)
				z.world.fx_ring(Vector3(place.x, z.position.y + 0.2, place.z), 1.5, Color(0.85, 0.75, 1.0))
			AstraBeam.hear(z.world, "prism_split", z.position, 2.0)
		"whole":
			root.set_meta("images", {})


# --- What a blow does to them ----------------------------------------------------------------------------

## How much of a blow lands (Zombie.take_damage asks before it counts).
func absorb(z: Zombie, amount: float, from_dir: Vector3, hit_pos: Vector3) -> float:
	match kind:
		"warden":
			if shield <= 0.0 or amount >= 5000.0:
				return amount
			var away := -from_dir
			away.y = 0.0
			var look := Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
			if away.length_squared() < 0.001 or look.dot(away.normalized()) < SHIELD_FRONT:
				return amount
			shield -= amount
			tell(z, "struck")
			z.world.sfx_at("ward_hit", z.position, -4.0)
			if shield <= 0.0:
				_break_shield(z)
			return amount * (1.0 - SHIELD_KEEPS)
		"colossus":
			if amount >= 5000.0:
				return amount
			if phase == "rise":
				return amount * 0.2
			var at := z.global_transform.affine_inverse() * hit_pos
			for j in JOINTS:
				if at.distance_to(j) < JOINT_REACH:
					return amount * JOINT_MORE
			return amount * STONE_KEEPS
		"astrarch":
			if phase in ["enter", "change"] and amount < 5000.0:
				return 0.0
	return amount


func _break_shield(z: Zombie) -> void:
	shield = 0.0
	tell(z, "bare")
	phase = "reel"
	left = REEL_TIME
	z._cancel_windup()
	_show(z, "m_stag")


func on_hurt(z: Zombie) -> void:
	if kind == "cantor" and phase == "song" and z.hp < z.max_hp * 0.45:
		phase = "" # struck hard enough, the song breaks off
		cooldown = SONG_EVERY
		_show(z, "")


func interrupt(z: Zombie) -> void:
	if kind in ["astrarch", "colossus", "skyray", "ward_stone"] or phase == "reel":
		return
	if phase != "":
		phase = ""
		_show(z, "")


func after(z: Zombie) -> void:
	if phase == "" and kind in ["warden", "prism"]:
		_show(z, "m_swipe" if z._attack_left > 0.0 else "", z.mesenlla_warning)


## A Glasswing's stoop done: whatever it struck, it goes to pieces against.
func on_dive(z: Zombie) -> void:
	if kind != "glasswing":
		return
	var struck_one := false
	for p: Target in z.world.players:
		if not p.dead and p.eye_position().distance_to(z.position) < 1.7:
			struck_one = true
	if struck_one:
		z.next_hitter = -1
		z.take_damage(9999.0, Vector3.UP, 0.0, z.centre())


func on_death(z: Zombie) -> void:
	var war := z.world.astra_war
	if war and kind in AstraWar.SUNG_BACK and not raised:
		war.fallen.append({"kind": kind, "at": z.position, "when": z.world.now})
	if war and kind == "ward_stone":
		war.ward_broken(z)


# --- Each of them -----------------------------------------------------------------------------------------

func tick(z: Zombie, target: Target, to: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	match kind:
		"warden": return _warden(z, target, dist, delta)
		"lumen": return _lumen(z, target, dist, delta)
		"prism": return _prism(z, target, dist, delta)
		"cantor": return _cantor(z, target, dist, delta)
		"colossus": return _colossus(z, target, dist, delta)
		"skyray": return _skyray(z, delta)
		"ward_stone":
			z.velocity = Vector3.ZERO
			return true
		"astrarch": return _astrarch(z, target, to, dist, delta)
	return false


func _warden(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"reel":
			left -= delta
			z.velocity = Vector3.ZERO
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
		"wave":
			left -= delta
			z.velocity = Vector3.ZERO
			if left > 0.35:
				_face(z, aim, delta, 5.0)
			elif not struck:
				struck = true
				z.mesenlla_warning = false
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if cooldown <= 0.0 and shield > 0.0 and z._sees and dist > 4.0 and dist < WAVE_STEP * WAVE_COUNT + 1.0:
		cooldown = WAVE_EVERY * randf_range(0.8, 1.25)
		phase = "wave"
		struck = false
		left = WAVE_TELL + 0.35
		aim = target.global_position
		_show(z, "m_slam", true)
		var line := Vector3(aim.x - z.position.x, 0, aim.z - z.position.z).normalized()
		for k in WAVE_COUNT:
			var at := z.position + line * (1.6 + WAVE_STEP * k)
			MistSeal.cast(z, _ground(z, at), 1.5, WAVE_TELL + 0.11 * k, z._damage * 0.9, 0.0, MistSeal.Style.WARDWAVE, atan2(line.x, line.z))
		return true
	return false


func _lumen(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var bow := z.position + Vector3.UP * 1.95
	if phase == "draw":
		left -= delta
		z.velocity = Vector3.ZERO
		_face(z, aim, delta, 10.0)
		if left <= 0.0 and not struck:
			struck = true
			left = 0.45
			z.mesenlla_warning = false
		elif left <= 0.0:
			phase = ""
			_show(z, "")
		return true
	if cooldown <= 0.0 and z._sees and dist < LUMEN_REACH - 4.0 and z.world.has_line_of_sight(bow, target.eye_position()):
		phase = "draw"
		struck = false
		left = LUMEN_TELL
		cooldown = LUMEN_EVERY * randf_range(0.85, 1.3)
		aim = target.global_position + target.velocity * 0.12
		_show(z, "m_cast", true)
		var goal := aim + Vector3.UP * 0.95
		AstraBeam.shoot(z, bow, bow + (goal - bow).normalized() * LUMEN_REACH, LUMEN_TELL, LUMEN_WIDTH, z._damage)
		return true
	# It keeps its distance; from any nearer it backs away, and it closes when it cannot see.
	var away := z.position - target.global_position
	away.y = 0.0
	if dist < LUMEN_KEEP.x:
		var back := _back_way(z, away)
		var was := z.position
		z.velocity = back * z._speed * z._tick_every
		z.move_and_slide()
		z.velocity /= maxf(1.0, z._tick_every)
		z.position.y = z.world.ground_at(z.position)
		_backed(z, was, z._speed * delta)
		_face(z, target.global_position, delta, 7.0)
		return true
	if dist < LUMEN_KEEP.y and z._sees:
		var side := away.normalized().cross(Vector3.UP) * (1.0 if int(z.net_id) % 2 == 0 else -1.0)
		var step := z.position + side * 0.9
		z.velocity = Vector3.ZERO
		if z.world.terrain.is_walkable(step.x, step.z) and z.world.grid.is_free(z.world.grid.to_cell(step)):
			z.velocity = side * z._speed * 0.45 * z._tick_every
			z.move_and_slide()
			z.velocity /= maxf(1.0, z._tick_every)
			z.position.y = z.world.ground_at(z.position)
		_face(z, target.global_position, delta, 7.0)
		return true
	return false


func _prism(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if phase == "step":
		left -= delta
		z.velocity = Vector3.ZERO
		if left <= 0.0:
			# Apart, into three round whoever it fights; it is one of them, chance says which.
			var at := target.global_position
			var from := z.position - at
			from.y = 0.0
			from = (from.normalized() if from.length() > 0.2 else Vector3.FORWARD) * SPLIT_FAR
			var first := randi() % 3
			for k in 3:
				var there := at + from.rotated(Vector3.UP, TAU * ((first + k) % 3) / 3.0)
				if z.world.grid.is_free(z.world.grid.to_cell(there)) and z.world.terrain.is_walkable(there.x, there.z):
					z.position = _ground(z, there)
					break
			tell(z, "split", at)
			phase = ""
			_show(z, "")
		return true
	if cooldown <= 0.0 and z._sees and dist < 9.0:
		cooldown = SPLIT_EVERY * randf_range(0.9, 1.3)
		phase = "step"
		left = 0.4
		_show(z, "m_blink")
		return true
	return false


func _cantor(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var war := z.world.astra_war
	if phase == "song":
		left -= delta
		z.velocity = Vector3.ZERO
		if left <= 0.0:
			phase = ""
			_show(z, "")
			if war:
				war.sing_back(z, SONG_REACH, SONG_RAISES)
		return true
	if cooldown <= 0.0 and war and war.broken_near(z.position, SONG_REACH) > 0:
		phase = "song"
		left = SONG_TIME
		cooldown = SONG_EVERY
		_show(z, "m_song")
		z.world.sfx_at("cantor_song", z.position, 4.0)
		return true
	var away := z.position - target.global_position
	away.y = 0.0
	z.velocity = Vector3.ZERO
	if dist < 13.0:
		var back := _back_way(z, away)
		var was := z.position
		z.velocity = back * z._speed * z._tick_every
		z.move_and_slide()
		z.velocity /= maxf(1.0, z._tick_every)
		z.position.y = z.world.ground_at(z.position)
		_backed(z, was, z._speed * delta)
	_face(z, target.global_position, delta, 4.0)
	return true # (it never fights)


func _colossus(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if phase == "":
		if z.hp < z.max_hp * 0.5 and not enraged:
			enraged = true
			phase = "kneel"
			left = 2.6
			_show(z, "m_stag")
			z.world.sfx_at("colossus_groan", z.position, 6.0)
		elif cooldown <= 0.0 and z._sees and dist < SMASH_RADIUS - 0.6:
			phase = "act"
			left = SMASH_TELL + 0.55
			cooldown = 4.6 if enraged else 6.2
			_show(z, "m_slam", true)
			var ahead := z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 1.8
			MistSeal.cast(z, _ground(z, ahead), SMASH_RADIUS, SMASH_TELL, z._damage * 1.3, 0.0, MistSeal.Style.QUAKE)
		elif cooldown_b <= 0.0 and z._sees and dist < ARM_RADIUS + 1.0:
			phase = "act"
			left = ARM_TELL + 0.5
			cooldown_b = 5.0
			_show(z, "m_sweep", true)
			MistSeal.cast(z, _ground(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 3.0), ARM_RADIUS, ARM_TELL, z._damage, 0.0, MistSeal.Style.BASH)
		elif cooldown_b <= 0.0 and z._sees and dist > 7.0 and dist < 30.0:
			phase = "act"
			left = 1.2
			cooldown_b = 5.5 if enraged else 7.5
			_show(z, "m_throw", true)
			MistSeal.cast(z, _ground(z, target.global_position + target.velocity * 0.45), HURL_RADIUS, HURL_TELL, z._damage, 0.0, MistSeal.Style.BOULDER)
	if phase == "":
		return false
	left -= delta
	z.velocity = Vector3.ZERO
	if phase == "act":
		if left > 0.55:
			_face(z, target.global_position, delta, 2.0)
		elif z.mesenlla_warning:
			z.mesenlla_warning = false
	if left <= 0.0:
		phase = ""
		_show(z, "")
	return true


## Round the flagship, a little above its deck, burning a line across it each time it steadies; or, come
## with a strike, round whoever it hunts on the land.
func _skyray(z: Zombie, delta: float) -> bool:
	var war := z.world.astra_war
	if war == null or war.flagship == null:
		return true
	var ship := war.flagship.deck_transform()
	_orbit += delta * (0.34 if phase == "" else 0.1)
	var prey := z.world.nearest_player(z.position)
	var ashore := war.phase != AstraWar.Phase.FLIGHT
	var carried := Vector3.ZERO if ashore else war.flagship.velocity
	var goal := ship.origin + Vector3(cos(_orbit), 0, sin(_orbit)) * SKYRAY_ORBIT + Vector3.UP * (5.0 + sin(_orbit * 1.7) * 3.0)
	if ashore:
		var hunted := prey != null and z.astra_march >= 0 and prey.global_position.distance_to(war.standard_at(z.astra_march)) < 60.0
		var round_what := prey.global_position if hunted or (prey and z.astra_march < 0) else war.standard_at(maxi(z.astra_march, 0))
		goal = round_what + Vector3(cos(_orbit), 0, sin(_orbit)) * SKYRAY_LAND.x
		goal.y = maxf(round_what.y, z.world.ground_at(goal)) + SKYRAY_LAND.y + sin(_orbit * 1.7) * 2.0
		if not hunted and z.astra_march >= 0:
			prey = null
	var to := goal - z.position
	z.velocity = to.limit_length(maxf(z._speed, carried.length() + 6.0))
	z.position += z.velocity * delta
	if phase == "draw":
		left -= delta
		_face(z, aim, delta, 4.0)
		if left <= 0.0:
			phase = ""
			_show(z, "")
		return true
	var ahead := Vector3(-sin(_orbit), 0, cos(_orbit))
	_face(z, z.position + ahead, delta, 2.5)
	if prey and cooldown <= 0.0 and to.length() < 8.0:
		cooldown = SKYRAY_EVERY * randf_range(0.85, 1.2)
		phase = "draw"
		left = SKYRAY_TELL + 0.3
		aim = prey.global_position
		_show(z, "m_cast", true)
		# The ship carries deck and mark along together, so the line is laid where the deck will be.
		var lead := carried * SKYRAY_TELL
		var goal_at := aim + lead + Vector3.UP * 0.6
		var from := z.position + Vector3.DOWN * 0.4 + lead * 0.6
		AstraBeam.shoot(z, from, goal_at + (goal_at - from).normalized() * 3.0, SKYRAY_TELL, 0.9, z._damage)
	return true


# --- The Astrarch ------------------------------------------------------------------------------------------

func _astrarch(z: Zombie, target: Target, to: Vector3, dist: float, delta: float) -> bool:
	var war := z.world.astra_war
	for i in _c.size():
		_c[i] -= delta
	var act := 0 if z.hp > z.max_hp * ACT_TWO else 1 if z.hp > z.max_hp * ACT_THREE else 2
	if act != _act and phase not in ["enter", "change"]:
		_act = act
		phase = "change"
		left = CHANGE_TIME
		MistSeal.break_from(z.world, z.net_id)
		_show(z, "m_stag")
		_c = PackedFloat32Array([2.0, 5.0, 9.0, 4.0])
		if war:
			war.boss_act(act, z)
	left -= delta
	z.velocity = Vector3.ZERO
	match phase:
		"enter":
			_face(z, target.global_position, delta, 2.0)
			if left <= 0.0:
				_done(z)
			return true
		"change":
			if left <= 0.0:
				_done(z)
			return true
		"stars", "fan", "hurl":
			_face(z, target.global_position, delta, 3.0)
			if left <= 0.45:
				z.mesenlla_warning = false
			if left <= 0.0:
				_done(z)
			return true
		"sweep":
			z.rotation.y += SWEEP_SPEED * _spin * delta if left < SWEEP_TIME + 0.2 else 0.0
			if left <= 0.0:
				_done(z)
			return true
		"nova":
			_drift(z, _home, 3.0, delta)
			if left <= 1.0 and not struck:
				struck = true
				z.mesenlla_warning = false
				if war:
					war.nova(z, NOVA_REACH, z._damage * NOVA_POWER)
			if left <= 0.0:
				if war:
					war.planets_home()
				_done(z)
			return true
		"burst":
			if left <= 0.4:
				z.mesenlla_warning = false
			if left <= 0.0:
				_done(z)
			return true
		"dash_tell":
			_face(z, _dash_to, delta, 12.0)
			if left <= 0.0:
				phase = "dash"
				left = z.position.distance_to(_dash_to) / DASH_SPEED + 0.1
				_show(z, "m_charge")
				z.world.sfx_at("astrarch_dash", z.position, 4.0)
			return true
		"dash":
			var step := _dash_to - z.position
			step.y = 0.0
			z.velocity = step.limit_length(1.0) * DASH_SPEED
			z.position += step.limit_length(DASH_SPEED * delta)
			z.position.y = z.world.ground_at(z.position)
			if left <= 0.0 or step.length() < 0.6:
				_dashes -= 1
				if _dashes > 0:
					_dash(z, _any(z, target))
				else:
					_done(z)
			return true
	# Free to choose.
	match _act:
		0:
			_drift(z, _home + Vector3(sin(z.world.now * 0.21), 0, cos(z.world.now * 0.17)) * 7.0, 2.4, delta)
			_face(z, target.global_position, delta, 2.5)
			if _c[2] <= 0.0:
				_c[2] = NOVA_EVERY
				_c[0] = maxf(_c[0], NOVA_TELL + 1.5)
				phase = "nova"
				struck = false
				left = NOVA_TELL + 1.0
				_show(z, "m_howl", true)
				if war:
					war.call_planets(_home, PLANET_FAR)
			elif _c[1] <= 0.0:
				_c[1] = SWEEP_EVERY
				_sweep(z, 2)
			elif _c[0] <= 0.0:
				_c[0] = STARS_EVERY
				_stars(z, 5)
		1:
			_drift(z, _home, 3.0, delta)
			_face(z, target.global_position, delta, 2.5)
			if not z._current_anim in ["m_pull"]:
				_show(z, "m_pull")
			if _c[1] <= 0.0:
				_c[1] = SWEEP_EVERY * 0.9
				_sweep(z, 1)
			elif _c[0] <= 0.0:
				_c[0] = FAN_EVERY
				_fan(z, target)
			elif _c[3] <= 0.0:
				_c[3] = STARS_EVERY * 1.2
				_stars(z, 4)
		2:
			if dist > 6.0:
				var dir := to.normalized()
				z.velocity = dir * z._speed
				z.position += dir * z._speed * delta
				z.position.y = z.world.ground_at(z.position)
			_face(z, target.global_position, delta, 5.0)
			if _c[2] <= 0.0 or (_c[1] <= 0.0 and dist < 7.0):
				_c[2] = BURST_EVERY
				_c[1] = 6.0
				phase = "burst"
				left = BURST_TELL + 0.5
				_show(z, "m_howl", true)
				MistSeal.cast(z, _ground(z, z.position), BURST_RADIUS, BURST_TELL, z._damage * 1.7, 0.0, MistSeal.Style.STARFALL)
			elif _c[0] <= 0.0:
				_c[0] = DASH_EVERY
				_dashes = 3
				_dash(z, target)
			elif _c[3] <= 0.0:
				_c[3] = HURL_EVERY
				_hurl(z)
	return true


func _done(z: Zombie) -> void:
	phase = ""
	_show(z, "")


func _drift(z: Zombie, goal: Vector3, speed: float, delta: float) -> void:
	var step := Vector3(goal.x - z.position.x, 0, goal.z - z.position.z)
	z.velocity = step.limit_length(speed)
	z.position += z.velocity * delta
	z.position.y = z.world.ground_at(z.position)


## Everyone it can reach, in turn: the players still on their feet.
func _prey(z: Zombie) -> Array[Target]:
	var out: Array[Target] = []
	for p: Target in z.world.players:
		if not p.dead and Vector2(p.global_position.x - _home.x, p.global_position.z - _home.z).length() < 46.0:
			out.append(p)
	return out


func _any(z: Zombie, or_else: Target) -> Target:
	var prey := _prey(z)
	return or_else if prey.is_empty() else prey[randi() % prey.size()]


## Stars called down: on each of them, and round them, each marked where it will fall.
func _stars(z: Zombie, each: int) -> void:
	phase = "stars"
	left = STARS_TELL + 0.5
	_show(z, "m_cast", true)
	z.world.sfx_at("stars_fall", z.position, 4.0)
	var prey := _prey(z)
	for p in prey:
		for k in maxi(3, each - prey.size() + 1):
			var at := p.global_position + p.velocity * 0.3
			if k > 0:
				var a := randf() * TAU
				at += Vector3(cos(a), 0, sin(a)) * randf_range(3.2, 8.0)
			MistSeal.cast(z, _ground(z, at), STARS_RADIUS, STARS_TELL + 0.16 * k, z._damage, 0.0, MistSeal.Style.STARFALL)


## The long beam, turning: `many` of them, evenly round it.
func _sweep(z: Zombie, many: int) -> void:
	phase = "sweep"
	left = AstraBeam.SWEEP_DRAWN + SWEEP_TIME
	_spin = 1.0 if randf() < 0.5 else -1.0
	_show(z, "m_sweep")
	var at := _ground(z, z.position) + Vector3.UP * 0.6
	for k in many:
		AstraBeam.sweep(z, at, 37.0, z.rotation.y + TAU * k / many, SWEEP_SPEED * _spin, SWEEP_TIME, z._damage * 0.8)


## Three lines at once, fanned, out of its hands.
func _fan(z: Zombie, target: Target) -> void:
	phase = "fan"
	left = FAN_TELL + 0.5
	_show(z, "m_throw", true)
	var from := z.position + Vector3.UP * 3.6
	var goal := target.global_position + target.velocity * 0.15 + Vector3.UP * 0.8
	for k in 3:
		var turned := (goal - from).rotated(Vector3.UP, (k - 1) * 0.2)
		AstraBeam.shoot(z, from, from + turned.normalized() * 42.0, FAN_TELL, 0.8, z._damage)


func _dash(z: Zombie, target: Target) -> void:
	phase = "dash_tell"
	left = DASH_TELL
	_dash_from = z.position
	var way := target.global_position - z.position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.FORWARD
	var far := DASH_FAR
	while far > 4.0:
		_dash_to = z.position + way * far
		if Vector2(_dash_to.x - _home.x, _dash_to.z - _home.z).length() < 33.0:
			break
		far -= 1.0
	_show(z, "m_rear", true)
	var steps := int(far / 2.4)
	for k in steps:
		var at := z.position + way * (2.4 * (k + 0.8))
		MistSeal.cast(z, _ground(z, at), 1.9, DASH_TELL + 2.4 * k / DASH_SPEED, z._damage * 1.1, 0.0, MistSeal.Style.WARDWAVE, atan2(way.x, way.z))


func _hurl(z: Zombie) -> void:
	phase = "hurl"
	left = 1.5
	_show(z, "m_throw", true)
	for p in _prey(z):
		MistSeal.cast(z, _ground(z, p.global_position + p.velocity * 0.6), 3.6, 1.5, z._damage * 1.2, 0.0, MistSeal.Style.STARFALL)

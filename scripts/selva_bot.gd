class_name SelvaBot
extends RefCounted
## What a bot knows of Selvaria's hunted night (docs/SELVARIA.md, step 9), asked by BotPlayer on the
## host. Each answer is a plain rule, so a bot does what a sensible person would:
##   It leaves alone what is better left alone: the White Hart (killing it makes you the quarry,
##     SelvaWildMind), and a Bristle Sow's family while she is calm. Hurting one of her litter sets her
##     charging, so it keeps SOW_BERTH from her (World.ground_shunned) and never strikes her litter.
##     Once she rages, she is fought like anything else.
##   It cuts down a friend hung from a Springbough's snare and strikes a Bloodtick off a friend's back,
##     before anything else in sight, within RESCUE_REACH.
##   It carries the Thralls' trophies to the Trophy Hall's gate, which hangs them (SelvaHall).
##   Hurt, or with a tick on its own back, it goes to the lit lodge to mend (within LODGE_GO); with no
##     person to follow, it waits there. The lodge's fire burns a tick off.
##   When Venadora flees for the Heart Oak, it runs after her, seen or not.
##   A charge coming at it (the sow's tusks, Venadora's antlers, a Beater's drive) it meets on the Boar
##     Spear when it carries one: the spear in hand, facing the charger, standing its ground. It does so
##     once the tell has shown for its thinking time (BotPlayer.SMARTS "think" times BRACE_AFTER).
const SOW_BERTH := SelvaWildMind.SOW_WARN + 1.5
const RESCUE_REACH := 30.0
const LODGE_GO := 60.0 # how far it goes for the lit lodge's mending
const HURT := 0.5 # of its health: below this, with nothing at its throat, it goes to mend
const LODGE_WAIT := SelvaHunt.LODGE_REACH * 0.6
const KINDLE_WAIT := SelvaHunt.KINDLE_REACH * 0.7 # (near enough the hearth to kindle its fire)
const BRACE_AFTER := 0.8


static func on(w: World) -> bool:
	return w.selva_hunt != null


## Whether a bot leaves `z` be: not to be struck, whatever it is near.
static func let_be(z: Zombie) -> bool:
	if z.mesenlla_mind is EndinsMind and (z.mesenlla_mind as EndinsMind).sleeps and z.type_id in ["sun_stone", "lidkeeper"]:
		return true # (nothing gets through it now)
	match z.type_id:
		"white_hart":
			return true
		"bristle_sow":
			return not raging(z)
		"tuskling":
			var mother: Zombie = (z.mesenlla_mind as SelvaWildMind).mother if z.mesenlla_mind is SelvaWildMind else null
			return mother != null and is_instance_valid(mother) and mother.is_alive()
	return false


static func raging(sow: Zombie) -> bool:
	return sow.mesenlla_mind is SelvaWildMind and (sow.mesenlla_mind as SelvaWildMind).rage_left > 0.0


## A calm sow's family to keep off, as World.shunned's circles are (x, z, radius), or INF.
static func sow_berth(w: World, at: Vector3) -> Vector3:
	for z: Zombie in w.zombies:
		if z.type_id == "bristle_sow" and z.is_alive() and not z.dormant and not raging(z):
			var circle := Vector3(z.position.x, z.position.z, SOW_BERTH)
			if Vector2(at.x - circle.x, at.z - circle.y).length() <= circle.z:
				return circle
	return Vector3.INF


## The snare or the tick to strike for a friend in trouble, nearest first, or null.
static func rescue(w: World, me: Player) -> Zombie:
	var best: Zombie = null
	var best_d := RESCUE_REACH
	for z: Zombie in w.zombies:
		if not z.is_alive() or z.dormant:
			continue
		var held: Target = null
		if z.type_id == "springbough" and z.mesenlla_mind is SelvaMind:
			held = (z.mesenlla_mind as SelvaMind).held
		elif z.type_id == "bloodtick" and z.mesenlla_mind is SelvaWildMind and (z.mesenlla_mind as SelvaWildMind).phase == "latched":
			held = (z.mesenlla_mind as SelvaWildMind).held
		# (A bot is held by its body: its Avatar, not its Player, so it is known by its peer.)
		if held == null or not is_instance_valid(held) or held.dead or w.peer_of(held) == w.peer_of(me) or Net.bots_foes(w.peer_of(held), w.peer_of(me)):
			continue
		var d := z.position.distance_to(me.global_position)
		if d < best_d and w.in_reach(z.position):
			best_d = d
			best = z
	return best


## Where to take its trophies: the gate's hanging spot, while the gate is shut; else INF.
static func trophy_gate(w: World, me: Player) -> Vector3:
	if me.trophies <= 0 or w.selva_hall == null or w.selva_hall.open:
		return Vector3.INF
	return w.selva_hall.hang_spot()


## Whether a trophy lying about is worth fetching.
static func wants_trophy(w: World, me: Player) -> bool:
	return w.selva_hall != null and not w.selva_hall.open and me.trophies < SelvaHall.TROPHY_MAX


## The lit lodge's hearth, if it goes there now: its fire not yet caught, or hurt (below HURT), or a tick
## on its back, and the lodge within LODGE_GO; or `idle` with nobody to follow. Else INF.
static func lodge_goal(w: World, me: Player, idle: bool) -> Vector3:
	var s := w.selva_hunt.lit_lodge()
	if s.is_empty():
		return Vector3.INF
	var hearth: Vector3 = s["at"]
	if not w.selva_hunt.kindled() and hearth.distance_to(me.global_position) < LODGE_GO:
		return hearth # (its fire has to catch: someone has to stand at it)
	var needs := me.hp < me.max_hp() * HURT or me.tick_on != 0
	if not idle and not (needs and hearth.distance_to(me.global_position) < LODGE_GO):
		return Vector3.INF
	return hearth


## Venadora in flight for the Heart Oak, to run after; else null.
static func fleeing_god(w: World) -> Zombie:
	for z: Zombie in w.zombies:
		if z.type_id == VenaMind.ID and z.is_alive() and z.mesenlla_mind is VenaMind and (z.mesenlla_mind as VenaMind).phase == "flee":
			return z
	return null


## A charge's ring about to strike `me`, from a charger still on its feet, its tell shown for at least
## `seen` seconds; else null.
static func charge_at(w: World, me: Player, seen: float) -> MistSeal:
	for seal: MistSeal in w.mist_seals:
		if seal.struck or not seal.style in BoarSpear.CHARGES or seal.elapsed < seen:
			continue
		var source := w.zombie_by_id(seal.source_id)
		if source and source.is_alive() and seal.contains(me.global_position):
			return seal
	return null


## Holds the Boar Spear ready if it carries one: true when it is in hand.
static func ready_spear(me: Player) -> bool:
	if me.weapon_id() == WeaponDefs.BOAR_SPEAR:
		return true
	if me.slots[1 - me.current] == WeaponDefs.BOAR_SPEAR:
		me.switch_weapon()
		return me.weapon_id() == WeaponDefs.BOAR_SPEAR
	return false

class_name BoarSpear
extends RefCounted
## Selvaria's charges met (docs/SELVARIA.md, "Map weapons"):
##   The Boar Spear: held, it is braced. A charge that strikes you (the sow's TUSK, Venadora's antler
##     CHARGE, a Beater's DRIVE) from within FACING of where you look runs onto it: you take nothing, the
##     charger takes POWER times a thrust's damage, and its charge is stopped.
##   The Hunter's Bolas: the first enemy hit is rooted; a charging one is stopped, as on the spear.
## A charge is stopped on the host (or a phone alone): its rings still to land fade (MistSeal.break_from),
## and its mind ends the run its own way (MesenllaMind.braced: the sow dazed, Venadora reeling); any
## other charger is stunned for STOP_STUN. A guest's phone asks the host (Net.charge_stopped).

const POWER := 4.0
const FACING := 0.5 # cos 60°: the charger within 60° either side of where you look
const AGAIN := 1.0 # seconds before the spear can meet another charge
const STOP_STUN := 2.0
const CHARGES := [MistSeal.Style.CHARGE, MistSeal.Style.TUSK, MistSeal.Style.DRIVE]


## Ready to meet a charge: the Boar Spear in hand, on your feet, not riding, not held.
static func braced(p: Player) -> bool:
	return p.weapon_id() == WeaponDefs.BOAR_SPEAR and not p.dead and not p.is_riding() and p.frozen_left <= 0.0 \
		and p.hoisted_left <= 0.0 and p.world.now >= float(p.get_meta("brace_again", 0.0))


## A charge's ring striking `p`, from `source`: met on the spear (true: the ring does nothing more to
## `p`), or not.
static func meets(p: Player, source: Zombie) -> bool:
	if source == null or not source.is_alive() or not braced(p):
		return false
	var to := source.position - p.global_position
	to.y = 0.0
	var look := p.look_direction()
	look.y = 0.0
	if to.length() < 0.05 or look.length() < 0.05 or look.normalized().dot(to.normalized()) < FACING:
		return false
	var w := p.world
	p.set_meta("brace_again", w.now + AGAIN)
	var d := WeaponDefs.ALL[WeaponDefs.BOAR_SPEAR] as Dictionary
	var was := w.begin_act(p)
	var amount := p.modify_damage(source, WeaponDefs.DAMAGE * float(d.get("power", 1.0)) * POWER * p.damage_multiplier())
	w.damage_zombie(source, amount, to.normalized(), 0.0, source.centre(), false)
	w.end_act(was)
	w.fx_impact(source.centre())
	w.fx_gore(source.centre(), Color(0.55, 0.1, 0.08))
	w.sfx_at("spear_braced", source.centre(), 6.0)
	p.velocity += -to.normalized() * 2.5 # the shock of it, back through your feet
	if p == w.player:
		p.say("Braced! It runs onto your spear")
	stop(source)
	return true


## Stops `z`'s charge: here on the host (or alone), or by asking the host. `only_charging`: only if it
## is charging (the host knows; on a guest's phone a mind does not run).
static func stop(z: Zombie, only_charging := false) -> void:
	if Net.is_client():
		Net.charge_stopped(z.net_id, only_charging)
		return
	if not z.is_alive():
		return
	if only_charging and not (z.mesenlla_mind and z.mesenlla_mind.phase in ["lower", "charge"]):
		return
	MistSeal.break_from(z.world, z.net_id)
	var handled := z.mesenlla_mind != null and z.mesenlla_mind.braced(z)
	if not handled:
		z.stun(STOP_STUN)


## The Hunter's Bolas wrapping `z`: rooted, and its charge stopped, unless it shrugs them off (a boss).
static func tangle(z: Zombie, seconds: float) -> void:
	if not z.is_alive() or z.control_immune():
		return
	z.root(seconds)
	stop(z, true)

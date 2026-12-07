class_name SelvaWildMind
extends VaelMind
## The creatures that roam Selvaria's night on their own (DEC-024), worked out on the host (or alone):
##   Trophy Thrall: hunters Venadora took as trophies, their heads a deer's skull nailed to a trophy board.
##     They come in bands (Director._thrall_band) and fight as any of the dead do, but one that sees you
##     from further than BUGLE_NEAR throws its head back and bugles (BUGLE_TELL, body pose "Bugle"):
##     every other Thrall within BUGLE_REACH comes running to the spot where it saw you. A blow in its
##     tell chokes the call. A Thrall bugles at most every BUGLE_EVERY, and none bugles within
##     BUGLE_HUSH of another's call nearby (they answer; they do not all call).

const WILD := ["trophy_thrall"]
const BUGLE_TELL := 1.1
const BUGLE_REACH := 45.0
const BUGLE_NEAR := 6.0
const BUGLE_EVERY := 20.0
const BUGLE_HUSH := 8.0
const BAND := Vector2i(2, 3) # how many Thralls come together
const BAND_SPREAD := 3.0

var _bugled_at := -99.0 # (world.now when this one last called)
var _seen := Vector3.INF # where it saw whoever it is calling the others to


static func handles(id: String) -> bool:
	return id in WILD


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(2.0, 6.0) # (a fresh band does not all bugle at once)


func tick(z: Zombie, target: Target, to: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	match kind:
		"trophy_thrall": return _thrall(z, target, to, dist, delta)
	return false


func _thrall(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	if phase == "bugle":
		left -= delta
		z.velocity = Vector3.ZERO
		_face(z, _seen, delta, 4.0)
		if left <= 0.0:
			_bugle(z)
		return true
	if target == null or target.dead or z._stun > 0.0 or not z._sees:
		return false
	if cooldown <= 0.0 and dist > BUGLE_NEAR and not hushed(z):
		_raise(z, target)
		return true
	return false # (it fights as any of the dead do)


## Whether another Thrall nearby has just called: then this one answers by coming, and does not call.
static func hushed(z: Zombie) -> bool:
	for o: Zombie in z.world.zombies:
		if o != z and o.type_id == "trophy_thrall" and o.is_alive() and o.mesenlla_mind is SelvaWildMind:
			var m := o.mesenlla_mind as SelvaWildMind
			if (m.phase == "bugle" or z.world.now - m._bugled_at < BUGLE_HUSH) and o.position.distance_to(z.position) < BUGLE_REACH:
				return true
	return false


## Its head thrown back to call: the tell, in which a blow chokes the call (on_hurt).
func _raise(z: Zombie, target: Target) -> void:
	phase = "bugle"
	left = BUGLE_TELL
	cooldown = BUGLE_EVERY + randf() * 4.0
	_seen = target.global_position
	z.velocity = Vector3.ZERO
	_pose(z, "Bugle", 1.0)
	z.world.sfx_at("thrall_inhale", z.position, 0.0)


## The call: every other Thrall within reach comes running to where it saw you.
func _bugle(z: Zombie) -> void:
	phase = ""
	_bugled_at = z.world.now
	z._current_anim = ""
	z.world.sfx_at("thrall_bugle", z.position, 8.0)
	for o: Zombie in z.world.zombies:
		if o != z and o.type_id == "trophy_thrall" and o.is_alive() and o.position.distance_to(z.position) < BUGLE_REACH:
			o._start_chase(_seen)
	z._start_chase(_seen)


func on_death(z: Zombie) -> void:
	if kind == "trophy_thrall":
		z.world.fx_gore(z.centre(), SelvaGear.MOSS) # moss torn from it as it falls


func on_hurt(z: Zombie) -> void:
	if phase == "bugle":
		_choke(z)


func interrupt(z: Zombie) -> void:
	if phase == "bugle":
		_choke(z)


## Struck in its tell: the call dies in its throat, and it does not try again for a while.
func _choke(z: Zombie) -> void:
	phase = ""
	z._current_anim = ""
	z.world.sfx_at("thrall_hurt", z.position, 2.0)
	cooldown = BUGLE_EVERY * 0.5

class_name LandRule
extends Node3D
## What makes a land of Times of Conquest its own, beyond its map: Gelmar's ice and armies (GelmarSiege),
## Alhora's two times (AlhoraNight), Rodamón's road (RodamonWalk), Titella's Puppeteer (PuppetNight). One of these at most in a World (World.land). The rest of the game asks
## it, and never which land it is. The host decides; `state` goes to the other phones a few times a second and
## `follow` reads it there. `say` is for what happens once, `ask` for what a phone wants done.

const SEND_EVERY := 0.25

var world: World
var _send_left := 0.0


func _init(w: World) -> void:
	world = w
	name = "Land"


static func make(w: World) -> LandRule:
	match w.map_id:
		"gelmar": return GelmarSiege.new(w)
		"alhora": return AlhoraNight.new(w)
		"rodamon": return RodamonWalk.new(w)
		"titella": return PuppetNight.new(w)
	return null


func elapsed() -> float:
	return world.director.elapsed if world.director else 0.0


## Whether this phone decides: alone, or the host.
func rules() -> bool:
	return not Net.is_client()


func _process(delta: float) -> void:
	tick(delta)
	if rules() and world.director and world.director.running:
		direct(delta)
	if Net.is_host():
		_send_left -= delta
		if _send_left <= 0.0:
			_send_left = SEND_EVERY
			Net.land_state(state())


## On every phone, every frame.
func tick(_delta: float) -> void:
	pass


## On the phone that decides, while the match runs.
func direct(_delta: float) -> void:
	pass


## Everything a phone that joined needs to see it as it is.
func state() -> Array:
	return []


func follow(_s: Array) -> void:
	pass


## Something that happens once, seen everywhere: said here and sent.
func say(what: String, args: Array = []) -> void:
	said(what, args)
	if Net.is_host():
		Net.land_said(what, args)


func said(_what: String, _args: Array) -> void:
	pass


## Something this phone wants: done here if it decides, else asked of the host.
func ask(what: String, args: Array = []) -> void:
	if rules():
		asked(what, args, Net.my_id())
	else:
		Net.land_asked(what, args)


func asked(_what: String, _args: Array, _peer: int) -> void:
	pass


# --- What the rest of the game asks it ----------------------------------------------------------------

## What roams here now, and where it comes from ("" for nothing: it sends its own).
func roamer() -> String:
	return ""


func spawn_point(_kind: String) -> Vector3:
	return Vector3.INF


## How many may be about, of the usual budget.
func crowd() -> float:
	return 1.0


func opening_line() -> String:
	return ""


func dawn() -> void:
	pass


## Someone fell (the host).
func fell(_peer: int, _by_peer: int) -> void:
	pass


## Seconds until whoever fell gets up again; -1 if they do not. And where: INF, wherever the rules of the match say.
func comes_back_in(_peer: int) -> float:
	return Net.RESPAWN_TIME


func comes_back_at(_p: Player) -> Vector3:
	return Vector3.INF


func is_out(_peer: int) -> bool:
	return false


## Whether whoever plays on this phone won, where there are sides.
func won_by_me() -> bool:
	return false


## Whether the match may end at dawn yet.
func over() -> bool:
	return true


## How much of the dawn there may be in the sky while it is not over.
func first_light() -> float:
	return 0.35


## Whether dawn comes when its own story ends (over), whatever the clock says; then first_light is the whole of the sky.
func keeps_time() -> bool:
	return false


## What stands where the clock would, if it keeps its own time.
func clock_words() -> String:
	return ""


## The button beside the minimap: [icon, words] when there is something to do here, or empty.
func button(_p: Player) -> Array:
	return []


## Whether pressing it would do something now.
func button_ready(_p: Player) -> bool:
	return true


## Seconds until it would, and out of how many.
func button_wait(_p: Player) -> Vector2:
	return Vector2.ZERO


func press(_p: Player) -> void:
	pass


## Whether supplies may lie here.
func may_lie(_at: Vector3) -> bool:
	return true


## The marks of its own that the map screen's key explains (MapPanel.KEY).
func keys() -> Array[String]:
	return []


## Under the clock: returns where the next thing goes.
func draw_state(_h: Hud, _s: Vector2, top: float) -> float:
	return top


## Whether this rule draws somebody's health over them itself, so that nobody carries two bars.
func shows_health_of(_t: Target) -> bool:
	return false


func chips(_p: Player) -> Array:
	return []


## Marks in the world itself, drawn by the HUD.
func draw_marks(_h: Hud) -> void:
	pass


## The chart's land and buildings, under every mark on it.
func draw_land(_panel: MapPanel) -> void:
	pass


## Whether that ground is changing before one's eyes, and the minimap must draw it again each time.
func map_moves() -> bool:
	return false


func draw_map(_panel: MapPanel) -> void:
	pass


## A bot's errand here: where to go, or INF.
func errand(_bot: Player) -> Vector3:
	return Vector3.INF


## Whether that errand comes before a fight that is not already at its throat.
func urgent(_bot: Player) -> bool:
	return false


## Whether whoever plays this body should jump now (bots).
func leap(_body: Player) -> bool:
	return false

class_name SelvaStealth
extends Node3D
## Selvaria's stealth hunting loop (DEC-027, docs/SELVARIA.md "The rebuild"): turn the hunt back on the
## hunters. Selvaria's rules only.
##   Losing them: a hunter chasing someone who is hidden (in a thicket or the clamp's smoke, and hidden by
##     it: SelvaHunt.in_thicket, Target.sight_factor) and out of its sight for LOSE_TIME loses them. It
##     goes to where it last saw them and beats through the thickets near there (BEAT_MOST of them within
##     SEARCH_REACH, nearest first) for SEARCH_TIME, then roams again. Hounds of Venadora (they follow the
##     scent), flyers, bosses and minibosses never lose anyone this way. The deciding phone decides.
##   Ambush: a blow struck from hiding (Player.hidden_left) on an enemy not hunting anyone, or on one
##     searching for you, deals AMBUSH more; struck from hiding, it also staggers it for AMBUSH_STAGGER.
##     Not on bosses or minibosses. (Not on any roaming enemy: a shot from the open is a shot.)
##   Marks: over each enemy close by, what it knows: nothing while unaware, "?" while it is suspicious or
##     searching, "!" while it hunts. Every phone draws its own from the enemy's state (Net sends it).

const LOSE_TIME := 3.0
const SEARCH_TIME := 12.0
const SEARCH_REACH := 14.0
const BEAT_MOST := 3
const BEAT_NEAR := 2.5 # into a thicket this far, it has beaten it (its middle may be out of reach)
const AMBUSH := 1.0 # times more damage
const AMBUSH_STAGGER := 0.8
const HIDDEN_SIGHT := 0.6 # below this of their usual sight, someone in a thicket is hidden by it
const MARK_REACH := 40.0
const MARK_ABOVE := 0.55 # over the enemy's head
const MARK_MOST := 24
const SEARCH_COLOUR := Color(1.0, 0.78, 0.3)
const HUNT_COLOUR := Color(1.0, 0.3, 0.22)

var world: World
var _marks: Array[Label3D] = []
var _look := 0.0


func _init(w: World) -> void:
	world = w
	name = "SelvaStealth"


static func on(w: World) -> bool:
	return w != null and w.selva_hunt != null


## Whether `t` is hidden by cover where it stands, as the enemies see it.
static func hidden(w: World, t: Target) -> bool:
	return w.selva_hunt.in_thicket(t.global_position) and t.sight_factor() < HIDDEN_SIGHT


## Whether `z`, chasing `t` and `lost` seconds out of sight of it, loses it.
static func loses(z: Zombie, t: Target, lost: float) -> bool:
	if lost < LOSE_TIME or t == null or z.flies or z.is_boss() or z.is_miniboss() or z.type_id == "venadora_hound":
		return false
	return hidden(z.world, t)


## Off to where it last saw them, to beat through the thickets near there.
static func begin_search(z: Zombie, last_seen: Vector3) -> void:
	z.state = Zombie.State.SEARCH
	z._search_left = SEARCH_TIME
	z._beat_from = last_seen
	z._beaten.clear()
	z._clear_goal()
	var next := next_beat(z)
	z._set_goal(next if next != Vector3.INF else last_seen)


## The next thicket a searching hunter beats through: the nearest to it it has not yet, within
## SEARCH_REACH of where it last saw them; INF once it has beaten BEAT_MOST, or there are none.
static func next_beat(z: Zombie) -> Vector3:
	if z._beat_from == Vector3.INF or z._beaten.size() >= BEAT_MOST:
		return Vector3.INF
	var w := z.world
	var best := -1
	var best_d := INF
	var spots: Array[Vector3] = []
	spots.append_array(w.thickets)
	spots.append_array(w.smoke_cover)
	for i in spots.size():
		var t: Vector3 = spots[i]
		if z._beaten.has(i) or Vector2(t.x - z._beat_from.x, t.y - z._beat_from.z).length() > SEARCH_REACH + t.z:
			continue
		var d := Vector2(t.x - z.position.x, t.y - z.position.z).length()
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return Vector3.INF
	z._beaten.append(best)
	var at := Vector3(spots[best].x, 0.0, spots[best].y)
	at.y = w.ground_at(at)
	return at


## What a blow does on Selvaria to an enemy that does not know where you are: AMBUSH more, and from hiding a
## stagger.
static func ambush(p: Player, z: Zombie, dmg: float) -> float:
	if not z.is_unaware() or z.is_boss() or z.is_miniboss():
		return dmg
	if p.hidden_left <= 0.0 and z.state != Zombie.State.SEARCH:
		return dmg
	if p.hidden_left > 0.0:
		z.stun(AMBUSH_STAGGER)
	if p.bot_peer == 0 and p.world.player == p:
		p.say("✦ Ambush")
	return dmg * (1.0 + AMBUSH)


## The mark over an enemy for its state: "" while it knows nothing.
static func mark_for(state: int) -> String:
	match state:
		Zombie.State.CHASE: return "!"
		Zombie.State.SEARCH, Zombie.State.INVESTIGATE: return "?"
	return ""


func _ready() -> void:
	for k in MARK_MOST:
		var m := Label3D.new()
		m.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		m.font_size = 72
		m.pixel_size = 0.011
		m.outline_size = 18
		m.outline_modulate = Color(0, 0, 0, 0.85)
		m.modulate = SEARCH_COLOUR
		m.fixed_size = false
		m.visible = false
		add_child(m)
		_marks.append(m)


func _process(delta: float) -> void:
	_look -= delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _look <= 0.0:
		_look = 0.2
		_place(cam.global_position)
	for m in _marks:
		if m.visible and m.has_meta("z"):
			var z: Zombie = m.get_meta("z")
			if is_instance_valid(z) and z.active and z.is_alive():
				m.global_position = z.position + Vector3.UP * (z.height + MARK_ABOVE)
			else:
				m.visible = false


## Gives the nearest enemies that know something a mark, the nearest first.
func _place(eye: Vector3) -> void:
	var wanted: Array = []
	for z: Zombie in world.zombies:
		if not z.active or not z.is_alive() or z.hero:
			continue
		var text := mark_for(z.state)
		var d := z.position.distance_to(eye)
		if text != "" and d < MARK_REACH:
			wanted.append([d, z, text])
	wanted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in _marks.size():
		var m := _marks[k]
		if k >= wanted.size():
			m.visible = false
			continue
		var z: Zombie = wanted[k][1]
		m.text = wanted[k][2]
		m.modulate = HUNT_COLOUR if m.text == "!" else SEARCH_COLOUR
		m.set_meta("z", z)
		m.global_position = z.position + Vector3.UP * (z.height + MARK_ABOVE)
		m.visible = true

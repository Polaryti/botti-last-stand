class_name SelvaHunt
extends Node
## The hunted night on Selvaria (docs/SELVARIA.md, DEC-022): the party is Venadora's quarry.
##   Thickets (World.thickets): standing in one, enemies see you only from THICKET_SIGHT of their usual
##     reach (Player.sight_factor), less again under the darker trees (DARK_HIDE of it in the darkest). Firelight or burning shows you all the same, and so does attacking
##     (COVER_BREAK seconds).
##   The sanctuaries (World.sanctuary_spots): one hunting lodge at a time is lit. Within LODGE_REACH of
##     its hearth you mend LODGE_MEND health a second, and nothing rises within LODGE_CALM of it. Every
##     HORN_EVERY seconds Venadora's horn sounds: the lit lodge goes dark and the next in LODGE_ORDER
##     lights, HORN_WARN seconds' warning before. The lodges keep the clock, the same on every phone.
##   The quarry: at the start and at every horn the hunt picks one player. Enemies weigh the quarry as if
##     QUARRY_PULL of its distance away (World.nearest_player) and see it from QUARRY_SIGHT of their reach.
##     The host (or a phone alone) picks, and tells every phone (Net.selva_hunt) as soon as it changes. The quarry is told in
##     its own words and the others in theirs, a moment after the horn's own notice (LL-027).
##   Kindling (the night in acts, DEC-027): a newly lit lodge's fire has to catch. Someone (or two, twice
##     as fast) stands within KINDLE_REACH of its hearth for KINDLE seconds; until it has caught, the lodge
##     neither mends nor calms. Caught, it drops a supply cache (CACHE_AWAY towards the island's middle).
##     Each horn opens an act: the first, Venadora's pack loosed on the quarry (Director.loose_hounds); the
##     second, the Master of the Horn; then the Huntress. The deciding phone kindles and tells the others.
## Every phone hides and mends its own players; the deciding phone also its bots.

const THICKET_SIGHT := 0.35
const DARK_HIDE := 0.45 # of that again, gone in the darkest part of the forest
const THICKET_DEPTH := 0.85 # of a thicket's radius: its thin edge hides nobody
const COVER_BREAK := 3.0
const LODGE_REACH := 7.0
const LODGE_MEND := 2.0
const LODGE_CALM := 40.0
const HORN_EVERY := 150.0
const HORN_WARN := 20.0
const LODGE_ORDER := [3, 1, 4, 0, 2] # each move crosses the island: south-west, north-east, south-east, north-west, east
const QUARRY_PULL := 0.6
const QUARRY_SIGHT := 1.4
const QUARRY_NOTICE := 4.0 # seconds after the horn's notice
const SEND_EVERY := 2.0 # and at once whenever the quarry changes
const LODGE_COLOUR := Color(0.78, 0.95, 0.55)
## While the Master of the Horn lives, each lodge goes dark this long after its horn, until the next.
const MASTER_LIT := 90.0
const KINDLE := 20.0
const KINDLE_REACH := 3.0
const KINDLE_MOST := 2 # players at the hearth that speed it, at most
const CACHE_AWAY := 5.0
const HOUNDS_HORN := 1 # the horn that looses Venadora's pack

var world: World
var quarry := 0 # the quarry's peer (World.peer_of), or 0
var _horn := -1 # which horn the night is at (0 is the start)
var _warned := -1
var _picked_at := -1.0 # when the quarry was picked, for its notice
var _told := true
var _send := 0.0
var _sent := -1 # the quarry last told to the other phones
var _fx: Node3D
var _light: OmniLight3D
var _glow: StandardMaterial3D
var _acts := {} # per player: what it last did (attacks made, ability waits), to see it act again
var _still := {} # per player: how long it has stood still (the Mantle of Leaves)
var master_alive := false # the Master of the Horn is out (the deciding phone sees it; the others are told)
var _sent_master := false
var _dark_told := -1
var _master_was := false
var _fallen_tell := 0.0 # after his last words: what his fall changes (each phone tells its own)
const FALLEN_TELL := 4.5
const TORN_GROW := 3.0 # the last seconds of a torn thicket, in which its plants stand back up
const TORN_FLATTEN := 1.0 # how long its plants take to go down as it is torn
const TORN_MOST := 8 # torn thickets drawn flattened at once (flora_sway.gdshader "flattened")
var torn := {} # thicket index (World.thickets) -> seconds until it has grown back
var _torn_for := {} # how long each was torn for
var _torn_earth := {} # thicket index -> the dug earth and broken fronds left on the ground
var _flattening := false # plants are being drawn flattened (until the last torn one has grown back)
var kindle := 0.0 # how far the lit lodge's fire has caught, 0 to 1 (the deciding phone's, told to the others)
var _sent_kindle := -1.0


func _init(owner_world: World) -> void:
	world = owner_world
	name = "SelvaHunt"


func _elapsed() -> float:
	return world.director.elapsed if world.director else 0.0


func _deciding() -> bool:
	return not Net.active() or Net.is_host()


func _running() -> bool:
	return world.director != null and world.director.running


## This phone's own players: its player, and on the deciding phone its bots.
func _mine(p: Target) -> bool:
	return p == world.player or (p is Player and (p as Player).is_bot() and _deciding())


# --- The clock -----------------------------------------------------------------------------------

## Which horn the night is at, at this time: 0 from the start until the first horn.
static func horn_at(elapsed: float) -> int:
	return maxi(0, int(floor(elapsed / HORN_EVERY)))


## Which lodge is lit at this time (its `lodge` number).
static func lodge_at(elapsed: float) -> int:
	return LODGE_ORDER[horn_at(elapsed) % LODGE_ORDER.size()]


## The hearth of a lodge, or {} if the map has none by that number.
func lodge(number: int) -> Dictionary:
	for s: Dictionary in world.sanctuary_spots:
		if int(s["lodge"]) == number:
			return s
	return {}


func lit_lodge() -> Dictionary:
	if dark_early(_elapsed()):
		return {}
	return lodge(lodge_at(_elapsed()))


## Whether the lit lodge has gone dark before the next horn: the Master of the Horn's doing.
func dark_early(elapsed: float) -> bool:
	return master_alive and horn_at(elapsed) > 0 and fmod(elapsed, HORN_EVERY) >= MASTER_LIT


## Whether something rising here would rise too near the lit lodge.
func calm_at(at: Vector3) -> bool:
	var s := lit_lodge()
	return kindled() and not s.is_empty() and Vector2(at.x - s["at"].x, at.z - s["at"].z).length() < LODGE_CALM


func in_lodge(at: Vector3) -> bool:
	var s := lit_lodge()
	return kindled() and not s.is_empty() and Vector2(at.x - s["at"].x, at.z - s["at"].z).length() < LODGE_REACH


## Whether the lit lodge's fire has caught.
func kindled() -> bool:
	return kindle >= 1.0


func in_thicket(at: Vector3) -> bool:
	var x := at.x
	var z := at.z
	var i := -1
	for t: Vector3 in world.thickets:
		i += 1
		var dx := x - t.x
		if absf(dx) >= t.z: # (most of them: a cheap look first)
			continue
		var dz := z - t.y
		var r := t.z * THICKET_DEPTH
		if dx * dx + dz * dz < r * r and not torn.has(i):
			return true
	for c: Vector3 in world.smoke_cover: # (the charcoal clamp's smoke, DEC-027)
		if Vector2(at.x - c.x, at.z - c.y).length() < c.z:
			return true
	return false


# --- Thickets torn up (by a Bristle Sow's litter, SelvaWildMind) -------------------------------------

func _exit_tree() -> void:
	# (The plants' material outlives this island: nothing stays flattened on the next one.)
	if _flattening:
		var none: Array[Vector4] = []
		none.resize(TORN_MOST)
		none.fill(Vector4.ZERO)
		FontaFlora.herb_material().set_shader_parameter("flattened", none)


func is_torn(i: int) -> bool:
	return torn.has(i)


## A thicket rooted up: for `seconds` it hides nobody, its plants lie flattened outwards and the earth
## is dug up among them; then they stand back up. The deciding phone tells the others (Net.selva_torn).
func tear(i: int, seconds: float) -> void:
	if i < 0 or i >= world.thickets.size():
		return
	var fresh := not torn.has(i)
	torn[i] = seconds
	_torn_for[i] = seconds
	var t: Vector3 = world.thickets[i]
	var at := Vector3(t.x, world.ground_at(Vector3(t.x, 0, t.y)), t.y)
	if fresh:
		if _deciding():
			world.sfx_at("thicket_torn", at, 2.0) # (heard on every phone)
		world.fx_gore(at + Vector3.UP * 0.5, Color(0.3, 0.42, 0.18))
		_dig(i, t)
	if _deciding() and Net.active():
		Net.selva_torn(i, seconds)


## The earth a litter dug up, and the fronds it broke, left lying in a torn thicket.
func _dig(i: int, t: Vector3) -> void:
	if _torn_earth.has(i) and is_instance_valid(_torn_earth[i]):
		return
	var r := RandomNumberGenerator.new()
	r.seed = i * 7919 + 31
	var l := LowPoly.new()
	for k in 9:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * t.z * 0.7
		var spot := Vector3(t.x + cos(a) * d, 0, t.y + sin(a) * d)
		spot.y = world.ground_at(spot) - 0.03
		var size := r.randf_range(0.4, 0.75)
		l.ovoid(spot - Vector3(t.x, 0, t.y), Vector3(size, r.randf_range(0.2, 0.3), size * r.randf_range(0.6, 1.0)), Color(0.36, 0.25, 0.15), Color(0.2, 0.14, 0.08), 3, 8)
		for c in 3:
			var clod := spot + Vector3(r.randf_range(-size, size), 0.18, r.randf_range(-size, size) * 0.7)
			l.ovoid(clod - Vector3(t.x, 0, t.y), Vector3(0.09, 0.07, 0.08), Color(0.3, 0.2, 0.12), Color(0.18, 0.12, 0.07), 2, 5)
	for k in 14:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * t.z * 0.8
		var spot := Vector3(t.x + cos(a) * d, 0, t.y + sin(a) * d)
		spot.y = world.ground_at(spot) + 0.03
		l.turned_box(spot - Vector3(t.x, 0, t.y), Vector3(0.09, 0.02, r.randf_range(0.4, 0.8)), Color(0.24, 0.36, 0.14).darkened(r.randf_range(0.0, 0.3)), Basis(Vector3.UP, r.randf() * TAU))
	var earth := MeshInstance3D.new()
	earth.mesh = l.commit()
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(earth)
	earth.global_position = Vector3(t.x, 0, t.y)
	_torn_earth[i] = earth


## Torn thickets grow back; the plants of those torn are drawn flattened (FontaFlora.herb_material).
func _grow_back(delta: float) -> void:
	if torn.is_empty() and not _flattening:
		return
	_flattening = not torn.is_empty()
	var discs: Array[Vector4] = []
	for i: int in torn.keys():
		torn[i] = float(torn[i]) - delta
		var left: float = torn[i]
		if left <= 0.0:
			torn.erase(i)
			_torn_for.erase(i)
			var earth: MeshInstance3D = _torn_earth.get(i)
			_torn_earth.erase(i)
			if earth and is_instance_valid(earth):
				var fade := earth.create_tween()
				fade.tween_property(earth, "scale", Vector3(1.0, 0.01, 1.0), 2.0)
				fade.tween_callback(earth.queue_free)
			continue
		var since := float(_torn_for.get(i, left)) - left
		var down := minf(smoothstep(0.0, TORN_FLATTEN, since), smoothstep(0.0, TORN_GROW, left))
		var t: Vector3 = world.thickets[i]
		if discs.size() < TORN_MOST:
			discs.append(Vector4(t.x, t.y, t.z + 0.6, down))
	while discs.size() < TORN_MOST:
		discs.append(Vector4.ZERO)
	FontaFlora.herb_material().set_shader_parameter("flattened", discs)


# --- What it does to how far you are seen (Player.sight_factor) ------------------------------------

func sight_for(p: Player) -> float:
	var f := 1.0
	if p.hidden_left > 0.0:
		# Deeper in the dark under the trees, deeper hidden (SelvaFlora "dark", DEC-027): the same on every
		# phone, since the island's parts are.
		f *= THICKET_SIGHT * (1.0 - DARK_HIDE * SelvaFlora.dark_at(p.global_position.x, p.global_position.z))
	elif world.aid and world.aid.hides(_horn, _elapsed()):
		f *= THICKET_SIGHT
	if quarry != 0 and world.peer_of(p) == quarry:
		f *= QUARRY_SIGHT
	return f


## How much nearer the quarry seems to whatever is choosing whom to go for (World.nearest_player).
func pull(t: Target) -> float:
	return QUARRY_PULL if quarry != 0 and world.peer_of(t) == quarry else 1.0


# --- Every tick ------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_grow_back(delta)
	if not _running():
		_show_lodge()
		return
	var now := _elapsed()
	var horn := horn_at(now)
	if horn != _horn:
		var first := _horn < 0
		_horn = horn
		if _deciding():
			kindle = 0.0 # (the new lodge's fire has to catch)
		_sound_horn(first)
		if _deciding():
			_pick_quarry()
			if horn == HOUNDS_HORN and world.director:
				world.director.loose_hounds()
	if _master_was and not master_alive:
		_fallen_tell = FALLEN_TELL
	_master_was = master_alive
	if _fallen_tell > 0.0:
		_fallen_tell -= delta
		if _fallen_tell <= 0.0:
			world.director.local_banner("The Master of the Horn is dead\nLodges stay lit, fewer stampedes", 5.0)
	if dark_early(now) and _dark_told != horn:
		_dark_told = horn
		var gone := lodge(lodge_at(now))
		world.director.local_banner("The Master's horn: %s went dark\nNo safe lodge until the next horn" % gone.get("name", "lodge"), 4.5)
		Sfx.play("master_horn", 0.0, 0.7)
	var next_at := (horn + 1) * HORN_EVERY
	if now >= next_at - HORN_WARN and _warned != horn:
		_warned = horn
		var next := lodge(lodge_at(next_at))
		if not next.is_empty():
			world.director.local_banner("Venadora's horn will sound soon. The %s will be lit next." % next["name"], 4.0)
	if _deciding():
		master_alive = world.zombies.any(func(z: Zombie) -> bool: return z.type_id == "selva_master" and z.is_alive())
		if quarry != 0 and not world.players.any(func(p: Target) -> bool: return not p.dead and world.peer_of(p) == quarry):
			_pick_quarry() # the quarry left the game
		if not _told and now >= _picked_at + QUARRY_NOTICE:
			_told = true
			_tell_quarry()
		_kindle_tick(delta)
		_send -= delta
		if Net.active() and (_send <= 0.0 or quarry != _sent or master_alive != _sent_master or (kindled() and _sent_kindle < 1.0)):
			_send = SEND_EVERY
			_sent = quarry
			_sent_master = master_alive
			_sent_kindle = kindle
			Net.selva_hunt(quarry, master_alive, kindle)
	for p: Player in world.local_players(): # (its bots' bodies are not in world.players, LL-042)
		if _mine(p):
			_tick_player(p, delta)
	_show_lodge()


func _tick_player(p: Player, delta: float) -> void:
	# Attacking, or setting off an ability (its wait starts again), gives you away for a moment.
	var key := p.get_instance_id()
	var acts := Vector4(p.attack_count, p.art_cd_left, p.path_art_cd_left, p.burst_cd_left)
	var was: Vector4 = _acts.get(key, acts)
	if acts.x != was.x or acts.y > was.y + 0.01 or acts.z > was.z + 0.01 or acts.w > was.w + 0.01:
		p.cover_broken_left = COVER_BREAK
	else:
		p.cover_broken_left = maxf(0.0, p.cover_broken_left - delta)
	_acts[key] = acts
	# The Mantle of Leaves (the Trophy Hall's relic): standing still hides you anywhere.
	var still: float = _still.get(key, 0.0)
	still = still + delta if Vector2(p.velocity.x, p.velocity.z).length() < 0.3 and not p.dead else 0.0
	_still[key] = still
	var mantled := p.has_power(PowerDefs.MANTLE) and still >= PowerDefs.MANTLE_STILL
	var hidden := not p.dead and (in_thicket(p.global_position) or mantled) and not p.is_lit() and p.cover_broken_left <= 0.0
	if mantled and hidden and p.hidden_left <= 0.0 and p == world.player:
		p.sfx("mantle_hide", -6.0)
	p.hidden_left = 1.0 if hidden else 0.0
	var sheltered := not p.dead and in_lodge(p.global_position)
	p.sanctuary_left = 1.0 if sheltered else 0.0
	if sheltered and p.hp < p.max_hp():
		p.hp = minf(p.max_hp(), p.hp + (LODGE_MEND + (IslandAid.HEARTH_MORE if world.aided(IslandAid.WARDENS) else 0.0)) * delta)
	p.quarry_left = 1.0 if quarry != 0 and world.peer_of(p) == quarry else 0.0


## Venadora's horn: the lit lodge goes dark and the next lights. At the start of the night, only where
## the first lodge is.
func _sound_horn(first: bool) -> void:
	var s := lit_lodge()
	if s.is_empty():
		return
	if first:
		world.director.local_banner("Venadora hunts tonight\nKindle the fire at %s" % s["name"], 5.0)
		return
	Sfx.play("trapper_horn", 2.0, 0.8)
	if _deciding() and master_alive and world.director:
		world.director.raise_stampede() # (his hunt brings the herd with every horn)
	if _horn == HOUNDS_HORN:
		world.director.local_banner("Venadora's pack is loosed\nKindle the fire at %s" % s["name"], 4.5)
		return
	var dark := lodge(LODGE_ORDER[(_horn - 1) % LODGE_ORDER.size()])
	world.director.local_banner("The %s went dark\nKindle the fire at %s" % [dark.get("name", "lodge"), s["name"]], 4.0)


# --- The quarry ----------------------------------------------------------------------------------

func _pick_quarry() -> void:
	var living: Array[int] = []
	for p: Target in world.players:
		if not p.dead:
			living.append(world.peer_of(p))
	if living.is_empty():
		quarry = 0
		return
	var choices := living.filter(func(id: int) -> bool: return id != quarry)
	var was := quarry
	quarry = (choices if not choices.is_empty() else living).pick_random()
	_picked_at = _elapsed()
	_told = quarry == was # alone, the quarry stays the quarry: no need to say so at every horn


## Someone made the quarry at once (they killed the White Hart): told now, as at a horn.
func make_quarry(peer: int) -> void:
	if peer == 0:
		return
	quarry = peer
	_picked_at = _elapsed() - QUARRY_NOTICE
	_told = false


## The quarry hears it in its own words, everyone else in theirs.
func _tell_quarry() -> void:
	if quarry == 0:
		return
	var name_of := "A player"
	if Net.active() and Net.roster.has(quarry):
		name_of = str(Net.roster[quarry]["name"])
	for p: Target in world.players:
		var id := world.peer_of(p)
		if id == quarry:
			world.director.show_banner("You are the quarry\nEnemies hunt you first, from further away", 4.0, id)
		else:
			world.director.show_banner("%s is the quarry" % name_of, 4.0, id)


## A phone following the host: who the quarry is.
## The deciding phone: whoever stands at the lit lodge's hearth kindles its fire; caught, it drops its cache.
func _kindle_tick(delta: float) -> void:
	var s := lit_lodge()
	if s.is_empty() or kindled():
		return
	var hearth: Vector3 = s["at"]
	var at_fire := 0
	var seen := {}
	for p: Target in world.players + world.local_players():
		if seen.has(p) or p.dead:
			continue
		seen[p] = true
		if Vector2(p.global_position.x - hearth.x, p.global_position.z - hearth.z).length() < KINDLE_REACH:
			at_fire += 1
	if at_fire == 0:
		return
	kindle = minf(1.0, kindle + delta / KINDLE * mini(at_fire, KINDLE_MOST) * (IslandAid.KINDLE_FASTER if world.aided(IslandAid.WARDENS) else 1.0))
	if kindled():
		_caught(hearth)


## The fire has caught: its cache, and the word to everyone.
func _caught(hearth: Vector3) -> void:
	var toward := Vector3(-hearth.x, 0, -hearth.z).normalized() * CACHE_AWAY
	var at := hearth + toward
	world.spawn_pickup_at(at, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))
	world.spawn_pickup_at(at + toward.rotated(Vector3.UP, PI * 0.5).normalized() * 1.2, Pickup.Kind.ARROWS, "arrows")
	if world.aided(IslandAid.WARDENS, 3):
		var beside := toward.rotated(Vector3.UP, -PI * 0.5).normalized() * 1.2
		world.spawn_pickup_at(at + beside, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))
		world.spawn_pickup_at(at + beside * 2.0, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))
	tell_caught()


## Every phone: the lodge's fire has caught.
func tell_caught() -> void:
	Sfx.play("burn", 0.0, 0.7) # (the flames taking hold)
	world.director.local_banner("The fire has caught\nThe lodge mends and shelters you", 3.5)


func follow(new_quarry: int) -> void:
	quarry = new_quarry


# --- The lit lodge, seen from afar -----------------------------------------------------------------

func _show_lodge() -> void:
	var s := lit_lodge()
	if _fx == null:
		_fx = Node3D.new()
		add_child(_fx)
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.7
		cyl.bottom_radius = 1.1
		cyl.height = 36.0
		cyl.cap_top = false
		cyl.cap_bottom = false
		beam.mesh = cyl
		beam.position.y = 18.0
		beam.material_override = _glow
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fx.add_child(beam)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = LODGE_REACH - 0.15
		torus.outer_radius = LODGE_REACH
		ring.mesh = torus
		ring.position.y = 0.1
		ring.material_override = _glow
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fx.add_child(ring)
		# The hearth's fire, burning in its ring of stones (MapSelva), sparks going up.
		var fire := MeshInstance3D.new()
		fire.name = "AnimatedFlame"
		fire.mesh = WorldLight.brazier_mesh()
		fire.scale = Vector3.ONE * 0.85
		fire.position.y = 0.12
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fx.add_child(fire)
		if Game.quality > 0:
			var sparks := VaelDressing.spark_emitter(0.3)
			sparks.position.y = 0.8
			_fx.add_child(sparks)
		var warm := OmniLight3D.new()
		warm.omni_range = 9.0
		warm.light_energy = 1.4
		warm.light_color = Color(1.0, 0.62, 0.3)
		warm.position.y = 1.2
		_fx.add_child(warm)
		_light = OmniLight3D.new()
		_light.omni_range = 12.0
		_light.light_energy = 0.8
		_light.light_color = LODGE_COLOUR
		_light.position.y = 3.5
		_fx.add_child(_light)
	_fx.visible = not s.is_empty()
	if s.is_empty():
		return
	var at: Vector3 = s["at"]
	_fx.global_position = at # (the hearth's own height: on the boathouse's deck, not the lake bed under it)
	var flame := _fx.get_node("AnimatedFlame") as Node3D
	flame.scale = Vector3.ONE * lerpf(0.25, 0.85, kindle) # (a few flames until it catches)
	_glow.albedo_color = Color(LODGE_COLOUR.r, LODGE_COLOUR.g, LODGE_COLOUR.b, 0.22 + 0.06 * sin(world.now * 2.0))

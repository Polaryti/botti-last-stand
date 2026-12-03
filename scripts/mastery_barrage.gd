class_name MasteryBarrage
extends Node3D
## A short sequence of visible impacts, owned by the player who triggered it. Remote copies draw
## the same ground tells and strikes without applying damage a second time.

# Pattern, impact material, damage, radius, skill-tree description, optional alternate trigger.
const PROFILES := {
	"duelist": ["fan", "blade", 45.0, 2.45, "Ripostes also send a fan of spectral blades through the counterattack."],
	"berserker": ["fracture", "ember", 49.0, 2.65, "Blood Frenzy tears two jagged rents through the ground."],
	"shadow": ["chain", "shade", 43.0, 2.35, "After a backstab, knives leap from the victim to nearby enemies."],
	"sharpshooter": ["chain", "frost", 45.0, 2.3, "The third hit sends shattering ice from prey to prey."],
	"trapper": ["orbit", "steel", 40.0, 2.25, "A sprung trap throws spinning jaws around its perimeter."],
	"beastmaster": ["converge", "beast", 42.0, 2.45, "The pack signal calls ghostly beasts to converge on your shot.", "", true],
	"guardian": ["cross", "shield", 47.0, 2.75, "The Dome stamps a cross of spectral shields into the ground.", "dome_raised"],
	"warpriest": ["chain", "sun", 48.0, 2.6, "A burning kill sends sundering light through a chain of nearby enemies."],
	"warlord": ["fracture", "stone", 55.0, 2.7, "The third swing splits the ground in two advancing faults."],
	"lancer": ["lance", "steel", 47.0, 2.4, "Your horse's trample sends a cavalry charge on ahead."],
	"paladin": ["orbit", "sun", 47.0, 2.65, "Sacred Steed rides through a turning ring of holy lances."],
	"horse_archer": ["fan", "blade", 44.0, 2.55, "Your mounted arrow sequence fans out from its last target."],
	"necromancer": ["converge", "bone", 44.0, 2.55, "A summon kill raises skeletal spears that close in on the corpse."],
	"elementalist": ["constellation", "prism", 49.0, 2.6, "A charged staff hit erupts in alternating fire, frost and lightning."],
	"illusionist": ["cross", "shade", 46.0, 2.45, "The abandoned decoy fractures into four mirrors that shatter outward."],
	"leaper": ["orbit", "frost", 41.0, 2.65, "Mist Leap plants a ring of frost flowers that open one after another."],
	"rift": ["wake", "shade", 45.0, 2.45, "The last Rift Jump hop tears open a trail behind you."],
	"summoner": ["chain", "spirit", 43.0, 2.55, "A summon kill sends revenant spirits hunting the next targets."],
	"mechanic": ["fracture", "ember", 45.0, 2.35, "The chariot's spinning spikes scatter powder charges down both sides."],
	"inventor": ["constellation", "prism", 47.0, 2.65, "Every invention ejects a mixed payload that bursts across the field."],
	"bo_master": ["fan", "blade", 43.0, 2.5, "A connecting vault throws a fan of spinning afterimages of your staff."],
	"spirit_walker": ["converge", "spirit", 45.0, 2.65, "Returning to your body calls wandering spirits to rush the spot."],
	"iron_mountain": ["fracture", "stone", 51.0, 2.8, "A charged Stomp cracks into two moving rows of rock spires."],
	"blade_dancer": ["orbit", "blade", 46.0, 2.6, "The second sweep throws paired blades around you in a spiral."],
	"mirror_step": ["fan", "frost", 46.0, 2.35, "Undoing a hit sends shards back towards the strike."],
	"void_walker": ["converge", "shade", 50.0, 2.65, "When Void closes, tears pull together and burst where you reappear."],
	"apothecary": ["orbit", "venom", 39.0, 2.7, "Tonic scatters green flasks around you that burst against nearby enemies."],
	"pestilence": ["chain", "venom", 39.0, 2.55, "A poisoned death sends infectious bulbs towards nearby prey."],
	"rat_king": ["fracture", "bone", 43.0, 2.4, "A rat kill cracks open two trails of gnawing teeth."],
	"warlock": ["orbit", "thunder", 51.0, 2.6, "Last Command hurls a volley of storm forks around its caster.", "art_cast"],
	"gunner": ["constellation", "ember", 51.0, 2.7, "Last Command scatters secondary shells around the artillery target.", "bombardment", true, 4.25],
	"vanguard": ["lance", "steel", 47.0, 2.7, "Last Command marches a line of spectral standards out in front."],
	"thief": ["wake", "blade", 41.0, 2.35, "A successful Steal leaves blades along your escape route.", "", true],
	"mercenary": ["converge", "shade", 45.0, 2.55, "An unseen kill folds its shadows inwards until they burst.", "", true],
	"highwayman": ["fan", "blade", 45.0, 2.4, "Tossed knives leave behind a delayed fan of ricochets."],
	"star_reader": ["constellation", "star", 47.0, 2.6, "Falling Star breaks into a constellation of smaller comets."],
	"worlds_traveler": ["cross", "shade", 42.0, 2.55, "Your Waygate exit sheds four rifts around you."],
	"pathfinder": ["converge", "star", 41.0, 2.6, "A new find shakes loose buried runes that converge on your beacon.", "", true],
	"reaver": ["lance", "water", 44.0, 2.5, "A kill calls up a cutting bow wave.", "", true],
	"rigger": ["fracture", "steel", 44.0, 2.5, "Setting rope sends two lines of whipping hooks across the ground."],
	"leviathan_hunter": ["cross", "water", 49.0, 2.6, "Marked prey draws a crest of jagged fins.", "", true],
	"tidewarden": ["orbit", "water", 44.0, 2.7, "A shell-fed trident strike sends a ring of breaking surf around you."],
	"stormcaller": ["chain", "thunder", 49.0, 2.65, "Stormspear leaves a delayed lightning chain at its impact.", "storm_impact", true],
	"deepcaller": ["lance", "water", 49.0, 2.65, "A serpent kill calls a line of fins up behind the victim.", "", true],
	"godslayer": ["fracture", "sun", 52.0, 2.8, "Deicide's landing tears two golden faults across the field."],
	"adorer": ["converge", "venom", 44.0, 2.65, "A poisoned kill while Changed draws alchemical spores into a collapse.", "", true],
	"adorer_pelagros": ["constellation", "ember", 51.0, 2.7, "A connecting Feast scatters hearth coals that erupt in succession."],
	"tollkeeper": ["orbit", "star", 42.0, 2.55, "A collected debt scatters burning obols around the debtor.", "", true],
	"boatman": ["wake", "water", 43.0, 2.5, "Crossing calls up breakers along its wake.", "", true],
	"psychopomp": ["constellation", "spirit", 44.0, 2.65, "The lantern scatters a field of errant spirits."],
}

const STYLES := ["blade", "ember", "shade", "frost", "steel", "spirit", "sun", "stone", "bone", "prism", "venom", "thunder", "star", "water", "beast", "shield"]
const MARK_TIME := 0.32
const BEAT := 0.14
const IMPACT_TIME := 0.38
const MAX_POINTS := 6
const MAX_VIEW_DISTANCE := 65.0

var _world: World
var _source: Player
var _points := PackedVector3Array()
var _echo_from := Vector3.ZERO
var _radius := 0.0
var _damage := 0.0
var _style := 0
var _startup := 0.0
var _elapsed := 0.0
var _next := 0
var _hit_zombies := {}
var _hit_rivals := {}
var _tells: Array[MeshInstance3D] = []
var _bursts: Array[MeshInstance3D] = []


static func decorate(id: String, final: Dictionary, primary: Array) -> void:
	if not PROFILES.has(id):
		return # Chaotic already supplies Pyromaniac's barrage.
	var profile: Array = PROFILES[id]
	final["desc"] += "\n" + str(profile[4])
	var alternate := profile.size() > 5 and str(profile[5]) != ""
	var effect: Dictionary = {} if alternate else primary[2].duplicate()
	var event: String = profile[5] if alternate else primary[0]
	effect["cd"] = maxf(2.5, float(effect.get("cd", 0.0)))
	effect["barrage_id"] = id
	if profile.size() > 6:
		effect["at_target"] = profile[6]
	(final["on"] as Array).append(AbilityData.t(event, "barrage", effect))


static func launch(p: Player, effect: Dictionary, context: Dictionary) -> void:
	var profile: Array = PROFILES[effect["barrage_id"]]
	var here := p.global_position
	var at := here
	var z: Zombie = context.get("z")
	if effect.get("at_target", false):
		at = context.get("at", z.position if is_instance_valid(z) else here)
		if context.has("rival") and not context.has("at"):
			var peer := int(context["rival"])
			var rival: Target = Net.avatar(peer)
			if not rival:
				rival = Net.local_player(peer)
			if rival:
				at = rival.global_position
	var was: Vector3 = context.get("from", here)
	var forward := -p.global_basis.z
	if at.distance_squared_to(here) > 1.0:
		forward = at - here
	elif effect["barrage_id"] == "mirror_step" and context.has("from"):
		forward = was - here
	forward.y = 0.0
	forward = forward.normalized() if forward.length_squared() > 0.01 else Vector3.FORWARD
	var pattern: String = profile[0]
	var points := _plan(p, pattern, at, forward, was)
	if points.is_empty():
		return
	var radius := float(profile[3])
	var style := STYLES.find(profile[1])
	var startup := float(profile[7]) if profile.size() > 7 else 0.0
	play(p.world, at, points, style, radius, startup, p, float(profile[2]) * p.damage_multiplier())
	if Net.active():
		Net.mastery_barrage(at, points, style, radius, startup)


static func _plan(p: Player, pattern: String, at: Vector3, forward: Vector3, from: Vector3) -> PackedVector3Array:
	var w := p.world
	var sites := PackedVector3Array()
	var across := forward.cross(Vector3.UP)
	match pattern:
		"fan":
			for i in 5:
				var spread := deg_to_rad((i - 2) * 25.0)
				sites.append(at + forward.rotated(Vector3.UP, spread) * (3.4 if i % 2 == 0 else 5.7))
		"lance":
			for i in 5:
				sites.append(at + forward * (1.2 + i * 2.35))
		"fracture":
			for i in MAX_POINTS:
				var side := 1.0 if i % 2 == 0 else -1.0
				sites.append(at + forward * (1.8 + floorf(float(i) / 2.0) * 2.5) + across * side * (1.2 + i * 0.21))
		"orbit", "converge", "constellation":
			for i in 5:
				var clock := i * TAU / 5.0
				var distance := 4.0 if pattern == "orbit" else 6.0 - i * 0.95 if pattern == "converge" else (5.0 if i % 2 == 0 else 2.5)
				sites.append(at + forward.rotated(Vector3.UP, clock) * distance)
			sites.append(at)
		"cross":
			sites.append(at)
			for i in 4:
				sites.append(at + forward.rotated(Vector3.UP, i * PI * 0.5) * 4.0)
		"wake":
			var end := p.global_position
			var start := end + (from - end).limit_length(11.0) if from.distance_squared_to(end) > 2.0 else end - forward * 9.0
			for i in 5:
				sites.append(start.lerp(end, (i + 1.0) / 5.0))
		"chain":
			sites.append(at)
			var seen := {}
			for i in range(1, MAX_POINTS):
				var eye := sites[-1]
				var best: Zombie
				var gap := 5.5 * 5.5
				for z: Zombie in w.zombies_near(eye, 6.0, 24):
					var d := z.position.distance_squared_to(eye)
					if d < 0.35 or d >= gap or seen.has(z) or not w.has_line_of_sight(eye + Vector3.UP, z.centre()):
						continue
					best = z
					gap = d
				if best:
					sites.append(best.position)
					seen[best] = true
				else:
					sites.append(at + forward.rotated(Vector3.UP, (i - 2.5) * 0.62) * (3.2 + i * 0.45))
	var points := PackedVector3Array()
	var ground := w.floor_contact(at + Vector3.UP * 0.65)
	for site: Vector3 in sites:
		var probe := Vector3(site.x, site.y + 2.25, site.z)
		var floor := w.floor_contact(probe)
		if absf(floor.y - site.y) > 3.4 or floor.y < World.FALL_DEATH:
			continue
		if floor.distance_squared_to(ground) > 1.0 and not w.has_line_of_sight(ground + Vector3.UP * 1.15, floor + Vector3.UP * 1.15):
			continue
		points.append(floor)
	return points


static func play(w: World, from: Vector3, points: PackedVector3Array, style: int, radius: float, startup: float, source: Player = null, damage := 0.0) -> MasteryBarrage:
	var sequence := MasteryBarrage.new()
	sequence.name = "MasteryBarrage"
	sequence._world = w
	sequence._source = source
	sequence._points = points
	sequence._echo_from = from
	sequence._style = style
	sequence._radius = radius
	sequence._startup = startup
	sequence._damage = damage
	w.add_child(sequence)
	return sequence


func _ready() -> void:
	for i in _points.size():
		var at := _points[i]
		var skin := skin_at(i)
		var tell := MasteryBarrageLook.glyph(skin)
		var burst := MasteryBarrageLook.burst(skin)
		add_child(tell)
		add_child(burst)
		tell.global_position = at + Vector3.UP * 0.09
		burst.global_position = at + Vector3.UP * 0.02
		var heading := _echo_from - at if skin == "beast" else at - _echo_from
		burst.rotation.y = atan2(heading.x, heading.z)
		tell.visible = false
		burst.visible = false
		_tells.append(tell)
		_bursts.append(burst)


func skin_at(i: int) -> String:
	var style: String = STYLES[_style]
	return ["ember", "frost", "thunder", "venom"][i % 4] if style == "prism" else style


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var t := _elapsed - _startup
	while _next < _points.size() and t >= MARK_TIME + _next * BEAT:
		_strike(_next)
		_next += 1
	for i in _points.size():
		var age := t - MARK_TIME - i * BEAT
		var mark := _tells[i]
		mark.visible = age >= -MARK_TIME and age < 0.0
		if mark.visible:
			var charge := smoothstep(-MARK_TIME, 0.0, age)
			mark.scale = Vector3(_radius, 1.0, _radius) * lerpf(0.57, 1.0, charge)
			mark.rotation.y = 1.6 * charge + i * 1.7
		var burst := _bursts[i]
		var approach := skin_at(i) == "beast" and mark.visible
		burst.visible = approach or (age >= 0.0 and age < IMPACT_TIME)
		if approach:
			var crawl := smoothstep(-MARK_TIME, 0.0, age)
			var ahead := Vector3(sin(burst.rotation.y), 0.0, cos(burst.rotation.y))
			burst.global_position = _points[i] - ahead * (2.7 * (1.0 - crawl))
			burst.global_position.y += 0.14 * sin(crawl * TAU)
			burst.scale = Vector3.ONE * (0.65 + crawl * 0.45)
		elif burst.visible:
			burst.global_position = _points[i] + Vector3.UP * 0.02
			var flick := sin(PI * (0.25 + 0.75 * age / IMPACT_TIME))
			var spread := lerpf(0.42, 1.0, age / IMPACT_TIME) * _radius
			burst.scale = Vector3(spread, maxf(0.01, flick * 1.4), spread)
	if t >= MARK_TIME + _points.size() * BEAT + IMPACT_TIME:
		queue_free()


func _strike(index: int) -> void:
	var at := _points[index]
	var style := skin_at(index)
	MasteryBarrageLook.impact(_world, at, _echo_from if index == 0 else _points[index - 1], style, _radius, index)
	if not is_instance_valid(_source) or _source.dead:
		return
	var held := _world.begin_act(_source)
	var centre := at + Vector3.UP * 0.85
	for z: Zombie in _world.zombies_near(centre, _radius + 0.9, 18):
		if not z.is_alive() or not _inside(centre, z.centre()):
			continue
		var key := Vector2i(z.net_id, z.spawn_generation)
		var count := int(_hit_zombies.get(key, 0))
		if count >= 2:
			continue
		_hit_zombies[key] = count + 1
		if count == 0 and not z.control_immune():
			match style:
				"ember", "sun": z.ignite(2.6)
				"venom": z.add_dot(8.0, 3.0)
				"blade", "bone", "beast": z.add_dot(7.0, 2.5, true)
				"stone", "steel", "thunder", "shield": z.stun(0.55)
				_: z.slow(1.7)
		_world.damage_zombie(z, _damage * (1.0 if count == 0 else 0.45), z.position - at, 0.0, z.centre(), false)
	for rival: Target in _world.rivals_near(at, _radius + 0.65):
		var peer := _world.peer_of(rival)
		if _hit_rivals.has(peer) or not _inside(centre, rival.global_position + Vector3.UP * 0.85):
			continue
		_hit_rivals[peer] = true
		_world.hit_rival(rival, _damage * 0.42, at)
		_world.status_rival(rival, Net.Status.SLOW, 0.6)
	_world.end_act(held)


func _inside(from: Vector3, to: Vector3) -> bool:
	var gap := to - from
	return absf(gap.y) < 2.5 and Vector2(gap.x, gap.z).length() <= _radius and _world.has_line_of_sight(from, to)

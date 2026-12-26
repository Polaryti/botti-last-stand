extends RefCounted
## Titella (docs/TITELLA.md): the house, the troupe and the Puppeteer's powers, asked of them without a second phone.
## Run by tests/two_lands_checks.gd, whose land(), foe() and gone() it uses. Two phones: net_test.gd, mode titella.

var two: RefCounted
var t: Node
var w: World
var night: PuppetNight


func _init(lands: RefCounted) -> void:
	two = lands
	t = lands.t


func check(yes: bool, what: String) -> void:
	t.check(yes, what)


func run() -> void:
	var was := Game.test_map
	Game.test_map = "res://maps/titella.tscn"
	w = two.land("titella", Game.Mode.NIGHT)
	Game.test_map = was
	night = w.land as PuppetNight
	w.director.set_process(false)
	w.director.running = false
	night.set_process(false)
	check(night != null and w.map_id == "titella" and w.start_spots.size() == 4 and w.loot_spots.size() >= 10, "Titella opens, with its rule and its places")
	_house()
	await _troupe()
	_powers()
	# With nobody about, what is aimed at the nearest enemy goes where the player looks, not nowhere (LL-158).
	var p := w.player
	var eye := p.eye_position()
	var far := ProfessionCapstone._aimed(p, eye, 52.0)
	var off := ProfessionCapstone._aimed(p, eye, 16.0, p.camera.global_basis.z)
	check(w.zombies.is_empty() and far.is_finite() and off.is_finite() and off.distance_to(eye) < 13.0 and (off - eye).dot(p.camera.global_basis.z) > 5.0, "a Ricochet and a barrage have somewhere to go with nobody there (%s, %s)" % [far, off])
	await two.gone(w)


## Everyone can walk from the stage to every knot, lamp and pair of scissors.
func _house() -> void:
	var from := w.start_spots[0]
	var ends: Array[Vector3] = []
	ends.assign(TitellaLand.KNOTS + TitellaLand.SCISSORS + PuppetNight.LAMPS + w.loot_spots)
	var lost: Array[Vector3] = []
	for at: Vector3 in ends:
		var to := w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(at)))
		if Vector2(to.x - at.x, to.z - at.z).length() > 3.2 or w.grid.path(from, to).is_empty():
			lost.append(at)
	check(lost.is_empty(), "every knot, lamp and supply can be walked to from the stage (%s)" % [lost])
	check(absf(w.ground_at(TitellaLand.CALL) - TitellaLand.STAGE) < 0.1 and absf(w.ground_at(PuppetNight.LAMPS[0]) - TitellaLand.GALLERY) < 0.1 and absf(w.ground_at(TitellaLand.KNOTS[2]) - TitellaLand.FOYER) < 0.1, "the stage, the galleries and the foyer are as high as the rules think")


func _troupe() -> void:
	for id: String in PuppetModels.KINDS:
		var z: Zombie = two.foe(w, id, Vector3(-4 + PuppetModels.KINDS.find(id) * 2.0, 0, -14))
		check(z != null and z.type_id == id and z.mesenlla_mind is PuppetMind and Icons.exists(str(z.def["icon"])) and Sfx.NAMES.has(PuppetMind_sound(z)), "%s is carved, has a head, a sign and a sound" % id)
		if id != "string_knot":
			check((z.mesenlla_mind as PuppetMind).phase == "drop", "and is let down on its threads")
	await t.frames(3)
	# Each does what it does: a target in reach, and time.
	w.player.global_position = Vector3(0, TitellaLand.STAGE, -14)
	for one: Array in [["nutcracker", 2.4, "tell"], ["harlequin", 6.0, "tell"], ["ballerina", 6.0, "tell"]]:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var z: Zombie = two.foe(w, one[0], Vector3(0, 0, -14.0 - float(one[1])) if float(one[1]) < 6.5 else Vector3.ZERO)
		var mind := z.mesenlla_mind as PuppetMind
		mind.phase = ""
		mind.cooldown = 0.0
		z._sees = true
		check(mind.tick(z, w.player, w.player.global_position - z.position, z.position.distance_to(w.player.global_position), 0.02) and mind.phase == one[2], "%s shows its blow before it (%s)" % [one[0], mind.phase])
	for seal: MistSeal in w.mist_seals.duplicate():
		seal.fizzle()
	var u: Zombie = two.foe(w, "understudy", Vector3(3, 0, -14))
	night._roles[u.net_id] = ["ranger", 1]
	PuppetModels.dress(u._visual if u._visual.has_meta("dims") else u._visual.get_child(0), night.stands_in(u.net_id))
	check(u._visual.find_child("Dress", true, false) != null and u._visual.find_child("Hood", true, false) != null, "the Understudy wears the colours of whoever it stands in for")
	night.lights_most = 3
	night.lights = 1
	night.phase = PuppetNight.Phase.PLAY
	u.next_hitter = -1
	u.take_damage(9999.0, Vector3.FORWARD, 0.0, u.centre())
	check(night.lights == 2, "and broken, it lights a footlight (%d)" % night.lights)
	for z: Zombie in w.zombies.duplicate():
		z.release()


func PuppetMind_sound(z: Zombie) -> String:
	return Zombie.MESENLLA_VOICES[z.type_id]


## The strings, in the hands of this phone's player.
func _powers() -> void:
	var p := w.player
	night.boss = p.net_id()
	night.phase = PuppetNight.Phase.PLAY
	p.puppeteer = true
	p.strings = Puppeteer.new(p, night)
	p.strings.begin()
	var s := p.strings
	check(p.max_hp() == s.max_hp() and p.hp == s.max_hp() and p.slots == [null, null] and p.weapon_def().is_empty(), "the Puppeteer has a health of their own and nothing in their hands")
	s.hauled = 0.0
	s.hanging = true
	p.global_position = Vector3(0, 8, 0)
	p.guard_left = 0.0
	p.velocity = Vector3.ZERO
	for k in 40:
		s.step(1.0 / 60.0)
	check(p.global_position.y > 7.4, "hanging, they do not fall (%.1f)" % p.global_position.y)
	p.input_jump = true
	s.step(1.0 / 60.0)
	for k in 6:
		s.step(1.0 / 60.0)
	check(not s.hanging, "a jump lets go")
	p.input_jump = true
	s.step(1.0 / 60.0)
	check(s.hanging, "and another catches the thread again")
	p.yaw = 0.0
	p.rotation.y = 0.0
	p.pitch = 0.5
	p.head.rotation.x = 0.5
	p.global_position = Vector3(0, 3, 20)
	check(s.press("pull_zip") and s.charges == Puppeteer.ZIP_CHARGES - 1, "they fly to where they look")
	var from := p.global_position
	for k in 80:
		s.step(1.0 / 60.0)
	check(p.global_position.distance_to(from) > 8.0 and s.hanging and p.global_position.y <= TitellaLand.SKY + 0.1, "and hang there (%s)" % p.global_position)
	s.thread = 5.0
	check(not s.may("pull_troupe") and s.missing("pull_troupe") != "" and s.may("pull_zip"), "with no thread there is no troupe, and there is a way to fly")
	night.lit_left = 3.0
	check(not s.may("pull_swap"), "in the limelight they cannot change places")
	var was := p.hp
	s.struck(100.0, Vector3.ZERO, 0)
	check(absf(was - p.hp - 100.0 * PuppetNight.LIGHT_HURTS) < 1.0, "and every blow counts for more (%.0f)" % (was - p.hp))
	night.lit_left = 0.0
	night.armed = 77
	s.struck(10.0, Vector3.ZERO, 77)
	check(s.dazed > 0.0 and not s.hanging, "the golden scissors bring them down")
	night.armed = 0
	s.dazed = 0.0
	night.lights = 1
	s.struck(9000.0, Vector3.ZERO, 0)
	check(not p.dead and s.hauled > 5.0 and night.lights == 2, "beaten while a knot holds, they are hauled away, and a footlight burns again")
	s.cut_loose()
	check(not s.strung() and not s.may("pull_zip") and s.max_hp() < (Puppeteer.HP + Puppeteer.HP_EACH * night.hero_count()), "with the cross down there are no threads")
	# Their buttons: none on another, on the attack, the jump or the map.
	var hud := Hud.new()
	hud.visible = false
	t.add_child(hud)
	hud.player = p
	for wide: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(960, 720)]:
		hud.size = wide
		hud._layout()
		var over: Array[String] = []
		var mine: Array[String] = ["fire", "jump"]
		mine.append_array(Puppeteer.IDS)
		for a in mine.size():
			var one: Dictionary = hud._buttons[mine[a]]
			for b in a:
				var two_: Dictionary = hud._buttons[mine[b]]
				if (one["pos"] as Vector2).distance_to(two_["pos"]) < float(one["r"]) + float(two_["r"]):
					over.append("%s/%s" % [mine[a], mine[b]])
			if Rect2(hud.minimap.position, hud.minimap.size).grow(float(one["r"]) - 6.0).has_point(one["pos"]) and mine[a] != "jump":
				over.append(mine[a] + "/map")
		check(over.is_empty(), "the five buttons of the Puppeteer leave each other room at %s (%s)" % [wide, ", ".join(over)])
	hud.player = null
	hud.queue_free()
	for id: String in Puppeteer.IDS:
		check(Icons.exists(s.icon(id)), "%s has a sign" % id)
	for k in 3:
		check(Icons.exists(PuppetNight.SCENE_ICONS[k]), "%s has a sign" % PuppetNight.SCENE_WORDS[k])
	p.strings = null
	p.puppeteer = false

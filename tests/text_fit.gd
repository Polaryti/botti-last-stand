extends Node
## Every text on every screen has room: on a short phone, a long one and a tablet, in Valencian and in English.
## Mario has had to report cut-off words more than once (LL-011, LL-109); this looks for them so that he need not.
##   a line on one row wider than its label, or its button
##   a text taller than its box, where nothing scrolls
##   words outside the screen, or outside the card, the panel or the button they are on

const SHAPES := {"16:9": Vector2i(1280, 720), "20:9": Vector2i(1616, 720), "4:3": Vector2i(1280, 960)}
var m: Main
var checks := 0
var failures := 0
var _told := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.quality_auto = false
	Game.quality = 0
	Game.doubloons = 900
	var was := get_window().size
	for tongue: String in ["ca", "en"]:
		if tongue == "ca":
			Lingo.speak("ca")
		else:
			Lingo.fall_silent()
		for shape: String in SHAPES:
			get_window().size = SHAPES[shape]
			await _tour("%s %s" % [tongue, shape])
	get_window().size = was
	Lingo.fall_silent()
	Sfx.stop_all()
	await get_tree().create_timer(0.2).timeout
	print("RESULT: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _tour(how: String) -> void:
	m = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	await _look(how, "title")
	m.show_settings(); await _look(how, "settings")
	m.show_map_picker()
	var atlas := m.panel.find_child("WorldAtlas", true, false) as WorldAtlas
	for view: String in WorldAtlas.VIEWS:
		atlas.show_view(view)
		await _look(how, "atlas " + view)
		for id: String in WorldAtlas.spots_of(view):
			if Game.MAPS.has(id):
				atlas.picked.emit(id); await _look(how, "atlas, " + id)
	m.show_conquest_picker(); await _look(how, "conquest")
	m.show_fort_picker(); await _look(how, "forts")
	m.show_class_picker(Game.Mode.NIGHT); await _look(how, "classes")
	m.show_store(); await _look(how, "store")
	for id: String in ClassDefs.ALL:
		m.show_store(id); await _look(how, "store " + id)
	for section: String in ShopDefs.SECTIONS:
		m.show_store("", -1, section); await _look(how, "store, " + section)
	for item: String in ShopDefs.in_section("maps"):
		m.show_store(item, -1, "maps"); await _look(how, "store " + item)
	for t in 4:
		m.show_armory("infantry", t); await _look(how, "armory %d" % t)
	m.show_armory(Magitech.ID, 0); await _look(how, "armory of the Magitechian")
	m.show_workshop(); await _look(how, "workshop")
	m.show_codex(); await _look(how, "codex")
	m.show_changelog(); await _look(how, "changelog")
	for t in 3:
		m.show_together(t); await _look(how, "together %d" % t)
	m.show_leaderboard(); await _look(how, "leaderboard")
	for map: String in Places.ORDER:
		m._clear_ui()
		Game.night_map = map
		Game.conquest = Game.CONQUEST_MAPS.has(map)
		if Game.conquest:
			Game.conquest_map = map
		Game.mode = Game.Mode.NIGHT
		var l: Control = m._loading_screen()
		await _look(how, "loading " + map)
		l.queue_free()
	Game.night_map = "village"
	Game.conquest = false
	Game.player_class = Magitech.ID
	m.start_game(Game.Mode.NIGHT)
	for i in 3000:
		await get_tree().process_frame
		if m.world and m.world.player and m.world.now > 0.4 and m.world.mode == Game.Mode.NIGHT:
			break
	var p := m.world.player
	p.guard_left = 99999.0
	m.world.director.running = false
	m.toggle_tree(); await _look(how, "machine, empty"); m.close_tree()
	for s: String in Magitech.SYNERGIES.keys().slice(0, 6):
		for c: String in Magitech.SYNERGIES[s]["needs"]:
			if not p.rig.cards.has(c):
				MagitechianKit.fit(p, c)
	m.toggle_tree(); await _look(how, "machine"); m.close_tree()
	var all := Magitech.CARDS.keys().filter(func(c: String) -> bool: return not p.rig.cards.has(c))
	var hand := p.rig.choices()
	for at in range(0, all.size(), hand): # (every upgrade, as it is offered)
		var four: Array = all.slice(at, at + hand)
		for turned in 2: # (each beside its neighbours both ways about: one column in two is a pixel narrower, LL-147)
			p.points = 1
			p.rig.deck.assign(four)
			p.rig.offer.assign(four)
			m.toggle_tree(); await _look(how, "offer of " + ", ".join(four)); m.close_tree()
			four.push_back(four.pop_front())
	# And the longest of them with the line under it that says what it would complete.
	var kept := p.rig.cards.duplicate()
	var longest := Magitech.CARDS.keys().filter(func(c: String) -> bool: return not Magitech.synergies_of(c).is_empty())
	longest.sort_custom(func(a: String, b: String) -> bool: return Magitech.says(a).length() > Magitech.says(b).length())
	for at in range(0, 16, hand):
		var four: Array = longest.slice(at, at + hand)
		p.points = 1
		p.rig.cards.clear()
		for c: String in four:
			for part: String in Magitech.SYNERGIES[Magitech.synergies_of(c)[0]]["needs"]:
				if Magitech.CARDS.has(part) and not four.has(part) and not p.rig.cards.has(part):
					p.rig.cards.append(part)
		p.rig.deck.assign(four)
		p.rig.offer.assign(four)
		m.toggle_tree(); await _look(how, "the longest, " + ", ".join(four)); m.close_tree()
	p.rig.cards.assign(kept)
	p.points = 0
	var had := [p.rig.frame, p.level]
	for frame: String in Magitech.FRAMES: # (what each weapon may become)
		p.rig.frame = frame
		p.level = Magitech.EVOLVES
		m.toggle_tree(); await _look(how, "what the %s becomes" % frame); m.close_tree()
	p.rig.frame = had[0]
	p.level = had[1]
	m.show_pause(); await _look(how, "pause"); m._resume()
	m.hud.map_requested.emit(); await _look(how, "map"); m._resume()
	# The end of a match, with little and with all that one match could ever earn.
	for much: bool in [false, true]:
		m._rewards = [{"coin": true, "text": "+35 Botti Doubloons"}, {"points": true, "text": "+60 leaderboard points"}]
		if much:
			for feat: String in Magitech.FEATS.keys().slice(0, 4):
				m._rewards.append({"class": Magitech.ID, "text": "Feat: %s. Opened: %s" % [Magitech.title(feat), ", ".join(Magitech.gives(feat).map(func(id: String) -> String: return Magitech.title(id)))]})
			for id: String in ["bandit", Magitech.ID, "tidecaller"]:
				m._rewards.append({"class": id, "text": "%s unlocked!" % ClassDefs.ALL[id]["name"]})
			var card: String = longest[0]
			m._rewards.append({"card": card, "text": "Magitechian upgrade found: %s. %s" % [Magitech.title(card), Magitech.says(card)]})
			m._rewards.append({"text": "+%d support mastery for %s (%d total)" % [12, "Heavy Infantry", 240]})
		var line := "Slain by Child of the Woods.\nSurvived 9:59 as Woodland Cavalry: 412 kills, level 10. New best!\nSupport · 14 assists · 9 interrupts · 3 saves\nYour host can take everyone back to the room for another night."
		m._end_card("The Great Portal has fallen", line, [["Play again", m.show_menu], ["Change class", m.show_menu], ["Menu", m.show_menu]])
		await _look(how, "summary, all of it" if much else "summary")
		var view := get_viewport().get_visible_rect()
		for b: Button in m.panel.find_children("*", "Button", true, false):
			_check(view.encloses(b.get_global_rect()), "%s: \"%s\" is in sight under the summary (%s)" % [how, b.text, b.get_global_rect()])
		m.panel.queue_free()
	_key(how)
	# The lands of Times of Conquest: their screens in play, and their maps.
	for land: Array in [["gelmar", Game.Mode.FORT], ["alhora", Game.Mode.NIGHT], ["rodamon", Game.Mode.FORT], ["endins", Game.Mode.NIGHT], ["tornada", Game.Mode.NIGHT]]:
		m.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		Game.night_map = land[0] if land[1] == Game.Mode.NIGHT else "village"
		Game.fort_map = land[0] if land[1] == Game.Mode.FORT else "fort"
		Game.player_class = "infantry"
		Game.conquest = Game.CONQUEST_MAPS.has(land[0])
		if Game.conquest:
			Game.conquest_map = land[0]
		m = load("res://scenes/main.tscn").instantiate()
		add_child(m)
		m.start_game(land[1])
		for i in 3000:
			await get_tree().process_frame
			if m.world and m.world.player and m.world.now > 0.4 and m.world.mode == land[1]:
				break
		m.world.player.guard_left = 99999.0
		await _look(how, "playing " + land[0])
		if m.world.astra_war: # the vote for a landing, and the war with everything on screen at once
			var war := m.world.astra_war
			m.world.director.elapsed = AstraWar.CHOOSE_FROM + 0.3
			for i in 4: await get_tree().process_frame
			await _look(how, "landing on " + land[0])
			war.set_physics_process(false)
			war.phase = AstraWar.Phase.WAR
			for i in war.land.ring - 1:
				war.owned[i] = true
			m.world.player.aboard = -1
			m.world.player.global_position = war.standard_at(war.land.ring - 1) + Vector3(0, 0.5, 6)
			await _look(how, "at war on " + land[0])
		m.hud.map_requested.emit(); await _look(how, "map of " + land[0]); m._resume()
	# Titella, as the Puppeteer sees it: five buttons of its own, and its threads.
	m.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	Game.conquest = false
	Game.test_map = "res://maps/titella.tscn"
	m = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	for i in 3000:
		await get_tree().process_frame
		if m.world and m.world.player and m.world.now > 0.4 and m.world.land is PuppetNight:
			break
	Game.test_map = ""
	var night := m.world.land as PuppetNight
	await _look(how, "the light goes round on titella")
	night.lights_most = 7
	night.lights = 5
	night.boss = m.world.player.net_id()
	night.phase = PuppetNight.Phase.PLAY
	m.world.player.strings = Puppeteer.new(m.world.player, night)
	m.world.player.strings.begin()
	m.world.player.strings.hauled = 0.0
	await _look(how, "holding the threads on titella")
	for k in 3:
		m.world.player.strings.next_scene = k
		for id: String in Puppeteer.IDS:
			var wide := UiTheme.bold_font().get_string_size(Lingo.say(m.world.player.strings.words(id)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, m.hud.HUD_SMALL).x
			_check(wide < 118.0, "%s: \"%s\" fits under its button (%.0f)" % [how, Lingo.say(m.world.player.strings.words(id)), wide])
	m.world.player.strings = null
	Game.night_map = "village"
	Game.fort_map = "fort"
	Game.conquest = false
	Game.conquest_map = "astravale"
	m.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## The key of the map is drawn by hand: its box is measured from its words.
func _key(how: String) -> void:
	for row: String in MapPanel.KEY:
		var w := UiTheme.bold_font().get_string_size(Lingo.say(MapPanel.KEY[row]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, MapPanel.KEY_SIZE).x
		_check(32.0 + w < MapPanel.key_width(MapPanel.KEY.keys()) and w < 250.0, "%s: the map's key has room for \"%s\"" % [how, MapPanel.KEY[row]])


func _check(good: bool, what: String) -> void:
	checks += 1
	if not good and not _told.has(what):
		_told[what] = true
		failures += 1
		print("FAIL: ", what)


func _look(how: String, where: String) -> void:
	for i in 3:
		await get_tree().process_frame
	var wrong: Array[String] = []
	var view := get_viewport().get_visible_rect()
	for c: Control in m.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and (c is Label or c is Button or c is RichTextLabel) and c.modulate.a > 0.01:
			var why := _trouble(c, view)
			if why != "":
				wrong.append(why)
	_check(wrong.is_empty(), "%s, %s: %s" % [how, where, "; ".join(wrong.slice(0, 6))])


## Whether a thing's edge can be seen (the places on a chart are buttons with nothing drawn round them).
func _has_edge(c: Control) -> bool:
	var style := c.get_theme_stylebox("panel" if c is PanelContainer else "normal")
	if style is StyleBoxFlat:
		var flat := style as StyleBoxFlat
		return (flat.draw_center and flat.bg_color.a > 0.02) or (flat.border_width_left > 0 and flat.border_color.a > 0.02)
	return style is StyleBoxTexture


func _trouble(c: Control, view: Rect2) -> String:
	var text := str(c.get("text")) if not c is RichTextLabel else (c as RichTextLabel).get_parsed_text()
	if text.strip_edges() == "":
		return ""
	var said := "\"%s\"" % Lingo.say(text).left(48).replace("\n", " / ")
	var box := c.get_global_rect()
	var words := box
	if c is Label:
		var l := c as Label
		var size := l.minimum_font_size if l.resize_font_to_fit else l.get_theme_font_size("font_size") # (UiTheme.keep_whole)
		var need := l.get_theme_font("font").get_multiline_string_size(Lingo.say(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			if need > box.size.x + 1.5:
				return "%s is cut: %d wide in %d" % [said, need, box.size.x]
			# (where the words themselves are, in a label that may be wider than they)
			var free := box.size.x - need
			words.position.x += free * (0.5 if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 1.0 if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
			words.size.x = need
		elif l.get_line_count() * l.get_line_height() > box.size.y + 4.0:
			return "%s is cut: %d lines in %d" % [said, l.get_line_count(), box.size.y]
	elif c is Button:
		var b := c as Button
		var need := b.get_theme_font("font").get_string_size(Lingo.say(text), HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		if b.autowrap_mode == TextServer.AUTOWRAP_OFF and need > box.size.x + 0.5:
			return "%s is cut: %d wide on a button of %d" % [said, need, box.size.x]
	else:
		var r := c as RichTextLabel
		if not r.scroll_active and r.get_content_height() > box.size.y + 3.0:
			return "%s is cut: %d high in %d" % [said, r.get_content_height(), box.size.y]
	# What holds it: the nearest thing with an edge that is seen. Inside something that scrolls, only its sides count.
	var up := c.get_parent_control()
	var scrolls := false
	while up != null:
		var edge := up.get_global_rect()
		if up is ScrollContainer or up is DragScroll:
			scrolls = true
			if words.end.x > edge.end.x + 1.5 or words.position.x < edge.position.x - 1.5:
				return "%s runs past what it scrolls in" % said
		elif (up is PanelContainer or up is Button) and _has_edge(up):
			if words.end.x > edge.end.x + 1.5 or words.position.x < edge.position.x - 1.5 or (not scrolls and (words.end.y > edge.end.y + 1.5 or words.position.y < edge.position.y - 1.5)):
				return "%s sticks out of its box (%s in %s)" % [said, str(words), str(edge)]
		up = up.get_parent_control()
	if words.end.x > view.end.x + 1.5 or words.position.x < -1.5 or (not scrolls and (words.end.y > view.end.y + 1.5 or words.position.y < -1.5)):
		return "%s is off the screen (%s)" % [said, str(words)]
	return ""

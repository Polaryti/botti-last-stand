class_name AstraHud
## What the HUD shows of the conquest of Astravale (AstraWar): the Armada's resolve and the seven regions
## under the clock, where to go next in the world itself, the choice of a landing, the deck guns, and how
## long until you are back.

const ICONS := ["anchor", "tree", "region_lake", "region_star", "region_statue", "region_forge", "region_orrery"]
const RED := Color(1.0, 0.36, 0.42)
const GOLD := Color(1.0, 0.84, 0.46)


static func clock_words(w: World) -> String:
	var war := w.astra_war
	match war.phase:
		AstraWar.Phase.FLIGHT:
			if war.chosen < 0:
				return "Landing chosen in %d" % maxi(0, ceili(AstraWar.CHOOSE_BY - war.elapsed()))
			var left := war.chosen_at + AstraWar.TURN_IN - war.elapsed()
			return "Over %s in %d" % [AstraLand.SHORT[war.chosen], ceili(left)] if left > 0.0 else "Leap!"
		AstraWar.Phase.WON: return "Astravale is taken"
		AstraWar.Phase.LOST: return "The Navy withdraws"
	return Game.clock(war.elapsed())


static func colour(war: AstraWar, i: int) -> Color:
	if war.owned[i]:
		return AstraWar.FLAG_BLUE
	return GOLD if war.wards_left(i) == 0 else RED


## Under the clock: resolve as a bar, and the regions as they lie, each in the colour of whoever holds it.
static func draw_state(h: Hud, s: Vector2, top: float) -> float:
	var war := h.player.world.astra_war
	const W := 300.0
	var x := s.x * 0.5 - W * 0.5
	Ink.style_box(h.pen, h._backing, Rect2(x - 12.0, top, W + 24.0, 62.0))
	var left := war.resolve / AstraWar.RESOLVE_FULL
	var low := left <= 0.3
	var col := AstraWar.FLAG_BLUE if not low else UiTheme.BLOOD.lightened(0.2 + 0.15 * sin(Time.get_ticks_msec() * 0.008))
	var word := UiTheme.bold_font().get_string_size(Lingo.say("Resolve"), HORIZONTAL_ALIGNMENT_LEFT, -1, h.HUD_SMALL).x + 12.0
	h._bar(Rect2(x + word, top + 8.0, W - 36.0 - word, 13.0), left, col)
	h._text("Resolve", Vector2(x, top + 20.0), h.HUD_SMALL, UiTheme.BONE)
	h._text("%d" % ceili(war.resolve), Vector2(x + W - 28.0, top + 20.0), h.HUD_SMALL, UiTheme.BONE)
	var step := W / 7.0
	for n in AstraLand.COUNT:
		var i := n
		var at := Vector2(x + step * (n + 0.5), top + 43.0)
		var c := colour(war, i)
		var reach := war.reachable(i)
		var r := 13.0
		if war.strike == i:
			r += 1.5 + sin(Time.get_ticks_msec() * 0.01) * 1.5
			c = Color(1.0, 0.6, 0.25)
		Ink.circle(h.pen, at, r, Color(0.05, 0.05, 0.09, 0.9))
		Ink.circle(h.pen, at, r - 2.0, Color(c, 0.95 if war.owned[i] else 0.3 if reach else 0.1))
		if not war.owned[i]:
			for k in 3: # its ward-stones, still standing
				if war.broken[i] & (1 << k) == 0 and i != AstraLand.ORRERY:
					var a := -PI * 0.5 + TAU * k / 3.0
					Ink.arc(h.pen, at, r, a - 0.8, a + 0.8, 8, Color(c, 1.0 if reach else 0.45), 2.5, true)
			if war.wards_left(i) == 0:
				Ink.arc(h.pen, at, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(war.hold[i], 0.0, 1.0), 20, GOLD, 3.0, true)
		elif war.hold[i] < 1.0:
			Ink.arc(h.pen, at, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(war.hold[i], 0.0, 1.0), 20, Color(1.0, 0.6, 0.25), 3.0, true)
		h._sign(Icons.glyph(ICONS[i]), Rect2(at - Vector2.ONE * 8.0, Vector2.ONE * 16.0), Color(1, 1, 1, 1.0 if reach or war.owned[i] else 0.5))
	return top + 66.0


## In one row with the other chips: what matters most just now.
static func chips(p: Player) -> Array:
	var war := p.world.astra_war
	var out: Array = []
	if war.phase == AstraWar.Phase.FLIGHT:
		if war.gun_by(p) >= 0:
			out.append(["At a deck gun: fire", "broadside", GOLD])
		return out
	if war.phase != AstraWar.Phase.WAR:
		return out
	var i := AstraLand.region_at(p.global_position, 2.0)
	if war.strike >= 0:
		var name: String = AstraLand.SHORT[war.strike]
		if war.strike_on:
			out.append(["%s under attack: %d%%" % [name, ceili(war.hold[war.strike] * 100.0)], "standard", RED])
		else:
			out.append(["They come for %s in %d s" % [name, maxi(0, ceili(war.strike_lands - war.elapsed()))], "standard", Color(1.0, 0.65, 0.35)])
	if i >= 0 and i != AstraLand.ORRERY and not war.owned[i]:
		if war.wards_left(i) > 0:
			out.append(["%s: %d ward-stones stand" % [AstraLand.SHORT[i], war.wards_left(i)] if war.wards_left(i) > 1 else "%s: 1 ward-stone stands" % AstraLand.SHORT[i], "ward_stone", RED])
		else:
			out.append(["Raise the standard: %d%%" % floori(war.hold[i] * 100.0), "standard", GOLD])
	elif war.open() and war.boss == null and i != AstraLand.ORRERY:
		out.append(["The Orrery is open", "region_orrery", GOLD])
	if war.slide().length() > 0.4:
		out.append(["The ground slides", "region_orrery", RED])
	return out


## Where to go, in the world itself.
static func draw_marks(h: Hud) -> void:
	var p := h.player
	var w := p.world
	var war := w.astra_war
	if war == null or p.dead:
		return
	if war.phase == AstraWar.Phase.FLIGHT:
		if p.aboard == 0 and not choosing(p) and war.gun_by(p) < 0:
			for g in AstraWar.DECK_GUNS.size():
				var at := war.flagship.deck_transform() * (AstraWar.DECK_GUNS[g] + Vector3(0, 1.0, 0))
				if at.distance_to(p.global_position) > 2.2:
					_mark(h, at, "broadside", GOLD, "GUN", false)
		return
	if war.phase != AstraWar.Phase.WAR:
		return
	var i := AstraLand.region_at(p.global_position, 4.0)
	if i >= 0 and not war.owned[i] and i != AstraLand.ORRERY:
		if war.wards_left(i) > 0:
			var near := -1
			var best := INF
			for k in 3:
				if war.broken[i] & (1 << k) == 0:
					var d := war.ward_at(i, k).distance_to(p.global_position)
					if d < best:
						best = d
						near = k
			for k in 3:
				if war.broken[i] & (1 << k) == 0:
					_mark(h, war.ward_at(i, k) + Vector3.UP * 4.2, "ward_stone", RED, "", k == near)
		else:
			_mark(h, war.standard_at(i) + Vector3.UP * 3.0, "standard", GOLD, "HOLD HERE", true)
		return
	# Between regions: the one under attack, else each that can be gone for.
	if war.strike >= 0:
		_mark(h, war.standard_at(war.strike) + Vector3.UP * 6.0, "standard", Color(1.0, 0.6, 0.25), AstraLand.SHORT[war.strike], true)
	if war.open() and war.boss == null:
		_mark(h, war.standard_at(AstraLand.ORRERY) + Vector3.UP * 8.0, ICONS[AstraLand.ORRERY], GOLD, "Orrery", war.strike < 0)
	var nearest := -1
	var least := INF
	for n in AstraLand.RING:
		if not war.owned[n] and war.reachable(n):
			var d := war.standard_at(n).distance_to(p.global_position)
			if d < least:
				least = d
				nearest = n
	for n in AstraLand.RING:
		if not war.owned[n] and war.reachable(n):
			_mark(h, war.standard_at(n) + Vector3.UP * 8.0, ICONS[n], RED, AstraLand.SHORT[n], n == nearest and war.strike < 0 and not war.open())


static func _mark(h: Hud, at3: Vector3, glyph: String, col: Color, words: String, edge: bool) -> void:
	var cam := h.player.camera
	var to_hud := h.size / Vector2(h.get_viewport().get_visible_rect().size)
	var behind := cam.is_position_behind(at3)
	var at := cam.unproject_position(at3) * to_hud if not behind else Vector2(-999, -999)
	if behind or not Rect2(Vector2.ZERO, h.size).grow(-24.0).has_point(at):
		if edge:
			h._edge_bell(at3, col, glyph)
		return
	at = h.clear(at, 24.0)
	var r := 13.0 + (1.5 * sin(Time.get_ticks_msec() * 0.006) if edge else 0.0)
	Ink.circle(h.pen, at, r + 2.0, Color(0.05, 0.04, 0.07, 0.75))
	Ink.circle(h.pen, at, r, Color(col, 0.9))
	h._sign(Icons.glyph(glyph), Rect2(at - Vector2.ONE * r * 0.75, Vector2.ONE * r * 1.5), Color(0.08, 0.05, 0.08))
	var font := UiTheme.bold_font()
	var text := ("%s %d m" % [Lingo.say(words), roundi(h.player.global_position.distance_to(at3))]).strip_edges()
	h.pen.draw_string_outline(font, at + Vector2(-90, r + 18), text, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, 4, Color(0, 0, 0, 0.85))
	h.pen.draw_string(font, at + Vector2(-90, r + 18), text, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, Color.WHITE)


## Whether the choice of a landing is open to this phone.
static func choosing(p: Player) -> bool:
	var war := p.world.astra_war if p and p.world else null
	return war != null and war.phase == AstraWar.Phase.FLIGHT and war.chosen < 0 and war.elapsed() >= AstraWar.CHOOSE_FROM


## Three cards low on the screen, out of the way of the fight: each region, what it gives, and who wants it.
static func draw_choice(h: Hud, s: Vector2) -> Array[Rect2]:
	var war := h.player.world.astra_war
	var out: Array[Rect2] = []
	var w := minf(250.0, (s.x - 660.0) / 3.0)
	w = maxf(w, 178.0)
	var tall := 104.0
	var x0 := s.x * 0.5 - (w * 3.0 + 24.0) * 0.5
	var y := s.y - tall - 16.0
	var mine := int(war.votes.get(Net.my_id() if Net.active() else 1, -1))
	h._centered("Where do you land?", Vector2(s.x * 0.5, y - 14.0), h.HUD_TEXT, GOLD)
	for k in AstraLand.LANDFALL.size():
		var i: int = AstraLand.LANDFALL[k]
		var r := Rect2(x0 + k * (w + 12.0), y, w, tall)
		out.append(r)
		h.pen.draw_rect(r, Color(0.05, 0.05, 0.11, 0.88))
		Ink.rect(h.pen, r, GOLD if mine == i else Color(AstraLand.LIGHTS[i], 0.6), false, 3.0 if mine == i else 1.5)
		Icons.draw(h.pen, Rect2(r.position + Vector2(8, 8), Vector2(34, 34)), ICONS[i], AstraLand.LIGHTS[i])
		h._text(AstraLand.SHORT[i], r.position + Vector2(50, 31), h.HUD_TEXT, UiTheme.BONE)
		var lines := h._wrap(war.gift(i), w - 20.0, h.HUD_SMALL - 1)
		for n in mini(lines.size(), 3):
			h._text(lines[n], r.position + Vector2(10, 60 + n * 17.0), h.HUD_SMALL - 1, Color(UiTheme.BONE, 0.88))
		for n in war.votes_for(i):
			Ink.circle(h.pen, r.position + Vector2(w - 14.0 - n * 13.0, 14.0), 5.0, GOLD)
	return out


static func draw_down(h: Hud, s: Vector2) -> void:
	var war := h.player.world.astra_war
	if Net.active() or not h.player.dead or war.respawn_left < 0.0:
		return
	h._banner_text("Back in %d" % ceili(war.respawn_left), Vector2(s.x * 0.5, s.y * 0.3), 1.0)

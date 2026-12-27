class_name WorkshopPanel
extends Control
## The Magitechian's page in the Armory: the machine it takes to a match, the deck its upgrades are drawn
## from, the synergies found so far and the feats that open the best of it. A list on one side, what is
## chosen on the other, and one button that does the one thing there is to do with it.

signal closed

const PAGES := ["Build", "Deck", "Synergies", "Feats"]
const TILE := Vector2(104, 114)

static var page := 0
static var family := "" # the Deck's filter: a tag, or everything

var _box: VBoxContainer
var _tabs: HFlowContainer
var _body: HBoxContainer
var _left: VBoxContainer
var _right: VBoxContainer
var _purse: Label
var _picked := ""
var _tiles := {}
var _scroll: DragScroll


func build() -> void:
	var parts := UiScreen.frame(self, "Workshop", func() -> void: closed.emit())
	_box = parts["box"]
	_purse = Label.new()
	_purse.name = "Points"
	_purse.add_theme_font_override("font", UiTheme.bold_font())
	_purse.add_theme_font_size_override("font_size", UiTheme.FS_LEAD)
	_purse.add_theme_color_override("font_color", UiTheme.EMBER)
	(parts["right"] as Control).add_child(_purse)
	_tabs = UiScreen.tabs(_box, PAGES, page, func(i: int) -> void:
		page = i
		_picked = ""
		show_page())
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", UiTheme.GAP)
	_box.add_child(_body)
	show_page()


func show_page() -> void:
	UiScreen.mark_tab(_tabs, page)
	_purse.text = "%d Class Points" % Game.workshop.points
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_tiles.clear()
	var list_card := PanelContainer.new()
	list_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_card.size_flags_stretch_ratio = 1.55
	_body.add_child(list_card)
	_left = VBoxContainer.new()
	_left.add_theme_constant_override("separation", 10)
	list_card.add_child(_left)
	var side := PanelContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(side)
	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", 10)
	side.add_child(_right)
	match page:
		0: _machine_page()
		1: _deck_page()
		2: _synergy_page()
		3: _feat_page()


func _list() -> VBoxContainer:
	_scroll = DragScroll.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	_scroll.add_child(list)
	return list


func _text(words: String, size := UiTheme.FS_BODY, col := UiTheme.BONE, bold := false) -> Label:
	var l := Label.new()
	l.text = words
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", UiTheme.bold_font())
	return l


# --- The machine

func _machine_page() -> void:
	var list := _list()
	var b := Game.workshop
	for shelf: Array in [["Weapon", Magitech.FRAMES], ["Ability", Magitech.CORES], ["Playstyle", Magitech.STYLES]]:
		list.add_child(_text(shelf[0], UiTheme.FS_LEAD, UiTheme.EMBER, true))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		list.add_child(row)
		for id: String in shelf[1]:
			row.add_child(_tile(id, id in [b.frame, b.core, b.style]))
	_pick(_picked if _tiles.has(_picked) else b.frame)


# --- The deck

func _deck_page() -> void:
	var b := Game.workshop
	b.mend()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_left.add_child(top)
	var full := b.deck.size() >= Magitech.DECK_MAX
	var count := _text("Deck: %d of %d" % [b.deck.size(), Magitech.DECK_MAX], UiTheme.FS_LEAD, UiTheme.EMBER, true)
	count.name = "Count"
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	count.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(count)
	# One place for each upgrade a deck may hold: the filled ones in their family's colour.
	var row := Control.new()
	row.name = "Places"
	row.custom_minimum_size = Vector2(120, 26)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var order: Array = Magitech.TAGS.keys()
	var held := b.deck.duplicate()
	held.sort_custom(func(x: String, y: String) -> bool: return order.find(Magitech.CARDS[x]["tag"]) < order.find(Magitech.CARDS[y]["tag"]))
	row.draw.connect(func() -> void:
		var step := minf(22.0, row.size.x / Magitech.DECK_MAX)
		for i in Magitech.DECK_MAX:
			var at := Rect2(i * step, 3.0, step - 4.0, 20.0)
			if i < held.size():
				row.draw_rect(at, Magitech.colour(held[i]))
			else:
				Ink.rect(row, at.grow(-1.0), UiTheme.STEEL, false, 2.0))
	top.add_child(row)
	var word := _text("Full: take one out to add another" if full else "Room for %d more" % (Magitech.DECK_MAX - b.deck.size()), UiTheme.FS_SMALL, UiTheme.ASH)
	word.autowrap_mode = TextServer.AUTOWRAP_OFF
	word.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(word)
	var tags := HFlowContainer.new()
	tags.name = "Families"
	tags.add_theme_constant_override("h_separation", 6)
	tags.add_theme_constant_override("v_separation", 6)
	_left.add_child(tags)
	for tag: String in [""] + Magitech.TAGS.keys():
		var t := Button.new()
		t.text = "All" if tag == "" else str(Magitech.TAGS[tag])
		UiTheme.size_button(t, 44)
		t.add_theme_font_size_override("font_size", UiTheme.FS_SMALL)
		if tag == family:
			UiTheme.selected(t)
		t.pressed.connect(func() -> void:
			Sfx.play("ui_click", -5.0)
			family = tag
			show_page())
		tags.add_child(t)
	var list := _list()
	var grid := HFlowContainer.new()
	grid.name = "Cards"
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	list.add_child(grid)
	# In the deck first, then what you own, then what is still to come, the cheapest first.
	var ids: Array = Magitech.CARDS.keys().filter(func(c: String) -> bool: return Magitech.shown(c) and (family == "" or Magitech.CARDS[c]["tag"] == family))
	var place := {}
	for i in ids.size():
		var c: String = ids[i]
		place[c] = (0 if b.deck.has(c) else 1000 if b.owns(c) else 4000 if Magitech.is_found(c) else 2000 + int(Magitech.CARDS[c]["tier"]) * 100 if b.for_points(c) else 3000) + i
	if family == "legacy": # (each class's three side by side)
		var classes := ClassDefs.ALL.keys()
		for c: String in ids:
			place[c] = (0 if b.deck.has(c) else 1000) + classes.find(Magitech.class_of(c)) * 10 + int(Magitech.CARDS[c]["tier"])
	ids.sort_custom(func(x: String, y: String) -> bool: return place[x] < place[y])
	for c: String in ids:
		grid.add_child(_tile(c, b.deck.has(c)))
	if not ids.is_empty():
		_pick(_picked if _tiles.has(_picked) else ids[0])


## A tile: its medal, its name, and a mark for where it stands (in use, yours, for points, or a feat's).
func _tile(id: String, on: bool) -> Button:
	var b := Game.workshop
	var mine := b.owns(id)
	var dark := not mine and Magitech.is_found(id) # (nobody is told what it is before it is found)
	var tile := Button.new()
	tile.name = "Tile_" + id
	tile.custom_minimum_size = TILE
	tile.focus_mode = Control.FOCUS_NONE
	tile.clip_contents = true
	_tiles[id] = [tile, on]
	_paint(id, false)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	tile.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	var medal := IconView.new("mystery_flask" if dark else Magitech.icon(id), UiTheme.STEEL if dark else Magitech.colour(id), 56.0)
	medal.dim = not mine
	box.add_child(medal)
	var words := _text("Hidden" if dark else Magitech.title(id), UiTheme.FS_TINY, UiTheme.BONE if mine else UiTheme.ASH)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("line_spacing", -4)
	box.add_child(words)
	if not mine and Magitech.class_of(id) != "":
		# How far its class's points have come, along the foot of the tile.
		var far := clampf(float(b.purse(id)) / Magitech.cost(id), 0.0, 1.0)
		tile.draw.connect(func() -> void:
			var foot := Rect2(8.0, tile.size.y - 11.0, tile.size.x - 16.0, 5.0)
			tile.draw_rect(foot, UiTheme.NIGHT)
			if far > 0.0:
				tile.draw_rect(Rect2(foot.position, Vector2(foot.size.x * far, foot.size.y)), UiTheme.EMBER if far >= 1.0 else Magitech.colour(id)))
	elif not mine and not dark:
		var cost := _text(str(Magitech.cost(id)) if b.for_points(id) else "Feat", UiTheme.FS_TINY, UiTheme.EMBER if b.can_buy(id) else UiTheme.ASH, true)
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost.autowrap_mode = TextServer.AUTOWRAP_OFF
		tile.add_child(cost)
		cost.position = Vector2(8, 3)
	tile.pressed.connect(func() -> void:
		Sfx.play("ui_click", -5.0)
		_pick(id))
	return tile


func _paint(id: String, picked: bool) -> void:
	var tile: Button = _tiles[id][0]
	var on: bool = _tiles[id][1]
	var edge := UiTheme.BONE if picked else UiTheme.EMBER if on else UiTheme.STEEL
	for state: String in ["normal", "hover", "pressed"]:
		tile.add_theme_stylebox_override(state, UiTheme.flat(Color(UiTheme.EMBER, 0.16) if on else UiTheme.DUSK, edge, 10, 0.0, 3 if picked else 2))


## What is chosen, on the right: what it does, what it meets, and the one thing to do with it.
func _pick(id: String) -> void:
	var before := _picked
	_picked = id
	if _tiles.has(before):
		_paint(before, false)
	_paint(id, true)
	for c in _right.get_children():
		_right.remove_child(c)
		c.queue_free()
	var b := Game.workshop
	var mine := b.owns(id)
	if not mine and Magitech.is_found(id):
		_tell_hidden()
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_right.add_child(head)
	var medal := IconView.new(Magitech.icon(id), Magitech.colour(id), 84.0)
	medal.dim = not mine
	head.add_child(medal)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	names.add_child(_text(Magitech.title(id), UiTheme.FS_HEAD, UiTheme.BONE, true))
	names.add_child(_text("%s: %s" % [Magitech.TAGS["legacy"], ClassDefs.ALL[Magitech.class_of(id)]["name"]] if Magitech.class_of(id) != "" else Magitech.TAGS[Magitech.CARDS[id]["tag"]] if Magitech.CARDS.has(id) else "Weapon" if Magitech.FRAMES.has(id) else "Ability" if Magitech.CORES.has(id) else "Playstyle", UiTheme.FS_SMALL, Magitech.colour(id).lightened(0.2)))
	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(scroll)
	var prose := VBoxContainer.new()
	prose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose.add_theme_constant_override("separation", 10)
	scroll.add_child(prose)
	prose.add_child(EffectText.label(Magitech.says(id), UiTheme.FS_LEAD))
	if Magitech.CORES.has(id):
		prose.add_child(_text("%d Mist, ready every %d s" % [int(Magitech.CORES[id]["cost"]), int(Magitech.CORES[id]["cd"])], UiTheme.FS_BODY, UiTheme.MIST))
	if Magitech.FRAMES.has(id):
		prose.add_child(_text("%s attacks a second" % Magitech.number(snappedf(1.0 / float(WeaponDefs.ALL[id]["rate"]), 0.1)), UiTheme.FS_BODY, UiTheme.ASH))
		prose.add_child(_text("Each attack uses %s Mist. Without it, sparks do %d%% of their damage." % [Magitech.number(Magitech.FRAMES[id]["mist"]), Magitech.DRY], UiTheme.FS_BODY, UiTheme.MIST))
		var great := Magitech.great_of(id)
		prose.add_child(_text("Big shot: %s" % Magitech.title(great), UiTheme.FS_LEAD, UiTheme.EMBER, true))
		prose.add_child(EffectText.label(Magitech.says(great), UiTheme.FS_BODY))
		prose.add_child(_text("%d Mist, ready every %d s" % [int(Magitech.GREAT_COST), int(Magitech.GREAT_CD)], UiTheme.FS_BODY, UiTheme.MIST))
		prose.add_child(_text("At level %d it becomes one of these" % Magitech.EVOLVES, UiTheme.FS_LEAD, UiTheme.EMBER, true))
		for evo: String in Magitech.evolutions_of(id):
			prose.add_child(EffectText.label("%s. %s" % [Magitech.title(evo), Magitech.says(evo)], UiTheme.FS_BODY))
	if Magitech.CARDS.has(id):
		var known: Array = Magitech.synergies_of(id).filter(func(s: String) -> bool: return b.seen.has(s))
		var hidden := Magitech.synergies_of(id).size() - known.size()
		for s: String in known:
			prose.add_child(EffectText.label("%s, with %s. %s" % [Magitech.title(s), _others(s, id), Magitech.says(s)], UiTheme.FS_BODY, UiTheme.EMBER))
		if hidden > 0:
			prose.add_child(_text("%d %s still to discover" % [hidden, "synergy" if hidden == 1 else "synergies"], UiTheme.FS_BODY, UiTheme.ASH))
	var cls := Magitech.class_of(id)
	if cls != "" and not mine:
		prose.add_child(_text("Its points are earned playing as %s: %d a minute, 1 for every %d kills, and %d more for a win." % [ClassDefs.ALL[cls]["name"], Magitech.PER_MINUTE, Magitech.KILLS_PER_POINT, Magitech.WIN_POINTS], UiTheme.FS_BODY, UiTheme.ASH))
		prose.add_child(_text("%s Points: %d of %d" % [ClassDefs.ALL[cls]["name"], b.purse(id), Magitech.cost(id)], UiTheme.FS_LEAD, UiTheme.EMBER, true))
	if not mine and not b.for_points(id):
		var feat := Magitech.feat_of(id)
		prose.add_child(_text("Feat: %s. %s%s" % [Magitech.title(feat), Magitech.says(feat), _so_far(feat)], UiTheme.FS_BODY, UiTheme.EMBER))
	var act := Button.new()
	act.name = "Act"
	UiTheme.size_button(act, UiTheme.BTN_TALL)
	UiTheme.primary(act)
	_right.add_child(act)
	if not mine:
		act.disabled = not b.can_buy(id)
		act.text = "Locked" if not b.for_points(id) else ("Unlock for %d points" % Magitech.cost(id) if b.can_buy(id) else "Need %d more points" % (Magitech.cost(id) - b.purse(id)))
	elif Magitech.is_kit(id):
		act.disabled = id in [b.frame, b.core, b.style]
		act.text = "In use" if act.disabled else "Use this"
	elif b.deck.has(id):
		act.disabled = b.deck.size() <= Magitech.DECK_MIN
		act.text = "Add another before taking this out" if act.disabled else "Take out"
	else:
		act.disabled = b.deck.size() >= Magitech.DECK_MAX
		act.text = "Deck full: %d of %d" % [b.deck.size(), Magitech.DECK_MAX] if act.disabled else "Add to deck"
	act.pressed.connect(func() -> void: _act(id))


## One of the upgrades that only come by winning.
func _tell_hidden() -> void:
	var b := Game.workshop
	var medal := IconView.new("mystery_flask", UiTheme.STEEL, 84.0)
	_right.add_child(medal)
	_right.add_child(_text("Hidden upgrades", UiTheme.FS_HEAD, UiTheme.BONE, true))
	_right.add_child(_text("%d of %d found" % [Magitech.all_found().size() - b.hidden().size(), Magitech.all_found().size()], UiTheme.FS_LEAD, UiTheme.EMBER, true))
	_right.add_child(_text("Win a match with any class and you may find one, at random. The chance is %d%% on Easy, %d%% on Normal and %d%% on Hard, and never two wins in a row without one." % Magitech.FIND, UiTheme.FS_BODY))


func _act(id: String) -> void:
	var b := Game.workshop
	var kept := _scroll.scroll_vertical
	if not b.owns(id):
		if not b.buy(id):
			return
		Sfx.play("fit", -2.0)
		if Magitech.CARDS.has(id) and b.deck.size() < Magitech.DECK_MAX:
			b.swap(id) # what you have just paid for goes into the deck while there is room
	elif Magitech.is_kit(id):
		b.choose(id)
		Sfx.play("ui_choose", -4.0)
	else:
		b.swap(id)
		Sfx.play("ui_click", -3.0)
	show_page()
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_to(float(kept))


static func _others(s: String, id: String) -> String:
	return " and ".join((Magitech.SYNERGIES[s]["needs"] as Array).filter(func(c: String) -> bool: return c != id).map(func(c: String) -> String: return Magitech.title(c)))


static func _so_far(feat: String) -> String:
	return " So far: %d." % mini(Game.workshop.progress(feat), int(Magitech.FEATS[feat]["goal"])) if Magitech.FEATS[feat].has("goal") else ""


# --- What has been found, and what is left to do

func _synergy_page() -> void:
	var b := Game.workshop
	var list := _list()
	# What a family makes of a machine, all of it told: something to build toward.
	list.add_child(_text("Attunements", UiTheme.FS_LEAD, UiTheme.BONE, true))
	list.add_child(_text("Fit %d upgrades of one family in a match and you are attuned to it." % Magitech.ATTUNE, UiTheme.FS_BODY, UiTheme.ASH))
	for f: String in Magitech.FORMS:
		var tag: String = Magitech.FORMS[f]["tag"]
		var line := HBoxContainer.new()
		line.name = "Form_" + f
		line.add_theme_constant_override("separation", 14)
		list.add_child(line)
		var crest := IconView.new("star", Magitech.colour(f), 52.0)
		crest.dim = not b.forms.has(f)
		line.add_child(crest)
		var said := VBoxContainer.new()
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(said)
		said.add_child(_text("%s: %s" % [Magitech.TAGS[tag], Magitech.title(f)], UiTheme.FS_LEAD, Magitech.colour(f).lightened(0.2), true))
		said.add_child(EffectText.label(Magitech.says(f), UiTheme.FS_BODY))
		var mine := Magitech.of_family(b.deck, tag)
		said.add_child(_text("%d in your deck" % mine, UiTheme.FS_SMALL, UiTheme.EMBER if mine >= Magitech.ATTUNE else UiTheme.ASH))
	list.add_child(_text("Synergies", UiTheme.FS_LEAD, UiTheme.BONE, true))
	var ids: Array = Magitech.SYNERGIES.keys()
	ids = ids.filter(func(s: String) -> bool: return b.seen.has(s)) + ids.filter(func(s: String) -> bool: return not b.seen.has(s))
	for s: String in ids:
		var known: bool = b.seen.has(s)
		var row := HBoxContainer.new()
		row.name = "Synergy_" + s
		row.add_theme_constant_override("separation", 14)
		list.add_child(row)
		var medal := IconView.new("star" if known else "lock", UiTheme.EMBER, 52.0)
		medal.dim = not known
		row.add_child(medal)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		if known:
			words.add_child(_text(Magitech.title(s), UiTheme.FS_LEAD, UiTheme.EMBER, true))
			words.add_child(_text(" + ".join((Magitech.SYNERGIES[s]["needs"] as Array).map(func(c: String) -> String: return Magitech.title(c))), UiTheme.FS_SMALL, UiTheme.ASH))
			words.add_child(EffectText.label(Magitech.says(s), UiTheme.FS_BODY))
		else:
			# One of its upgrades is told: something to go looking with.
			words.add_child(_text("Undiscovered", UiTheme.FS_LEAD, UiTheme.ASH, true))
			words.add_child(_text("%d parts, one of them %s" % [(Magitech.SYNERGIES[s]["needs"] as Array).size(), Magitech.title(Magitech.SYNERGIES[s]["needs"][0])], UiTheme.FS_BODY, UiTheme.ASH))
	_right.add_child(_text("%d of %d attunements reached" % [b.forms.size(), Magitech.FORMS.size()], UiTheme.FS_LEAD, UiTheme.EMBER, true))
	_right.add_child(_text("%d of %d discovered" % [b.seen.size(), Magitech.SYNERGIES.size()], UiTheme.FS_HEAD, UiTheme.EMBER, true))
	_right.add_child(_text("Some upgrades change each other, or your weapon, your ability or your playstyle. Bring all the parts together in one match and the synergy is discovered, with an effect none has alone.", UiTheme.FS_BODY))
	_right.add_child(_text("Everything that says \"more damage\" adds up. Past %d%% more, whatever is over counts half, and so with attack speed past %d%%." % [Magitech.HARD_PAST, Magitech.FAST_PAST], UiTheme.FS_BODY, UiTheme.ASH))


func _feat_page() -> void:
	var b := Game.workshop
	var list := _list()
	for f: String in Magitech.FEATS:
		var done: bool = b.feats.has(f)
		var row := HBoxContainer.new()
		row.name = "Feat_" + f
		row.add_theme_constant_override("separation", 14)
		list.add_child(row)
		var gifts := Magitech.gives(f)
		var medal := IconView.new(Magitech.icon(gifts[0]) if not gifts.is_empty() else "star", Magitech.colour(gifts[0]) if not gifts.is_empty() else UiTheme.EMBER, 56.0)
		medal.dim = not done
		row.add_child(medal)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		words.add_child(_text(Magitech.title(f), UiTheme.FS_LEAD, UiTheme.MOSS if done else UiTheme.BONE, true))
		words.add_child(_text(Magitech.says(f) + ("" if done else _so_far(f)), UiTheme.FS_BODY))
		words.add_child(_text(("Opened: " if done else "Opens: ") + ", ".join(gifts.map(func(id: String) -> String: return Magitech.title(id))), UiTheme.FS_SMALL, UiTheme.EMBER))
	_right.add_child(_text("%d of %d done" % [b.feats.size(), Magitech.FEATS.size()], UiTheme.FS_HEAD, UiTheme.EMBER, true))
	_right.add_child(_text("Feats are done playing as a Magitechian. Each opens something that Class Points cannot buy.", UiTheme.FS_BODY))
	_right.add_child(_text("A match pays %d Class Point a minute, 1 for every %d kills, and %d more for a win." % [Magitech.PER_MINUTE, Magitech.KILLS_PER_POINT, Magitech.WIN_POINTS], UiTheme.FS_BODY, UiTheme.ASH))

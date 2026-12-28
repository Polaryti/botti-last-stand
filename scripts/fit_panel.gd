class_name FitPanel
extends TreePanel
## The Magitechian's level-up: three upgrades from its own deck, one tap to fit one. Under them, what is
## fitted already and the synergies it has made. Each card says which synergy it would complete, or that
## there is something still to be found with what you carry. The game keeps running behind it.

const CARD_HIGH := 300.0

var _cards: HBoxContainer
var _head: Label
var _carried: HFlowContainer
var _rule: HSeparator


func build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.05, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_safe_margin = margin
	UiTheme.fit_safe_area(margin, 40, 16)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.flat(Color(UiTheme.NIGHT, 0.97), UiTheme.STEEL, 12, 12.0))
	margin.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_build_header())
	_head = _title("")
	box.add_child(_head)
	_cards = HBoxContainer.new()
	_cards.name = "Offer"
	_cards.add_theme_constant_override("separation", 10)
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_cards)
	_rule = HSeparator.new()
	box.add_child(_rule)
	_carried = HFlowContainer.new()
	_carried.name = "Fitted"
	_carried.add_theme_constant_override("h_separation", 6)
	_carried.add_theme_constant_override("v_separation", 6)
	box.add_child(_carried)
	refresh(true)


func refresh(rebuild := false) -> void:
	_seen_points = player.points
	_seen_step = player.next_step()
	_seen_level = player.level
	_seen_xp = player.xp
	_class_name.text = player.class_def()["name"]
	_level.text = "Level %d" % player.level
	_xp.queue_redraw()
	_points.text = "" if player.points <= 1 else "%d upgrades to fit" % player.points
	if rebuild:
		_fill()


func _fill() -> void:
	for c in _cards.get_children() + _carried.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var r := player.rig
	var picking := player.points > 0 and r.style != "wild" and not r.deck.is_empty()
	var changing := r.may_evolve(player)
	if changing: # the weapon first: what is on offer after it may go with what it has become
		picking = false
		_head.text = "Your %s changes. Choose what it becomes" % Magitech.title(r.frame)
		for evo: String in Magitech.evolutions_of(r.frame):
			_cards.add_child(_evolution_card(evo))
	elif picking:
		_head.text = "Fit an upgrade"
		var offer := r.deal()
		for i in offer.size():
			_cards.add_child(_offer_card(offer[i], offer.size()))
	else:
		if r.deck.is_empty():
			_head.text = "Your whole deck is fitted"
		elif player.level < ClassDefs.MAX_LEVEL:
			_head.text = "Next upgrade at level %d" % (player.level + 1)
		else:
			_head.text = "Next upgrade: keep fighting" if r.extra < Magitech.EXTRA_LEVELS else "Your build is complete"
		_cards.add_child(_machine())
	# Under the cards on offer: the synergies in gold with their names, then what was chosen, as bare icons. The
	# Machine itself, above, already says all of it.
	_carried.visible = picking
	_rule.visible = picking
	if not picking:
		return
	for id: String in r.forms + r.synergies:
		_carried.add_child(_chip(id))
	for c: String in r.cards:
		var icon := IconView.new(Magitech.icon(c), Magitech.colour(c), 46.0)
		icon.tooltip_text = Magitech.title(c)
		_carried.add_child(icon)


## What the machine is, while there is nothing to choose: what the upgrades have become together on the left, each a
## gold card with the upgrades it is made of, and on the right the plain list of what was chosen.
func _machine() -> Control:
	var r := player.rig
	var both := HBoxContainer.new()
	both.name = "Machine"
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	both.add_theme_constant_override("separation", 14)
	var left := _column(both, "Synergies", "star", UiTheme.EMBER, 1.15)
	left.name = "Synergies"
	for id: String in r.forms + r.synergies:
		left.add_child(_made_card(id))
	if r.forms.is_empty() and r.synergies.is_empty():
		left.add_child(_words("None yet. Some upgrades become something more together: the card tells you when one is about to.", UiTheme.FS_BODY, UiTheme.ASH))
	var right := _column(both, "Chosen upgrades", "gear", Color("9fb2cc"), 1.0)
	right.name = "Upgrades"
	for id: String in r.cards:
		right.add_child(_plain_row(id))
	if r.cards.is_empty():
		right.add_child(_words("None yet: each level offers you three.", UiTheme.FS_BODY, UiTheme.ASH))
	right.add_child(_heading("Weapon, ability and playstyle", "sword", Color("9fb2cc")))
	for id: String in ([r.frame] if r.evo == "" else [r.evo]) + [Magitech.great_of(r.frame), r.core, r.style]:
		right.add_child(_plain_row(id))
	return both


## One of the two things the weapon may become: itself, turned slowly in the light, over its name and what changes.
func _evolution_card(evo: String) -> Button:
	var col := UiTheme.EMBER
	var b := Button.new()
	b.name = "Evolution_" + evo
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UiTheme.flat(UiTheme.DUSK, col.darkened(0.15), 10, 0.0))
	b.add_theme_stylebox_override("hover", UiTheme.flat(UiTheme.DUSK, col.darkened(0.15), 10, 0.0))
	b.add_theme_stylebox_override("pressed", UiTheme.flat(Color(col, 0.28), col, 10, 0.0))
	b.pressed.connect(func() -> void:
		if player.choose_evolution(evo):
			if player.points <= 0:
				closed.emit()
			else:
				refresh(true))
	var inside := MarginContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		inside.add_theme_constant_override("margin_" + side, 14)
	b.add_child(inside)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	inside.add_child(box)
	box.add_child(_turntable(evo))
	var title := _words(Magitech.title(evo), UiTheme.FS_HEAD, col)
	title.add_theme_font_override("font", UiTheme.bold_font())
	box.add_child(title)
	var says := EffectText.label(Magitech.says(evo), UiTheme.FS_LEAD, UiTheme.BONE, true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(says)
	var hint := hint_of(evo, player.rig.parts())
	if hint == "": # or what it could still make, of what is known and still to come
		for s: String in Magitech.synergies_of(evo):
			var others := (Magitech.SYNERGIES[s]["needs"] as Array).filter(func(c: String) -> bool: return c != evo)
			if Game.workshop.seen.has(s) and others.all(func(c: String) -> bool: return player.rig.deck.has(c)):
				hint = "Your deck has %s for it" % " and ".join(others.map(func(c: String) -> String: return Magitech.title(c)))
	if hint != "":
		var line := _words(hint, UiTheme.FS_BODY, UiTheme.EMBER)
		line.name = "Hint"
		box.add_child(line)
	return b


## A weapon in what it has become, on a small stage of its own.
func _turntable(evo: String) -> Control:
	var stage := ModelView.new(Vector2(200, 120))
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.show_form(player.rig.frame, evo)
	return stage


func _chip(id: String) -> Control:
	var col := Magitech.colour(id) if Magitech.FORMS.has(id) else UiTheme.EMBER
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiTheme.flat(Color(col, 0.16), col, 20, 9.0, 2))
	chip.add_child(_heading(Magitech.title(id), "star", col))
	((chip.get_child(0) as HBoxContainer).get_child(1) as Label).add_theme_font_size_override("font_size", UiTheme.FS_SMALL)
	return chip


func _column(parent: Control, title: String, icon: String, col: Color, share: float) -> VBoxContainer:
	var whole := VBoxContainer.new()
	whole.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whole.size_flags_vertical = Control.SIZE_EXPAND_FILL
	whole.size_flags_stretch_ratio = share
	whole.add_theme_constant_override("separation", 6)
	parent.add_child(whole)
	whole.add_child(_heading(title, icon, col))
	var scroll := DragScroll.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	whole.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	return list


func _heading(title: String, icon: String, col: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var mark := TextureRect.new()
	mark.texture = Icons.glyph(icon)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(26, 26)
	mark.modulate = col
	row.add_child(mark)
	var l := Label.new()
	l.text = title
	l.add_theme_font_override("font", UiTheme.bold_font())
	l.add_theme_font_size_override("font_size", UiTheme.FS_LEAD)
	l.add_theme_color_override("font_color", col)
	row.add_child(l)
	return row


## A synergy or an attunement: gold all round, and over its words the upgrades that made it, joined by a plus.
func _made_card(id: String) -> Control:
	var form := Magitech.FORMS.has(id)
	var col := Magitech.colour(id) if form else UiTheme.EMBER
	var card := PanelContainer.new()
	card.name = "Made_" + id
	card.add_theme_stylebox_override("panel", UiTheme.flat(Color(col, 0.13), col, 10, 10.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	box.add_child(top)
	var from: Array = player.rig.cards.filter(func(c: String) -> bool: return Magitech.CARDS[c]["tag"] == Magitech.FORMS[id]["tag"]) if form else Magitech.SYNERGIES[id]["needs"]
	for k in mini(from.size(), 5):
		if k > 0:
			var plus := Label.new()
			plus.text = "+"
			plus.add_theme_font_override("font", UiTheme.bold_font())
			plus.add_theme_font_size_override("font_size", UiTheme.FS_LEAD)
			plus.add_theme_color_override("font_color", col)
			top.add_child(plus)
		top.add_child(IconView.new(Magitech.icon(from[k]), Magitech.colour(from[k]), 38.0))
	var title := Label.new()
	title.text = Magitech.title(id)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_theme_font_override("font", UiTheme.bold_font())
	title.add_theme_font_size_override("font_size", UiTheme.FS_HEAD)
	title.add_theme_color_override("font_color", col.lightened(0.15))
	top.add_child(title)
	if form:
		var tag := _words("Attunement", UiTheme.FS_SMALL, col)
		tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(tag)
	box.add_child(EffectText.label(Magitech.says(id), UiTheme.FS_BODY, UiTheme.BONE, true))
	return card


func _plain_row(id: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(IconView.new(Magitech.icon(id), Magitech.colour(id), 34.0))
	var words := EffectText.label("%s. %s" % [Magitech.title(id), Magitech.says(id)], UiTheme.FS_SMALL + 1, Color("cfd3da"), true)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	return row


func _offer_card(card: String, count: int) -> Button:
	var col := Magitech.colour(card)
	var b := Button.new()
	b.name = "Card_" + card
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UiTheme.flat(UiTheme.DUSK, col.darkened(0.15), 10, 0.0))
	b.add_theme_stylebox_override("hover", UiTheme.flat(UiTheme.DUSK, col.darkened(0.15), 10, 0.0))
	b.add_theme_stylebox_override("pressed", UiTheme.flat(Color(col, 0.28), col, 10, 0.0))
	b.pressed.connect(func() -> void:
		if player.choose_upgrade(card):
			if player.points <= 0:
				closed.emit())
	var inside := MarginContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		inside.add_theme_constant_override("margin_" + side, 12)
	b.add_child(inside)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	inside.add_child(box)
	box.add_child(IconView.new(Magitech.icon(card), col, 104.0))
	var tag: String = Magitech.CARDS[card]["tag"]
	var needs := Magitech.attune_at(player.rig.cards)
	box.add_child(_words("%s, %d of %d" % [Magitech.TAGS[tag], mini(needs, Magitech.of_family(player.rig.cards, tag) + 1), needs] if Magitech.of_family(player.rig.cards, tag) < needs else str(Magitech.TAGS[tag]), UiTheme.FS_SMALL, col))
	var name_label := _words(Magitech.title(card), UiTheme.FS_HEAD if count < 4 else UiTheme.FS_LEAD, UiTheme.BONE)
	name_label.add_theme_font_override("font", UiTheme.bold_font())
	box.add_child(name_label)
	var hint := hint_of(card, player.rig.parts())
	var long := Lingo.say(Magitech.says(card)).length() + (30 if hint != "" else 0) > 150 # (the longest go a size smaller)
	var says := EffectText.label(Magitech.says(card), (UiTheme.FS_BODY if long else UiTheme.FS_LEAD) if count < 4 else UiTheme.FS_SMALL if long else UiTheme.FS_BODY, UiTheme.BONE, true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(says)
	if hint != "":
		var line := _words(hint, UiTheme.FS_BODY, UiTheme.EMBER)
		line.name = "Hint"
		box.add_child(line)
	return b


func _words(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


## What fitting this would set off with what is fitted already.
static func hint_of(card: String, cards: Array) -> String:
	var after := cards + [card]
	for f: String in Magitech.FORMS:
		if Magitech.CARDS.has(card) and Magitech.FORMS[f]["tag"] == Magitech.CARDS[card]["tag"] and Magitech.of_family(after, Magitech.FORMS[f]["tag"]) == Magitech.attune_at(after):
			return "Attunes you: %s" % Magitech.title(f)
	for s: String in Magitech.synergies_of(card):
		if (Magitech.SYNERGIES[s]["needs"] as Array).all(func(c: String) -> bool: return after.has(c)):
			if Game.workshop.seen.has(s):
				return "Completes %s" % Magitech.title(s)
			var others := (Magitech.SYNERGIES[s]["needs"] as Array).filter(func(c: String) -> bool: return c != card)
			return "Something stirs with %s" % " and ".join(others.map(func(c: String) -> String: return Magitech.title(c)))
	return ""

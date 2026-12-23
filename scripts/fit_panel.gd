class_name FitPanel
extends TreePanel
## The Magitechian's level-up: three upgrades from its own deck, one tap to fit one. Under them, what is
## fitted already and the synergies it has made. Each card says which synergy it would complete, or that
## there is something still to be found with what you carry. The game keeps running behind it.

const CARD_HIGH := 300.0

var _cards: HBoxContainer
var _head: Label
var _carried: HFlowContainer
var _made: Label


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
	var rule := HSeparator.new()
	box.add_child(rule)
	_made = Label.new()
	_made.add_theme_font_size_override("font_size", UiTheme.FS_BODY)
	_made.add_theme_color_override("font_color", UiTheme.EMBER)
	_made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_made)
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
	if picking:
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
	var made := r.forms + r.synergies
	_made.text = "" if made.is_empty() else "Made: " + ", ".join(made.map(func(s: String) -> String: return Magitech.title(s)))
	_made.visible = _made.text != ""
	for c: String in r.cards:
		var icon := IconView.new(Magitech.icon(c), Magitech.colour(c), 46.0)
		icon.tooltip_text = Magitech.title(c)
		_carried.add_child(icon)


## What the machine is, while there is nothing to choose.
func _machine() -> Control:
	var r := player.rig
	var scroll := DragScroll.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for id: String in [r.frame, r.core, r.style] + r.forms + r.synergies + r.cards:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		row.add_child(IconView.new(Magitech.icon(id) if not Magitech.SYNERGIES.has(id) and not Magitech.FORMS.has(id) else "star", UiTheme.EMBER if Magitech.SYNERGIES.has(id) else Magitech.colour(id), 40.0))
		var words := EffectText.label("%s. %s" % [Magitech.title(id), Magitech.says(id)], UiTheme.FS_BODY)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(words)
	return scroll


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
	box.add_child(_words("%s, %d of %d" % [Magitech.TAGS[tag], mini(Magitech.ATTUNE, Magitech.of_family(player.rig.cards, tag) + 1), Magitech.ATTUNE] if Magitech.of_family(player.rig.cards, tag) < Magitech.ATTUNE else str(Magitech.TAGS[tag]), UiTheme.FS_SMALL, col))
	var name_label := _words(Magitech.title(card), UiTheme.FS_HEAD if count < 4 else UiTheme.FS_LEAD, UiTheme.BONE)
	name_label.add_theme_font_override("font", UiTheme.bold_font())
	box.add_child(name_label)
	var says := EffectText.label(Magitech.says(card), UiTheme.FS_LEAD if count < 4 else UiTheme.FS_BODY)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(says)
	var hint := hint_of(card, player.rig.cards)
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
		if Magitech.FORMS[f]["tag"] == Magitech.CARDS[card]["tag"] and Magitech.of_family(after, Magitech.FORMS[f]["tag"]) == Magitech.ATTUNE:
			return "Attunes you: %s" % Magitech.title(f)
	for s: String in Magitech.synergies_of(card):
		if (Magitech.SYNERGIES[s]["needs"] as Array).all(func(c: String) -> bool: return after.has(c)):
			if Game.workshop.seen.has(s):
				return "Completes %s" % Magitech.title(s)
			var others := (Magitech.SYNERGIES[s]["needs"] as Array).filter(func(c: String) -> bool: return c != card)
			return "Something stirs with %s" % " and ".join(others.map(func(c: String) -> String: return Magitech.title(c)))
	return ""

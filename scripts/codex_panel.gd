class_name CodexPanel
extends Control
## The player's field notes: who you can be, what lives out there, and what can be found.

signal closed

const TABS := ["Classes", "Weapons", "Items", "Familiars", "Enemies", "Status Effects", "Maps"]

var _list: VBoxContainer
var _scroll: DragScroll
var _tabs: Array[Button] = []
var _tab_row: HFlowContainer


func build() -> void:
	var parts := UiScreen.frame(self, "Codex", func() -> void: closed.emit(), "Everything known of the night.")
	var box: VBoxContainer = parts["box"]
	_tab_row = UiScreen.tabs(box, TABS, 0, show_tab)
	for b: Button in _tab_row.get_children():
		_tabs.append(b)
	var page := UiScreen.page(box)
	_scroll = DragScroll.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", UiTheme.GAP)
	_scroll.add_child(_list)
	show_tab(0)


func show_tab(index: int) -> void:
	for c in _list.get_children():
		c.queue_free()
	UiScreen.mark_tab(_tab_row, index)
	_scroll.scroll_to(0)
	match index:
		0: _classes()
		1: _weapons()
		2: _items()
		3: _familiars()
		4: _enemies()
		5: _statuses()
		6: _maps()


func _row(icon: String, color: Color, title: String, text: String, note := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_list.add_child(row)
	var medal := IconView.new(icon, color, 64.0)
	medal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(medal)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", UiTheme.title_font())
	head.add_theme_font_size_override("font_size", UiTheme.FS_LEAD)
	head.add_theme_color_override("font_color", UiTheme.BONE)
	words.add_child(head)
	words.add_child(EffectText.label(text, UiTheme.FS_BODY, UiTheme.ASH))
	if note != "":
		var extra := Label.new()
		extra.text = note
		extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		extra.add_theme_font_size_override("font_size", UiTheme.FS_SMALL)
		extra.add_theme_color_override("font_color", UiTheme.EMBER)
		words.add_child(extra)


## Every class, whether or not it is yours yet, with its paths.
func _classes() -> void:
	for id: String in ClassDefs.ALL:
		if ClassDefs.disabled(id):
			continue
		var d: Dictionary = ClassDefs.ALL[id]
		var paths := PackedStringArray()
		for spec: Dictionary in AbilityData.tree(id)["specs"]:
			paths.append(spec["name"])
		var note := "%s. Paths: %s." % [ClassPresentation.stats_line(id), ", ".join(paths)]
		if paths.is_empty():
			note = "%s. No paths: %d upgrades and %d synergies to build with." % [ClassPresentation.stats_line(id), Magitech.CARDS.size(), Magitech.SYNERGIES.size()]
		if not Game.owns_class(id):
			note += " " + acquisition(id)
		_row(ClassDefs.icon(id), ClassDefs.color(id), d["name"], ClassPresentation.description(id), note)
		_list.get_child(-1).get_child(1).add_child(ClassPresentation.weapon_tags(id))


## Families are kept together; alphabetical order is only used within a family.
static func enemy_group(id: String) -> int:
	var d: Dictionary = ZombieDefs.ALL[id]
	if d.get("maps", []) == ["campanara"]: return 10
	if d.get("maps", []) == ["astravale"]: return 11
	if d.get("maps", []) == ["gelmar"]: return 12
	if d.get("maps", []) == ["alhora"]: return 13
	if d.get("maps", []) == ["rodamon"]: return 14
	if d.get("maps", []) == ["endins"]: return 15
	if d.get("maps", []) == ["titella"]: return 16
	if d.get("maps", []) == ["tornada"]: return 17
	if d.get("mist_boss", false) or d.get("mesenlla_boss", false) or d.get("vael_boss", false) or d.get("god_boss", false): return 9
	if d.get("cult", false): return 8
	if d.get("maps", []) == ["selvaria"]: return 7
	if SpawnRules.is_archipelago(d): return 6
	if SpawnRules.is_vael(d): return 5
	if SpawnRules.is_mesenlla(d): return 4
	if d.get("hero", false) or d.get("rider", false) or d.get("fallen", false): return 2
	if d.get("maps", []).has("mists"): return 3
	if id in ["normal", "clever", "magic", "beast", "leaper"]: return 0
	return 1

const HIDDEN_ENEMY := "Kill one to learn about it."
const HIDDEN_HAZARD := "Live through one to learn about it."
## A "from" this late means the night's clock never brings it: something else calls it up.
const UNTIMED := 9000.0

## The line under an enemy's name: health and XP, then how it comes. Bosses and minibosses are called
## up by the night itself; anyone else's first hour is learned by killing one, like what it is.
static func enemy_note(id: String) -> String:
	var d: Dictionary = ZombieDefs.ALL[id]
	if d.get("hazard", false):
		return "Cannot be killed"
	var note := "Health %d, %d XP" % [int(d["hp"]), int(d["xp"])]
	var from: float = d.get("from", -1.0)
	if d.get("mist_boss", false) or d.get("mesenlla_boss", false) or d.get("vael_boss", false) or d.get("god_boss", false):
		note += ". Boss encounter"
	elif d.get("miniboss", false):
		note += ". Miniboss encounter"
	elif d.get("carried", false):
		note += ". Rides the War Wyvern"
	elif from > 0.0 and from < UNTIMED and Game.has_killed(id):
		note += ". Appears from %d:%02d" % [int(from) / 60, int(from) % 60]
	return note


func _enemies() -> void:
	# A War Wyvern's rider is part of the War Wyvern's entry, not one of its own.
	var order: Array = ZombieDefs.ALL.keys().filter(func(k: String) -> bool: return not ZombieDefs.ALL[k].get("carried", false))
	order.sort_custom(func(a: String, b: String) -> bool:
		var ga := enemy_group(a)
		var gb := enemy_group(b)
		if ga != gb: return ga < gb
		if ga == 0: return ["normal", "clever", "leaper", "magic", "beast"].find(a) < ["normal", "clever", "leaper", "magic", "beast"].find(b)
		return str(ZombieDefs.ALL[a]["name"]).naturalnocasecmp_to(str(ZombieDefs.ALL[b]["name"])) < 0)
	var previous := -1
	for id: String in order:
		var group := enemy_group(id)
		if group != previous:
			_section(["The undead", "Hunters and horrors", "Fallen heroes", "Creatures of The Mists", "Creatures of Mesenlla", "The drowned of Vael", "Creatures of Fontanova and Thalys", "Creatures of Selvaria", "The cult of Al'quimelea", "Bosses", "The war for Campanara", "The keepers of Astravale", "The armies under Gelmar", "The two times of Alhora", "The Drovers and their beasts", "The Sleepers of Endins", "The troupe of Titella", "The Ferrals"][group])
			previous = group
		var d: Dictionary = ZombieDefs.ALL[id]
		var locations := PackedStringArray()
		for map_id: String in d.get("maps", []):
			if map_id == "lantern_road": continue
			locations.append({"mists": "The Mists", "village": "The Village", "fort": "The Fort", "mesenlla": "Valleys of Mesenlla", "vael": "Port Vael", "fontanova": "Fontanova", "thalys": "Thalys", "selvaria": "Selvaria", "campanara": "Campanara", "lantern_road": "The Lantern Road", "bastion": "Mist Bastion"}.get(map_id, map_id.capitalize()))
		var note := enemy_note(id)
		var words: String = d["desc"]
		if d.has("lore"):
			words += "\n" + str(d["lore"])
		if d.has("first_words"):
			# A boss's words: as it comes, and as it falls.
			words += "\nAs it comes: \u201c%s\u201d\nAs it falls: \u201c%s\u201d" % [d["first_words"], d.get("last_words", "")]
		if not Game.has_killed(id):
			# What it is, and what it does, are learned by killing one (a hazard: by living through one).
			words = HIDDEN_HAZARD if d.get("hazard", false) else HIDDEN_ENEMY
		_row(d["icon"], d.get("tint", Color(0.34, 0.34, 0.38)).darkened(0.1), d["name"], words, note)
		_map_badge(d, d.get("maps", []).has("village"))

func _map_badge(data: Dictionary, _green := true) -> void:
	if not data.has("maps"): return
	_list.get_child(-1).get_child(1).add_child(ClassPresentation.map_tag(data))

func _section(title: String) -> void:
	var label := Label.new()
	label.text = title.to_upper()
	label.add_theme_font_override("font", UiTheme.bold_font())
	label.add_theme_font_size_override("font_size", UiTheme.FS_BODY)
	label.add_theme_color_override("font_color", UiTheme.EMBER)
	_list.add_child(label)


func _familiars() -> void:
	for id: String in PowerDefs.ALL:
		var d: Dictionary = PowerDefs.ALL[id]
		if d["familiar"]:
			_row(Icons.power(id), Color(d["color"]).darkened(0.35), d["name"], d["desc"], "Base duration: %d seconds" % int(d["time"]))
			_map_badge(d)


func _items() -> void:
	for id: String in PowerDefs.ALL:
		var d: Dictionary = PowerDefs.ALL[id]
		if not d["familiar"]:
			_row(Icons.power(id), Color(d["color"]).darkened(0.35), PowerDefs.title(id), d["desc"], "Worn until you fall" if d.get("relic", false) else "Base duration: %d seconds" % int(d["time"]))
			_map_badge(d)

	for id: String in PowerDefs.FOODS:
		var food: Dictionary = PowerDefs.FOODS[id]
		_row("heart", Color("4a6141"), food["name"], PowerDefs.food_description(id))
		_map_badge(food)
	_row("arrow", Color("4d525c"), "Arrows", "Refills up to %d arrows." % Pickup.ARROW_BUNDLE)
	_row("hammer", Color("5f4b39"), "Wood", "Adds %d wood for gate repairs." % Fort.WOOD_PER_PICKUP)
	_row("thrall_trophy", Color("5f4b39"), "Thrall Trophy", "Selvaria. Some Trophy Thralls leave their trophy where they fall. Carry it to the Trophy Hall: when %d hang on its gate, the gate opens. You can carry %d, and drop them where you fall." % [SelvaHall.PEGS, SelvaHall.TROPHY_MAX])


func _weapons() -> void:
	for id: String in WeaponDefs.ALL:
		var d: Dictionary = WeaponDefs.ALL[id]
		if d.get("hidden", false):
			continue
		var note := ""
		match d["kind"]:
			WeaponDefs.Kind.MELEE:
				note = "Reach %.1f m, %.1f hits a second, up to %d enemies a swing" % [float(d["range"]), 1.0 / float(d["rate"]), int(d["max_hits"])]
			WeaponDefs.Kind.RANGED:
				note = "Range %d m, %.1f shots a second" % [int(d["range"]), 1.0 / float(d["rate"])]
			WeaponDefs.Kind.SPELL:
				note = "Range %d m, %d mana a bolt" % [int(d["range"]), int(d["cost"])]
		# What it does, and, for the weapons of the lands beyond, where it comes from.
		var words: String = d["desc"]
		if d.has("lore"):
			words += "\n" + str(d["lore"])
		_row(Icons.weapon(id), Color(0.4, 0.34, 0.26), d["name"], words, note)
		var tags := HFlowContainer.new()
		tags.add_theme_constant_override("h_separation", 8)
		var cat := WeaponDefs.category(id)
		tags.add_child(ClassPresentation.tag(WeaponDefs.CATEGORY_NAMES[cat], cat))
		if d.has("maps"):
			tags.add_child(ClassPresentation.map_tag(d))
		_list.get_child(-1).get_child(1).add_child(tags)


static func acquisition(id: String) -> String:
	if ClassDefs.disabled(id):
		return "Not available at this time."
	var earned := Game.earn_text(id)
	if earned != "":
		return earned
	if ClassDefs.price(id) > 0:
		return "Available in the Store."
	if id == "commander":
		return "First prize in VRAIN tournaments. Redeem the prize code to unlock."
	if ClassDefs.ALL[id].get("unavailable", false):
		return "Unlocked by redeeming a class code."
	return "Available from the start."

## General conditions only. Profession skills remain in their class trees.
func _statuses() -> void:
	# How to read them on the bar during a match.
	_row("status_burning", EffectText.COLORS["burn"], "Seconds", "An effect with a number under it lasts that many seconds.")
	_row("boot+up", EffectText.COLORS["speed"], "No number", "An effect without one stays for as long as what gives it.")
	_row("lantern+heart", EffectText.COLORS["heal"], "Here", "An effect on a ring of light comes from the place you stand in, and goes when you leave.")
	for entry: Dictionary in StatusCatalog.TIMED + [StatusCatalog.STUNNED]:
		if entry["field"] not in ["burn_time", "bleed_left", "poison_left", "slowed_left", "invis_left", "invis_lockout",
				"night_blind_left", "guard_left", "rooted_left", "_drag_left", "_lure_left", "_status_immune", "frozen_left"]:
			continue
		_row(entry["icon"], StatusCatalog.color(entry, UiTheme.MIST), entry["name"], entry["desc"])


func _maps() -> void:
	for id: String in Places.ORDER:
		var place: Dictionary = Places.ALL[id]
		_row(place["icon"], place["color"], place["name"], place["lore"], "Played in %s" % place["plays"])

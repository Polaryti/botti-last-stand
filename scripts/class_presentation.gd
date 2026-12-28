class_name ClassPresentation
extends RefCounted

const COPY := {
	"infantry": [
		"Heal with every kill.",
		"Use melee and ranged weapons, including two-handed weapons."
	],
	"ranger": [
		"Recover arrows with every kill.",
		"Specialize in headshots, traps or a fighting pet."
	],
	"heavy": [
		"Block frontal attacks with a shield.",
		"Choose ally protection, healing or wide melee swings."
	],
	"chivalry": [
		"Kills earn a mount.",
		"Fight with an exclusive Lance or unlock ranged weapons as a Horse Archer."
	],
	"magician": [
		"Cast bolts with a Staff that spends regenerating mana.",
		"Use one-handed melee weapons when needed."
	],
	"revenant": [
		"Attack with spectral claws that spend Mist.",
		"Regain Mist over time and from kills."
	],
	"monk": [
		"Build Ki with hits and spend it on abilities.",
		"Carry one weapon at a time or fight with your fists."
	],
	"adept": [
		"Switch between Wind for speed, Stone for defence and Flame to burn enemies at the cost of taking more damage.",
		"Land consecutive hits in a stance to strengthen your next transition."
	],
	"artificer": [
		"Carry one weapon at a time and start with a Torch.",
		"Choose incendiary bombs, a war chariot or rotating inventions."
	],
	"plague_doctor": [
		"Start with the exclusive Blowgun and recover darts on kills.",
		"Take less damage and specialize in healing, poison or rat summons."
	],
	"bandit": [
		"Use Into the Shadows to turn invisible.",
		"Your profession adds Steal, Nightfall or Dagger Fan alongside it."
	],
	"cartographer": [
		"Place beacons that let nearby allies run faster and mark enemies.",
		"Allies heal on lines between linked beacons."
	],
	"harpooner": [
		"What climbs out of the sea answers to the rope.",
		"Haul enemies in on a line, or yourself to the big ones, and specialize in boarding, rigging or great hunts."
	],
	"tidecaller": [
		"Build Tide over time and with Trident hits.",
		"Spend it on a wave that knocks enemies back and slows them."
	],
	"ferryman": [
		"Every soul pays for its passage.",
		"Cross the dark in a ghostly skiff, through them, and specialize in tolls, the ferry itself, or the souls of the dead."
	],
	"magitechian": [
		"Crystal, gold and drawn light: choose your weapon, ability, playstyle and deck of upgrades in the Workshop.",
		"Every level fits one of three upgrades from your deck, but you do 25% less damage to minibosses and 50% less to bosses and other players."
	],
	"ascendant": [
		"Ascend lands in a shockwave that stuns nearby enemies.",
		"Deal more damage to bosses, minibosses and Fontanova's mutants."
	],
	"commander": [
		"Command summons allies based on your profession.",
		"It becomes a stronger, profession-specific Last Command at maximum level."
	]
}

static func description(id: String) -> String:
	return " ".join(COPY[id])


## The same stat line on the Codex, the Armory and the class screen.
static func stats_line(id: String) -> String:
	var d: Dictionary = ClassDefs.ALL[id]
	return "Base health %d · Speed %d%%" % [int(d["hp"]), roundi(float(d["speed"]) * 100.0)]


## Tag colours: background, border, text. Map badges and weapon groups share one shape.
const TAG_STYLES := {
	"melee": [Color("2b3140"), Color("9aa5ba"), Color("dfe5ef")],
	"two_handed": [Color("3d2a14"), Color("efa93f"), Color("ffd99a")],
	"ranged": [Color("1d3c2c"), Color("7fc08a"), Color("b2e8b5")],
	"exclusive": [Color("33213f"), Color("b98ae0"), Color("e3ccff")],
	"map_green": [Color("1d3c2c"), Color("7fc08a"), Color("b2e8b5")],
	"map_mists": [Color("193e4b"), Color("6fb6d6"), Color("a5f0ec")],
	"map_mesenlla": [Color("2a1f4d"), UiTheme.TWILIGHT, Color("e2d8ff")], # the twilight violet of the lands beyond the Mists
	"map_vael": [Color("102a3c"), Color("d9a24a"), Color("f4dfb0")], # deep harbour water and the brass of Vael's lamps
	"map_fontanova": [Color("1f1a33"), Color("b98cf0"), Color("f2d79a")], # the island's night and the god's violet
	"map_selvaria": [Color("16281a"), Color("9fd07a"), Color("e2f2c8")], # the forest's dark and the green of the Heart Oak
	"map_astravale": [Color("251a3d"), Color("d9a2ff"), Color("ffe6b8")], # its violet, and the gold of the star
	"map_gelmar": [Color("14283a"), Color("8fd8f0"), Color("e4f6ff")], # the sea under the ice, and the ice
	"map_rodamon": [Color("16211a"), Color("d9a860"), Color("f7e6bd")], # a lamp on a mossy back
	"map_endins": [Color("1b2140"), Color("e8b552"), Color("ffe9b8")], # the iron of the lid, and the sun behind it
	"map_tornada": [Color("15203c"), Color("ffb35a"), Color("ece2cc")], # blue roofs, and the light of the hole in the sky
	"map_alhora": [Color("2a1a12"), Color("f0c15e"), Color("ffe9bd")], # lamplight on sand
	"map_campanara": [Color("2a1d14"), Color("e0a24a"), Color("f6e2bc")], # smoke over the battle and the bells' bronze
}


static func tag(text: String, style: String) -> PanelContainer:
	var colors: Array = TAG_STYLES[style]
	var badge := PanelContainer.new()
	badge.set_meta("tag", true) # a tag's word never wraps
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_theme_stylebox_override("panel", UiTheme.flat(colors[0], colors[1], 6, 7.0))
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", UiTheme.bold_font())
	label.add_theme_font_size_override("font_size", UiTheme.FS_SMALL)
	label.add_theme_color_override("font_color", colors[2])
	badge.add_child(label)
	return badge


## Which weapon groups a class can wield, as a row of tags.
static func weapon_tags(id: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = "WeaponTags"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	for cat: String in ClassDefs.weapon_categories(id):
		row.add_child(tag(WeaponDefs.CATEGORY_NAMES[cat], cat))
	return row


## "Map Exclusive · …" in the colour of the maps it belongs to.
static func map_tag(data: Dictionary) -> PanelContainer:
	var style := "map_mesenlla" if SpawnRules.is_mesenlla(data) else "map_vael" if SpawnRules.is_vael(data) else "map_selvaria" if data.get("maps", []) == ["selvaria"] else "map_campanara" if data.get("maps", []) == ["campanara"] else "map_fontanova" if SpawnRules.is_archipelago(data) else ("map_green" if data.get("maps", []).has("village") or data.get("maps", []).has("fort") else "map_mists")
	return tag("Map Exclusive · " + SpawnRules.names(data), style)

static func profession(spec: Dictionary) -> String:
	return str(spec["desc"]).strip_edges().trim_suffix(".") + "."

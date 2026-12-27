class_name MapBrief
extends RefCounted
## What is particular to a map, on a card under the clock as a match begins (DEC-072, Mario: "similar to the one in Opera"):
## three things, each an icon, what to do in a line, and what more there is to it in another. It goes by itself.
## A new map is not finished without its card. Titella writes its own (PuppetNight.brief), on the same card.

const TIME := 14.0
const HIGH := 218.0 # of the card
const TONE := Color(1.0, 0.76, 0.36)

## Map -> its three lines: [icon, what to do, what more]. Short enough to be read while somebody comes at you.
const ALL := {
	"village": [["bell", "The bell counts the minutes", "Every stroke draws the dead to the church."],
		["eye_closed", "Corn hides you, light gives you away", "They see you from afar by a fire or with a torch."],
		["wave", "Cross the river by a bridge or the ford", "Anywhere else it carries you downstream."]],
	"fort": [["map_fort", "Keep the four gates standing", "Whatever gets in goes for the heart of the fort."],
		["log", "Mend the gates with wood", "Carry it to a damaged gate and stand there."],
		["boot", "Only you fit through the small doors", "You can also drop off the walls unhurt."]],
	"mists": [["waygate", "Cross between islands by the portals", "They open and close in turn: look at the map."],
		["storm", "Get off an island when a Mist Storm gathers", "It covers the whole island and hurts all the while."],
		["veil_regent", "Beat the Veil Regent to end the night", "It wakes in the middle. And don't fall off."]],
	"mesenlla": [["storm_elemental", "Step out of the marks on the ground", "Elementals strike where they show."],
		["bomb", "Don't stay in the camp", "It is shelled, more and more, until it falls."],
		["mountain", "Beat the Great Revenant Elemental", "It rises at the Ring of Stones near the end."]],
	"bastion": [["map_bastion", "Three lanes, three gates, one Great Portal", "Lose the Portal and you lose the match."],
		["log", "Mend the gates with wood", "Mist Soldiers hold each lane with you."],
		["wyvern", "Bring down the War Wyvern", "It comes for the Great Portal near the end."]],
	"vael": [["tide", "Leave the flats before the tide comes in", "Bells warn you. High water slows you down."],
		["anchor", "Open the wreck chests at low tide", "They lie out on the flats."],
		["hollow_sovereign", "Beat the three lords of the harbour", "Sovereign, Leviathan and, last, the Kraken."]],
	"fontanova": [["altar_keepers", "Hold an altar when it wakes", "It gives you its god's blessing."],
		["tide", "Mind the tide and the Ravine", "Deep water drowns you, and the Ravine kills."],
		["alquimelea", "Beat Al'quimelea to end the night", "The god comes down from its temple."]],
	"thalys": [["map_thalys", "Defend the Golden Cornucopia", "Three roads lead to it. Lose it and all is lost."],
		["log", "Mend the gates with wood", "Carry it to a damaged gate and stand there."],
		["shout", "Beat Pelagros, god of feasts", "Strike him when he goes for the cornucopia."]],
	"selvaria": [["tree", "Hide in the thickets", "A blow from hiding does far more harm."],
		["horn", "When the horn sounds, run for the lit lodge", "Kindle its fire: nothing rises near it."],
		["venadora", "Venadora comes to hunt you at the end", "Trophies open the gate of the Trophy Hall."]],
	"campanara": [["bell", "Ring the bell towers and keep them ringing", "Stand alone in the red ring. The bell heals and strengthens you."],
		["up", "Take the bell-lifts and the ladders", "Climb a tower to throw a Bell-Silencer off it."],
		["broadside", "Board the airships", "At the beach and at the Boarding Stage."]],
	"astravale": [["ward_stone", "Break a region's ward-stones", "Then hold its standard, and it is yours."],
		["region_crown", "Every region gives you something", "And makes those that are left stronger."],
		["astrarch", "Take enough of them and go for the Astrarch", "It waits in the Orrery, in the middle."]],
	"gelmar": [["great_gun", "Break the ice with the great guns", "Stand by a loaded one, best with an army before it."],
		["rope", "Cut the ropes on the walls", "Whoever is climbing them falls."],
		["star", "Keep the Star Splinter until dawn", "Four armies come for it, one after another."]],
	"alhora": [["two_times", "The clock turns the city: ruins, then streets", "Its hands show what is about to be there."],
		["chest_take", "Do the four deeds in the living city", "Each takes a weapon from the Queen."],
		["last_queen", "Break the Last Queen", "Her last night has to end."]],
	"rodamon": [["beast_leg", "Keep the beast's legs safe", "The gong shakes off climbers. Fodder mends it."],
		["swap", "Choose the road from the prow", "Stand left or right. Short roads are harder."],
		["chain", "Throw off the wagons, free the Chained One", "Stand by a wagon's bridge to throw it off."]],
	"endins": [["day_here", "Take regions by day", "By day the guardians are stone, and break easily."],
		["night_here", "By night every statue wakes", "Lampbearers make a night of their own: go for the lamp."],
		["lidkeeper", "Then climb to the Tower of the Sun", "The Lidkeeper can only be hurt in the dark."]],
	"tornada": [["standard", "Take back the city, district by district", "What you hold is still yours in the next battle."],
		["standard", "Stand by a standard when they march on it", "Lose Crown Hill and you lose the battle."],
		["overture", "Stop the train and Marshal Karrag", "Break the Overture's boilers when it comes."]],
	"lantern_road": [["lantern", "Stay in the barge's light", "Outside it the tide drowns you."],
		["anchor", "Keep the barge moving", "It stops while anything clings to it."],
		["map_lantern_road", "Reach the lighthouse", "At each waystation, choose a boon."]]}


## The card of a match: none in a duel of players, who have a rule of their own to read, nor where the map says its own.
static func of(world: World) -> Array:
	if world.director == null or world.director.sandbox or Net.pvp() or world.map_id == "titella":
		return []
	return ALL.get("lantern_road" if world.last_light else world.map_id, [])


## Whether it is time for it: once there is something to look at, and in a conquest once you have landed.
static func due(world: World) -> bool:
	if world.astra_war:
		return world.astra_war.phase == AstraWar.Phase.WAR
	return world.director.elapsed >= (AlhoraNight.INTRO if world.map_id == "alhora" else 0.6)


static func fade(left: float, whole: float) -> float:
	return clampf(left * 1.6, 0.0, 1.0) * clampf((whole - left) * 3.0, 0.0, 1.0)


## A title over three lines, on a dark card with its top at `r`: the look of it, for whoever has something to explain.
static func draw(h: Hud, r: Rect2, title: String, lines: Array, shown: float) -> void:
	var room := r.size.x - 86.0
	h.pen.draw_set_transform(Vector2(0, (1.0 - shown) * -14.0))
	h.pen.draw_rect(r, Color(0.05, 0.035, 0.06, 0.88 * shown))
	h.pen.draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), Color(TONE, shown))
	var fs := 28
	while fs > 13 and h.font.get_string_size(Lingo.say(title), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 30.0:
		fs -= 1
	h._centered(title, Vector2(r.get_center().x, r.position.y + 26.0), fs, Color(TONE, shown))
	for i in lines.size():
		var line: Array = lines[i]
		var y := r.position.y + 50.0 + i * 55.0
		h._sign(Icons.glyph(line[0]), Rect2(r.position.x + 16.0, y, 42.0, 42.0), Color(1, 1, 1, shown))
		_line(h, line[1], Vector2(r.position.x + 72.0, y + 18.0), room, h.HUD_TEXT, Color(UiTheme.BONE, shown))
		_line(h, line[2], Vector2(r.position.x + 72.0, y + 39.0), room, h.HUD_SMALL, Color(UiTheme.ASH, shown))
	h.pen.draw_set_transform(Vector2.ZERO)


## A line that starts at the left and never leaves its card, in either language.
static func _line(h: Hud, words: String, at: Vector2, room: float, fs: int, col: Color) -> void:
	words = Lingo.say(words)
	var w := h.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	h._text(words, at, fs if w <= room else int(fs * room / w), col)

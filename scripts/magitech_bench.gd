class_name MagitechBench
extends RefCounted
## The Magitechian's workshop as this phone keeps it between matches: Class Points, what has been bought
## or earned, the machine it takes to its next match, and the synergies it has found (Game.workshop).

const FILE_KEY := "magitech"

var points := 0
var earned := {} # class -> the points it has earned and not spent: they buy that class's own upgrades (Magitech.legacies_of)
var owned := {} # everything bought or earned beyond what everyone starts with
var frame := "spark_pistol"
var core := "discharge"
var style := "steady"
var deck: Array[String] = []
var feats := {} # done
var kills := 0
var bosses := 0
var seen := {} # synergies discovered
var forms := {} # attunements reached
var best := 0 # the most killed in one match
var curses := 0 # cursed upgrades on the machine now, or on the last (Worth It)
var fresh: Array[String] = [] # feats done since the last end screen
var last_earned := 0
var found := "" # the upgrade the last match won brought, until it has been shown (find)
var windfall := false # or that there was nothing left to find
var unlucky := 0 # matches won since one did


func _init() -> void:
	deck.assign(Magitech.START_DECK)


func owns(id: String) -> bool:
	return owned.has(id) or Magitech.START_CARDS.has(id) or Magitech.START_FRAMES.has(id) or Magitech.START_CORES.has(id) or Magitech.START_STYLES.has(id)


## Can this be bought with points at all? What a feat opens cannot.
func for_points(id: String) -> bool:
	return not owns(id) and Magitech.feat_of(id) == "" and not Magitech.is_found(id)


## What there is to pay for it with: Class Points, or for a class's own upgrade that class's.
func purse(id: String) -> int:
	var cls := Magitech.class_of(id)
	return points if cls == "" else int(earned.get(cls, 0))


func can_buy(id: String) -> bool:
	return for_points(id) and purse(id) >= Magitech.cost(id)


func buy(id: String) -> bool:
	if Magitech.thing(id).is_empty() or not can_buy(id):
		return false
	var cls := Magitech.class_of(id)
	if cls == "":
		points -= Magitech.cost(id)
	else:
		earned[cls] = purse(id) - Magitech.cost(id)
	owned[id] = true
	_count()
	Game.save_settings()
	return true


func choose(id: String) -> bool:
	if not owns(id):
		return false
	if Magitech.FRAMES.has(id): frame = id
	elif Magitech.CORES.has(id): core = id
	elif Magitech.STYLES.has(id): style = id
	else: return false
	Game.save_settings()
	return true


## Puts an upgrade in the deck, or takes it out. False, with nothing changed, when it does not fit.
func swap(card: String) -> bool:
	if not owns(card) or not Magitech.CARDS.has(card):
		return false
	if deck.has(card):
		if deck.size() <= Magitech.DECK_MIN:
			return false
		deck.erase(card)
	elif deck.size() >= Magitech.DECK_MAX:
		return false
	else:
		deck.append(card)
	Game.save_settings()
	return true


## The machine for a match, whatever an older save or a removed upgrade may have left behind.
func bench() -> Dictionary:
	mend()
	return {"frame": frame, "core": core, "style": style, "deck": deck.duplicate()}


func mend() -> void:
	if not Magitech.FRAMES.has(frame) or not owns(frame): frame = Magitech.START_FRAMES[0]
	if not Magitech.CORES.has(core) or not owns(core): core = Magitech.START_CORES[0]
	if not Magitech.STYLES.has(style) or not owns(style): style = Magitech.START_STYLES[0]
	var good: Array[String] = []
	for c: String in deck:
		if Magitech.CARDS.has(c) and owns(c) and not good.has(c) and good.size() < Magitech.DECK_MAX:
			good.append(c)
	for c: String in Magitech.START_CARDS:
		if good.size() < Magitech.DECK_MIN and not good.has(c):
			good.append(c)
	deck = good


static func match_points(seconds: float, slain: int, won: bool) -> int:
	return int(seconds / 60.0) * Magitech.PER_MINUTE + slain / Magitech.KILLS_PER_POINT + (Magitech.WIN_POINTS if won else 0)


## Every class earns its own points; the Magitechian's are the Class Points that buy everything else.
func pay(cls: String, seconds: float, slain: int, won: bool) -> int:
	last_earned = match_points(seconds, slain, won)
	if cls == Magitech.ID:
		points += last_earned
	elif not wanted(cls).is_empty():
		earned[cls] = int(earned.get(cls, 0)) + last_earned
	else:
		last_earned = 0 # (nothing left to spend them on)
	return last_earned


## The upgrades of a class still to be bought, the cheapest first.
func wanted(cls: String) -> Array[String]:
	return Magitech.legacies_of(cls).filter(func(id: String) -> bool: return not owns(id))


## The upgrades that come by chance still to be found.
func hidden() -> Array[String]:
	return Magitech.all_found().filter(func(id: String) -> bool: return not owns(id))


## A match won, with whatever class: it may bring one of the upgrades nothing else gives. Never one already owned, and
## never two matches won in a row without one. With none left it pays Class Points.
func find(difficulty: int) -> String:
	var left := hidden()
	if left.is_empty():
		points += Magitech.FIND_POINTS
		windfall = true
		return ""
	if unlucky < 1 and randf() * 100.0 >= Magitech.FIND[clampi(difficulty, 0, 2)]:
		unlucky += 1
		return ""
	unlucky = 0
	found = left.pick_random()
	owned[found] = true
	_count()
	return found


func progress(feat: String) -> int:
	match feat:
		"kills": return kills
		"bosses": return bosses
		"synergies", "mastermind", "polymath": return seen.size()
		"attune", "attune_all": return forms.size()
		"big_night": return best
		"collector": return Magitech.CARDS.keys().filter(owns).size()
		"cursed": return 0 if not feats.has(feat) else int(Magitech.FEATS[feat]["goal"])
	return 1 if feats.has(feat) else 0


func _done(feat: String) -> void:
	if feats.has(feat):
		return
	feats[feat] = true
	fresh.append(feat)
	for id: String in Magitech.gives(feat):
		owned[id] = true


func _count() -> void:
	for f: String in Magitech.FEATS:
		if Magitech.FEATS[f].has("goal") and progress(f) >= int(Magitech.FEATS[f]["goal"]):
			_done(f)


func killed(big: bool, so_far := 0) -> void:
	kills += 1
	best = maxi(best, so_far)
	if big:
		bosses += 1
	_count()


## A match won on a map. The dawn ones want a night or a siege, not a versus match. `part`: what they were in it, if not
## one of the rest (the Puppeteer).
func won(map: String, dawn: bool, part := "") -> void:
	for f: String in Magitech.FEATS:
		if Magitech.FEATS[f].get("map", "") == map and Magitech.FEATS[f].get("as", "") == part and (dawn or not map in ["village", "fort", "mists"]):
			_done(f)
	if part == "" and curses >= int(Magitech.FEATS["cursed"]["goal"]):
		_done("cursed")


func attuned(form: String) -> void:
	forms[form] = true
	_count()


## True the first time.
func discover(synergy: String) -> bool:
	if seen.has(synergy):
		return false
	seen[synergy] = true
	_count()
	return true


func to_save() -> Dictionary:
	return {"points": points, "earned": earned, "owned": owned, "frame": frame, "core": core, "style": style, "deck": Array(deck), "feats": feats, "kills": kills, "bosses": bosses, "seen": seen, "forms": forms, "best": best, "unlucky": unlucky}


func from_save(d: Dictionary) -> void:
	points = maxi(0, int(d.get("points", 0)))
	kills = maxi(0, int(d.get("kills", 0)))
	bosses = maxi(0, int(d.get("bosses", 0)))
	best = maxi(0, int(d.get("best", 0)))
	unlucky = clampi(int(d.get("unlucky", 0)), 0, 1)
	for part: String in ["owned", "feats", "seen", "forms", "earned"]:
		var kept: Variant = d.get(part, {})
		set(part, kept if kept is Dictionary else {})
	frame = str(d.get("frame", frame))
	core = str(d.get("core", core))
	style = str(d.get("style", style))
	var cards: Variant = d.get("deck", [])
	if cards is Array and not (cards as Array).is_empty():
		deck.clear()
		for c: Variant in cards:
			deck.append(str(c))
	# A feat that opens something new since it was done opens it now.
	for f: String in feats:
		for id: String in Magitech.gives(f):
			owned[id] = true
	mend()

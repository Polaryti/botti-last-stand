class_name Lingo
extends Object
## The game in two languages (DEC-043). Everything in the code is written in English; what is shown passes through
## here on its way to the screen, whole: "Level 3! Choose an ability" is found as "Level %d! Choose an ability", its
## 3 taken out, and put back in the Valencian. So nothing in the game asks what language it is, tests read English,
## and two phones that play together may each have their own.
##
## Labels, buttons and signs do it by themselves (Tongue is a Translation, and Godot asks it). What is drawn by hand
## calls say(). The texts are in assets/lang/valencian.po, kept whole by tools/lang.py.

const LANGUAGES := {"ca": "Valencià", "en": "English"}
const FILE := "res://assets/lang/valencian.po"
const REMEMBERED := 4096

static var on := false # Valencian is being spoken
static var missed := {} # what was asked for and not found (for tests)
static var _deep := 0 # how far inside another text
static var _gap := false # a part of what is being said was not found
static var _tongue: Tongue
static var _exact := {} # English -> Valencian
static var _loud := {} # the same in capitals
static var _low := {} # and in small letters
static var _by_word := {} # a word -> the texts with holes that have it, each [regex, holes, text, how much of it is fixed]
static var _said := {} # everything said lately
static var _ours := {} # every Valencian text given out: asked again, it is given back as it is
static var _hole: RegEx
static var _word: RegEx
static var _quote: RegEx
static var _tail: RegEx
static var _edges: RegEx
static var _stop: RegEx
static var _decimal: RegEx
static var _of: RegEx
static var _article: RegEx


## What Godot asks for the text of every label and button.
class Tongue extends Translation:
	func _get_message(text: StringName, _context: StringName) -> StringName:
		return StringName(Lingo.say(str(text)))


static func speak(language: String) -> void:
	on = language != "en"
	if on and _tongue == null:
		if _exact.is_empty():
			_learn()
		_tongue = Tongue.new()
		_tongue.locale = "ca"
		TranslationServer.add_translation(_tongue)
	TranslationServer.set_locale("ca" if on else "en")


## The game closes: Godot must not ask a script that is gone.
static func fall_silent() -> void:
	if _tongue:
		TranslationServer.remove_translation(_tongue)
		_tongue = null
	on = false


## A text in the language being spoken. One it does not know comes back as it was.
static func say(text: String) -> String:
	if not on or text.length() < 2:
		return text
	if _said.has(text):
		return _said[text]
	if _ours.has(text):
		return text
	if _said.size() >= REMEMBERED:
		_said.clear()
		_ours.clear()
	if _deep == 0:
		_gap = false
	_deep += 1
	var out := _find(text)
	_deep -= 1
	if out == text and _word.search(text) != null and _whole(text) == "":
		_gap = true
	if _gap and _deep == 0:
		missed[text] = out
	_said[text] = out
	if out != text or _exact.has(text):
		_ours[out] = true
	return out


## A piece of something said already: it is not to be looked up again.
static func keep(text: String) -> void:
	if on:
		_ours[text] = true


## A quarter of the compass by its letter: west is O. And a side of Rodamón: its tail (cua), its left (esquerra), its right (dreta).
static func initial(letter: String) -> String:
	return {"W": "O", "T": "C", "L": "E", "R": "D"}.get(letter, letter) if on else letter


static func _find(text: String) -> String:
	if _word.search(text) == null:
		return _numbers(text)
	if _exact.has(text):
		return _exact[text]
	var edge := text.strip_edges()
	if edge != text and edge != "":
		var at := text.find(edge)
		return text.left(at) + say(edge) + text.substr(at + edge.length())
	var made := _whole(text)
	if made != "":
		return made
	# Not one text but several: line by line, then sentence by sentence, then the parts of a list.
	var quoted := _quote.search(text)
	if quoted:
		return "%s: «%s»" % [say(quoted.get_string(1)), say(quoted.get_string(2))]
	var tailed := _tail.search(text)
	if tailed: # "Horse 7/10", "Short Bow (cannot use)"
		var head := say(tailed.get_string(1))
		var tail := say(tailed.get_string(2))
		if head != tailed.get_string(1) or tail != tailed.get_string(2):
			return head + " " + tail
	for mark: String in ["\n", " • ", "  ", ".", " · ", "; ", ": ", ", ", " / ", " + ", " and "]:
		var parts: Array = _sentences(text) if mark == "." else Array(text.split(mark))
		if parts.size() < 2:
			continue
		var changed := false
		var strange := false # one of them is not known
		for k in parts.size():
			var whole: String = parts[k]
			parts[k] = say(whole)
			changed = changed or parts[k] != whole
			strange = strange or (parts[k] == whole and not _ours.has(whole) and _word.search(whole) != null and _whole(whole) == "")
		# (a list is said whole or not at all: half of it would be neither language)
		if changed and not (strange and mark in [", ", " + ", " and "]):
			return (" i " if mark == " and " else " " if mark == "." else mark).join(parts)
	if _loud.is_empty():
		for k: String in _exact:
			if not _loud.has(k.to_upper()) or k.left(1) == k.left(1).to_upper():
				_loud[k.to_upper()] = str(_exact[k]).to_upper()
			_low[k.to_lower()] = str(_exact[k]).to_lower()
	if text == text.to_upper() and _loud.has(text):
		return _loud[text]
	if text == text.to_lower() and _low.has(text):
		return _low[text]
	# A name with a small article, as it stands inside a sentence.
	if text.begins_with("the "):
		var name := text.substr(4)
		if _exact.has("The " + name):
			var ours: String = _exact["The " + name]
			return ours.left(1).to_lower() + ours.substr(1)
		var said := say(name)
		if said != name:
			return said
	return text


## A text that is in the book as it stands, or with its holes filled, or given a full stop where it is shown. "" if not.
static func _whole(text: String) -> String:
	if _exact.has(text):
		return _exact[text]
	var made := _holes(text)
	if made == "" and text.ends_with(".") and not text.ends_with(".."):
		var bare := text.left(-1)
		made = str(_exact[bare]) if _exact.has(bare) else _holes(bare)
		if made != "":
			made += "."
	elif made == "" and _exact.has(text + "."):
		made = str(_exact[text + "."]).trim_suffix(".")
	elif made == "" and not text.right(1) in [".", "!", "?", ":", ","]:
		made = _holes(text + ".").trim_suffix(".")
	return made


## A text cut into the longest runs of sentences the book knows.
static func _sentences(text: String) -> Array:
	var all: Array[String] = []
	var from := 0
	for m: RegExMatch in _stop.search_all(text):
		all.append(text.substr(from, m.get_end() - 1 - from))
		from = m.get_end()
	all.append(text.substr(from))
	var out: Array = []
	var i := 0
	while i < all.size():
		var j := all.size()
		if i == 0:
			j -= 1 # (all of it together has been tried)
		while j > i + 1 and _whole(" ".join(all.slice(i, j))) == "":
			j -= 1
		out.append(" ".join(all.slice(i, maxi(j, i + 1))))
		i = maxi(j, i + 1)
	return out


## A text with holes in it, filled: the holes are taken out, said on their own, and put back.
static func _holes(text: String) -> String:
	var best: Array = []
	var met: RegExMatch
	var seen := {}
	for w: RegExMatch in _word.search_all(text):
		var word := w.get_string()
		if seen.has(word) or not _by_word.has(word):
			continue
		seen[word] = true
		for t: Array in _by_word[word]:
			if not best.is_empty() and int(t[3]) <= int(best[3]):
				break # (the fullest come first)
			var m: RegExMatch = (t[0] as RegEx).search(text)
			if m:
				best = t
				met = m
				break
	if best.is_empty():
		return ""
	var given := {}
	var order: Array[String] = []
	for i in (best[1] as Array).size():
		var hole: String = best[1][i]
		var filled := met.get_string(i + 1)
		var said := _numbers(filled) if hole.ends_with("d") or hole.ends_with("f") else say(filled)
		if hole.begins_with("{"):
			given[hole] = said
		else:
			order.append(said)
	var out := ""
	var from := 0
	var n := 0
	var form: String = best[2]
	var braces: bool = form.contains("{") and (best[1] as Array).any(func(h: String) -> bool: return h.begins_with("{"))
	for m: RegExMatch in _hole.search_all(form):
		var hole := m.get_string()
		out += form.substr(from, m.get_start() - from)
		if hole == "%%":
			out += "%" if not braces else "%%"
		elif hole.begins_with("{"):
			out += str(given.get(hole, hole))
		elif n < order.size():
			out += order[n]
			n += 1
		from = m.get_end()
	return _join(out + form.substr(from))


## What Valencian does where two words meet: d'Astravale, al Fort, del Poble; and a name's article is small inside a sentence.
static func _join(text: String) -> String:
	var out := text
	for pair: Array in [["a El ", "al "], ["de El ", "del "], ["per El ", "pel "], ["en El ", "al "], ["a Els ", "als "], ["de Els ", "dels "]]:
		for before: String in [" ", "\n", "("]:
			out = out.replace(before + pair[0], before + pair[1])
	var last := 0
	var made := ""
	for m: RegExMatch in _article.search_all(out):
		made += out.substr(last, m.get_start(2) - last) + m.get_string(2).to_lower()
		last = m.get_end(2)
	out = made + out.substr(last)
	return _of.sub(out, "$1d'", true)


static func _numbers(text: String) -> String:
	return _decimal.sub(text, "$1,$2", true) if text.contains(".") else text


static func _learn() -> void:
	_hole = RegEx.create_from_string("%(?:\\+)?(?:0\\d)?(?:\\.\\d)?[dsf%]|\\{\\w+\\}")
	_word = RegEx.create_from_string("[A-Za-zÀ-ÿ]{2,}")
	_quote = RegEx.create_from_string("^(.{2,40}): “(.*)”$")
	_tail = RegEx.create_from_string("^([^\\n]*[^\\d\\s/.,:]) (\\d+(?:/\\d+)?|\\([^()]+\\))$")
	_edges = RegEx.create_from_string("^[ .;:,]+|[ :·]+$")
	_stop = RegEx.create_from_string("[.!?] ")
	_decimal = RegEx.create_from_string("(?<![\\d.])(\\d+)\\.(\\d+)(?![\\d.])")
	_of = RegEx.create_from_string("(^|[ \\n(])de (?=[AEIOUÀÈÉÍÒÓÚaeiouàèéíòóú])")
	_article = RegEx.create_from_string("([a-zàèéíïòóúüç,] )(El |La |Els |Les |L')(?=[A-ZÀ-Þ])")
	var book: Translation = load(FILE)
	for key: String in book.get_message_list():
		if key == "":
			continue
		var ours := str(book.get_message(key))
		if ours == "":
			continue
		_exact[key] = ours
		_file(key, ours)
		# What is glued on to another text (". Boss encounter", " new best!", "Opens: ") is also known by itself.
		var core := _edges.sub(key, "", true)
		if core != key and core != "" and not _exact.has(core) and _word.search(core) != null:
			var ours_core := _edges.sub(ours, "", true)
			_exact[core] = ours_core
			_file(core, ours_core)
	for w: String in _by_word:
		(_by_word[w] as Array).sort_custom(func(a: Array, b: Array) -> bool: return a[3] > b[3])


## A text with holes is filed under its longest word, with what it takes to know it again.
static func _file(key: String, ours: String) -> void:
	var holes: Array[String] = []
	var form := "^"
	var from := 0
	var fixed := ""
	var braces := key.contains("{")
	for m: RegExMatch in _hole.search_all(key):
		var hole := m.get_string()
		var between := key.substr(from, m.get_start() - from)
		form += _literal(between)
		fixed += between + " "
		from = m.get_end()
		if hole == "%%":
			form += "%%" if braces else "%"
			continue
		holes.append(hole)
		if between == "" and form.ends_with("(.+?)") and not (hole.ends_with("d") or hole.ends_with("f")):
			form += "()" # (nothing says where one ends and the next begins: both are said together, as the first)
			continue
		form += "(-?\\d+)" if hole.ends_with("d") else "(-?\\d+(?:\\.\\d+)?)" if hole.ends_with("f") else "(.+?)"
	if from == key.length() and form.ends_with("(.+?)"):
		form = form.trim_suffix("(.+?)") + "(.*)" # (what is glued on at the end may be nothing)
	form += _literal(key.substr(from)) + "$"
	fixed += key.substr(from)
	if holes.is_empty():
		if key.contains("%%"): # a text that is only ever shown after its %% has become %
			_exact[key.replace("%%", "%")] = ours.replace("%%", "%")
		return
	# Filed under its longest word, the fullest texts first.
	var longest := ""
	for w: RegExMatch in _word.search_all(fixed):
		if w.get_string().length() > longest.length():
			longest = w.get_string()
	if longest == "":
		return
	if not _by_word.has(longest):
		_by_word[longest] = []
	(_by_word[longest] as Array).append([RegEx.create_from_string("(?s)" + form), holes, ours, fixed.length()])


static func _literal(s: String) -> String:
	var out := ""
	for c in s:
		out += ("\\" + c) if "\\^$.|?*+()[]{}/".contains(c) else c
	return out

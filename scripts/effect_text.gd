class_name EffectText
extends RefCounted
## The same effect colours in descriptions, field messages, and status icons.

const COLORS := {
	"poison": Color("9edb77"), "burn": Color("ffb06a"), "bleed": Color("ff9b9b"),
	"heal": Color("83e1bd"), "defence": Color("8ecef8"), "freeze": Color("b7edff"),
	"control": Color("d6afff"), "speed": Color("ffe08c"), "damage": Color("ffc497"),
	"stealth": Color("c4bfff"), "danger": Color("ff9d87"), "objective": Color("f4db96"),
}
const TERMS := {
	"poison": "poison(?:s|ed|ing|ous)?|venom(?:ous)?|antidote|toxic",
	"burn": "burn(?:s|ed|ing)?|ignit(?:e|es|ed|ing)|fire arrows|fire damage|on fire|fire(?! rate)|flames?|hearthfire",
	"bleed": "bleed(?:s|ing)?|bled|blood loss",
	"heal": "heal(?:s|ed|ing)?|regenerate(?:s|d)? health|mend(?:s|ed|ing)?|regenerat(?:e|es|ion)|restores? (?:[0-9.]+ )?(?:max )?health|\\+\\d+ max (?:health|hp)",
	"defence": "(?:\\d+% )?less (?:incoming )?(?:damage|harm)|half (?:the damage|of each hit)|damage reduction|armou?r(?:ed)?|defen[cs]e|protect(?:s|ed|ion)?|invulnerab(?:le|ility)|untouchable|absorb(?:s|ed)? (?:damage|hits?)|block(?:s|ed)? (?:frontal attacks|damage|hits?)|shield (?:wall|dome|up)|stone skin|tide shell|control immunity",
	"freeze": "freez(?:e|es|ing)|frozen|ice damage|ice locks|frost|cryo flask",
	"control": "slow(?:s|ed|ing)?|stun(?:s|ned|ning)?|stagger(?:s|ed|ing)?|root(?:s|ed|ing)?|knock(?:s|ed|ing)? (?:back|down)|knockback|held fast|caught in a net|hooked|pulled|blind(?:ed|ness)?|charmed|lured|ricochet(?:s|ed|ing)?",
	"speed": "(?:\\+?\\d+% )?(?:faster (?:attacks?|casts?|movement)|(?:melee and spell attack|attack|move(?:ment)?|cast(?:ing)?|riding) speed|speed)|\\d+% faster|swifter|swiftness|(?:move|run) faster",
	"damage": "(?:[+−-]\\d+% |double |triple |more )?(?:(?:melee|ranged|spell) damage|crit(?:s|ical strikes?|ical chance)?)|\\+\\d+% damage|harder (?:blows|shots)|lightning damage|pierces?(?: [0-9]+ extra enemies)?|(?:more damage(?! taken)|allied damage)|(?:double|triple) damage",
	"stealth": "invisib(?:le|ility)|unseen|reveal(?:s|ed)?|mark(?:s|ed)? enemies|enemies (?:are )?marked",
	"danger": "mist storms?|storm strikes?|(?:artillery|camp) barrage|high tide|rising tide|under attack|gate has fallen|drown(?:s|ing)?|too deep|more damage taken|evacuate|get out|leave the (?:flats|beaches)|strike him",
	"objective": "low tide|golden cornucopia|great portal|waystones?|return to the arena|altar|salvage|(?:gate )?repair(?:s|ed)?|refill(?:s|ed)? (?:up to [0-9]+ )?(?:arrows|mana)|resets? select cooldowns",
}

## The same in Valencian (Lingo): what is said there is coloured there.
const TERMS_CA := {
	"poison": "enverin\\w+|verí|antídot|pesta",
	"burn": "crem(?:a|es|en|ar|ant|ades|at)|cremen|encén|encenen|encendre|calen? foc|(?:en )?flam\\w+|foc(?:s)?|incendi\\w+|foguera|brases?",
	"bleed": "sagn\\w+",
	"heal": "cur(?:a|es|en|ar|ació|ant|at|eu)|cura't|curen|recuper\\w+ vida|\\+\\d+ de vida màxima",
	"defence": "(?:un )?\\d+% menys de dany|(?:la )?mitat del (?:dany|colp)|armadura|protecció|protegi\\w+|invulnerable|intocables?|absorbi\\w+|para (?:els atacs|un colp|el pròxim colp)|cúpula d'escut|mur d'escuts|pell de pedra|closca de marea|immunitat",
	"freeze": "congel\\w+|gebre|gel|flascó criogènic",
	"control": "alenti\\w+|atordi\\w+|trontoll\\w+|immobilitz\\w+|fa(?:n)? recular|recular|llanç\\w+ arrere|a terra|reten?\\w*|enceg\\w+|enlluern\\w+|rebot\\w+|arrossega\\w*",
	"speed": "(?:un )?\\+?\\d+%? (?:de velocitat|més ràpid)(?: (?:d'atac|de tir|de conjur|en caminar|cavalcant|cos a cos))?|velocitat|més ràpids?",
	"damage": "(?:[+−-]\\d+% |el doble |el triple |més )?(?:de )?dany (?:cos a cos|a distància|màgic)|crítics?|\\+\\d+% de dany|colps més forts|dany de llamp|travess\\w+|(?:un )?\\d+% més de dany|(?:el )?(?:doble|triple) de dany",
	"stealth": "invisibl\\w+|invisibilitat|sense ser vist|descobert|marqu?en? (?:els )?enemics|marcats?",
	"danger": "tempest(?:a|es) de boira|bombardeig|marea alta|puja la marea|ataquen|ha caigut la porta|t'ofegues|ofega|massa fondo|més de dany rebut|evacua|ix d'ací|ix de les (?:planes|platges)",
	"objective": "marea baixa|cornucòpia d'or|gran portal|torna a l'arena|altars?|rescata|repar\\w+|ompli (?:fins a \\d+ )?(?:de )?(?:fletxes|el mana)",
}

static var _terms: RegEx
static var _terms_ca: RegEx
static var _marks: RegEx


## What a message marks itself, beyond the words found by TERMS: "[danger]Elite assault![/danger]" is
## drawn in that effect's colour, and bold where the renderer has a bold face (Mario: messages need
## colour and bold to show what matters).
static func _mark_regex() -> RegEx:
	if _marks == null:
		_marks = RegEx.create_from_string("\\[(%s)\\](.*?)\\[/\\1\\]" % "|".join(COLORS.keys()))
	return _marks


## The text without its marks, as it reads.
static func plain(text: String) -> String:
	if not text.contains("[/"):
		return text
	return _mark_regex().sub(text, "$2", true)


## The same text with each marked word marked on its own, so it can be wrapped between any two words.
static func per_word(text: String) -> String:
	if not text.contains("[/"):
		return text
	var out := ""
	var start := 0
	for m: RegExMatch in _mark_regex().search_all(text):
		out += text.substr(start, m.get_start() - start)
		var kind := m.get_string(1)
		var words := PackedStringArray()
		for w: String in m.get_string(2).split(" ", false):
			words.append("[%s]%s[/%s]" % [kind, w, kind])
		out += " ".join(words)
		start = m.get_end()
	return out + text.substr(start)


## Plain text goes in and comes out. Renderers apply colour to the returned spans ("bold" for marked ones).
static func spans(text: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var start := 0
	if text.contains("[/"):
		for m: RegExMatch in _mark_regex().search_all(text):
			if start < m.get_start():
				result.append_array(_found(text.substr(start, m.get_start() - start)))
			result.append({"text": m.get_string(2), "effect": m.get_string(1), "bold": true})
			start = m.get_end()
	result.append_array(_found(text.substr(start)))
	return result


static func _colours_of(terms: Dictionary) -> RegEx:
	var groups := PackedStringArray()
	for kind: String in terms:
		groups.append("(?<%s>%s)" % [kind, terms[kind]])
	return RegEx.create_from_string("(?i)(?<![\\w'’])(?:%s)(?![\\w])" % "|".join(groups))


static func _found(text: String) -> Array[Dictionary]:
	if _terms == null:
		_terms = _colours_of(TERMS)
		_terms_ca = _colours_of(TERMS_CA)
	var result: Array[Dictionary] = []
	var start := 0
	for word: RegExMatch in (_terms_ca if Lingo.on else _terms).search_all(text):
		if start < word.get_start():
			result.append({"text": text.substr(start, word.get_start() - start), "effect": "", "bold": false})
		for kind: String in word.names:
			result.append({"text": word.get_string(), "effect": kind, "bold": false})
		start = word.get_end()
	if start < text.length():
		result.append({"text": text.substr(start), "effect": "", "bold": false})
	return result


static var _units := RegEx.create_from_string("(\\d) (m|s|%)(?![\\w])")


## `tight`: a number and its unit stay on one line (the text then holds a space that does not break).
static func label(text: String, size: int, base := UiTheme.BONE, tight := false) -> RichTextLabel:
	var body := RichTextLabel.new()
	body.fit_content = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("normal_font_size", size)
	body.add_theme_color_override("default_color", base)
	set_text(body, text, tight)
	return body


static func set_text(body: RichTextLabel, text: String, tight := false) -> void:
	body.clear()
	text = Lingo.say(text)
	if tight:
		text = _units.sub(text, "$1\u00a0$2", true) # (never "3" at the end of a line and "m" on the next)
	for span: Dictionary in spans(text):
		if span["effect"] == "":
			body.add_text(span["text"])
		else:
			body.push_color(COLORS[span["effect"]])
			if span["bold"]:
				body.push_bold()
			body.add_text(span["text"])
			if span["bold"]:
				body.pop()
			body.pop()

class_name Icons
## Draws icons: a tinted disc, a hairline ring, a pale shape, and an optional corner badge.
## Icon strings look like "sword" or "sword+flame".

static var _tex := {}
static var _glyphs := {}


static func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]


static func glyph(icon: String) -> Texture2D:
	var name := icon.get_slice("+", 0) # (a badge is drawn by draw(); asked for by itself, an icon is its first part)
	# Assets do not change during a match: resolve SVG/PNG once per glyph.
	if _glyphs.has(name): return _glyphs[name]
	var vector := "res://assets/icons/%s.svg" % name
	var texture := tex(vector if ResourceLoader.exists(vector) else "res://assets/icons/%s.png" % name)
	_glyphs[name] = texture
	return texture


static func exists(name: String) -> bool:
	return ResourceLoader.exists("res://assets/icons/%s.png" % name) or ResourceLoader.exists("res://assets/icons/%s.svg" % name)


## Crests and specialization emblems have their own outline. Everything else sits on a dark disc,
## ringed in the colour of its class.
static func draw(c: CanvasItem, r: Rect2, icon: String, col: Color, dim := false, ring := true) -> void:
	var parts := icon.split("+")
	var own_outline := parts[0].begins_with("crest_") or parts[0].begins_with("spec_")
	var shade := Color(0.56, 0.56, 0.6, 0.92) if dim else Color.WHITE
	if own_outline:
		c.draw_texture_rect(glyph(parts[0]), r, false, shade)
	else:
		var disc := Color(0.1, 0.11, 0.16).lerp(col, 0.22)
		Ink.circle(c, r.get_center(), r.size.x * 0.49, disc.darkened(0.25) if dim else disc)
		var inset := r.size.x * 0.14
		var glyph_rect := r.grow(-inset)
		if parts.size() > 1:
			glyph_rect.position -= Vector2(r.size.x * 0.06, r.size.y * 0.06)
		c.draw_texture_rect(glyph(parts[0]), glyph_rect, false, shade)
		if ring:
			Ink.arc(c, r.get_center(), r.size.x * 0.48, 0.0, TAU, 40, col.darkened(0.45) if dim else col.lightened(0.15), maxf(1.5, r.size.x * 0.035), true)
	if parts.size() > 1:
		var size := r.size.x * 0.46
		var badge := Rect2(r.end - Vector2.ONE * size * 0.98, Vector2.ONE * size)
		Ink.circle(c, badge.get_center(), size * 0.5, UiTheme.NIGHT)
		Ink.arc(c, badge.get_center(), size * 0.5, 0.0, TAU, 24, UiTheme.STEEL if dim else UiTheme.EMBER, maxf(1.0, r.size.x * 0.02), true)
		c.draw_texture_rect(glyph(parts[1]), badge.grow(-size * 0.12), false, shade)


static func weapon(id: String) -> String:
	return {"dagger": "dagger", "sword": "sword", "spear": "spear", "mace": "mace", "lance": "lance", "scythe": "scythe",
		"flail": "flail", "bell_hammer": "bell_hammer", "pitchfork": "pitchfork", "torch": "torch", "bow": "bow",
		"crossbow": "crossbow", "longbow": "longbow", "axes": "axe", "javelins": "javelins", "fists": "hand", "bo": "bo",
		"blowgun": "blowgun", "war_staff": "staff", "musket": "crossbow", "staff": "staff", "claws": "claw",
		"greatsword": "greatsword", "battleaxe": "battleaxe", "chakram": "chakram", "machete": "machete", "bolas": "bolas",
		"cutlass": "cutlass", "boarding_hook": "boarding_hook", "harpoon": "harpoon", "flare_pistol": "flare_pistol", "anchor": "anchor", "oar": "oar", "trident": "trident",
		"censer_flail": "censer_flail", "resin_repeater": "resin_repeater", "ruin_greataxe": "ruin_greataxe", "venadora_recurve": "venadora_recurve", "boar_spear": "boar_spear", "hunter_bolas": "hunter_bolas", "warden_glaive": "warden_glaive", "lumen_hoop": "lumen_hoop", "frost_axe": "frost_axe", "scimitar_queen": "scimitar_queen",
		"spark_pistol": "spark_pistol", "thunder_gauntlet": "thunder_gauntlet", "coil_lance": "coil_lance", "scatter_horn": "scatter_horn", "disc_thrower": "disc_thrower", "burning_lens": "burning_lens", "star_mortar": "star_mortar", "mist_pipe": "mist_pipe", "storm_harp": "storm_harp"}.get(id, "sword")


static func power(id: String) -> String:
	return {"speed": "boot", "sensor": "eye", "fire_arrows": "flame+arrow", "bounce_arrows": "swap+arrow", "angel": "wings",
		"daemon": "daemon", "archer": "bow", "thunder": "bolt", "raven": "raven", "ghost": "ghost", "imp": "grab",
		"bell_spirit": "bell", "rat": "rat", "lantern": "lantern", "stone_sprite": "boulder", "mistberry_draught": "potion+mist",
		"antler_charm": "antlers", "sunken_crown": "sunken_crown", "white_hart_heart": "hart_heart", "mantle_of_leaves": "mantle_of_leaves", "honeycomb": "honeycomb", "mystery_flask": "mystery_flask"}.get(id, "potion")

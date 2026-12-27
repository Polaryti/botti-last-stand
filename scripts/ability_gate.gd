class_name AbilityGate
extends RefCounted
## Whether an ability can be used now and, when it cannot, what is missing. The one answer: a press
## asks it before it spends anything, and the overlay asks it before it draws the button, so a button
## never looks ready when it is not. `id` is the button's: "art", "path_art" or "burst".


## Seconds until it can be used again, and how many it began with. Not being able to vanish counts for
## what hides you: it is a wait like any other.
static func wait(p: Player, id: String) -> Vector2:
	if id == "burst":
		return Vector2(p.burst_cd_left, maxf(p.m("burst_cd"), 0.1))
	var path := id == "path_art"
	if not ProfessionCapstone.follow_up(p, path).is_empty() or (not path and p.spirit_left > 0.0):
		return Vector2(0.0, 1.0)
	var d := p.path_art_def() if path else p.art_def()
	var left := p.path_art_cd_left if path else p.art_cd_left
	var total := maxf(p.art_cooldown(d, path), 0.1)
	if not path and _hides(p) and not p.can_vanish() and p.invis_lockout > left:
		return Vector2(p.invis_lockout, maxf(p.invis_lockout, Player.INVIS_LOCKOUT))
	return Vector2(left, total)


static func _hides(p: Player) -> bool:
	return p.class_id == "bandit" or p.has_item("shadow_shroud")


## Held by something, carried through the air by one's own mist, or in the middle of a long cast.
static func held(p: Player) -> bool:
	return p.dead or p.frozen_left > 0.0 or p._is_moved_by_mist() or (not p._cast_kind.is_empty() and p._cast_left > 0.3)


## What the bar must hold for it.
static func cost(p: Player, id: String) -> float:
	match id:
		"burst": return p.burst_cost()
		"path_art": return p.path_art_cost(p.path_art_def())
	return p.art_cost() if ProfessionCapstone.follow_up(p).is_empty() else 0.0


static func too_dear(p: Player, id: String) -> bool:
	return p.mana < cost(p, id)


## What is missing, in a few words, or "". It looks for targets and landing places: the overlay asks a
## few times a second, a press each time.
static func need(p: Player, id: String) -> String:
	if too_dear(p, id):
		return "Not enough %s" % p.art_fuel()
	if id == "burst":
		return ""
	var path := id == "path_art"
	if not ProfessionCapstone.follow_up(p, path).is_empty():
		return _follow_need(p)
	if not path and p.spirit_left > 0.0:
		return ""
	if path and p.spirit_left > 0.0:
		return "Not without your body"
	var d := p.path_art_def() if path else p.art_def()
	if d.get("finale_action", false):
		return _finale_need(p)
	return _path_need(p) if path else _art_need(p)


static func _art_need(p: Player) -> String:
	if p.has_item("trap_satchel") and p.trap_charges <= 0:
		return "No traps ready"
	if p.has_item("shadow_shroud") and p.shadow_kills < Player.SHROUD_KILLS:
		return _kills(Player.SHROUD_KILLS - p.shadow_kills)
	if p.has_item("rain_of_arrows") and p.arrows < Player.RAIN_ARROWS:
		return "Needs %d arrows" % Player.RAIN_ARROWS
	if p.has_item("grave_call") and UpgradeKit.graves(p).is_empty():
		return "No fallen to raise"
	if p.spec_id == "rift" and p.nothing_to_rift():
		return "Nothing to jump to"
	if p.rig and p.rig.pays("vow"):
		return "You are silent"
	match p.class_id:
		"harpooner":
			if HarpoonerKit.haul_target(p) == null:
				return "Nothing in reach"
		"ferryman":
			match p.spec_id:
				"tollkeeper":
					if FerrymanKit.in_toll(p).is_empty():
						return "No one to pay"
				"psychopomp":
					if p.souls <= 0:
						return "No souls to guide"
				_:
					if not FerrymanKit.has_room(p):
						return "No room to cross"
	return ""


static func _path_need(p: Player) -> String:
	if p.rig:
		return MagitechianKit.great_need(p)
	match p.spec_id:
		"thief":
			if BanditKit.steal_target(p) == null:
				return "No one in reach"
		"rigger":
			if not HarpoonerKit.has_room(p):
				return "No room for a line"
	return ""


## The level-10 abilities that are a button of their own.
static func _finale_need(p: Player) -> String:
	if p.ride_behind != 0:
		return "Not from a friend's saddle"
	match p.spec_id:
		"duelist":
			if ProfessionCapstone.enemy(p, 8.0, 0.4) == null:
				return "Aim at an enemy in reach"
		"shadow":
			if not ProfessionCapstone.armed(p, "vault_time"):
				return "Backstab first"
			if ProfessionCapstone.vault_landing(p) == Vector3.INF:
				return "No room to vault"
		"trapper":
			if not p.world.can_spring_trap(p):
				return "Stand by an armed trap"
		"mechanic":
			if not p.is_riding() or p.mount_kind() != "chariot":
				return "Mount to throw"
		"necromancer":
			var most := int(ProfessionCapstone.tune(p, "minimum"))
			if ProfessionCapstone.owned_allies(p, "skeleton").size() < most:
				return "Needs %d skeletons" % most
		"pestilence":
			var z := ProfessionCapstone.enemy(p, 14.0, 0.8)
			if z == null or z.poison_left <= 0.0:
				return "Aim at a poisoned enemy"
		"rat_king":
			if ProfessionCapstone.owned_allies(p, "rat").is_empty():
				return "No rat to send"
			if ProfessionCapstone.fetchable(p) == null:
				return "No food or arrows in reach"
	return ""


## The second press of a level-10 ability, while its moment lasts.
static func _follow_need(p: Player) -> String:
	match p.spec_id:
		"warlock":
			if p.hp <= 1.0:
				return "Too weak to pay"
			if ProfessionCapstone.enemy(p, 15.0, 0.78) == null:
				return "Aim at an enemy"
		"spirit_walker":
			if ProfessionCapstone.owned_allies(p, "body").is_empty() or not _free(p, p.global_position):
				return "No room here"
		"pathfinder":
			if not _free(p, ProfessionCapstone.point(p, "camp")):
				return "Your camp is blocked"
		"tidewarden":
			if ProfessionCapstone.plant_landing(p) == Vector3.INF:
				return "No room here"
	return ""


static func _free(p: Player, at: Vector3) -> bool:
	return p.world.grid.is_free(p.world.grid.to_cell(at))


static func _kills(n: int) -> String:
	return "%d more kill" % n if n == 1 else "%d more kills" % n

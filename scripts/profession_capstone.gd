class_name ProfessionCapstone
extends RefCounted

const DETAILS := {
	"duelist": "Tap Challenge to face an enemy for 6 s. Your next perfect riposte against it deals 80 damage and stuns it for 3 s, dropping its weapon. Bosses take damage only.",
	"berserker": "Below 60% health, bank half the health you lose, up to 35 HP. Each melee hit recovers up to 8 HP from the reserve.",
	"shadow": "After a backstab, tap your art within 2 s to vault over the victim and turn to face them. 5 s cooldown.",
	"sharpshooter": "Every 3 s, a headshot pierces another enemy within 12 m for 55% of the original damage.",
	"trapper": "Tap your art next to an empty armed trap to spring it and launch yourself in your movement direction.",
	"beastmaster": "Shoot an enemy near your pack. For 4 s, hit it in melee from the opposite side of one of your pets to deal 65 extra damage and heal 12 HP.",
	"guardian": "The Dome absorbs up to 45 damage during its first 2 s. Tap the art again to end your protection and bash forward for 25 damage plus the amount absorbed.",
	"warpriest": "Burning kills start a 6 s bell rhythm. Land 3 melee hits on its beats to heal yourself and nearby allies 18 HP.",
	"warlord": "Your third connecting swing plants a standard. Fight within 5 m to take 20% less damage. Leave the circle to carry it into a 3 s charge with 30% more melee damage.",
	"lancer": "Ride straight for 1.2 s to brace your lance. Your next lance strike deals 65 extra damage. Sharp turns break the brace.",
	"paladin": "While mounted, ride past a downed teammate to revive them with 25 HP. Your steed can save you from one lethal hit per mount instead.",
	"horse_archer": "Ride within 3 m of an enemy to line it up. Your next arrow within 2 s also shoots backwards at that enemy for 45 damage.",
	"necromancer": "When you have at least 2 skeletons, tap your art to turn them into armour for 8 s. Absorb up to 22 damage per skeleton. Tap again to shed it and raise them.",
	"elementalist": "Tap your art to load a second element into your staff. Your next bolt uses the current element first and the loaded one on impact.",
	"illusionist": "Your Mirror Swap decoy replays your last 3 s of movement and attacks. Each replayed hit deals 20 damage.",
	"leaper": "Land Mist Leap near an enemy to open a 1.2 s window for a free second leap. Chain up to 3 extra leaps. Each bounce adds 28 landing damage.",
	"rift": "Tap the art within 2 s of the last Rift Jump to retrace the route, hitting each enemy along it for 45 damage.",
	"summoner": "Tap the art again to send a revenant ahead under your control for up to 5 s. Tap again to return to your body.",
	"mechanic": "Tap the art while driving to launch a chariot wheel for 75 damage. Steer into it when it returns to heal 15 HP.",
	"inventor": "Each Invention runs the previous device alongside the new one.",
	"bo_master": "Tap the art after a vault hits to spring off the enemy into a second vault with a wider staff sweep.",
	"spirit_walker": "Tap the art again during Spirit Walk to bring your body to the spirit. Once per excursion.",
	"iron_mountain": "While standing still, store up to 55 damage blocked by Stone Skin. Stomp spends it on a forward shove.",
	"blade_dancer": "Alternate targets on successive swings within 2 s to build up to 4 steps. Each step adds 10% attack speed and 8 damage.",
	"mirror_step": "Undoing a hit exposes its attacker for 2.5 s. Your next melee strike against that attacker deals 65 extra damage.",
	"void_walker": "Tap the art in the Void to extend it by 3 s and give up its exit attack.",
	"apothecary": "Tap the art to drink Tonic. Tap again to smash the bottle against an enemy for 55 damage. A melee kill refills the bottle once per Tonic.",
	"pestilence": "Tap your art to set off poison on the enemy you face. It deals its remaining damage immediately and stops spreading.",
	"rat_king": "Tap your art to send a rat to fetch nearby food or arrows. It brings the pickup back to you.",
	"warlock": "Tap Last Command again to spend up to 25 HP and draw lightning onto the enemy you face. Recover the spent HP if it hits.",
	"gunner": "Last Command fires a ranging shell. Tap the art within 3 s to correct the main salvo to your current aim.",
	"vanguard": "Last Command's infantry lock shields in front of you. Tap again within 5 s to order a charge.",
	"thief": "Steal takes the target's next move. Tap the path button again within 8 s to use it.",
	"mercenary": "Nightfall puts an 8 s contract on a nearby enemy. Kill it to recover 24 HP and 8 arrows.",
	"highwayman": "Dagger Fan pins a knife to scenery. Tap the path button again within 5 s to launch ricochets from that knife.",
	"star_reader": "Falling Star marks its impact 2 s early. Enemies in the marked area take the hit when it lands.",
	"worlds_traveler": "Shoot into your Waygate to send a shot out of its partner for 55 damage.",
	"pathfinder": "After a new find, tap your art again within 20 s to return to the beacon with your supplies.",
	"tidewarden": "Tap the art again to plant the trident. Frontal hits add 12 Tide Shell. You cannot attack with it until you walk over it.",
	"stormcaller": "Stormspear leaves a lightning rod for 6 s. Tap again to recall it for 70 damage along its return path.",
	"deepcaller": "Tap the art again beside your serpent to ride a 3 s surfacing run. Steer with the stick and tap again to dismount.",
	"godslayer": "Jump toward a boss as its attack hits. Within 2 s, strike that boss to deal 95 extra damage.",
	"adorer": "Poisoned enemies you kill while Changed extend the transformation by 2 s, up to 8 extra seconds.",
	"adorer_venadora": "Sounding Venadora's Horn readies the Turned Hunt for 6 s: tap the art again to send it at the enemy you face. Venadora's herd of light runs 20 m past it, striking it and everything in its path for 60, harder on bosses, minibosses and mutants.",
	"adorer_pelagros": "Feast equips a platter for 6 s. Tap the art to serve early, or it serves automatically. Each platter hit adds 8 HP to the party heal and 10 damage, up to 3 hits.",
}

# Values exposed to the skill-tree number audit and used by the mechanics.
const TUNING := {
	"duelist": {"challenge": 6.0, "riposte": 80.0, "disarm": 3.0},
	"berserker": {"frenzy": 0.6, "reserve": 35.0, "heal": 8.0},
	"shadow": {"window": 2.0, "cooldown": 5.0},
	"sharpshooter": {"cooldown": 3.0, "distance": 12.0, "pierce": 0.55},
	"beastmaster": {"window": 4.0, "damage": 65.0, "heal": 12.0},
	"guardian": {"absorb": 45.0, "window": 2.0, "bash": 25.0},
	"warpriest": {"window": 6.0, "beats": 3, "heal": 18.0},
	"warlord": {"swings": 3, "radius": 5.0, "ward": 0.2, "charge_time": 3.0, "charge_damage": 0.3},
	"lancer": {"brace": 1.2, "damage": 65.0},
	"paladin": {"rescue_hp": 25.0},
	"horse_archer": {"window": 2.0, "reach": 3.0, "damage": 45.0},
	"necromancer": {"minimum": 2, "duration": 8.0, "per_skeleton": 22.0},
	"illusionist": {"history": 3.0, "damage": 20.0},
	"leaper": {"window": 1.2, "extra": 3, "damage": 28.0},
	"rift": {"window": 2.0, "damage": 45.0},
	"summoner": {"duration": 5.0},
	"mechanic": {"damage": 75.0, "heal": 15.0},
	"iron_mountain": {"force": 55.0},
	"blade_dancer": {"window": 2.0, "limit": 4, "speed": 0.1, "damage": 8.0},
	"mirror_step": {"window": 2.5, "damage": 65.0},
	"void_walker": {"extra": 3.0},
	"apothecary": {"damage": 55.0},
	"warlock": {"debt": 25.0},
	"gunner": {"window": 3.0},
	"vanguard": {"window": 5.0},
	"thief": {"window": 8.0},
	"mercenary": {"window": 8.0, "heal": 24.0, "ammo": 8},
	"highwayman": {"window": 5.0},
	"star_reader": {"warning": 2.0},
	"worlds_traveler": {"damage": 55.0},
	"pathfinder": {"window": 20.0},
	"tidewarden": {"shell_per_hit": 12.0},
	"stormcaller": {"window": 6.0, "return_damage": 70.0},
	"deepcaller": {"ride": 3.0},
	"godslayer": {"window": 2.0, "damage": 95.0},
	"adorer": {"extra": 2.0, "maximum": 8.0},
	"adorer_pelagros": {"window": 6.0, "courses": 3, "heal_per_hit": 8.0, "damage_per_hit": 10.0},
	"adorer_venadora": {"window": 6.0, "length": 20.0, "damage": 60.0},
}

static func tune(p: Player, key: String) -> float:
	return float(TUNING[p.spec_id][key])

static func learned(p: Player) -> bool:
	return p.has_flag("profession_capstone")

static func owns(p: Player, id: String) -> bool:
	return p.spec_id == id and learned(p)

static func armed(p: Player, key: String) -> bool:
	return float(p.capstone.get(key, 0.0)) > p.world.now

static func window(p: Player, key: String, seconds: float) -> void:
	p.capstone[key] = p.world.now + seconds

static func enemy(p: Player, reach: float, cone := 0.65) -> Zombie:
	var best: Zombie
	var f := -p.camera.global_basis.z
	var from := p.eye_position()
	for z: Zombie in p.world.zombies_near(p.global_position, reach, 24):
		var to := z.centre() - from
		if to.length_squared() > 0.01 and f.dot(to.normalized()) >= cone and p.world.has_line_of_sight(from, z.centre()):
			if best == null or to.length_squared() < best.centre().distance_squared_to(from):
				best = z
	return best

static func target(p: Player, key: String) -> Zombie:
	var value: Variant = p.capstone.get(key)
	var z := value as Zombie if is_instance_valid(value) else null
	if z and z.is_alive() and z.spawn_generation == p.capstone.get(key + "_generation"):
		return z
	return null

static func mark(p: Player, key: String, z: Zombie) -> void:
	if z:
		p.capstone[key] = z
		p.capstone[key + "_generation"] = z.spawn_generation

static func strike(p: Player, z: Zombie, amount: float, from: Vector3, knock := 0.0) -> void:
	if not z.is_alive() or not p.world.has_line_of_sight(from, z.centre()):
		return
	var before := p.world.begin_act(p)
	p.world.damage_zombie(z, amount * p.damage_multiplier(), z.position - from, 0.0 if z.control_immune() else knock, z.centre(), false)
	p.world.end_act(before)

static func line_hit(p: Player, from: Vector3, to: Vector3, radius: float, damage: float, skip: Zombie = null, max_hits := 8) -> int:
	var hits := 0
	var middle := from.lerp(to, 0.5)
	var reach := from.distance_to(to) * 0.5 + radius
	var candidates := p.world.zombies_near(middle, reach, 28)
	if max_hits == 1:
		candidates.sort_custom(func(a: Zombie, b: Zombie) -> bool:
			return a.centre().distance_squared_to(from) < b.centre().distance_squared_to(from))
	for z: Zombie in candidates:
		var close := Geometry3D.get_closest_point_to_segment(z.centre(), from, to)
		if z != skip and z.centre().distance_to(close) <= radius and p.world.has_line_of_sight(from, z.centre()):
			strike(p, z, damage, from, 4.0)
			hits += 1
			if hits >= max_hits:
				return hits
	var held := p.world.begin_act(p)
	for rival: Target in p.world.rivals_near(middle, reach):
		var centre := rival.global_position + Vector3.UP
		if centre.distance_to(Geometry3D.get_closest_point_to_segment(centre, from, to)) <= radius and p.world.has_line_of_sight(from, centre):
			p.world.hit_rival(rival, damage * p.damage_multiplier() * 0.65, from)
			hits += 1
			if hits >= max_hits:
				break
	p.world.end_act(held)
	return hits

## Whoever is nearest to `from`; and with nobody in reach, where the player looks (or off the wall, given its `out`).
## World.aim_point says INF then, and what was sent there was lost: no number is left of a turn of INF (LL-158).
static func _aimed(p: Player, from: Vector3, reach: float, out := Vector3.ZERO) -> Vector3:
	var at := p.world.aim_point(from, reach)
	if at != Vector3.INF:
		return at
	var way := -p.camera.global_basis.z
	if out != Vector3.ZERO:
		return from + (way.bounce(out.normalized()) if way.dot(out) < 0.0 else way) * reach * 0.75
	var eye := p.eye_position()
	var hit := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + way * reach, 1 | Terrain.LAYER))
	var to: Vector3 = eye + way * reach if hit.is_empty() else hit["position"]
	return Vector3(to.x, p.world.ground_at(to), to.z)


static func point(p: Player, key: String) -> Vector3:
	return p.capstone.get(key, p.global_position)

static func number(p: Player, key: String) -> float:
	return float(p.capstone.get(key, 0.0))

static func buff(p: Player, stat: String, value: float, seconds: float, here := false) -> void:
	p._act({"do": "buff", "key": "capstone_" + stat, "stat": stat, "val": value, "secs": seconds, "here": here}, {})

static func face(p: Player, at: Vector3) -> void:
	var dir := at - p.global_position
	if Vector2(dir.x, dir.z).length_squared() > 0.01:
		p.yaw = atan2(-dir.x, -dir.z)
		p.rotation.y = p.yaw

static func forward(p: Player) -> Vector3:
	return -p.global_basis.z

static func hop(p: Player, at: Vector3) -> void:
	p._leap_from = p.global_position
	p._leap_to = at
	p._leap_t = 0.0
	p.velocity = Vector3.ZERO
	p._mist_trail = 0.0

static func owned_allies(p: Player, kind: String) -> Array[Ally]:
	return p.world.allies.filter(func(a: Ally) -> bool:
		return is_instance_valid(a) and not a.dead and a.master == p and a.remote_owner == 0 and a.kind == kind)

const EXTRA_ARTS := {
	"duelist": {"name": "Challenge", "cd": 12.0, "icon": "spec_duelist", "finale_action": true},
	"shadow": {"name": "Vault", "cd": 0.0, "icon": "spec_shadow", "finale_action": true},
	"trapper": {"name": "Spring Trap", "cd": 0.0, "icon": "spec_trapper", "finale_action": true},
	"mechanic": {"name": "Throw Wheel", "cd": 12.0, "icon": "spec_mechanic", "finale_action": true},
	"necromancer": {"name": "Bone Armour", "cd": 12.0, "icon": "spec_necromancer", "finale_action": true},
	"elementalist": {"name": "Load Element", "cd": 0.0, "icon": "spec_elementalist", "finale_action": true},
	"pestilence": {"name": "Trigger Poison", "cd": 5.0, "icon": "spec_pestilence", "finale_action": true},
	"rat_king": {"name": "Fetch", "cd": 8.0, "icon": "spec_rat_king", "finale_action": true},
}

static func added_art(p: Player) -> Dictionary:
	return EXTRA_ARTS.get(p.spec_id, {}) if learned(p) else {}


static func on_extra_button(p: Player) -> bool:
	return learned(p) and EXTRA_ARTS.has(p.spec_id) and p.active_art_item() != ""


static func _uses_path(p: Player) -> bool:
	return p.spec_id in ["thief", "highwayman"] or on_extra_button(p)


static func _cooldown_left(p: Player, path: bool) -> float:
	return p.path_art_cd_left if path else p.art_cd_left


static func _start_cooldown(p: Player, path: bool) -> void:
	var duration := float(EXTRA_ARTS[p.spec_id]["cd"])
	if path:
		p.path_art_cd_left = duration
	else:
		p.art_cd_left = duration


## Who the Shadow vaults over, and where that comes down: INF when there is no room.
static func _vault_over(p: Player) -> Vector3:
	var z := target(p, "vault")
	return z.global_position if z else point(p, "vault_at")


static func vault_landing(p: Player) -> Vector3:
	var at := p.global_position
	var victim := _vault_over(p)
	var dir := (victim - at).slide(Vector3.UP).normalized()
	var landing := p.leap_landing(at, dir, minf(6.5, at.distance_to(victim) + 2.0))
	return landing if dir.dot(landing - victim) > 0.35 else Vector3.INF


## Where the Tidewarden's trident is planted, or INF with no room ahead.
static func plant_landing(p: Player) -> Vector3:
	var landing := p.leap_landing(p.global_position, forward(p), 2.0)
	return landing if p.global_position.distance_to(landing) >= 1.2 else Vector3.INF


## AbilityGate has already said yes to the button; what lasts only a moment is looked at again here.
static func press(p: Player, path := false) -> bool:
	if not learned(p) or p.ride_behind != 0 or path != _uses_path(p):
		return false
	var left := _cooldown_left(p, path)
	var at := p.global_position
	var muzzle := at + Vector3.UP
	var aim := -p.camera.global_basis.z
	var z: Zombie
	match p.spec_id:
		"guardian":
			if armed(p, "dome") and p.dome_left > 0.0:
				p.capstone.erase("dome")
				p.dome_left = 0.0
				line_hit(p, muzzle, muzzle + aim * 5.0, 1.65, tune(p, "bash") + number(p, "caught"))
				CapstoneLook.emit(p, "shield", muzzle, muzzle + aim * 4.0)
				return true
		"leaper", "bo_master":
			if armed(p, "bounce") and p._leap_t < 0.0:
				p.capstone.erase("bounce")
				p.capstone["bounces"] = int(number(p, "bounces")) + 1
				CapstoneLook.emit(p, "spring", at, at + Vector3.UP * 2.5)
				if p.spec_id == "bo_master":
					p._pole_vault()
				else:
					p._start_leap()
				return true
		"rift":
			if armed(p, "return") and p._leap_t < 0.0 and p._rift_targets.is_empty():
				p.capstone.erase("return")
				_retrace(p)
				return true
		"spirit_walker":
			if p.spirit_left > 0.0 and not p.capstone.has("body_moved"):
				var bodies := owned_allies(p, "body")
				if not bodies.is_empty() and p.world.grid.is_free(p.world.grid.to_cell(at)):
					p.capstone["body_moved"] = true
					var from := p._spirit_home
					p._spirit_home = Vector3(at.x, p.world.ground_at(at), at.z)
					bodies[0].global_position = p._spirit_home
					CapstoneLook.emit(p, "tether", from + Vector3.UP, at + Vector3.UP)
				return true
		"void_walker":
			if p.void_left > 0.0 and not p.capstone.get("void_extended", false):
				p.capstone["void_extended"] = true
				p.void_left += tune(p, "extra")
				p.invis_left = maxf(p.invis_left, p.void_left)
				CapstoneLook.emit(p, "fold", muzzle, muzzle + Vector3.UP)
				return true
		"adorer_pelagros":
			if armed(p, "platter"):
				serve(p)
				return true
		"adorer_venadora":
			if armed(p, "turned_hunt"):
				turn_hunt(p)
				return true
		"trapper":
			if p._leap_t < 0.0 and p.world.spring_own_trap(p):
				p._start_leap(8.5)
				CapstoneLook.emit(p, "spring", at, at + Vector3.UP * 2.5)
			return true
		"duelist":
			if left <= 0.0:
				z = enemy(p, 8.0, 0.4)
				if z:
					mark(p, "challenge", z)
					window(p, "challenge_time", tune(p, "challenge"))
					p.flurry_left = maxf(p.flurry_left, p.FLURRY_TIME)
					_start_cooldown(p, path)
					CapstoneLook.emit(p, "challenge", muzzle, z.centre())
				return true
		"shadow":
			if armed(p, "vault_time") and p._leap_t < 0.0:
				var landing := vault_landing(p)
				if landing != Vector3.INF:
					hop(p, landing)
					p.capstone["vault_face"] = _vault_over(p)
					p.capstone.erase("vault_time")
					window(p, "vault_cd", tune(p, "cooldown"))
					CapstoneLook.emit(p, "cut", muzzle, landing + Vector3.UP)
			return true
		"necromancer":
			if armed(p, "bone") or left <= 0.0:
				if armed(p, "bone"):
					restore_bones(p)
					return true
				var skeletons := owned_allies(p, "skeleton")
				if skeletons.size() >= int(tune(p, "minimum")):
					p.capstone["skeletons"] = skeletons.size()
					p.capstone["bone_hp"] = tune(p, "per_skeleton") * skeletons.size()
					window(p, "bone", tune(p, "duration"))
					_start_cooldown(p, path)
					for ally: Ally in skeletons:
						p.world.remove_ally(ally)
					CapstoneLook.emit(p, "bones", at + Vector3.DOWN * 0.3, muzzle)
				return true
		"elementalist":
			if left <= 0.0:
				p.capstone["element"] = (int(number(p, "element")) + 1) % 3
				p.capstone["charged"] = true
				CapstoneLook.emit(p, ["fire", "frost", "lightning"][int(number(p, "element"))], muzzle, muzzle + aim * 1.6)
				p.say("Loaded: " + ["Fire", "Frost", "Storm"][int(number(p, "element"))])
				return true
		"summoner":
			if p.capstone.has("possession"):
				end_possession(p)
				return true
			if armed(p, "possession_ready"):
				var revenants := owned_allies(p, "revenant")
				if not revenants.is_empty():
					p.capstone.erase("possession_ready")
					p.capstone["body_at"] = at
					p.capstone["possession"] = revenants[0]
					window(p, "possess_time", tune(p, "duration"))
					var was := p.world.begin_act(p)
					p.world.spawn_ally("body", at, tune(p, "duration") + 0.5)
					p.world.end_act(was)
					revenants[0].set_physics_process(false)
					p.global_position = revenants[0].global_position
					CapstoneLook.emit(p, "tether", muzzle, p.global_position + Vector3.UP)
				return true
		"mechanic":
			if left <= 0.0:
				_start_cooldown(p, path)
				CapstoneFlight.launch(p, "wheel", muzzle - Vector3.UP * 0.6, muzzle + forward(p) * 11.0 - Vector3.UP * 0.6, 1.5)
			return true
		"apothecary":
			if int(number(p, "bottles")) > 0:
				z = enemy(p, 3.5, 0.3)
				if z:
					p.capstone["bottles"] = 0
					strike(p, z, tune(p, "damage"), muzzle)
					CapstoneLook.emit(p, "glass", muzzle, z.centre())
					return true
		"pestilence":
			if left <= 0.0:
				z = enemy(p, 14.0, 0.8)
				if z and z.poison_left > 0.0:
					_start_cooldown(p, path)
					var dose := z.poison_left * z._poison_dps
					z.poison_left = 0.0
					strike(p, z, dose, muzzle)
					CapstoneLook.emit(p, "glass", z.centre(), z.centre() + Vector3.UP * 1.1)
				return true
		"rat_king":
			if left <= 0.0:
				_fetch(p, path)
				return true
		"warlock":
			if armed(p, "command"):
				z = enemy(p, 15.0, 0.78)
				if z and p.hp > 1.0:
					p.capstone.erase("command")
					var debt := minf(tune(p, "debt"), p.hp - 1.0)
					p.hp -= debt
					CapstoneFlight.launch(p, "debt", z.centre() + Vector3.UP * 8.0, z.centre(), 0.5, debt)
				return true
		"gunner":
			if armed(p, "ranging"):
				p.capstone.erase("ranging")
				Net.adjust_command_field(p.world, _aimed(p, muzzle, 52.0))
				return true
		"vanguard":
			if armed(p, "shield_line"):
				p.capstone.erase("shield_line")
				var men := owned_allies(p, "infantry")
				for soldier: Ally in men:
					soldier.formation_left = 0.0
					var start := soldier.global_position + Vector3.UP * 0.85
					line_hit(p, start, start + forward(p) * 8.0, 1.15, 50.0)
					soldier.global_position = p.leap_landing(soldier.global_position, forward(p), 6.0)
					CapstoneLook.emit(p, "lance", start, soldier.global_position + Vector3.UP)
				return true
		"thief":
			if armed(p, "stolen"):
				p.capstone.erase("stolen")
				var move: String = p.capstone.get("stolen_move", "claw")
				var to := muzzle + aim * (11.0 if move == "bolt" else 4.5)
				if move == "bomb":
					p.world.spawn_thrown(p._throw_start(), p._throw_velocity(15.0), Color("e58b39"),
						func(landing: Vector3) -> void: _stolen_bomb(p, landing), false, 1.5)
				else:
					line_hit(p, muzzle, to, 0.7 if move == "bolt" else 1.2, 55.0)
					CapstoneLook.emit(p, "lance" if move == "bolt" else "cut", muzzle, to)
				return true
		"highwayman":
			if armed(p, "knife"):
				p.capstone.erase("knife")
				var start := point(p, "pin")
				var to := _aimed(p, start, 16.0, p.capstone.get("pin_out", Vector3.ZERO))
				for i in 3:
					var end := start + (to - start).rotated(Vector3.UP, (i - 1) * 0.22)
					line_hit(p, start, end, 0.7, 42.0)
					CapstoneLook.emit(p, "cut", start, end)
				return true
		"pathfinder":
			if armed(p, "recall") and p._leap_t < 0.0:
				var to := point(p, "camp")
				if p.world.grid.is_free(p.world.grid.to_cell(to)):
					p.capstone.erase("recall")
					p.global_position = to + Vector3.UP * 0.08
					p.velocity = Vector3.ZERO
					p.guard_left = maxf(p.guard_left, 0.6)
					CapstoneLook.emit(p, "fold", at, to)
				return true
		"tidewarden":
			if armed(p, "plant_ready") and p.weapon_id() == "trident":
				var landing := plant_landing(p)
				if landing == Vector3.INF:
					return true
				p.capstone.erase("plant_ready")
				p.capstone["planted"] = landing
				p.capstone["left_trident"] = true
				CapstoneFlight.launch(p, "trident", point(p, "planted"), point(p, "planted") + Vector3.UP * 1.6, 3600.0)
				return true
		"stormcaller":
			if armed(p, "rod"):
				p.capstone.erase("rod")
				var start := point(p, "spear")
				line_hit(p, start, muzzle, 1.45, tune(p, "return_damage"))
				CapstoneLook.emit(p, "lightning", start, muzzle)
				return true
		"deepcaller":
			if p.capstone.has("riding_serpent"):
				dismount_serpent(p)
				return true
			var serpent := TidecallerKit.serpent_of(p)
			if serpent and not armed(p, "serpent_cd") and serpent.global_position.distance_to(at) <= 5.0:
				p.capstone["riding_serpent"] = serpent
				window(p, "ride", tune(p, "ride"))
				window(p, "serpent_cd", 12.0)
				serpent.set_physics_process(false)
				CapstoneLook.emit(p, "surf", at, serpent.global_position)
				return true
	return false

static func cast(p: Player, art: String, from: Vector3) -> void:
	if not learned(p):
		return
	match p.spec_id:
		"guardian":
			if art == "guardian":
				p.capstone["caught"] = 0.0
				window(p, "dome", tune(p, "window"))
		"leaper", "bo_master":
			if art == p.spec_id:
				p.capstone["bounces"] = 0
		"rift":
			if art == "rift":
				p.capstone["route"] = PackedVector3Array([from])
		"summoner":
			if art == "summoner":
				window(p, "possession_ready", 8.0)
		"spirit_walker":
			if art == "spirit_walker":
				p.capstone.erase("body_moved")
		"apothecary":
			if art == "apothecary":
				p.capstone["bottles"] = 1
				p.capstone["refill"] = true
		"warlock":
			if art == "command":
				window(p, "command", CommanderKit.STORM_TIME)
		"vanguard":
			if art == "command":
				var men := owned_allies(p, "infantry")
				window(p, "shield_line", tune(p, "window"))
				for i in men.size():
					var at := p.global_position + forward(p) * 2.6 + p.global_basis.x * (i * 2.0 - men.size() + 1.0)
					at.y = p.world.ground_at(at)
					if p.world.grid.is_free(p.world.grid.to_cell(at)):
						men[i].global_position = at + Vector3.UP * 0.04
					men[i].formation_left = tune(p, "window")
					men[i].guarded = maxf(men[i].guarded, 5.0)
					CapstoneLook.emit(p, "shield", at, at + forward(p) * 2.0)
		"mercenary":
			if art == "bandit_path":
				var z := enemy(p, 14.0, 0.2)
				if z:
					mark(p, "contract", z)
					window(p, "contract_time", tune(p, "window"))
					CapstoneLook.emit(p, "challenge", p.eye_position(), z.centre())
		"highwayman":
			if art == "bandit_path":
				var ray := PhysicsRayQueryParameters3D.create(p.eye_position(), p.eye_position() - p.camera.global_basis.z * 16.0, 1 | Terrain.LAYER)
				var surface := p.get_world_3d().direct_space_state.intersect_ray(ray)
				if not surface.is_empty():
					p.capstone["pin"] = Vector3(surface.position) + Vector3(surface.normal) * 0.14
					p.capstone["pin_out"] = surface.normal
					window(p, "knife", tune(p, "window"))
					CapstoneFlight.launch(p, "pin", point(p, "pin"), point(p, "pin"), 5.0)
		"adorer":
			if art == "ascendant":
				p.capstone["extra_changed"] = 0.0

static func catch_hit(p: Player, damage: float, from: Vector3, attacker: Zombie, raw: float) -> float:
	if not learned(p):
		return damage
	match p.spec_id:
		"guardian":
			if armed(p, "dome") and p.dome_left > 0.0:
				var caught := minf(damage, tune(p, "absorb") - number(p, "caught"))
				p.capstone["caught"] = number(p, "caught") + caught
				if caught > 0.0 and not armed(p, "shield_fx"):
					window(p, "shield_fx", 0.18)
					CapstoneLook.emit(p, "shield", p.eye_position(), p.eye_position() + forward(p) * 1.6)
				return damage - caught
		"berserker":
			if p.hp - damage < p.max_hp() * tune(p, "frenzy"):
				p.capstone["rage_health"] = minf(tune(p, "reserve"), number(p, "rage_health") + minf(damage, p.hp) * 0.5)
		"necromancer":
			if armed(p, "bone"):
				var absorbed := minf(damage, number(p, "bone_hp"))
				p.capstone["bone_hp"] = number(p, "bone_hp") - absorbed
				if absorbed > 0.0 and not armed(p, "bone_fx"):
					window(p, "bone_fx", 0.22)
					CapstoneLook.emit(p, "bones", p.global_position, p.eye_position())
				return damage - absorbed
		"iron_mountain":
			if p.stone_skin > 0.0 and Vector2(p.velocity.x, p.velocity.z).length() < 0.5:
				p.capstone["kinetic"] = minf(tune(p, "force"), number(p, "kinetic") + raw * p.stone_skin)
		"mirror_step":
			if attacker:
				mark(p, "mirror_attacker", attacker)
		"tidewarden":
			if p.capstone.get("left_trident", false) and forward(p).dot((from - p.global_position).normalized()) > 0.35:
				TidecallerKit.lend_shell(p, tune(p, "shell_per_hit"), 5.0)
		"godslayer":
			var approach := (from - p.global_position).slide(Vector3.UP).normalized()
			if attacker and (attacker.is_boss() or attacker.is_miniboss()) and p.velocity.y > 0.5 and p.velocity.slide(Vector3.UP).dot(approach) > 0.5:
				mark(p, "execution", attacker)
				window(p, "execute_time", tune(p, "window"))
				CapstoneLook.emit(p, "challenge", p.eye_position(), attacker.centre())
				return 0.0
	return damage

static func lethal(p: Player) -> bool:
	if not owns(p, "paladin") or not p.is_riding() or p.capstone.get("rescue_used", false):
		return false
	p.capstone["rescue_used"] = true
	p.hp = minf(tune(p, "rescue_hp"), p.max_hp())
	p.guard_left = maxf(p.guard_left, 1.5)
	p.velocity += forward(p) * 7.0 + Vector3.UP * 2.0
	CapstoneLook.emit(p, "lance", p.eye_position(), p.eye_position() + forward(p) * 4.0)
	return true

static func event(p: Player, action: String, ctx: Dictionary) -> void:
	if not learned(p):
		return
	var z: Zombie = ctx.get("z")
	var at := p.global_position
	match action:
		"riposte":
			if p.spec_id == "duelist" and armed(p, "challenge_time") and z and target(p, "challenge") == z:
				p.capstone.erase("challenge_time")
				strike(p, z, tune(p, "riposte"), p.eye_position())
				if z.is_alive() and not z.control_immune():
					z.disarm()
					z.stun(tune(p, "disarm"))
				CapstoneLook.emit(p, "cut", p.eye_position(), z.centre())
		"backstab":
			if p.spec_id == "shadow" and z and not armed(p, "vault_cd"):
				mark(p, "vault", z)
				p.capstone["vault_at"] = z.global_position
				window(p, "vault_time", tune(p, "window"))
		"melee_swing":
			if p.spec_id == "warlord":
				var swings := int(number(p, "swings")) + 1
				p.capstone["swings"] = swings
				if swings % int(tune(p, "swings")) == 0:
					p.capstone["standard_at"] = at
					window(p, "standard", 9.0)
					CapstoneFlight.launch(p, "standard", at, at, 9.0)
		"kill":
			if z:
				on_kill(p, z)
		"mount":
			if p.spec_id == "paladin":
				p.capstone.erase("rescue_used")
		"vault_land", "mist_land":
			if p.spec_id in ["bo_master", "leaper"]:
				var hits := int(ctx.get("hits", 0))
				var bounces := int(number(p, "bounces"))
				if bounces > 0 and p.spec_id == "leaper":
					for foe: Zombie in p.world.zombies_near(at, 3.5, 12):
						strike(p, foe, bounces * tune(p, "damage"), at + Vector3.UP, 2.0)
				if hits > 0 and bounces < (1 if p.spec_id == "bo_master" else int(tune(p, "extra"))):
					window(p, "bounce", tune(p, "window") if p.spec_id == "leaper" else 1.2)
					p.velocity.y = maxf(p.velocity.y, 3.8)
					p.say("Tap art to bounce")
		"rift_exit":
			if p.spec_id == "rift":
				window(p, "return", tune(p, "window"))
		"undo_hit":
			if p.spec_id == "mirror_step":
				window(p, "mirror_counter", tune(p, "window"))
		"chart_find":
			if p.spec_id == "pathfinder":
				p.capstone["camp"] = ctx["at"]
				window(p, "recall", tune(p, "window"))
				CapstoneFlight.launch(p, "standard", ctx["at"], ctx["at"], tune(p, "window"))
		"bombardment":
			if p.spec_id == "gunner":
				window(p, "ranging", tune(p, "window"))
				var to: Vector3 = ctx["at"]
				CapstoneFlight.launch(p, "ranging", to + Vector3.UP * 10.0, to, 0.65)
		"storm_impact":
			if p.spec_id == "stormcaller":
				window(p, "rod", tune(p, "window"))
				p.capstone["spear"] = ctx["at"]
				CapstoneFlight.launch(p, "trident", ctx["at"], ctx["at"] + Vector3.UP * 1.1, tune(p, "window"))

static func on_kill(p: Player, z: Zombie) -> void:
	match p.spec_id:
		"warpriest":
			if z.death_flags & Zombie.DEATH_BURN and not armed(p, "rhythm"):
				window(p, "rhythm", tune(p, "window"))
				p.capstone["bell_start"] = p.world.now
				p.capstone["bell_beat"] = -1
				p.capstone["bell_hits"] = 0
				p.capstone["hit_beat"] = -1
		"mercenary":
			# The kill signal arrives after the target is dead.
			if armed(p, "contract_time") and p.capstone.get("contract") == z and z.spawn_generation == p.capstone.get("contract_generation"):
				p.capstone.erase("contract_time")
				p.heal(tune(p, "heal"))
				p.add_arrows(int(tune(p, "ammo")))
				CapstoneLook.emit(p, "coins", z.centre(), p.eye_position())
		"adorer":
			if p.changed_left > 0.0 and z.death_flags & Zombie.DEATH_POISON and number(p, "extra_changed") < tune(p, "maximum"):
				p.capstone["extra_changed"] = number(p, "extra_changed") + tune(p, "extra")
				p.changed_left += tune(p, "extra")
				CapstoneLook.emit(p, "glass", z.centre(), p.eye_position())

static func melee(p: Player, z: Zombie, was_alive: bool) -> void:
	if not learned(p):
		return
	var at := p.eye_position()
	match p.spec_id:
		"berserker":
			var recovered := minf(tune(p, "heal"), number(p, "rage_health"))
			if recovered > 0.0:
				p.capstone["rage_health"] = number(p, "rage_health") - recovered
				p.heal(recovered)
				CapstoneLook.emit(p, "cut", z.centre(), at)
		"beastmaster":
			if z == target(p, "pack") and armed(p, "pincer"):
				var to := (p.global_position - z.global_position).normalized()
				for ally: Ally in owned_allies(p, p.pet_kind()):
					if ally.global_position.distance_to(z.global_position) > 5.5 or to.dot((ally.global_position - z.global_position).normalized()) >= -0.3:
						continue
					p.capstone.erase("pincer")
					strike(p, z, tune(p, "damage"), at)
					p.heal(tune(p, "heal"))
					CapstoneLook.emit(p, "pincer", ally.global_position + Vector3.UP * 0.55, z.centre())
					break
		"warpriest":
			if armed(p, "rhythm"):
				var beat := (p.world.now - number(p, "bell_start")) / 0.8
				var pulse := roundi(beat)
				if absf(beat - pulse) <= 0.28 and pulse != int(number(p, "hit_beat")):
					p.capstone["hit_beat"] = pulse
					p.capstone["bell_hits"] = int(number(p, "bell_hits")) + 1
					if number(p, "bell_hits") == tune(p, "beats"):
						p.capstone.erase("rhythm")
						HeavyArts.heal_party(p, p.global_position, 7.0, tune(p, "heal"))
						CapstoneLook.emit(p, "bell", p.global_position, at)
		"lancer":
			if p.is_riding() and p.weapon_id() == "lance" and number(p, "brace") >= tune(p, "brace"):
				p.capstone["brace"] = 0.0
				strike(p, z, tune(p, "damage"), at)
				CapstoneLook.emit(p, "lance", at, z.centre())
		"blade_dancer":
			if int(number(p, "dance_swing")) == p.attack_count:
				return
			p.capstone["dance_swing"] = p.attack_count
			var steps := mini(int(tune(p, "limit")), int(number(p, "dance_steps")) + 1) if armed(p, "dance") and p.capstone.get("dance_target") != z else 1
			p.capstone["dance_steps"] = steps
			mark(p, "dance_target", z)
			window(p, "dance", tune(p, "window"))
			buff(p, "melee_rate", steps * tune(p, "speed"), tune(p, "window"))
			strike(p, z, steps * tune(p, "damage"), at)
			CapstoneLook.emit(p, "cut", at + p.global_basis.x * (-1.0 if steps % 2 == 0 else 1.0), z.centre())
		"mirror_step":
			if armed(p, "mirror_counter") and z == target(p, "mirror_attacker"):
				p.capstone.erase("mirror_counter")
				strike(p, z, tune(p, "damage"), at)
				CapstoneLook.emit(p, "fold", at, z.centre())
		"apothecary":
			if was_alive and not z.is_alive() and p.capstone.get("refill", false) and number(p, "bottles") == 0.0:
				p.capstone["refill"] = false
				p.capstone["bottles"] = 1
		"godslayer":
			if armed(p, "execute_time") and z == target(p, "execution"):
				p.capstone.erase("execute_time")
				strike(p, z, tune(p, "damage"), at)
				CapstoneLook.emit(p, "lance", at, z.centre())

static func shot(p: Player, z: Zombie, head: bool, damage: float, at: Vector3, dir: Vector3, loaded: int) -> void:
	if not learned(p):
		return
	match p.spec_id:
		"sharpshooter":
			if head and not armed(p, "pierce"):
				window(p, "pierce", tune(p, "cooldown"))
				var start := at + dir * 0.2
				line_hit(p, start, start + dir * tune(p, "distance"), 0.85, damage * tune(p, "pierce") / maxf(0.01, p.damage_multiplier()), z, 1)
				CapstoneLook.emit(p, "lance", start, start + dir * tune(p, "distance"))
		"beastmaster":
			if z.is_alive() and not armed(p, "pincer"):
				for ally: Ally in owned_allies(p, p.pet_kind()):
					if ally.global_position.distance_to(z.global_position) <= 5.0:
						mark(p, "pack", z)
						window(p, "pincer", tune(p, "window"))
						CapstoneLook.emit(p, "pincer", ally.global_position + Vector3.UP * 0.6, z.centre())
						break
		"elementalist":
			if loaded >= 0:
				match loaded:
					0: z.ignite(4.0)
					1: z.slow(2.5)
					2: strike(p, z, 35.0, at)
				CapstoneLook.emit(p, ["fire", "frost", "lightning"][loaded], at + Vector3.UP * 2.0, at)

static func tick(p: Player, delta: float) -> void:
	if not learned(p):
		return
	var at := p.global_position
	match p.spec_id:
		"warpriest":
			if armed(p, "rhythm"):
				var beat := floori((p.world.now - number(p, "bell_start")) / 0.8)
				if beat != int(number(p, "bell_beat")):
					p.capstone["bell_beat"] = beat
					p.sfx("capstone_bell", -5.0)
		"warlord":
			if armed(p, "standard"):
				if at.distance_to(point(p, "standard_at")) <= tune(p, "radius"):
					buff(p, "damage_taken", -tune(p, "ward"), 0.15, true)
				else:
					p.capstone.erase("standard")
					buff(p, "melee_damage", tune(p, "charge_damage"), tune(p, "charge_time"))
					buff(p, "speed", 0.16, 3.0)
					CapstoneFlight.launch(p, "carry_standard", at, at, 3.0)
					CapstoneLook.emit(p, "lance", at + Vector3.UP, at + forward(p) * 3.0 + Vector3.UP)
		"lancer":
			var heading := forward(p)
			var steady := p.is_riding() and Vector2(p.velocity.x, p.velocity.z).length() > p.WALK_SPEED * 0.75
			var start: Vector3 = p.capstone.get("brace_heading", heading)
			if not steady or start.dot(heading) < 0.95:
				p.capstone["brace"] = 0.0
				p.capstone["brace_heading"] = heading
			elif number(p, "brace") < tune(p, "brace"):
				p.capstone["brace"] = number(p, "brace") + delta
				if number(p, "brace") >= tune(p, "brace"):
					p.sfx("capstone_lance", -6.0)
		"paladin":
			if p.is_riding() and not p.capstone.get("rescue_used", false) and Net.active() and not Net.pvp() and not armed(p, "ambulance"):
				window(p, "ambulance", 0.35)
				for friend: Target in p.world.players:
					if friend != p and friend.dead and p.world.peer_of(friend) != 0 and friend.global_position.distance_to(at) <= 3.0:
						p.capstone["rescue_used"] = true
						Net.paladin_rescue(p.world.peer_of(friend))
						CapstoneLook.emit(p, "lance", friend.global_position, p.eye_position())
						break
		"horse_archer":
			if p.is_riding() and not armed(p, "past_scan"):
				window(p, "past_scan", 0.16)
				for z: Zombie in p.world.zombies_near(at, tune(p, "reach"), 6):
					if forward(p).dot((z.global_position - at).normalized()) < -0.15 and z != target(p, "passed"):
						mark(p, "passed", z)
						window(p, "backshot", tune(p, "window"))
						p.sfx("capstone_lance", -10.0, 1.4)
						break
		"necromancer":
			if p.capstone.has("skeletons") and not armed(p, "bone"):
				restore_bones(p)
		"illusionist":
			if not armed(p, "record"):
				window(p, "record", 0.1)
				var history: Array = p.capstone.get("history", [])
				history.append([at, p.yaw, p.attack_count, p.camera.global_basis.z])
				if history.size() > int(tune(p, "history") * 10.0):
					history.pop_front()
				p.capstone["history"] = history
		"summoner":
			if p.capstone.has("possession"):
				var controlled: Variant = p.capstone["possession"]
				if not is_instance_valid(controlled) or controlled.dead or not armed(p, "possess_time"):
					end_possession(p)
				else:
					controlled.global_position = at
					controlled.rotation.y = p.yaw + PI
		"tidewarden":
			if p.capstone.get("left_trident", false) and at.distance_to(point(p, "planted")) < 0.9:
				p.capstone.erase("left_trident")
				p.sfx("capstone_lance", -6.0)
		"deepcaller":
			if p.capstone.has("riding_serpent"):
				var serpent: Variant = p.capstone["riding_serpent"]
				if not armed(p, "ride") or not is_instance_valid(serpent) or serpent.dead:
					dismount_serpent(p)
				else:
					var f := steer_serpent(p)
					var to := p.leap_landing(serpent.global_position, f, 1.0)
					serpent.global_position = serpent.global_position.lerp(to, minf(1.0, delta * 9.0))
					serpent.rotation.y = p.yaw + PI
					p.global_position = serpent.global_position + Vector3.UP * 1.2
					p.velocity = Vector3.ZERO
					if not armed(p, "surf_tick"):
						window(p, "surf_tick", 0.4)
						line_hit(p, p.global_position, p.global_position + f * 3.0, 1.5, 24.0)
						CapstoneLook.emit(p, "surf", p.global_position, p.global_position + f * 3.0)
		"adorer_pelagros":
			if p.capstone.has("platter") and not armed(p, "platter"):
				serve(p)

static func restore_bones(p: Player) -> void:
	var count := int(number(p, "skeletons"))
	p.capstone.erase("skeletons")
	p.capstone.erase("bone")
	var was := p.world.begin_act(p)
	for i in count:
		var at := p.global_position + (Vector3.FORWARD * 1.8).rotated(Vector3.UP, TAU * i / count)
		p.world.spawn_ally("skeleton", at, 25.0)
	p.world.end_act(was)
	CapstoneLook.emit(p, "bones", p.eye_position(), p.global_position)

static func _retrace(p: Player) -> void:
	var route: PackedVector3Array = p.capstone.get("route", PackedVector3Array())
	route.reverse()
	if route.size() > 1:
		CapstoneFlight.launch(p, "rift", p.global_position, route[-1], 0.18 * route.size(), 0.0, route)

static func end_possession(p: Player) -> void:
	var old: Variant = p.capstone.get("possession")
	if is_instance_valid(old) and not old.dead:
		old.set_physics_process(true)
	p.capstone.erase("possession")
	var doors := owned_allies(p, "body")
	var from := p.global_position
	p.global_position = point(p, "body_at") + Vector3.UP * 0.04
	p.velocity = Vector3.ZERO
	for body: Ally in doors:
		p.world.remove_ally(body)
	CapstoneLook.emit(p, "tether", from + Vector3.UP, p.eye_position())

static func dismount_serpent(p: Player) -> void:
	var z: Variant = p.capstone.get("riding_serpent")
	if is_instance_valid(z) and not z.dead:
		z.set_physics_process(true)
	p.capstone.erase("riding_serpent")
	p.velocity = Vector3.UP * 3.0

## The nearest food or arrows in sight that the Rat King has a use for.
static func fetchable(p: Player) -> Pickup:
	var item: Pickup
	var at := p.global_position
	for q: Pickup in p.world.pickups:
		if not is_instance_valid(q) or q.is_queued_for_deletion() or q.in_delivery() or not p.world.wants_supply(p, q):
			continue
		var distance := at.distance_squared_to(q.global_position)
		if distance <= 225.0 and (item == null or distance < at.distance_squared_to(item.global_position)):
			if p.world.has_line_of_sight(at + Vector3.UP, q.global_position + Vector3.UP):
				item = q
	return item


static func _fetch(p: Player, path: bool) -> void:
	var rats := owned_allies(p, "rat")
	var item := fetchable(p)
	if rats.is_empty() or item == null:
		return
	_start_cooldown(p, path)
	var rat := rats[0]
	rat.fetch_item = item
	rat.fetch_origin = item.global_position
	rat.fetch_left = 7.0
	item.set_meta("rat_fetch", true)

static func _stolen_bomb(p: Player, at: Vector3) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	for z: Zombie in p.world.zombies_near(at, 4.0, 16):
		strike(p, z, 64.0, at + Vector3.UP)
	CapstoneLook.emit(p, "fire", at, at + Vector3.UP * 3.0)

static func steal(p: Player, z: Node3D) -> void:
	if not owns(p, "thief"):
		return
	var move := "claw"
	if z is Zombie:
		var id: String = z.type_id
		if id.contains("bomb") or id.contains("artificer") or id.contains("pitch") or id == "pipburst":
			move = "bomb"
		elif z._attack_style() == "ranged" or z.flies or id.contains("mage") or id.contains("archer"):
			move = "bolt"
	p.capstone["stolen_move"] = move
	window(p, "stolen", tune(p, "window"))
	p.say("Stole " + move)
	CapstoneLook.emit(p, "coins", z.global_position + Vector3.UP, p.eye_position())

static func platter(p: Player) -> void:
	window(p, "platter", tune(p, "window"))
	p.capstone["courses"] = 0
	var prop := CapstoneLook.model("platter")
	p.camera.add_child(prop)
	prop.position = Vector3(0.42, -0.45, -1.05)
	prop.rotation_degrees = Vector3(18, -15, 8)
	p.capstone["platter_mesh"] = prop
	CapstoneLook.emit(p, "platter", p.global_position, p.eye_position())

static func swing_platter(p: Player) -> void:
	p._cooldown = 0.66
	p._cast_anim("1H_Melee_Attack_Chop")
	var prop: MeshInstance3D = p.capstone.get("platter_mesh")
	if is_instance_valid(prop):
		var swing := p.create_tween()
		swing.tween_property(prop, "rotation_degrees", Vector3(-24, -45, -26), 0.13)
		swing.tween_property(prop, "rotation_degrees", Vector3(18, -15, 8), 0.32)
	var from := p.eye_position() - Vector3.UP * 0.4
	var to := from + forward(p) * 3.4
	var hits := line_hit(p, from, to, 1.4, 36.0, null, 3)
	p.capstone["courses"] = minf(tune(p, "courses"), number(p, "courses") + hits)
	CapstoneLook.emit(p, "platter", from, to)
	p.say("Feast: %d / 3" % p.capstone["courses"])

static func serve(p: Player) -> void:
	var courses := number(p, "courses")
	p.capstone.erase("platter")
	var prop: Variant = p.capstone.get("platter_mesh")
	if is_instance_valid(prop):
		prop.queue_free()
	p.capstone.erase("platter_mesh")
	AscendantKit.feast(p, courses * tune(p, "heal_per_hit"), courses * tune(p, "damage_per_hit"))
	for i in int(courses) + 1:
		var from := p.global_position + Vector3.UP
		CapstoneLook.emit(p, "cutlery", from, from + (Vector3.FORWARD * (2.5 + i * 0.4)).rotated(Vector3.UP, i * TAU / 4.0) + Vector3.UP * 1.2)

static func finish_charged_stomp(p: Player) -> void:
	var force := number(p, "kinetic")
	if owns(p, "iron_mountain") and force > 0.0:
		p.capstone.erase("kinetic")
		var at := p.global_position + Vector3.UP * 0.65
		var to := at + forward(p) * 5.5
		line_hit(p, at, to, 1.9, force)
		CapstoneLook.emit(p, "stone", at, to)

static func weapon_started(p: Player) -> void:
	if p.capstone.has("possession"):
		p._cooldown = 0.72
		var at := p.eye_position() - Vector3.UP * 0.25
		var to := at + forward(p) * 4.0
		line_hit(p, at, to, 1.2, 48.0)
		CapstoneLook.emit(p, "cut", at, to)

static func cleanup(p: Player) -> void:
	if p.capstone.has("riding_serpent"):
		dismount_serpent(p)
	var possession: Variant = p.capstone.get("possession")
	if is_instance_valid(possession):
		possession.set_physics_process(true)
	var prop: Variant = p.capstone.get("platter_mesh")
	if is_instance_valid(prop):
		prop.queue_free()
	p.capstone.clear()

static func loaded_element(p: Player) -> int:
	if not owns(p, "elementalist") or not p.capstone.get("charged", false):
		return -1
	p.capstone.erase("charged")
	return int(number(p, "element"))

## Someone near enough to break a bottle on. Asked several times a frame: looked at once a step.
static func _foe_at_hand(p: Player) -> bool:
	var now := Engine.get_physics_frames()
	if int(p.capstone.get("glass_seen", -1)) != now:
		p.capstone["glass_seen"] = now
		p.capstone["glass_foe"] = enemy(p, 3.5, 0.3) != null
	return p.capstone["glass_foe"]


static func follow_up(p: Player, path := false) -> String:
	if not learned(p) or p.ride_behind != 0 or path != _uses_path(p):
		return ""
	if p.spec_id in ["thief", "highwayman"]:
		if p.spec_id == "thief" and armed(p, "stolen"):
			return "Use stolen " + str(p.capstone.get("stolen_move", "move"))
		if p.spec_id == "highwayman" and armed(p, "knife"):
			return "Ricochet"
		return ""
	match p.spec_id:
		"guardian":
			if armed(p, "dome") and p.dome_left > 0.0:
				return "Bash · %d" % int(number(p, "caught"))
		"leaper", "bo_master":
			if armed(p, "bounce") and p._leap_t < 0.0:
				return "Bounce"
		"shadow":
			if armed(p, "vault_time") and p._leap_t < 0.0:
				return "Vault"
		"rift":
			if armed(p, "return") and p._leap_t < 0.0 and p._rift_targets.is_empty():
				return "Retrace"
		"spirit_walker":
			if p.spirit_left > 0.0 and not p.capstone.has("body_moved"):
				return "Recall body"
		"void_walker":
			if p.void_left > 0.0 and not p.capstone.get("void_extended", false):
				return "Stay in Void"
		"summoner":
			if p.capstone.has("possession"):
				return "Return to body"
			if armed(p, "possession_ready") and not owned_allies(p, "revenant").is_empty():
				return "Possess revenant"
		"necromancer":
			if armed(p, "bone"):
				return "Shed armour"
		"apothecary":
			if number(p, "bottles") > 0.0 and _foe_at_hand(p):
				return "Smash bottle"
		"warlock":
			if armed(p, "command"):
				return "Overdraw"
		"gunner":
			if armed(p, "ranging"):
				return "Correct salvo"
		"vanguard":
			if armed(p, "shield_line"):
				return "Charge"
		"pathfinder":
			if armed(p, "recall"):
				return "Recall"
		"stormcaller":
			if armed(p, "rod"):
				return "Recall spear"
		"tidewarden":
			if armed(p, "plant_ready") and p.weapon_id() == "trident":
				return "Plant trident"
		"deepcaller":
			if p.capstone.has("riding_serpent"):
				return "Dismount"
			var serpent := TidecallerKit.serpent_of(p)
			if serpent and not armed(p, "serpent_cd") and serpent.global_position.distance_to(p.global_position) <= 5.0:
				return "Ride serpent"
		"adorer_pelagros":
			if armed(p, "platter"):
				return "Serve · %d/3" % int(number(p, "courses"))
		"adorer_venadora":
			if armed(p, "turned_hunt"):
				return "Turn the hunt"
	return ""


static func mounted_shot(p: Player) -> void:
	if not owns(p, "horse_archer") or not armed(p, "backshot") or not p.is_riding():
		return
	var foe := target(p, "passed")
	if foe:
		p.capstone.erase("backshot")
		strike(p, foe, tune(p, "damage"), p.eye_position())
		CapstoneLook.emit(p, "lance", p.eye_position(), foe.centre())


static func steer_serpent(p: Player) -> Vector3:
	var stick := p.input_move
	return (p.global_basis * Vector3(stick.x, 0.0, stick.y)).normalized() if stick.length_squared() > 0.08 else forward(p)



## The Turned Hunt: Venadora's herd of light, sent along the line from you through the enemy you face (or
## straight ahead) and on past it, striking everything in its path; the Ascendant's bane on the gods' own.
static func turn_hunt(p: Player) -> void:
	p.capstone.erase("turned_hunt")
	var at := p.global_position
	var aim := -p.camera.global_basis.z if p.camera else -p.global_basis.z
	aim = Vector3(aim.x, 0, aim.z).normalized()
	var z := enemy(p, tune(p, "length"), 0.55)
	var through := at + aim * tune(p, "length")
	if z:
		var to := Vector3(z.position.x - at.x, 0, z.position.z - at.z)
		if to.length() > 0.5:
			aim = to.normalized()
		through = at + aim * (to.length() + tune(p, "length") * 0.5)
	var start := at - aim * 2.0
	var was := p.world.begin_act(p)
	var hits := 0
	for foe: Zombie in p.world.zombies_near(start.lerp(through, 0.5), start.distance_to(through) * 0.5 + 2.0, 28):
		if not foe.is_alive():
			continue
		var close := Geometry3D.get_closest_point_to_segment(foe.position, start, through)
		if Vector2(foe.position.x - close.x, foe.position.z - close.z).length() > 1.6 + foe.body_radius():
			continue
		p.world.damage_zombie(foe, p.modify_damage(foe, tune(p, "damage") * p.damage_multiplier()), aim, 5.0, foe.centre(), false)
		hits += 1
	p.world.end_act(was)
	CapstoneLook.emit(p, "turned_hunt", start, through)
	p.say("The hunt turns!" if hits > 0 else "The hunt runs on")

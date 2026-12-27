extends "res://tests/rework.gd"
## What a build does in a second, to one enemy and to six close together, that neither move nor die: twenty-four seconds
## of holding the trigger, with everything it has to pay. Bots choose at random, and never build what a person who wants
## to win builds: they said the Magitechian was a little over the middle when his best build did thirty times what any
## other class does (LL-141).
##   godot --headless --path . --fixed-fps 60 res://tests/dps.tscn [-- frames=spark_pistol,mist_pipe]
const SETS := {
	"bare": [],
	"shots": ["fork", "fan", "pact", "overclock"],
	"strong": ["slug", "overclock", "glass_lens", "blindfold", "cracked_core", "metronome", "corrode", "compound", "ember", "pyre", "burst_cell", "stutter", "echo", "precision"],
	"crowd": ["fan", "fork", "pact", "arc", "conductor", "burst_cell", "splitter", "needle", "overclock", "ember", "echo", "late_thunder", "venom", "spores"],
	"one": ["fork", "fan", "pact", "lodestone", "unison", "overclock", "crank", "stutter", "glass_lens", "candle", "metronome", "vow", "held_breath", "scales"],
	"tall": ["slug", "overclock", "glass_lens", "candle", "vow", "held_breath", "metronome", "scales", "dregs", "overdraft", "unread", "purist", "house_of_cards", "slow_burn"],
	"storm": ["arc", "conductor", "battery", "static", "magnetised", "cloud", "late_thunder", "overclock", "pact", "fork", "fan", "chord", "master_blaster", "burst_cell"],
	"class": ["riposte", "footwork", "ruin", "rising_tide", "arrow_rain", "fletching", "hammer_blow", "ebb_flow", "war_drums", "pressure_points", "master_blaster", "marked_map", "three_stances", "known_ground"]}
## Other classes at level 10, to set him beside: class, profession, how near they stand.
const BESIDE := [["infantry", 0, 2.0], ["ranger", 0, 5.0], ["magician", 0, 5.0], ["bandit", 0, 2.0], ["heavy", 2, 2.0]]
const SECS := 24.0
const HP := 1.0e7


func _ready() -> void:
	seed(5)
	Game.quality = 0
	Game.force_weather = Weather.Kind.CLEAR
	Game.mode = Game.Mode.NIGHT
	w = World.new()
	add_child(w)
	w.setup(Game.Mode.NIGHT)
	w.director.running = false
	p = w.player
	var frames_: Array = Magitech.FRAMES.keys()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("frames="):
			frames_ = a.get_slice("=", 1).split(",")
	Game.workshop = MagitechBench.new()
	print("%-17s %-7s %6s %6s" % ["", "", "one", "six"])
	for frame: String in frames_:
		for s: String in SETS:
			Game.workshop.owned[frame] = true
			Game.workshop.frame = frame
			Game.workshop.style = "steady"
			Game.workshop.core = "discharge"
			pawn(Magitech.ID)
			for c: String in SETS[s]:
				MagitechianKit.fit(p, c)
			if s in ["strong", "one"]: # and as each thing it may become
				for evo: String in Magitech.evolutions_of(frame):
					p.rig.change(evo)
					await _tell(frame, "+" + evo, minf(5.0, float(Magitech.FRAMES[frame]["v"]["reach"]) * 0.65))
				p.rig.change("")
			if s == "bare":
				for evo: String in Magitech.evolutions_of(frame):
					p.rig.change(evo)
					await _tell(frame, evo, minf(5.0, float(Magitech.FRAMES[frame]["v"]["reach"]) * 0.65))
				p.rig.change("")
				_greats = true
				await _tell(frame, "big shot", minf(5.0, float(Magitech.FRAMES[frame]["v"]["reach"]) * 0.65))
				_greats = false
			await _tell(frame, s, minf(5.0, float(Magitech.FRAMES[frame]["v"]["reach"]) * 0.65))
	for c: Array in BESIDE:
		pawn(c[0], c[1], true)
		await _tell(c[0], p.spec_id, c[2])
	get_tree().quit()


var _greats := false # with the big shot too, each time it is ready and there is Mist

func _tell(who: String, how: String, near: float) -> void:
	print("DPS %-17s %-14s %6.0f %6.0f" % [who, how, await _measure(near, [Vector2.ZERO]),
		await _measure(near, [Vector2.ZERO, Vector2(1.2, 0), Vector2(0.6, 1.4), Vector2(-0.8, 1.4), Vector2(-1.3, 0), Vector2(0, 2.6)])])


func _measure(near: float, stand: Array[Vector2]) -> float:
	for z: Zombie in w.zombies.duplicate():
		z.release()
	var them: Array[Zombie] = []
	var at: Array[Vector3] = []
	for s in stand:
		them.append(foe("normal", near + s.y, s.x, HP))
		at.append(them.back().position)
	_face_ahead()
	p.pitch = -0.06
	p.mana = p.max_mana()
	var t := 0.0
	while t < SECS:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		p.input_fire = true
		if _greats and p.path_art_cd_left <= 0.0 and p.mana >= Magitech.GREAT_COST:
			p.use_path_art()
		p.hp = p.max_hp()
		p.guard_left = 9.0
		p.arrows = 90
		for i in them.size():
			them[i]._stun = 9999.0
			them[i].position = at[i]
			them[i].velocity = Vector3.ZERO
	p.input_fire = false
	var sum := 0.0
	for z in them:
		sum += z.max_hp - z.hp
	return sum / SECS

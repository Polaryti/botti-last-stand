class_name BodyAnim
## Attacks the character files do not come with. Each one is a few poses, written as the way the arm,
## forearm and leg should point, with the character facing +Z and its right hand on the -X side.
## The poses are turned into ordinary animations once, and every character can then play them.

const RIG := "Rig/Skeleton3D:"
const GUARD_R := [Vector3(-0.35, -0.9, 0.15), Vector3(-0.15, -0.45, 0.9)]
const GUARD_L := [Vector3(0.35, -0.9, 0.1), Vector3(0.12, -0.75, 0.6)]
## Turning the wrist this way lays what the hand holds along the forearm.
const ALONG := Vector3(0.0, 0.0, -1.5)
const HALF_ALONG := Vector3(0.0, 0.0, -0.8)

const BUGLE_BACK := {"r": [Vector3(-0.75, -0.35, -0.55), Vector3(-0.6, -0.45, -0.65)], "l": [Vector3(0.75, -0.35, -0.55), Vector3(0.6, -0.45, -0.65)], "chest": Vector3(-0.7, 0.0, 0.0), "drop": 0.08}
const BUGLE_CALL := {"r": [Vector3(-0.85, -0.15, -0.5), Vector3(-0.75, -0.2, -0.65)], "l": [Vector3(0.85, -0.15, -0.5), Vector3(0.75, -0.2, -0.65)], "chest": Vector3(-0.9, 0.0, 0.0), "drop": 0.14}

## name -> [length, [time, pose], ...]. A pose has "r" and "l" for the arms (upper, fore), "leg_r",
## "chest" (pitch, yaw, roll), "wrist" (the right hand's turn), "wrist_l" (the left's, for a pose that
## sets it: only those animations hold the left wrist) and "drop" (how far the hips sink).
const POSES := {
	"Thrust": [0.62,
		[0.0, {}],
		[0.2, {"r": [Vector3(-0.75, -0.25, -0.6), Vector3(-0.25, -0.05, 0.95)], "wrist": ALONG, "chest": Vector3(-0.05, -0.55, 0.0)}],
		[0.33, {"r": [Vector3(-0.08, 0.02, 1.0), Vector3(0.0, 0.02, 1.0)], "l": [Vector3(0.6, -0.65, -0.3), Vector3(0.3, -0.7, 0.5)], "wrist": ALONG, "chest": Vector3(0.12, 0.65, 0.0), "drop": 0.05}],
		[0.42, {"r": [Vector3(-0.1, 0.0, 1.0), Vector3(0.0, 0.0, 1.0)], "l": [Vector3(0.6, -0.65, -0.3), Vector3(0.3, -0.7, 0.5)], "wrist": ALONG, "chest": Vector3(0.1, 0.55, 0.0), "drop": 0.05}],
		[0.62, {}]],
	"Overhead": [0.8,
		[0.0, {}],
		[0.3, {"r": [Vector3(-0.35, 0.9, -0.1), Vector3(-0.05, 0.95, -0.35)], "l": [Vector3(0.45, 0.6, 0.3), Vector3(-0.3, 0.8, 0.3)], "wrist": HALF_ALONG, "chest": Vector3(-0.25, -0.15, 0.0)}],
		[0.42, {"r": [Vector3(-0.2, 0.1, 1.0), Vector3(-0.05, -0.35, 1.0)], "l": [Vector3(0.2, 0.0, 1.0), Vector3(-0.2, -0.35, 1.0)], "wrist": HALF_ALONG, "chest": Vector3(0.4, 0.1, 0.0), "drop": 0.08}],
		[0.55, {"r": [Vector3(-0.2, -0.1, 1.0), Vector3(-0.05, -0.5, 1.0)], "l": [Vector3(0.2, -0.2, 1.0), Vector3(-0.2, -0.5, 1.0)], "wrist": HALF_ALONG, "chest": Vector3(0.45, 0.1, 0.0), "drop": 0.08}],
		[0.8, {}]],
	"Sweep": [0.7,
		[0.0, {}],
		[0.22, {"r": [Vector3(-0.95, 0.2, -0.25), Vector3(-0.85, 0.25, 0.4)], "wrist": HALF_ALONG, "chest": Vector3(0.0, -0.7, 0.0)}],
		[0.36, {"r": [Vector3(-0.1, 0.15, 1.0), Vector3(0.6, 0.12, 0.8)], "wrist": HALF_ALONG, "chest": Vector3(0.08, 0.25, 0.0), "drop": 0.04}],
		[0.48, {"r": [Vector3(0.5, 0.15, 0.85), Vector3(0.95, 0.1, 0.25)], "wrist": HALF_ALONG, "chest": Vector3(0.08, 0.8, 0.0), "drop": 0.04}],
		[0.7, {}]],
	"Throw": [0.62,
		[0.0, {}],
		[0.2, {"r": [Vector3(-0.75, 0.55, -0.4), Vector3(-0.2, 0.85, -0.5)], "l": [Vector3(0.4, 0.2, 0.9), Vector3(0.1, 0.3, 1.0)], "wrist": ALONG, "chest": Vector3(-0.15, -0.55, 0.0)}],
		[0.32, {"r": [Vector3(-0.25, 0.35, 1.0), Vector3(0.0, 0.15, 1.0)], "l": [Vector3(0.6, -0.5, -0.4), Vector3(0.2, -0.6, 0.5)], "wrist": ALONG, "chest": Vector3(0.25, 0.5, 0.0), "drop": 0.04}],
		[0.62, {}]],
	"BoSpin": [0.8,
		[0.0, {}],
		[0.14, {"r": [Vector3(-0.3, 0.05, 1.0), Vector3(0.1, 0.1, 1.0)], "l": [Vector3(0.7, -0.5, 0.3), Vector3(0.4, -0.5, 0.7)], "wrist": Vector3(0.0, 0.0, 0.0), "chest": Vector3(0.0, -0.5, 0.0)}],
		[0.3, {"r": [Vector3(-0.1, 0.05, 1.0), Vector3(0.25, 0.1, 1.0)], "l": [Vector3(0.7, -0.5, 0.3), Vector3(0.4, -0.5, 0.7)], "wrist": Vector3(0.0, 2.09, 0.0), "chest": Vector3(0.05, 0.1, 0.0)}],
		[0.46, {"r": [Vector3(0.1, 0.05, 1.0), Vector3(0.45, 0.1, 0.9)], "l": [Vector3(0.7, -0.5, 0.3), Vector3(0.4, -0.5, 0.7)], "wrist": Vector3(0.0, 4.18, 0.0), "chest": Vector3(0.05, 0.6, 0.0)}],
		[0.6, {"r": [Vector3(-0.1, 0.05, 1.0), Vector3(0.1, 0.1, 1.0)], "l": [Vector3(0.7, -0.5, 0.3), Vector3(0.4, -0.5, 0.7)], "wrist": Vector3(0.0, 6.27, 0.0), "chest": Vector3(0.0, 0.1, 0.0)}],
		[0.8, {}]],
	"Stomp": [0.78,
		[0.0, {}],
		[0.3, {"leg_r": [Vector3(-0.1, -0.3, 0.95), Vector3(-0.1, -0.95, 0.15)], "r": [Vector3(-0.8, 0.5, 0.0), Vector3(-0.4, 0.9, 0.1)], "l": [Vector3(0.8, 0.5, 0.0), Vector3(0.4, 0.9, 0.1)], "chest": Vector3(-0.2, 0.0, 0.0)}],
		[0.42, {"leg_r": [Vector3(-0.25, -0.95, 0.2), Vector3(-0.1, -0.98, 0.0)], "r": [Vector3(-0.8, -0.6, 0.0), Vector3(-0.5, -0.8, 0.3)], "l": [Vector3(0.8, -0.6, 0.0), Vector3(0.5, -0.8, 0.3)], "chest": Vector3(0.4, 0.0, 0.0), "drop": 0.14}],
		[0.56, {"leg_r": [Vector3(-0.25, -0.95, 0.2), Vector3(-0.1, -0.98, 0.0)], "r": [Vector3(-0.8, -0.6, 0.0), Vector3(-0.5, -0.8, 0.3)], "l": [Vector3(0.8, -0.6, 0.0), Vector3(0.5, -0.8, 0.3)], "chest": Vector3(0.35, 0.0, 0.0), "drop": 0.12}],
		[0.78, {}]],
	"Stance": [0.56,
		[0.0, {}],
		[0.18, {"r": [Vector3(-0.5, -0.45, 0.75), Vector3(0.65, 0.2, 0.75)], "l": [Vector3(0.5, -0.45, 0.75), Vector3(-0.65, 0.2, 0.75)], "chest": Vector3(0.12, 0.0, 0.0), "drop": 0.04}],
		[0.36, {"r": [Vector3(-0.9, -0.05, 0.45), Vector3(-0.3, 0.6, 0.75)], "l": [Vector3(0.9, -0.05, 0.45), Vector3(0.3, 0.6, 0.75)], "chest": Vector3(-0.1, 0.0, 0.0), "drop": 0.08}],
		[0.56, {}]],
	# Kneeling, hands on the knees, while the spirit is away.
	"Meditate": [1.0,
		[0.0, {"r": [Vector3(-0.3, -0.9, 0.3), Vector3(0.1, -0.3, 0.95)], "l": [Vector3(0.3, -0.9, 0.3), Vector3(-0.1, -0.3, 0.95)], "leg_r": [Vector3(-0.3, -0.25, 0.92), Vector3(0.2, -0.4, -0.9)], "leg_l": [Vector3(0.3, -0.25, 0.92), Vector3(-0.2, -0.4, -0.9)], "chest": Vector3(0.05, 0.0, 0.0), "drop": 0.24}],
		[1.0, {"r": [Vector3(-0.3, -0.9, 0.3), Vector3(0.1, -0.3, 0.95)], "l": [Vector3(0.3, -0.9, 0.3), Vector3(-0.1, -0.3, 0.95)], "leg_r": [Vector3(-0.3, -0.25, 0.92), Vector3(0.2, -0.4, -0.9)], "leg_l": [Vector3(0.3, -0.25, 0.92), Vector3(-0.2, -0.4, -0.9)], "chest": Vector3(0.05, 0.0, 0.0), "drop": 0.24}]],
	# Astride a War Wyvern with a bow: aim, draw, loose, and aim again, every RIDE_SHOT seconds.
	"RideShoot": [2.4,
		[0.0, RIDE_AIM],
		[0.42, {"r": RIDE_BOW, "l": [Vector3(0.85, 0.2, 0.4), Vector3(-0.75, 0.15, -0.3)], "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.05, -0.35, 0.0), "drop": 0.08}],
		[0.5, {"r": RIDE_BOW, "l": [Vector3(0.9, 0.3, -0.1), Vector3(0.6, 0.35, -0.6)], "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.05, -0.35, 0.0), "drop": 0.08}],
		[0.9, RIDE_AIM],
		[2.4, RIDE_AIM]],
	# A Horse Lord's shot from the saddle: the bow out in the left hand, the string drawn to the ear and loosed.
	"HorseBow": [0.9,
		[0.0, HORSE_AIM],
		[0.42, {"l": HORSE_BOW, "r": [Vector3(-0.85, 0.2, 0.4), Vector3(0.75, 0.15, -0.3)], "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.05, 0.35, 0.0), "drop": 0.08}],
		[0.5, {"l": HORSE_BOW, "r": [Vector3(-0.9, 0.3, -0.1), Vector3(-0.6, 0.35, -0.6)], "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.05, 0.35, 0.0), "drop": 0.08}],
		[0.9, HORSE_AIM]],
	# A Sandbound come down to a heap of sand and rags, before it gathers itself up (AlhoraNight squashes it).
	"Heap": [1.0,
		[0.0, {"r": [Vector3(-0.5, -0.8, 0.3), Vector3(0.4, -0.5, 0.7)], "l": [Vector3(0.5, -0.8, 0.3), Vector3(-0.4, -0.5, 0.7)], "leg_r": [Vector3(-0.3, -0.25, 0.92), Vector3(0.2, -0.4, -0.9)], "leg_l": [Vector3(0.3, -0.25, 0.92), Vector3(-0.2, -0.4, -0.9)], "chest": Vector3(0.7, 0.0, 0.0), "drop": 0.3}],
		[1.0, {"r": [Vector3(-0.5, -0.8, 0.3), Vector3(0.4, -0.5, 0.7)], "l": [Vector3(0.5, -0.8, 0.3), Vector3(-0.4, -0.5, 0.7)], "leg_r": [Vector3(-0.3, -0.25, 0.92), Vector3(0.2, -0.4, -0.9)], "leg_l": [Vector3(0.3, -0.25, 0.92), Vector3(-0.2, -0.4, -0.9)], "chest": Vector3(0.7, 0.0, 0.0), "drop": 0.3}]],
	# In the saddle, reins in both hands.
	"Ride": [1.0, [0.0, RIDE_REINS], [1.0, RIDE_REINS]],
	# In the saddle at the charge: leaning in, the right forearm along the lance.
	"RideCharge": [1.0, [0.0, RIDE_COUCHED], [1.0, RIDE_COUCHED]],
	# A Woodland Cavalry's spear driven home from the couch as it passes, and back to the couch.
	"RideThrust": [0.5,
		[0.0, RIDE_COUCHED],
		[0.1, {"r": [Vector3(-0.35, -0.55, -0.55), Vector3(-0.1, -0.05, 1.0)], "l": RIDE_REINS["l"], "wrist": ALONG, "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(0.05, 0.35, 0.0), "drop": 0.08}],
		[0.2, {"r": [Vector3(-0.2, -0.25, 0.95), Vector3(-0.06, -0.35, 0.94)], "l": [Vector3(0.35, -0.5, 0.6), Vector3(0.1, -0.3, 0.95)], "wrist": ALONG, "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(0.38, -0.25, 0.0), "drop": 0.08}],
		[0.32, {"r": [Vector3(-0.22, -0.3, 0.92), Vector3(-0.06, -0.38, 0.92)], "l": [Vector3(0.35, -0.5, 0.6), Vector3(0.1, -0.3, 0.95)], "wrist": ALONG, "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(0.34, -0.22, 0.0), "drop": 0.08}],
		[0.5, RIDE_COUCHED]],
	# Wheeling round after a pass: the spear raised high and shaken, the rider leaning back in the saddle.
	"RideBrandish": [1.2,
		[0.0, RIDE_RAISED],
		[0.3, RIDE_SHAKE],
		[0.6, RIDE_RAISED],
		[0.9, RIDE_SHAKE],
		[1.2, RIDE_RAISED]],
	# Two fingers to the lips, calling a horse.
	"Whistle": [0.9,
		[0.0, {}],
		[0.25, {"l": [Vector3(0.35, -0.2, 0.9), Vector3(-0.55, 0.75, 0.2)], "chest": Vector3(-0.12, 0.0, 0.0)}],
		[0.7, {"l": [Vector3(0.35, -0.2, 0.9), Vector3(-0.55, 0.75, 0.2)], "chest": Vector3(-0.12, 0.0, 0.0)}],
		[0.9, {}]],
	# A great horn raised to the lips in the left hand and blown, leaning back into it, the right arm out
	# for balance, the spear still in it (the Master of the Horn).
	"HornBlow": [1.2,
		[0.0, {}],
		[0.3, HORN_UP],
		[0.95, HORN_BLOWN],
		[1.2, {}]],
	# A Trophy Thrall's bugle: the head (its trophy skull) thrown back, the chest arched, the arms flung
	# down and back, held while it fills its lungs and calls.
	"Bugle": [1.1,
		[0.0, {}],
		[0.3, BUGLE_BACK],
		[0.95, BUGLE_CALL],
		[1.1, BUGLE_CALL]],
	# An Archer of the Hunt drawing its longbow, held drawn at the end (the tell), then loosing.
	"BowDraw": [1.0,
		[0.0, {}],
		[0.3, BOW_RAISED],
		[0.8, BOW_DRAWN],
		[1.0, BOW_DRAWN]],
	"BowLoose": [0.5,
		[0.0, BOW_DRAWN],
		[0.07, BOW_LOOSED],
		[0.25, BOW_LOOSED],
		[0.5, {}]],
	# Both arms raised high, calling something up out of the ground.
	"Raise": [1.2,
		[0.0, {}],
		[0.35, {"r": [Vector3(-0.45, 0.75, 0.45), Vector3(-0.2, 0.95, 0.2)], "l": [Vector3(0.45, 0.75, 0.45), Vector3(0.2, 0.95, 0.2)], "chest": Vector3(-0.2, 0.0, 0.0)}],
		[0.9, {"r": [Vector3(-0.45, 0.75, 0.45), Vector3(-0.2, 0.95, 0.2)], "l": [Vector3(0.45, 0.75, 0.45), Vector3(0.2, 0.95, 0.2)], "chest": Vector3(-0.2, 0.0, 0.0)}],
		[1.2, {}]],
	# Drawing back to throw (a net, a hook, a lamp), and holding it there: the tell before "Throw".
	"WindUp": [0.6,
		[0.0, {}],
		[0.25, {"r": [Vector3(-0.6, 0.6, -0.5), Vector3(-0.15, 0.95, -0.3)], "l": [Vector3(0.4, 0.1, 0.9), Vector3(0.1, 0.2, 1.0)], "wrist": ALONG, "chest": Vector3(-0.2, -0.6, 0.0), "drop": 0.05}],
		[0.6, {"r": [Vector3(-0.6, 0.62, -0.52), Vector3(-0.15, 0.96, -0.32)], "l": [Vector3(0.4, 0.12, 0.9), Vector3(0.1, 0.22, 1.0)], "wrist": ALONG, "chest": Vector3(-0.22, -0.62, 0.0), "drop": 0.05}]],
	# On top of a gate, leaning out over the parapet: a Crossbow in the right hand aimed down at the
	# foot of the gate, the left steadying it; it kicks as the bolt goes and comes back to the aim.
	"CrossbowDown": [0.55,
		[0.0, CROSS_AIM],
		[CROSSBOW_KICK, CROSS_KICK],
		[0.26, CROSS_AIM],
		[0.55, CROSS_AIM]],
	# Hung upside down by the right ankle (Avatar.show_hoisted): arms flung "up" over the head, which
	# upside down is dangling to the ground, reaching; the right leg straight in the noose, the left
	# bent and kicking.
	"Hang": [1.6,
		[0.0, HANG_A],
		[0.8, HANG_B],
		[1.6, HANG_A]],
	"Vault": [0.5,
		[0.0, {}],
		[0.16, {"r": [Vector3(-0.2, 0.9, 0.4), Vector3(0.0, 0.8, 0.6)], "l": [Vector3(0.2, 0.9, 0.4), Vector3(0.0, 0.8, 0.6)], "leg_r": [Vector3(-0.1, -0.5, 0.85), Vector3(-0.1, -0.9, -0.3)], "chest": Vector3(-0.3, 0.0, 0.0)}],
		[0.34, {"r": [Vector3(-0.4, -0.2, 0.9), Vector3(0.4, -0.2, 0.9)], "l": [Vector3(0.5, -0.5, 0.5), Vector3(0.2, -0.5, 0.8)], "leg_r": [Vector3(-0.1, -0.5, 0.85), Vector3(-0.1, -0.95, 0.2)], "chest": Vector3(0.4, 0.3, 0.0)}],
		[0.5, {}]],
}

## A rider of the War Wyvern: knees out round its back, the bow held out in the right hand.
const RIDE_LEG_R := [Vector3(-0.8, -0.35, 0.5), Vector3(-0.25, -0.95, 0.1)]
const RIDE_LEG_L := [Vector3(0.8, -0.35, 0.5), Vector3(0.25, -0.95, 0.1)]
const RIDE_BOW := [Vector3(-0.15, 0.2, 1.0), Vector3(-0.05, 0.15, 1.0)]
const HORSE_BOW := [Vector3(0.15, 0.2, 1.0), Vector3(0.05, 0.15, 1.0)]
const HORSE_AIM := {"l": HORSE_BOW, "r": [Vector3(-0.45, 0.1, 0.9), Vector3(0.3, 0.1, 0.95)], "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.05, 0.25, 0.0), "drop": 0.08}
const RIDE_AIM := {"r": RIDE_BOW, "l": [Vector3(0.45, 0.1, 0.9), Vector3(-0.3, 0.1, 0.95)], "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.05, -0.25, 0.0), "drop": 0.08}
const RIDE_REINS := {"r": [Vector3(-0.2, -0.6, 0.75), Vector3(0.15, -0.15, 0.98)], "l": [Vector3(0.2, -0.6, 0.75), Vector3(-0.15, -0.15, 0.98)], "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(0.06, 0.0, 0.0), "drop": 0.08}
const RIDE_RAISED := {"r": [Vector3(-0.35, 0.88, 0.25), Vector3(-0.1, 0.92, 0.36)], "l": [Vector3(0.2, -0.6, 0.75), Vector3(-0.15, -0.15, 0.98)], "wrist": ALONG, "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.12, 0.15, 0.0), "drop": 0.08}
const RIDE_SHAKE := {"r": [Vector3(-0.35, 0.82, 0.42), Vector3(-0.1, 0.7, 0.7)], "l": [Vector3(0.2, -0.6, 0.75), Vector3(-0.15, -0.15, 0.98)], "wrist": ALONG, "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(-0.06, 0.22, 0.0), "drop": 0.08}
const RIDE_COUCHED := {"r": [Vector3(-0.3, -0.85, 0.42), Vector3(-0.04, -0.02, 1.0)], "l": [Vector3(0.2, -0.6, 0.75), Vector3(-0.15, -0.15, 0.98)], "wrist": ALONG, "leg_r": RIDE_LEG_R, "leg_l": RIDE_LEG_L, "chest": Vector3(0.28, 0.0, 0.0), "drop": 0.08}
## The Crossbow over the parapet: both arms forward and down, the chest bent over the wall.
const CROSS_AIM := {"r": [Vector3(-0.2, -0.42, 0.88), Vector3(-0.04, -0.45, 0.89)], "l": [Vector3(0.45, -0.55, 0.7), Vector3(-0.55, -0.35, 0.76)], "chest": Vector3(0.22, -0.08, 0.0), "drop": 0.05}
const CROSS_KICK := {"r": [Vector3(-0.2, -0.22, 0.95), Vector3(-0.04, -0.12, 0.99)], "l": [Vector3(0.45, -0.45, 0.77), Vector3(-0.55, -0.15, 0.82)], "chest": Vector3(0.12, -0.08, 0.0), "drop": 0.05}
const CROSSBOW_KICK := 0.07
const HORN_UP := {"l": [Vector3(0.35, -0.1, 0.92), Vector3(-0.5, 0.8, 0.3)], "r": [Vector3(-0.7, -0.45, 0.4), Vector3(-0.6, -0.5, 0.6)], "chest": Vector3(-0.1, 0.0, 0.0)}
const HORN_BLOWN := {"l": [Vector3(0.35, -0.05, 0.93), Vector3(-0.5, 0.82, 0.28)], "r": [Vector3(-0.8, -0.35, 0.35), Vector3(-0.7, -0.4, 0.55)], "chest": Vector3(-0.28, 0.0, 0.0)}
## An Archer of the Hunt (SelvaGear "selva_archer"): the bow in the left hand raised and held out at
## the mark, the right hand at the string; drawn back to the jaw; loosed, the right hand flying back.
const BOW_ROLL := Vector3(0.0, -0.75, 0.0) # the bow hand turned so the bow stands upright
const BOW_RAISED := {"l": [Vector3(0.3, 0.05, 0.95), Vector3(0.05, 0.08, 1.0)], "r": [Vector3(-0.55, -0.1, 0.8), Vector3(0.45, 0.1, 0.9)], "wrist_l": BOW_ROLL, "chest": Vector3(0.0, 0.35, 0.0)}
const BOW_DRAWN := {"l": [Vector3(0.2, 0.08, 1.0), Vector3(0.0, 0.08, 1.0)], "r": [Vector3(-0.92, 0.25, 0.1), Vector3(0.85, 0.15, 0.25)], "wrist_l": BOW_ROLL, "chest": Vector3(-0.05, 0.6, 0.0), "drop": 0.04}
const BOW_LOOSED := {"l": [Vector3(0.2, 0.1, 1.0), Vector3(0.0, 0.12, 1.0)], "r": [Vector3(-0.9, 0.3, -0.25), Vector3(-0.2, 0.25, -0.9)], "wrist_l": BOW_ROLL, "chest": Vector3(-0.08, 0.62, 0.0), "drop": 0.04}
const HANG_A := {"r": [Vector3(-0.3, 0.92, 0.2), Vector3(-0.15, 0.95, 0.25)], "l": [Vector3(0.3, 0.92, 0.15), Vector3(0.2, 0.96, 0.1)],
	"leg_r": [Vector3(-0.05, -1.0, 0.0), Vector3(0.0, -1.0, 0.0)], "leg_l": [Vector3(0.25, -0.55, 0.8), Vector3(0.15, -0.95, -0.25)], "chest": Vector3(0.12, 0.0, 0.0)}
const HANG_B := {"r": [Vector3(-0.4, 0.85, 0.3), Vector3(-0.3, 0.9, 0.3)], "l": [Vector3(0.25, 0.95, 0.2), Vector3(0.1, 0.97, 0.2)],
	"leg_r": [Vector3(-0.05, -1.0, 0.0), Vector3(0.0, -1.0, 0.0)], "leg_l": [Vector3(0.3, -0.7, 0.65), Vector3(0.2, -0.9, 0.35)], "chest": Vector3(0.05, 0.1, 0.0)}
const RIDE_SHOT := 2.4
const RIDE_LOOSE := 0.5 # when in the cycle the arrow leaves the string

static var _rest := {}


## Adds the poses to this character's animations. They are all built on the same skeleton, so the
## first character to come along does the work and the rest get them for nothing.
static func install(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	if player.has_animation("Thrust") or skeleton.find_bone("upperarm.r") < 0:
		return
	var library := player.get_animation_library(&"")
	for anim_name: String in POSES:
		library.add_animation(anim_name, _build(POSES[anim_name], skeleton))


static func _build(data: Array, skeleton: Skeleton3D) -> Animation:
	var anim := Animation.new()
	anim.length = data[0]
	var tracks := {}
	var bones: Array[String] = ["hips", "spine", "chest", "upperarm.r", "lowerarm.r", "wrist.r", "upperarm.l", "lowerarm.l", "upperleg.r", "lowerleg.r", "upperleg.l", "lowerleg.l"]
	var left_wrist := data.slice(1).any(func(key: Array) -> bool: return (key[1] as Dictionary).has("wrist_l"))
	if left_wrist and skeleton.find_bone("wrist.l") >= 0:
		bones.append("wrist.l")
	for bone: String in bones:
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, RIG + bone)
		tracks[bone] = track
	var hips_at := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hips_at, RIG + "hips")
	var hips_rest: Vector3 = skeleton.get_bone_rest(skeleton.find_bone("hips")).origin
	for i in range(1, data.size()):
		var when: float = data[i][0]
		var pose: Dictionary = data[i][1]
		var turns := _solve(pose, skeleton)
		if tracks.has("wrist.l") and not turns.has("wrist.l"):
			turns["wrist.l"] = skeleton.get_bone_rest(skeleton.find_bone("wrist.l")).basis.get_rotation_quaternion()
		for bone: String in turns:
			anim.rotation_track_insert_key(tracks[bone], when, turns[bone])
		anim.position_track_insert_key(hips_at, when, hips_rest - Vector3.UP * float(pose.get("drop", 0.0)))
	return anim


## From "point this way" to the turn of each bone relative to the one it hangs from.
static func _solve(pose: Dictionary, skeleton: Skeleton3D) -> Dictionary:
	var out := {}
	var chest_e: Vector3 = pose.get("chest", Vector3.ZERO)
	var chest_turn := Basis.from_euler(Vector3(chest_e.x, chest_e.y, chest_e.z))
	var spine_g := _global(skeleton, "spine")
	var chest_g := chest_turn * _global(skeleton, "chest")
	for still: String in ["hips", "spine"]:
		out[still] = skeleton.get_bone_rest(skeleton.find_bone(still)).basis.get_rotation_quaternion()
	out["chest"] = (spine_g.inverse() * chest_g).get_rotation_quaternion()
	_limb(out, skeleton, chest_g, "upperarm.r", "lowerarm.r", pose.get("r", GUARD_R))
	_limb(out, skeleton, chest_g, "upperarm.l", "lowerarm.l", pose.get("l", GUARD_L))
	var hips_g := _global(skeleton, "hips")
	var standing := [Vector3(-0.08, -1.0, 0.0), Vector3(-0.04, -1.0, 0.0)]
	_limb(out, skeleton, hips_g, "upperleg.r", "lowerleg.r", pose.get("leg_r", standing))
	_limb(out, skeleton, hips_g, "upperleg.l", "lowerleg.l", pose.get("leg_l", [Vector3(0.08, -1.0, 0.0), Vector3(0.04, -1.0, 0.0)]))
	var rest_wrist := skeleton.get_bone_rest(skeleton.find_bone("wrist.r")).basis
	var wrist_e: Vector3 = pose.get("wrist", Vector3.ZERO)
	out["wrist.r"] = (rest_wrist * Basis.from_euler(wrist_e)).get_rotation_quaternion()
	if pose.has("wrist_l") and skeleton.find_bone("wrist.l") >= 0:
		out["wrist.l"] = (skeleton.get_bone_rest(skeleton.find_bone("wrist.l")).basis * Basis.from_euler(pose["wrist_l"])).get_rotation_quaternion()
	return out


static func _limb(out: Dictionary, skeleton: Skeleton3D, parent_g: Basis, upper: String, lower: String, dirs: Array) -> void:
	var upper_g := _pointing(_global(skeleton, upper), dirs[0])
	var lower_g := _pointing(_global(skeleton, lower), dirs[1])
	out[upper] = (parent_g.inverse() * upper_g).get_rotation_quaternion()
	out[lower] = (upper_g.inverse() * lower_g).get_rotation_quaternion()


## The shortest turn that makes this bone point along dir.
static func _pointing(rest: Basis, dir: Vector3) -> Basis:
	var from := rest.y.normalized()
	var to := dir.normalized()
	var axis := from.cross(to)
	if axis.length_squared() < 0.0001:
		return rest
	return Basis(axis.normalized(), from.angle_to(to)) * rest


static func _global(skeleton: Skeleton3D, bone: String) -> Basis:
	if not _rest.has(bone):
		_rest[bone] = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).basis.orthonormalized()
	return _rest[bone]


## What a character does when it attacks with this weapon. count is how many attacks it has made,
## so that a run of blows does not repeat one move.
static func attack_for(weapon: String, count := 0) -> String:
	if weapon == "" or not WeaponDefs.ALL.has(weapon):
		return "Unarmed_Melee_Attack_Punch_A"
	var d: Dictionary = WeaponDefs.ALL[weapon]
	match d["kind"]:
		WeaponDefs.Kind.SPELL:
			return "Spellcast_Shoot"
		WeaponDefs.Kind.RANGED:
			if d.get("gun", false):
				return "Spellcast_Shoot" # a pistol, held out at arm's length
			return "Throw" if d.has("shot") and d["shot"] != "light" or d.get("returning", false) else "2H_Ranged_Shoot"
	match str(d.get("swing", "")):
		"thrust", "stab": return "Thrust"
		"overhead", "smash", "slam": return "Overhead"
		"hook": return "Thrust"
		"reap", "row": return "Sweep"
		"flail": return "Overhead"
		"slash": return "Sweep" if count % 2 == 0 else "1H_Melee_Attack_Chop"
		"bo": return "BoSpin" if count % 3 == 0 else "Sweep"
	return "Unarmed_Melee_Attack_Punch_A"


## A mob's blow, close up, whatever it is carrying.
static func mob_attack(weapon: String, claws := false) -> String:
	if weapon != "" and WeaponDefs.ALL.has(weapon) and WeaponDefs.ALL[weapon]["kind"] == WeaponDefs.Kind.MELEE:
		return attack_for(weapon, randi())
	return "1H_Melee_Attack_Chop" if weapon != "" or claws else "Unarmed_Melee_Attack_Punch_A"

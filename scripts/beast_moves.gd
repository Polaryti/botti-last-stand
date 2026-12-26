class_name BeastMoves
## What the Ferrals do with their bodies (BeastRig): each move is a wind-up, held for as long as it is shown, and
## what comes of it. Keys are [when, how it gets there, {what: how much}], in the names of BeastRig.NAMES; what a key
## does not name is at rest. How it gets there: 0 gently, 1 faster and faster (a blow), 2 slowing (what follows one).

const GAIT := {"walk": 1.5, "leap": 2.7, "run": 3.8, "four": 0.0, "breath": 1.9, "weight": 1.0, "sink": 0.06, "lean": 24.0, "lift": 1.0, "swing": 24.0,
	"head": 0.0, "twitch": 1.0, "palm": 0.02, "fat": 1.0, "jaw": 0.0, "always": 0.0,
	"down": {"y": 0.2, "z": -0.1, "hips": 30.0, "spine": 14.0, "chest": 4.0, "feet": -0.06, "hands": 0.16}}
const GAITS := {
	"hyena_grenadier": {"four": 1.0, "run": 4.4, "twitch": 1.6, "jaw": 4.0},
	"boar_bulwark": {"run": 4.6, "weight": 1.5, "lean": 16.0, "swing": 12.0, "fat": 1.6, "breath": 1.5},
	"ox_breacher": {"run": 5.4, "weight": 1.7, "walk": 1.4, "lean": 20.0, "swing": 18.0, "fat": 1.6, "breath": 1.2, "twitch": 0.6},
	"hare_marksman": {"run": 4.2, "weight": 0.7, "leap": 3.0, "lean": 26.0, "twitch": 2.2, "breath": 2.6},
	"wolf_reaver": {"four": 1.0, "run": 4.6, "leap": 3.0, "twitch": 1.2, "jaw": 3.0},
	"quartermistress": {"run": 5.0, "weight": 1.6, "walk": 1.3, "fat": 1.6, "breath": 1.2, "twitch": 0.5, "lean": 16.0, "swing": 16.0},
	"marshal_karrag": {"run": 6.5, "weight": 1.7, "walk": 1.25, "fat": 1.6, "breath": 0.9, "twitch": 0.3, "lean": 16.0, "swing": 13.0, "jaw": 4.0},
	"badger_engineer": {"run": 3.8, "weight": 1.5, "fat": 1.5},
	"weasel_sapper": {"four": 1.0, "always": 1.0, "run": 4.0, "leap": 3.6, "twitch": 2.4, "breath": 4.0, "fat": 0.8, "down": {"y": 0.12, "z": -0.1, "hips": 62.0, "spine": 16.0, "chest": 6.0, "feet": -0.1, "hands": 0.12}},
}

## Any of them.
const ALL := {
	"m_swipe": [ # the right hand, up from behind and across
		[[0.0, 0, {}], [0.42, 0, {"cw": -44, "cr": -8, "cp": -10, "sw": -16, "hw": -14, "hy": -0.07, "hz": -0.08, "ra": 85, "ro": 80, "re": 74, "rw": -20, "la": 34, "lo": 18, "le": 62, "dp": -4, "jaw": 16, "lz": 0.2, "rz": -0.16, "heat": 0.5}]],
		[[0.0, 0, {"cw": -48, "cr": -8, "cp": -6, "sw": -18, "hw": -14, "hy": -0.08, "ra": 95, "ro": 84, "re": 60, "rw": -20, "la": 34, "lo": 18, "le": 62, "jaw": 26, "lz": 0.2, "rz": -0.16, "heat": 0.8}],
			[0.08, 1, {"cw": 34, "cr": 10, "cp": 24, "sw": 20, "hw": 16, "hp": 10, "hy": -0.14, "hz": 0.16, "ra": 78, "ro": -8, "re": 10, "rw": 30, "la": -30, "lo": 30, "le": 50, "jaw": 36, "lz": 0.34, "rz": -0.2, "heat": 0.8}],
			[0.24, 2, {"cw": 52, "cr": 14, "cp": 28, "sw": 24, "hw": 20, "hp": 12, "hy": -0.16, "hz": 0.18, "ra": 34, "ro": -26, "re": 24, "rw": 20, "la": -40, "lo": 34, "le": 60, "jaw": 24, "lz": 0.34, "rz": -0.2}],
			[0.62, 0, {}]]],
	"m_slam": [ # both, from over its head
		[[0.0, 0, {}], [0.55, 0, {"hp": -8, "sp": -16, "cp": -26, "hy": 0.05, "hz": -0.06, "la": 168, "ra": 168, "lo": 12, "ro": 12, "le": 48, "re": 48, "dp": -14, "jaw": 30, "lz": 0.12, "rz": -0.12, "heat": 0.8}]],
		[[0.0, 0, {"hp": -10, "sp": -18, "cp": -30, "hy": 0.08, "la": 176, "ra": 176, "lo": 12, "ro": 12, "le": 56, "re": 56, "jaw": 40, "lz": 0.12, "rz": -0.12, "heat": 1.0}],
			[0.1, 1, {"hp": 24, "sp": 28, "cp": 40, "hy": -0.3, "hz": 0.12, "la": 66, "ra": 66, "lo": 4, "ro": 4, "le": 6, "re": 6, "dp": 8, "jaw": 30, "lz": 0.24, "rz": -0.16, "heat": 0.4}],
			[0.42, 2, {"hp": 26, "sp": 28, "cp": 38, "hy": -0.32, "hz": 0.1, "la": 58, "ra": 58, "lo": 6, "ro": 6, "le": 12, "re": 12, "dp": 0, "jaw": 12, "lz": 0.24, "rz": -0.16}],
			[0.95, 0, {}]]],
	"m_bite": [
		[[0.0, 0, {}], [0.34, 0, {"hp": -4, "cp": -16, "np": -14, "hy": -0.1, "hz": -0.14, "dp": -6, "jaw": 38, "la": -34, "ra": -34, "lo": 34, "ro": 34, "le": 78, "re": 78, "rz": -0.14, "ear": 30, "heat": 0.6}]],
		[[0.0, 0, {"cp": -14, "hy": -0.12, "hz": -0.12, "jaw": 46, "la": -30, "ra": -30, "lo": 34, "ro": 34, "le": 78, "re": 78, "rz": -0.14}],
			[0.08, 1, {"hp": 24, "sp": 14, "cp": 18, "np": 26, "hy": -0.18, "hz": 0.36, "dp": 4, "jaw": 44, "la": -50, "ra": -50, "lo": 30, "ro": 30, "le": 60, "re": 60, "lz": 0.42, "rz": -0.12}],
			[0.13, 1, {"hp": 24, "sp": 14, "cp": 18, "np": 26, "hy": -0.18, "hz": 0.38, "dp": 8, "jaw": -12, "la": -50, "ra": -50, "lo": 30, "ro": 30, "le": 60, "re": 60, "lz": 0.42, "rz": -0.12}],
			[0.22, 0, {"hp": 20, "sp": 12, "cp": 14, "np": 20, "hy": -0.16, "hz": 0.3, "dw": 26, "dr": 20, "jaw": -12, "la": -30, "ra": -30, "le": 60, "re": 60, "lz": 0.42}],
			[0.31, 0, {"hp": 18, "sp": 10, "cp": 10, "np": 14, "hy": -0.14, "hz": 0.2, "dw": -26, "dr": -20, "jaw": -12, "la": -20, "ra": -20, "le": 50, "re": 50, "lz": 0.3}],
			[0.62, 0, {}]]],
	"m_lunge": [ # gathered, and gone
		[[0.0, 0, {}], [0.3, 0, {"hp": 34, "sp": 16, "cp": 6, "hy": -0.36, "hz": -0.2, "dp": -6, "jaw": 20, "la": 46, "ra": 46, "lo": 26, "ro": 26, "le": 26, "re": 26, "lz": -0.04, "rz": -0.26, "ear": 40, "heat": 0.8, "tp": 30}],
			[0.7, 0, {"hp": 38, "sp": 18, "cp": 4, "hy": -0.4, "hz": -0.26, "dp": -8, "jaw": 34, "la": 50, "ra": 50, "lo": 28, "ro": 28, "le": 30, "re": 30, "lz": -0.04, "rz": -0.26, "ear": 40, "heat": 1.0, "tp": 40}]],
		[[0.0, 0, {"hp": 38, "sp": 18, "cp": 4, "hy": -0.4, "hz": -0.2, "jaw": 40, "la": 50, "ra": 50, "le": 30, "re": 30, "rz": -0.26}],
			[0.1, 1, {"hp": 48, "sp": 4, "cp": -8, "hy": 0.32, "hz": 0.1, "dp": -4, "jaw": 50, "la": 138, "ra": 138, "lo": 30, "ro": 30, "le": 26, "re": 26, "ly": 0.3, "ry": 0.36, "lz": -0.5, "rz": -0.62, "lp": 40, "rp": 50}],
			[0.34, 0, {"hp": 40, "sp": 10, "cp": 4, "hy": 0.26, "hz": 0.1, "dp": 2, "jaw": 50, "la": 112, "ra": 112, "lo": 16, "ro": 16, "le": 20, "re": 20, "ly": 0.34, "ry": 0.4, "lz": 0.1, "rz": -0.1, "lp": 10, "rp": 20}],
			[0.46, 1, {"hp": 44, "sp": 22, "cp": 20, "hy": -0.36, "hz": 0.1, "dp": 0, "jaw": -8, "la": 60, "ra": 60, "lo": 22, "ro": 22, "le": 34, "re": 34, "lz": 0.24, "rz": -0.06}],
			[0.95, 0, {}]]],
	"m_howl": [ # its head thrown back, and its whole chest in it
		[[0.0, 0, {}], [0.3, 0, {"hp": -6, "sp": -14, "cp": -22, "dp": -58, "jaw": 44, "la": -20, "ra": -20, "lo": 46, "ro": 46, "le": 64, "re": 64, "hy": 0.02, "heat": 0.7}]],
		[[0.0, 0, {"hp": -6, "sp": -14, "cp": -22, "dp": -58, "jaw": 44, "la": -20, "ra": -20, "lo": 46, "ro": 46, "le": 64, "re": 64, "heat": 0.7}],
			[0.1, 0, {"hp": -4, "sp": -10, "cp": -14, "dp": -50, "jaw": 30, "la": -14, "ra": -14, "lo": 42, "ro": 42, "le": 70, "re": 70, "heat": 0.5}],
			[0.2, 0, {"hp": -6, "sp": -14, "cp": -22, "dp": -58, "jaw": 46, "la": -20, "ra": -20, "lo": 46, "ro": 46, "le": 64, "re": 64, "heat": 0.7}], "loop"]],
	"m_roar": [ # at you
		[[0.0, 0, {}], [0.4, 0, {"hp": -4, "sp": -10, "cp": -20, "dp": -20, "jaw": 6, "la": -26, "ra": -26, "lo": 38, "ro": 38, "le": 70, "re": 70, "hz": -0.1, "heat": 0.4}],
			[0.62, 1, {"hp": 14, "sp": 12, "cp": 8, "np": 14, "dp": -4, "jaw": 54, "la": -38, "ra": -38, "lo": 58, "ro": 58, "le": 44, "re": 44, "hz": 0.12, "hy": -0.12, "lx": 0.12, "rx": 0.12, "ear": 50, "heat": 1.2}],
			[1.5, 0, {"hp": 14, "sp": 12, "cp": 10, "np": 14, "dp": -6, "dw": 10, "jaw": 50, "la": -38, "ra": -38, "lo": 60, "ro": 60, "le": 46, "re": 46, "hz": 0.12, "hy": -0.13, "lx": 0.12, "rx": 0.12, "ear": 50, "heat": 1.2}],
			[2.4, 0, {"hp": 12, "sp": 10, "cp": 8, "np": 12, "dp": -4, "dw": -10, "jaw": 44, "la": -34, "ra": -34, "lo": 54, "ro": 54, "le": 50, "re": 50, "hz": 0.1, "hy": -0.1, "lx": 0.12, "rx": 0.12, "ear": 50, "heat": 0.9}]],
		[[0.0, 0, {"cp": 6, "jaw": 30, "lo": 40, "ro": 40, "le": 50, "re": 50}], [0.5, 0, {}]]],
	"m_sink": [ # giddy: what it ran into was harder than it was
		[[0.0, 0, {}]],
		[[0.0, 0, {"hp": 16, "sp": 16, "cp": 14, "cr": 8, "hy": -0.16, "hx": 0.05, "dp": 34, "dr": 16, "dw": 14, "jaw": 24, "la": 10, "ra": 24, "lo": 8, "ro": 20, "le": 14, "re": 40, "lx": 0.1, "rx": 0.06}],
			[0.5, 0, {"hp": 18, "sp": 16, "cp": 18, "cr": -10, "hy": -0.2, "hx": -0.06, "dp": 40, "dr": -18, "dw": -16, "jaw": 30, "la": 4, "ra": 14, "lo": 14, "ro": 10, "le": 10, "re": 30, "lx": 0.1, "rx": 0.06}],
			[1.0, 0, {"hp": 16, "sp": 16, "cp": 14, "cr": 8, "hy": -0.16, "hx": 0.05, "dp": 34, "dr": 16, "dw": 14, "jaw": 24, "la": 10, "ra": 24, "lo": 8, "ro": 20, "le": 14, "re": 40, "lx": 0.1, "rx": 0.06}], "loop"]],
	"m_stag": [ # it goes down on its knees
		[[0.0, 0, {}]],
		[[0.0, 0, {}], [0.4, 0, {"hp": 10, "sp": 12, "cp": 18, "hy": -0.16, "dp": 26, "dr": 10, "jaw": 40, "la": 10, "ra": 20, "lo": 20, "ro": 26, "le": 40, "re": 50, "heat": 0.8}], [0.9, 1, {"hp": 14, "sp": 18, "cp": 20, "hy": -0.46, "hz": 0.1, "dp": 34, "dr": -10, "jaw": 30, "la": 30, "ra": 34, "lo": 12, "ro": 12, "le": 10, "re": 10, "lz": -0.2, "rz": -0.5, "lp": 40, "rp": 60, "heat": 0.4}],
			[1.6, 0, {"hp": 10, "sp": 8, "cp": 4, "hy": -0.46, "hz": 0.08, "dp": -14, "dr": 8, "jaw": 48, "la": 10, "ra": 14, "lo": 26, "ro": 26, "le": 20, "re": 20, "lz": -0.2, "rz": -0.5, "lp": 40, "rp": 60, "heat": 1.6}], [2.5, 0, {"hp": 20, "sp": 20, "cp": 22, "hy": -0.5, "hz": 0.1, "dp": 44, "dr": 14, "jaw": 30, "la": 24, "ra": 24, "lo": 10, "ro": 10, "le": 10, "re": 10, "lz": -0.2, "rz": -0.5, "lp": 40, "rp": 60, "heat": 0.0}]]],
	"m_spring": [ # back, out of reach
		[[0.0, 0, {}], [0.12, 0, {"hy": -0.26, "hp": 20, "cp": 10, "la": 20, "ra": 20, "le": 50, "re": 50}]],
		[[0.0, 0, {"hy": -0.26, "hp": 20, "cp": 10, "la": 20, "ra": 20, "le": 50, "re": 50}],
			[0.09, 1, {"hy": 0.26, "hp": -10, "sp": -8, "cp": 14, "ly": 0.32, "ry": 0.26, "lz": 0.42, "rz": 0.22, "la": 60, "ra": 60, "lo": 40, "ro": 40, "le": 40, "re": 40, "jaw": 26}],
			[0.3, 0, {"hy": 0.16, "hp": 4, "cp": 16, "ly": 0.24, "ry": 0.2, "lz": 0.1, "rz": -0.1, "la": 40, "ra": 40, "lo": 50, "ro": 50, "le": 40, "re": 40, "jaw": 20}],
			[0.42, 1, {"hy": -0.24, "hp": 24, "cp": 16, "la": 30, "ra": 30, "lo": 20, "ro": 20, "le": 40, "re": 40, "lz": 0.1, "rz": -0.16}],
			[0.7, 0, {}]]],
	"m_charge": [ # its head down, scraping the ground
		[[0.0, 0, {}], [0.25, 0, {"hp": 22, "sp": 16, "cp": 14, "np": 16, "dp": 22, "hy": -0.16, "la": -30, "ra": -30, "lo": 26, "ro": 26, "le": 40, "re": 40, "rz": -0.2, "ry": 0.0, "heat": 0.6}],
			[0.45, 0, {"hp": 24, "sp": 16, "cp": 14, "np": 18, "dp": 26, "hy": -0.18, "la": -34, "ra": -34, "lo": 28, "ro": 28, "le": 40, "re": 40, "rz": 0.16, "ry": 0.16, "heat": 0.8}],
			[0.6, 1, {"hp": 24, "sp": 16, "cp": 14, "np": 18, "dp": 26, "hy": -0.18, "la": -34, "ra": -34, "lo": 28, "ro": 28, "le": 40, "re": 40, "rz": -0.42, "heat": 1.0}],
			[0.85, 0, {"hp": 26, "sp": 18, "cp": 14, "np": 18, "dp": 28, "hy": -0.2, "hz": -0.1, "la": -40, "ra": -40, "lo": 30, "ro": 30, "le": 44, "re": 44, "rz": -0.3, "lz": 0.1, "heat": 1.2}]],
		[[0.0, 0, {"hp": 22, "sp": 16, "cp": 12, "np": 20, "dp": 24, "hy": -0.1, "la": -20, "ra": -20, "lo": 24, "ro": 24, "le": 60, "re": 60, "jaw": 16, "heat": 1.0}]]],
	"m_gore": [ # the horn or the snout, up and through
		[[0.0, 0, {}], [0.4, 0, {"hp": 20, "sp": 18, "cp": 20, "np": 20, "dp": 40, "hy": -0.22, "hz": -0.1, "cw": 16, "la": -20, "ra": -20, "lo": 30, "ro": 30, "le": 40, "re": 40, "lz": 0.1, "rz": -0.2, "heat": 0.7}]],
		[[0.0, 0, {"hp": 22, "sp": 20, "cp": 20, "np": 20, "dp": 44, "hy": -0.24, "cw": 16, "lz": 0.1, "rz": -0.2, "lo": 30, "ro": 30, "le": 40, "re": 40}],
			[0.1, 1, {"hp": -4, "sp": -12, "cp": -14, "np": -16, "dp": -46, "dr": 16, "cw": -20, "hy": 0.04, "hz": 0.24, "la": -40, "ra": -40, "lo": 40, "ro": 40, "le": 30, "re": 30, "lz": 0.36, "rz": -0.16, "jaw": 30}],
			[0.3, 2, {"hp": -6, "sp": -12, "cp": -14, "dp": -40, "dr": 18, "cw": -24, "hz": 0.2, "lo": 40, "ro": 40, "le": 30, "re": 30, "lz": 0.36, "rz": -0.16, "jaw": 20}],
			[0.8, 0, {}]]],
	"m_swell": [ # every valve open
		[[0.0, 0, {}], [0.5, 0, {"hp": 14, "sp": 16, "cp": 22, "dp": 26, "hy": -0.18, "la": 40, "ra": 40, "lo": -4, "ro": -4, "le": 100, "re": 100, "lx": 0.08, "rx": 0.08, "heat": 0.8}],
			[0.9, 0, {"hp": 16, "sp": 18, "cp": 26, "dp": 30, "hy": -0.22, "la": 44, "ra": 44, "lo": -8, "ro": -8, "le": 112, "re": 112, "lx": 0.08, "rx": 0.08, "heat": 1.5}]],
		[[0.0, 0, {"hp": 16, "sp": 18, "cp": 26, "dp": 30, "hy": -0.22, "la": 44, "ra": 44, "le": 112, "re": 112, "lx": 0.08, "rx": 0.08, "heat": 1.6}],
			[0.12, 1, {"hp": -4, "sp": -14, "cp": -24, "dp": -40, "hy": 0.02, "la": -30, "ra": -30, "lo": 62, "ro": 62, "le": 40, "re": 40, "lx": 0.1, "rx": 0.1, "jaw": 46, "heat": 1.6}],
			[0.7, 0, {"hp": 6, "sp": 6, "cp": 4, "dp": 4, "hy": -0.1, "la": -6, "ra": -6, "lo": 34, "ro": 34, "le": 34, "re": 34, "lx": 0.1, "rx": 0.1, "jaw": 30, "heat": 0.4}],
			[1.1, 0, {"hp": 12, "sp": 12, "cp": 12, "dp": 14, "hy": -0.14, "la": 6, "ra": 6, "lo": 16, "ro": 16, "le": 20, "re": 20, "lx": 0.1, "rx": 0.1, "jaw": 26}],
			[1.6, 0, {"hp": 9, "sp": 8, "cp": 6, "dp": 8, "hy": -0.12, "la": 2, "ra": 2, "lo": 22, "ro": 22, "le": 24, "re": 24, "lx": 0.1, "rx": 0.1, "jaw": 34}],
			[2.1, 0, {"hp": 12, "sp": 12, "cp": 12, "dp": 14, "hy": -0.14, "la": 6, "ra": 6, "lo": 16, "ro": 16, "le": 20, "re": 20, "lx": 0.1, "rx": 0.1, "jaw": 26}]]],
	"m_throw": [
		[[0.0, 0, {}], [0.22, 0, {"hp": 10, "cp": 12, "cw": 14, "ra": -14, "ro": 14, "re": 34, "dp": -4, "hy": -0.08, "jaw": 20}],
			[0.58, 0, {"hp": -6, "sp": -10, "cp": -18, "cw": -46, "sw": -14, "cr": -12, "ra": 120, "ro": 44, "re": 104, "la": 84, "lo": 10, "le": 16, "dp": -6, "jaw": 30, "hz": -0.1, "lz": 0.24, "rz": -0.18, "heat": 0.7}]],
		[[0.0, 0, {"hp": -6, "sp": -10, "cp": -18, "cw": -48, "sw": -14, "cr": -12, "ra": 124, "ro": 44, "re": 104, "la": 84, "lo": 10, "le": 16, "jaw": 36, "hz": -0.1, "lz": 0.24, "rz": -0.18}],
			[0.1, 1, {"hp": 16, "sp": 14, "cp": 18, "cw": 36, "sw": 14, "ra": 104, "ro": 6, "re": 6, "rw": 30, "la": -40, "lo": 26, "le": 60, "jaw": 44, "hz": 0.18, "hy": -0.1, "lz": 0.34, "rz": -0.2}],
			[0.3, 2, {"hp": 20, "sp": 18, "cp": 24, "cw": 48, "sw": 18, "ra": 40, "ro": -20, "re": 14, "la": -46, "lo": 30, "le": 60, "jaw": 24, "hz": 0.18, "hy": -0.12, "lz": 0.34, "rz": -0.2}],
			[0.7, 0, {}]]],
}
const OF := {
	"boar_bulwark": {
		"idle": [[], [[0.0, 0, {"hp": 6, "cp": 8, "cw": -10, "la": 34, "lo": -8, "le": 34, "lt": 20, "ra": -10, "ro": 16, "re": 50, "lz": 0.1, "rz": -0.12, "hy": -0.05}]]],
		"m_pull": [ # the shield, first
			[[0.0, 0, {}], [0.42, 0, {"hp": 4, "cp": 4, "cw": 34, "sw": 12, "la": 6, "lo": 10, "le": 70, "lt": 20, "ra": 20, "ro": 24, "re": 50, "hy": -0.16, "hz": -0.16, "lz": 0.06, "rz": -0.24, "heat": 0.7}]],
			[[0.0, 0, {"hp": 6, "cp": 6, "cw": 36, "sw": 12, "la": 6, "lo": 10, "le": 70, "lt": 20, "hy": -0.16, "hz": -0.14, "rz": -0.24}],
				[0.09, 1, {"hp": 20, "sp": 12, "cp": 14, "cw": -22, "sw": -10, "la": 78, "lo": -4, "le": 14, "lt": 20, "ra": -30, "ro": 24, "re": 40, "hy": -0.12, "hz": 0.26, "lz": 0.4, "rz": -0.2, "jaw": 30}],
				[0.32, 2, {"hp": 18, "sp": 12, "cp": 12, "cw": -24, "sw": -10, "la": 70, "lo": -4, "le": 20, "lt": 20, "ra": -30, "ro": 24, "re": 40, "hy": -0.12, "hz": 0.22, "lz": 0.4, "rz": -0.2}],
				[0.7, 0, {"hp": 6, "cp": 8, "cw": -10, "la": 34, "lo": -8, "le": 34, "lt": 20}]]],
	},
	"hare_marksman": {
		"idle": [[], [[0.0, 0, {"cp": 4, "ra": 24, "ro": 6, "re": 74, "rt": 10, "la": 30, "le": 40, "lz": 0.08, "rz": -0.1}], [1.3, 0, {"cp": 7, "ra": 26, "ro": 6, "re": 78, "rt": 10, "la": 30, "le": 40, "lz": 0.08, "rz": -0.1, "hy": -0.02}], [2.6, 0, {"cp": 4, "ra": 24, "ro": 6, "re": 74, "rt": 10, "la": 30, "le": 40, "lz": 0.08, "rz": -0.1}], "loop"]],
		"m_cast": [ # its cheek to the stock, and quite still
			[[0.0, 0, {"cp": 4, "ra": 24, "ro": 6, "re": 74}], [0.3, 0, {"hp": 4, "sp": 4, "cp": 4, "cw": -30, "hw": -12, "ra": 42, "ro": 16, "re": 98, "rt": -10, "rw": 10, "la": 80, "le": 20, "dp": 6, "dw": 4, "dr": -16, "hy": -0.14, "lz": 0.2, "rz": -0.2, "lx": 0.04, "rx": 0.06, "ear": 30, "heat": 1.0}]], [[0.0, 0, {}]]],
		"m_sting": [[[0.0, 0, {}]],
			[[0.0, 0, {"hp": 4, "sp": 4, "cp": 4, "cw": -30, "hw": -12, "ra": 42, "ro": 16, "re": 98, "rt": -10, "rw": 10, "la": 80, "le": 20, "dp": 6, "dw": 4, "dr": -16, "hy": -0.14, "lz": 0.2, "rz": -0.2, "ear": 30, "heat": 1.4}],
				[0.05, 1, {"hp": -8, "sp": -8, "cp": -14, "cw": -38, "hw": -14, "ra": 30, "ro": 20, "re": 112, "rt": -10, "rw": 10, "la": 80, "le": 30, "dp": -8, "dr": -10, "hy": -0.1, "hz": -0.08, "lz": 0.2, "rz": -0.24, "ear": 60, "jaw": 20}],
				[0.3, 0, {"hp": 2, "sp": 2, "cp": 2, "cw": -28, "hw": -10, "ra": 40, "ro": 14, "re": 94, "rt": -10, "la": 78, "le": 20, "dp": 4, "dr": -10, "hy": -0.12, "lz": 0.2, "rz": -0.2}], [0.7, 0, {"cp": 4, "ra": 24, "ro": 6, "re": 74}]]],
		"m_gore": [ # the bayonet
			[[0.0, 0, {}], [0.36, 0, {"cw": -40, "sw": -12, "hy": -0.16, "hz": -0.18, "ra": -20, "ro": 20, "re": 90, "la": 60, "le": 60, "lz": 0.14, "rz": -0.24, "jaw": 30, "ear": 60, "heat": 0.6}]],
			[[0.0, 0, {"cw": -42, "sw": -12, "hy": -0.16, "hz": -0.18, "ra": -22, "ro": 20, "re": 92, "lz": 0.14, "rz": -0.24}],
				[0.08, 1, {"hp": 22, "sp": 12, "cp": 8, "cw": 4, "hy": -0.18, "hz": 0.34, "ra": 62, "ro": 4, "re": 24, "la": 90, "lz": 0.5, "rz": -0.3, "jaw": 44, "ear": 60}],
				[0.26, 2, {"hp": 22, "sp": 12, "cp": 8, "cw": 6, "hy": -0.18, "hz": 0.32, "ra": 58, "ro": 4, "re": 30, "la": 90, "lz": 0.5, "rz": -0.3, "jaw": 30, "ear": 60}], [0.62, 0, {"cp": 4, "ra": 24, "ro": 6, "re": 74}]]],
	},
	"badger_engineer": {
		"idle": [[], [[0.0, 0, {"cp": 6, "ra": 16, "re": 40, "la": 6, "lo": 10, "le": 24, "lz": 0.06, "rz": -0.06}]]],
		"m_breath": [
			[[0.0, 0, {}], [0.5, 0, {"hp": 2, "cp": -4, "cw": 20, "ra": 40, "ro": 10, "re": 60, "la": 40, "lo": 6, "le": 60, "hy": -0.08, "jaw": 20, "lz": 0.14, "rz": -0.2, "heat": 1.2}]],
			[[0.0, 0, {"hp": 8, "cp": 8, "cw": 24, "ra": 66, "ro": 6, "re": 28, "la": 60, "lo": 14, "le": 50, "hy": -0.1, "jaw": 44, "lz": 0.2, "rz": -0.24, "heat": 1.4}],
				[0.4, 0, {"hp": 9, "cp": 9, "cw": -20, "ra": 64, "ro": 8, "re": 30, "la": 60, "lo": 14, "le": 50, "hy": -0.1, "jaw": 36, "lz": 0.2, "rz": -0.24, "heat": 1.4}],
				[0.8, 0, {"hp": 8, "cp": 8, "cw": 24, "ra": 66, "ro": 6, "re": 28, "la": 60, "lo": 14, "le": 50, "hy": -0.1, "jaw": 44, "lz": 0.2, "rz": -0.24, "heat": 1.4}], "loop"]],
		"m_paw": [ # at work
			[[0.0, 0, {"hp": 20, "sp": 16, "cp": 14, "dp": 24, "hy": -0.16, "ra": 60, "re": 30, "la": 60, "le": 40, "lz": 0.14, "heat": 0.4}], [0.16, 1, {"hp": 24, "sp": 18, "cp": 18, "dp": 26, "hy": -0.18, "ra": 40, "re": 14, "la": 66, "le": 34, "lz": 0.14, "heat": 1.0}], [0.4, 0, {"hp": 20, "sp": 16, "cp": 14, "dp": 24, "hy": -0.16, "ra": 60, "re": 30, "la": 60, "le": 40, "lz": 0.14, "heat": 0.4}], "loop"],
			[[0.0, 0, {"hp": 14, "sp": 12, "cp": 10, "dp": 10, "hy": -0.1, "ra": 74, "re": 24, "la": 60, "le": 40, "heat": 0.4}], [0.14, 1, {"hp": 16, "sp": 14, "cp": 14, "dp": 12, "hy": -0.12, "ra": 54, "re": 10, "la": 64, "le": 36, "heat": 1.0}], [0.36, 0, {"hp": 14, "sp": 12, "cp": 10, "dp": 10, "hy": -0.1, "ra": 74, "re": 24, "la": 60, "le": 40, "heat": 0.4}], "loop"]],
	},
	"weasel_sapper": {
		"m_slam": [ # up on its hind legs, its arms open, laughing at the fuse
			[[0.0, 0, {}], [0.2, 0, {"up": 1, "hp": -4, "cp": -14, "dp": -40, "la": 30, "ra": 30, "lo": 80, "ro": 80, "le": 30, "re": 30, "jaw": 50, "heat": 1.2}], [0.5, 0, {"up": 1, "hp": -4, "cp": -18, "dp": -50, "dr": 14, "la": 40, "ra": 40, "lo": 92, "ro": 92, "le": 24, "re": 24, "jaw": 54, "heat": 1.6}], [0.8, 0, {"up": 1, "hp": -4, "cp": -18, "dp": -46, "dr": -14, "la": 40, "ra": 40, "lo": 92, "ro": 92, "le": 24, "re": 24, "jaw": 54, "heat": 2.0}]],
			[[0.0, 0, {"up": 1, "cp": -18, "dp": -46, "lo": 92, "ro": 92, "jaw": 54, "heat": 2.0}]]],
	},
	"ox_breacher": {
		"idle": [[], [[0.0, 0, {"hp": 4, "cp": 8, "dp": 6, "la": 4, "ra": 4, "lo": 8, "ro": 8, "le": 16, "re": 16}], [2.2, 0, {"hp": 6, "cp": 10, "dp": 10, "la": 8, "ra": 2, "lo": 10, "ro": 8, "le": 20, "re": 14, "hx": 0.03}], [4.4, 0, {"hp": 4, "cp": 8, "dp": 6, "la": 4, "ra": 4, "lo": 8, "ro": 8, "le": 16, "re": 16}], "loop"]],
	},
	"wolf_reaver": {
		"idle": [[], [[0.0, 0, {"hp": 10, "sp": 6, "cp": 8, "la": 10, "ra": 14, "lo": 16, "ro": 16, "le": 44, "re": 48, "hy": -0.08, "lz": 0.1, "rz": -0.12}], [1.1, 0, {"hp": 12, "sp": 6, "cp": 10, "la": 14, "ra": 10, "lo": 18, "ro": 14, "le": 50, "re": 42, "hy": -0.11, "hx": 0.03, "lz": 0.1, "rz": -0.12}], [2.2, 0, {"hp": 10, "sp": 6, "cp": 8, "la": 10, "ra": 14, "lo": 16, "ro": 16, "le": 44, "re": 48, "hy": -0.08, "lz": 0.1, "rz": -0.12}], "loop"]],
		"m_charge": [ # flat to the ground, both blades back
			[[0.0, 0, {}], [0.3, 0, {"hp": 34, "sp": 14, "cp": 4, "np": -8, "dp": -2, "hy": -0.34, "hz": -0.2, "la": -30, "ra": -30, "lo": 62, "ro": 62, "le": 40, "re": 40, "lz": 0.1, "rz": -0.34, "jaw": 20, "ear": 50, "heat": 0.8, "tp": 40}], [0.7, 0, {"hp": 36, "sp": 16, "cp": 4, "np": -8, "dp": -4, "hy": -0.38, "hz": -0.24, "la": -40, "ra": -40, "lo": 72, "ro": 72, "le": 40, "re": 40, "lz": 0.1, "rz": -0.36, "jaw": 40, "ear": 50, "heat": 1.3, "tp": 50}]],
			[[0.0, 0, {"hp": 34, "sp": 12, "cp": 0, "hy": -0.16, "la": 40, "ra": 40, "lo": 84, "ro": 84, "le": 14, "re": 14, "jaw": 44, "ear": 60, "heat": 1.2, "tp": 50}], [0.12, 0, {"hp": 36, "sp": 12, "cp": 0, "hy": -0.16, "la": 34, "ra": 34, "lo": 96, "ro": 96, "le": 6, "re": 6, "jaw": 44, "ear": 60, "heat": 1.2, "tp": 50}]]],
	},
	"quartermistress": {
		"idle": [[], [[0.0, 0, {"cp": 4, "la": 6, "lo": 6, "le": 22, "ra": 10, "ro": 4, "re": 14}], [2.6, 0, {"cp": 7, "la": 10, "lo": 8, "le": 28, "ra": 14, "ro": 4, "re": 18, "hx": 0.03}], [5.2, 0, {"cp": 4, "la": 6, "lo": 6, "le": 22, "ra": 10, "ro": 4, "re": 14}], "loop"]],
		"m_cast": [ # the arm that is a cannon, levelled
			[[0.0, 0, {}], [0.6, 0, {"cw": 24, "sw": 8, "hw": 8, "hy": -0.1, "ra": 70, "ro": 8, "re": 0, "la": 74, "lo": -22, "le": 62, "lz": 0.1, "rz": -0.16, "dp": 0, "dr": 10, "jaw": 14, "heat": 1.0}]], [[0.0, 0, {}]]],
		"m_sting": [[[0.0, 0, {}]],
			[[0.0, 0, {"cw": 24, "sw": 8, "hw": 8, "hy": -0.1, "ra": 70, "ro": 8, "la": 74, "lo": -22, "le": 62, "lz": 0.1, "rz": -0.16, "heat": 1.4}],
				[0.06, 1, {"cw": -14, "sw": -6, "cp": -18, "hp": -6, "hy": -0.06, "hz": -0.12, "ra": 104, "ro": 12, "re": 16, "la": 40, "lo": 10, "le": 62, "lz": 0.1, "rz": -0.24, "jaw": 44}],
				[0.24, 0, {"cw": 22, "sw": 8, "hw": 8, "hy": -0.1, "ra": 72, "ro": 8, "la": 72, "lo": -20, "le": 62, "lz": 0.1, "rz": -0.2, "jaw": 20, "heat": 1.0}], "loop"]],
		"m_charge": [
			[[0.0, 0, {}], [0.5, 0, {"hp": 30, "sp": 14, "cp": 8, "hy": -0.3, "dp": -6, "la": 40, "ra": 40, "lo": 14, "ro": 14, "le": 30, "re": 30, "rz": -0.2, "jaw": 50, "heat": 1.0}], [0.9, 0, {"hp": 34, "sp": 14, "cp": 8, "hy": -0.34, "hz": -0.12, "dp": -10, "la": 44, "ra": 44, "lo": 14, "ro": 14, "le": 30, "re": 30, "rz": -0.3, "jaw": 54, "heat": 1.4}]],
			[[0.0, 0, {"four": 1, "dp": -4, "jaw": 44, "heat": 1.2}]]],
	},
	"marshal_karrag": {
		"idle": [[], [[0.0, 0, {"cp": 4, "dp": 4, "la": 8, "lo": 10, "le": 30, "ra": 6, "ro": 6, "re": 20}], [3.0, 0, {"cp": 8, "dp": 8, "la": 12, "lo": 12, "le": 36, "ra": 10, "ro": 6, "re": 26, "hx": 0.03}], [6.0, 0, {"cp": 4, "dp": 4, "la": 8, "lo": 10, "le": 30, "ra": 6, "ro": 6, "re": 20}], "loop"]],
		"m_cast": [ # that one
			[[0.0, 0, {}], [0.4, 0, {"cw": -26, "sw": -8, "la": 96, "lo": -14, "le": 6, "ra": -10, "ro": 30, "re": 50, "dp": -8, "jaw": 44, "lz": 0.14, "heat": 0.8}]],
			[[0.0, 0, {"cw": -26, "la": 96, "lo": -14, "le": 6, "ra": -10, "ro": 30, "re": 50, "jaw": 44}], [0.12, 1, {"cw": 10, "cp": 14, "la": 30, "lo": 20, "le": 30, "ra": 10, "ro": 20, "re": 40, "jaw": 20}], [0.6, 0, {}]]],
		"m_breath": [ # the furnace, by way of the mouth
			[[0.0, 0, {}], [0.7, 0, {"hp": -8, "sp": -14, "cp": -20, "cw": 26, "dp": -34, "dw": 34, "jaw": 20, "la": -20, "ra": -20, "lo": 40, "ro": 40, "le": 50, "re": 50, "heat": 1.6}]],
			[[0.0, 0, {"hp": 16, "sp": 14, "cp": 12, "np": 12, "cw": 0, "dp": 10, "jaw": 52, "hy": -0.12, "la": -24, "ra": -24, "lo": 40, "ro": 40, "le": 40, "re": 40, "lx": 0.08, "rx": 0.08, "heat": 1.8}]]],
	},
	"hyena_grenadier": {
		"idle": [[], [[0.0, 0, {"hp": 2, "cp": 0, "np": -18, "ra": 10, "la": 6, "le": 18, "re": 26, "lz": 0.06, "rz": -0.08}], [1.7, 0, {"hp": 5, "cp": 2, "np": -18, "ra": 16, "la": 2, "le": 26, "re": 20, "hx": 0.03, "lz": 0.06, "rz": -0.08}], [3.4, 0, {"hp": 2, "cp": 0, "np": -18, "ra": 10, "la": 6, "le": 18, "re": 26, "lz": 0.06, "rz": -0.08}], "loop"]],
		"m_howl": [ # it laughs, all of it
			[[0.0, 0, {}], [0.2, 0, {"hp": 4, "sp": 6, "cp": 8, "dp": -30, "jaw": 40, "la": 30, "ra": 30, "lo": 6, "ro": 6, "le": 96, "re": 96, "hy": -0.08}]],
			[[0.0, 0, {"hp": 6, "sp": 8, "cp": 12, "dp": -20, "dr": 12, "jaw": 30, "la": 34, "ra": 30, "lo": 4, "ro": 6, "le": 100, "re": 96, "hy": -0.1}],
				[0.07, 0, {"hp": 0, "sp": 0, "cp": -4, "dp": -46, "dr": 14, "jaw": 52, "la": 24, "ra": 20, "lo": 14, "ro": 14, "le": 90, "re": 86, "hy": -0.04}],
				[0.14, 0, {"hp": 6, "sp": 8, "cp": 12, "dp": -22, "dr": -8, "jaw": 30, "la": 34, "ra": 30, "lo": 4, "ro": 6, "le": 100, "re": 96, "hy": -0.1}],
				[0.21, 0, {"hp": 0, "sp": 0, "cp": -4, "dp": -50, "dr": -12, "jaw": 54, "la": 24, "ra": 20, "lo": 14, "ro": 14, "le": 90, "re": 86, "hy": -0.04}],
				[0.28, 0, {"hp": 6, "sp": 8, "cp": 12, "dp": -20, "dr": 12, "jaw": 30, "la": 34, "ra": 30, "lo": 4, "ro": 6, "le": 100, "re": 96, "hy": -0.1}], "loop"]],
	},
}
const MIRROR := {"m_sweep": "m_swipe"} # the same with the other hand

class Clip:
	var times := PackedFloat32Array()
	var ways := PackedByteArray()
	var rows: Array[PackedFloat32Array] = []
	var loop := 0.0
	var used := PackedInt32Array() # the channels any of its keys says anything of

static var _clips := {} # "id|move|w" -> Clip, or null


## What of a body the way it stands says anything of.
static func said(id: String) -> PackedInt32Array:
	var c := _find(id, "idle", false)
	return c.used if c else PackedInt32Array()


static func has(id: String, move: String) -> bool:
	return _find(id, move, true) != null


static func _find(id: String, move: String, warning: bool) -> Clip:
	var key := id + "|" + move + ("<" if warning else ">")
	if _clips.has(key):
		return _clips[key]
	var own: Dictionary = OF.get(id, {})
	var made: Clip = null
	var name: String = move
	var flip := false
	if not own.has(move) and MIRROR.has(move):
		name = MIRROR[move]
		flip = true
	var both: Variant = own.get(name, ALL.get(name))
	if both != null:
		var keys: Array = (both as Array)[0 if warning else 1]
		made = _compile(keys, flip) if not keys.is_empty() else null
	_clips[key] = made
	return made


static func _compile(keys: Array, flip: bool) -> Clip:
	var c := Clip.new()
	for key: Variant in keys:
		if key is String:
			c.loop = c.times[-1]
			continue
		c.times.append(key[0])
		c.ways.append(key[1])
		var row := PackedFloat32Array()
		row.resize(BeastRig.COUNT)
		var pose: Dictionary = key[2]
		for n: String in pose:
			var v := float(pose[n])
			var m := n
			if flip:
				if n in ["la", "lo", "lt", "le", "lw", "lx", "ly", "lz", "lp"]:
					m = "r" + n[1]
				elif n in ["ra", "ro", "rt", "re", "rw", "rx", "ry", "rz", "rp"]:
					m = "l" + n[1]
				elif n in ["hx", "hw", "hr", "sw", "sr", "cw", "cr", "nw", "nr", "dw", "dr", "tw"]:
					v = -v
			row[BeastRig.NAMES[m]] = v
			if not c.used.has(BeastRig.NAMES[m]):
				c.used.append(BeastRig.NAMES[m])
		c.rows.append(row)
	return c


## The pose of a move at a time: a row of BeastRig's channels.
static func sample(id: String, move: String, warning: bool, t: float) -> PackedFloat32Array:
	var c: Clip = _find(id, move, warning) if move != "" else _find(id, "idle", false)
	if c == null:
		var none := PackedFloat32Array()
		none.resize(BeastRig.COUNT)
		return none
	if c.loop > 0.0:
		t = fposmod(t, c.loop)
	var last := c.times.size() - 1
	var out: PackedFloat32Array
	if t >= c.times[last]:
		out = c.rows[last].duplicate()
	else:
		var k := 0
		while c.times[k + 1] <= t:
			k += 1
		var f := (t - c.times[k]) / (c.times[k + 1] - c.times[k])
		match c.ways[k + 1]:
			0: f = f * f * (3.0 - 2.0 * f)
			1: f = f * f
			2: f = 1.0 - (1.0 - f) * (1.0 - f)
		var a := c.rows[k]
		var b := c.rows[k + 1]
		out = PackedFloat32Array()
		out.resize(BeastRig.COUNT)
		for i in c.used:
			out[i] = a[i] + (b[i] - a[i]) * f
	if warning and t > 0.2: # held, it shakes with it
		var shake := sin(t * 57.0) * minf(1.0, (t - 0.2) * 1.6)
		out[BeastRig.CP] += shake * 0.9
		out[BeastRig.LA] += shake * 1.3
		out[BeastRig.RA] -= shake * 1.3
		out[BeastRig.JAW] += shake * 1.6
	return out

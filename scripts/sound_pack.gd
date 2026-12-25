class_name SoundPack
extends Resource
## Every effect the game plays, made ready to start at once: assets/sounds/effects.res, written by
## tools/pack_sounds.py from the .ogg files beside it. An Ogg reads its whole code book each time it is started,
## 0.8 ms of the game's own time for a footstep; these start in 0.03 and are cheaper to mix (LL-127). The .ogg
## files are the originals and stay out of the phone's build (export_presets.cfg).

const FILE := "res://assets/sounds/effects.res"
const ORIGINAL := "res://assets/sounds/%s.ogg"

@export var sounds := {} # name -> AudioStreamWAV
@export var marks := {} # name -> the MD5 of the .ogg it was made from


## The names the game asks for.
static func names() -> Array[String]:
	var all: Array[String] = []
	all.assign(Sfx.NAMES)
	for group: Array in Sfx.VARIANTS.values():
		for n: String in group:
			if not all.has(n):
				all.append(n)
	return all


## What is missing from the pack, or was made from another file than the one there now.
func stale() -> Array[String]:
	var out: Array[String] = []
	for n in names():
		if not sounds.has(n) or (FileAccess.file_exists(ORIGINAL % n) and marks.get(n, "") != FileAccess.get_md5(ORIGINAL % n)):
			out.append(n)
	return out

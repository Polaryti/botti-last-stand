extends Node
## Second half of tools/pack_sounds.py: the effects, as plain samples in the folder given, into one file.

func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var pack := SoundPack.new()
	var bytes := 0
	for n in SoundPack.names():
		var s := AudioStreamWAV.load_from_file("%s/%s.wav" % [folder, n], {"compress/mode": 2})
		if s == null or s.format != AudioStreamWAV.FORMAT_QOA or s.data.is_empty():
			printerr("PACK failed: ", n)
			get_tree().quit(1)
			return
		pack.sounds[n] = s
		pack.marks[n] = FileAccess.get_md5(SoundPack.ORIGINAL % n)
		bytes += s.data.size()
	var err := ResourceSaver.save(pack, SoundPack.FILE)
	print("PACKED %d sounds, %.1f MB%s" % [pack.sounds.size(), bytes / 1048576.0, "" if err == OK else ", NOT SAVED"])
	get_tree().quit(0 if err == OK else 1)

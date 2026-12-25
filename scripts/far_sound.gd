class_name FarSound
extends Node3D
## A sound that stands somewhere on a map and is heard from REACH metres, louder the nearer. An
## AudioStreamPlayer3D changes its own volume every tick, which Godot 4.7 does not survive for ever (LL-105): here it
## is the sound's channel that follows the ear (Sfx.FADING).

const REACH := 45.0
const NEAR_BY := 8.0 # metres within which it is at its loudest
const LOUD := -4.0

var stream: AudioStream
var channel := "Falls"
var _voice: AudioStreamPlayer
var _wait := 0.0


func _ready() -> void:
	Sfx.level(channel, Sfx.HUSH)
	_voice = AudioStreamPlayer.new()
	_voice.stream = stream
	_voice.bus = channel
	add_child(_voice)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.1
	var eye := get_viewport().get_camera_3d()
	var off := eye.global_position.distance_to(global_position) if eye else INF
	if off > REACH:
		if _voice.playing:
			_voice.stop()
		return
	Sfx.level(channel, LOUD - 20.0 * log(maxf(off, NEAR_BY) / NEAR_BY) / log(10.0) + linear_to_db(clampf((REACH - off) / 10.0, 0.001, 1.0)))
	if not _voice.playing:
		_voice.play()

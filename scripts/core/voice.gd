class_name Voice
extends AudioStreamPlayer
## Plays recorded lines. Files are named by a hash of speaker and text (see tools/make_voice.py),
## so an edited line falls silent until it is recorded again and never speaks the old words.

const DIR := "res://assets/audio/voice/"
## The voices have a bus of their own so that Face can hear how loud they are.
const BUS := "Voice"

## True while a recording plays.
static var sounding := false


func _ready() -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	bus = BUS


func _process(_delta: float) -> void:
	sounding = playing


static func path_for(speaker: String, text: String) -> String:
	return DIR + (speaker + "|" + text).sha1_text().left(16) + ".mp3"


func length_of(speaker: String, text: String) -> float:
	var path := path_for(speaker, text)
	return (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 0.0


## Returns the length in seconds, or 0 when the line has no recording.
func say(speaker: String, text: String) -> float:
	stop()
	var path := path_for(speaker, text)
	if not ResourceLoader.exists(path):
		return 0.0
	stream = load(path)
	play()
	return stream.get_length()

class_name Voice
extends AudioStreamPlayer
## Plays recorded lines. Files are named by a hash of speaker and text (see tools/make_voice.py),
## so an edited line falls silent until it is recorded again and never speaks the old words.

const DIR := "res://assets/audio/voice/"


static func path_for(speaker: String, text: String) -> String:
	return DIR + (speaker + "|" + text).sha1_text().left(16) + ".mp3"


## Returns the length in seconds, or 0 when the line has no recording.
func say(speaker: String, text: String) -> float:
	stop()
	var path := path_for(speaker, text)
	if not ResourceLoader.exists(path):
		return 0.0
	stream = load(path)
	play()
	return stream.get_length()

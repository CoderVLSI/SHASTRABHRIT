extends Node
## Autoload. Loads the kanda files, tracks progress and saves it.

const DIR := "res://data/kandas/"
const FILES: Array[String] = ["1_bala", "2_ayodhya", "3_aranya", "4_kishkindha", "5_sundara", "6_yuddha"]
const DELIVERY := "res://data/delivery/"
const SAVE_PATH := "user://progress.json"

var kandas: Array[Dictionary] = []
var scenes: Array[Dictionary] = []
## Index of the furthest scene reached.
var reached := 0
var current := 0
## Off for automated runs, which must not overwrite a player's progress.
var saving := true
## Speaker and words of a line to its moods: [part of the line already spoken, mood] each.
var _acting := {}
var _word := RegEx.create_from_string("[^\\W_]+")


func _ready() -> void:
	for file in FILES:
		var path := DIR + file + ".json"
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			push_error("Story file could not be read: " + path)
			continue
		var kanda: Dictionary = parsed
		kanda["first"] = scenes.size()
		kandas.append(kanda)
		for scene: Dictionary in kanda["scenes"]:
			scene["kanda"] = kanda
			scenes.append(scene)
		_read_acting(DELIVERY + file + ".txt")
	_load()


## The directions the voices were recorded with also say what the face should do.
func _read_acting(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var tag := RegEx.create_from_string("\\[([^\\]]*)\\]")
	for row in FileAccess.get_file_as_string(path).split("\n", false):
		var cut := row.find(" | ")
		if cut < 0:
			continue
		var acted := row.substr(cut + 3)
		var spoken := tag.sub(acted, " ", true)
		var moods: Array = []
		var tags_so_far := 0
		for found in tag.search_all(acted):
			var mood := Face.mood_for(found.get_string(1))
			if mood != "":
				moods.append([float(found.get_start() - tags_so_far) / maxf(1.0, spoken.length()), mood])
			tags_so_far += found.get_string().length()
		_acting[row.left(cut) + "|" + _words(spoken)] = moods


func moods_of(speaker: String, text: String) -> Array:
	return _acting.get(speaker + "|" + _words(text), [])


func _words(text: String) -> String:
	var words: PackedStringArray = []
	for found in _word.search_all(text.to_lower()):
		words.append(found.get_string())
	return " ".join(words)


func index_of(id: String) -> int:
	for i in scenes.size():
		if scenes[i]["id"] == id:
			return i
	return -1


func enter(index: int) -> void:
	current = index
	reached = maxi(reached, index)
	_save()


## "1.26.3" becomes "Bala Kanda, sarga 26, verse 3".
func citation(ref: String) -> String:
	var parts := ref.split(".")
	if parts.size() < 2:
		return ref
	var title := "Kanda " + parts[0]
	for kanda in kandas:
		if int(kanda["number"]) == int(parts[0]):
			title = kanda["title"]
	var text := "%s, sarga %s" % [title, parts[1]]
	return text + (", verse " + parts[2] if parts.size() > 2 else "")


func _save() -> void:
	if not saving:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"current": scenes[current]["id"], "reached": scenes[reached]["id"]}))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data is Dictionary:
		current = maxi(0, index_of(str(data.get("current", ""))))
		reached = maxi(current, index_of(str(data.get("reached", ""))))

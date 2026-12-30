extends Node
## Autoload. Loads the kanda files, tracks progress and saves it.

const DIR := "res://data/kandas/"
const FILES: Array[String] = ["1_bala", "2_ayodhya", "3_aranya", "4_kishkindha", "5_sundara", "6_yuddha"]
const SAVE_PATH := "user://progress.json"

var kandas: Array[Dictionary] = []
var scenes: Array[Dictionary] = []
## Index of the furthest scene reached.
var reached := 0
var current := 0
## Off for automated runs, which must not overwrite a player's progress.
var saving := true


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
	_load()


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

extends Node3D
## A flat arena for trying one fight by hand. Arguments after `--`:
## --scene=<id> --fight=<n>  a fight from the story data instead of the default
## --attack=<name>  --weapons=<a,b>  --end=<end>  --count=<n>  --bot

var _fight: FightController
var _label := Label.new()
var _options := {}


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		_options[parts[0]] = parts[1] if parts.size() > 1 else ""
	_label.position = Vector2(20, 20)
	var layer := CanvasLayer.new()
	layer.add_child(_label)
	add_child(layer)
	_begin()


func _begin() -> void:
	var cast := {}
	var stage := Node3D.new()
	add_child(stage)
	var beat := _beat()
	var specs: Array = beat.get("cast", [{"id": "Rama", "model": "Rama", "at": [0, 10], "face": 180, "weapon": "rama_bow"},
		{"id": "Lakshmana", "model": "Lakshmana", "at": [3, 11], "face": 180, "weapon": "lakshmana_bow"}])
	for spec: Dictionary in specs:
		var actor := Actor.create(spec)
		stage.add_child(actor)
		cast[spec["id"]] = actor
	var player: Actor = cast[beat.get("player", "Rama")]
	var controller := PlayerController.new()
	add_child(controller)
	controller.attach(player)
	_fight = FightController.new()
	add_child(_fight)
	_fight.autoplay(_options.has("bot"))
	_fight.status.connect(func(data: Dictionary) -> void: _label.text = "hp %d\n%s" % [player.hp, JSON.stringify(data, "  ")])
	_fight.line.connect(func(who: String, text: String, ref: String) -> void: print("%s: %s (%s)" % [who, text, ref]))
	_fight.finished.connect(func(result: String) -> void:
		print("finished: ", result)
		_label.text = result + ". Press Interact to fight again.")
	_fight.start(beat, player, cast, stage, controller)
	controller.snap_behind()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _fight.over:
		get_tree().reload_current_scene()
	elif event.is_action_pressed("pause"):
		get_tree().quit()


func _beat() -> Dictionary:
	if _options.has("scene"):
		var number := int(_options.get("fight", "1"))
		for file in DirAccess.get_files_at("res://data/kandas"):
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kandas/" + file))
			for scene: Dictionary in data["scenes"]:
				if scene["id"] != _options["scene"]:
					continue
				for beat: Dictionary in scene["beats"]:
					if beat["type"] == "fight":
						number -= 1
						if number == 0:
							return beat.merged({"cast": scene["cast"], "player": scene["player"]})
	var weapons: Array = Array(String(_options.get("weapons", "bow,gada,sword,fists,agneya,varuna,vayavya,naga,brahma,manava,aindra")).split(","))
	return {"weapons": weapons, "allies": ["Lakshmana"], "end": _options.get("end", "defeat"), "enemies": [
		{"id": "Captain", "name": "Captain", "model": "Indrajit", "scale": 1.3, "count": 1, "hp": 500, "speed": 4, "damage": 8,
			"attack": _options.get("attack", "charge"), "weapon": "sword"},
		{"id": "Troop", "name": "Soldier", "model": "Maricha", "tint": "#5a4038", "count": int(_options.get("count", "4")), "waves": 2, "hp": 40, "speed": 3.6,
			"damage": 5, "attack": "melee", "weapon": "sword"}]}

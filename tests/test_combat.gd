extends SceneTree
## Plays fights with the bot, through the same code the player uses, and checks how each one ends.
##   godot --headless --path . -s tests/test_combat.gd                    every attack, weapon and end type
##   godot --headless --path . -s tests/test_combat.gd -- --kanda=6       every fight in that kanda's file
##   add --scene=<part of a scene id> to narrow a kanda run

const STEP := 60
const SPEED := 30
const LIMIT := 420.0
const DIR := "res://data/kandas/"
const ATTACKS: Array[String] = ["melee", "charge", "ranged", "stone_rain", "dust", "fire_arrows", "serpent_arrows", "tree_throw", "grab"]
const WEAPONS: Array[String] = ["bow", "gada", "fists", "sword", "agneya", "varuna", "vayavya", "naga", "brahma", "manava", "aindra"]
const ENDS: Array[String] = ["defeat", "flee", "survive", "fall", "subdue"]

var failures := 0
var stage: Node3D
var controller: PlayerController
var cast := {}
var tally := {}


func _initialize() -> void:
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = STEP * SPEED
	Engine.max_physics_steps_per_frame = 64
	_run()


func _run() -> void:
	await process_frame
	var ground := StaticBody3D.new()
	var plane := CollisionShape3D.new()
	plane.shape = WorldBoundaryShape3D.new()
	ground.add_child(plane)
	root.add_child(ground)
	stage = Node3D.new()
	root.add_child(stage)
	controller = PlayerController.new()
	root.add_child(controller)
	var kanda := ""
	var scene := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--kanda="):
			kanda = argument.trim_prefix("--kanda=")
		elif argument.begins_with("--scene="):
			scene = argument.trim_prefix("--scene=")
	var began := Time.get_ticks_msec()
	if kanda != "":
		await _play_kanda(kanda, scene)
	else:
		await _play_matrix()
	print("%d failure(s) in %.1f s" % [failures, (Time.get_ticks_msec() - began) / 1000.0])
	quit(1 if failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL  " + what)


func _clear() -> void:
	for child in stage.get_children():
		child.free()
	cast.clear()


func _spawn(spec: Dictionary) -> Actor:
	var actor := Actor.create(spec)
	stage.add_child(actor)
	cast[spec["id"]] = actor
	return actor


## Runs one fight to its end and returns "won", "lost" or "stuck".
func _fight(beat: Dictionary, player: Actor, label: String) -> String:
	var fight := FightController.new()
	root.add_child(fight)
	fight.autoplay(true)
	var outcome := [""]
	var lines := [0]
	var peak := [0]
	var seen := {}
	fight.finished.connect(func(result: String) -> void: outcome[0] = result)
	fight.line.connect(func(_who: String, _text: String, _ref: String) -> void: lines[0] += 1)
	fight.status.connect(func(data: Dictionary) -> void: seen.merge({data["weapon"]: true}))
	var hurt := [0.0]
	player.damaged.connect(func(amount: float) -> void: hurt[0] += amount)
	controller.attach(player)
	fight.start(beat, player, cast, stage, controller)
	var elapsed := 0.0
	while outcome[0] == "" and elapsed < LIMIT:
		await physics_frame
		elapsed += 1.0 / STEP
		peak[0] = maxi(peak[0], fight._standing())
	fight.free()
	await process_frame
	tally = {"time": elapsed, "lines": lines[0], "peak": peak[0], "weapons": seen.keys(), "hurt": hurt[0]}
	_expect(peak[0] <= FightController.ON_SCREEN, "%s: %d enemies at once" % [label, peak[0]])
	_expect(not stage.has_node("Fight"), label + ": the fight left its troops or missiles behind")
	return outcome[0] if outcome[0] != "" else "stuck"


func _check_after(beat: Dictionary, label: String) -> void:
	for enemy: Dictionary in beat["enemies"]:
		if int(enemy.get("count", 1)) != 1 or int(enemy.get("waves", 1)) != 1:
			continue
		var id: String = enemy["id"]
		var here: bool = cast.has(id) and is_instance_valid(cast[id])
		var finisher: Dictionary = beat.get("finisher", {})
		if beat["end"] == "flee" or finisher.get("weapon", "") == "manava" or beat["weapons"] == ["manava"]:
			_expect(not here, "%s: %s should be gone" % [label, id])
			continue
		_expect(here, "%s: %s should stay in the cast" % [label, id])
		if here:
			var actor: Actor = cast[id]
			_expect(actor.is_model_visible(), "%s: %s is still unseen" % [label, id])
			if beat["end"] == "defeat":
				_expect(actor.is_acting("fall"), "%s: %s should lie fallen" % [label, id])
			elif beat["end"] == "subdue":
				_expect(actor.is_acting("kneel"), "%s: %s should kneel" % [label, id])


func _play_matrix() -> void:
	for attack in ATTACKS:
		await _sample("attack " + attack, {"attack": attack}, "defeat", ["bow", "sword"])
	for weapon in WEAPONS:
		await _sample("weapon " + weapon, {"attack": "melee"}, "defeat", [weapon])
		_expect(tally["weapons"] == [weapon], "weapon %s was not the one in use: %s" % [weapon, tally["weapons"]])
	for end in ENDS:
		await _sample("end " + end, {"attack": "ranged", "hp": 900 if end == "fall" else 260}, end, ["bow"])
	await _sample("invisible", {"attack": "stone_rain", "invisible": true}, "defeat", ["bow"])
	await _sample("finisher", {"attack": "charge"}, "defeat", ["bow"], {"finisher": {"weapon": "aindra", "text": "x", "ref": "1.1"}})
	await _sample("held bar", {"attack": "melee"}, "defeat", ["gada"], {"held": "iron_bar"})
	_expect(tally["weapons"] == ["Iron bar"], "the iron bar is not labelled")
	for attack in ATTACKS:
		await _stand_still(attack)
	await _troops()
	await _phases()
	await _timer()
	await _again()
	await _allies()
	await _freed_midway()


func _sample(label: String, enemy: Dictionary, end: String, weapons: Array, extra := {}) -> void:
	var foe := {"id": "Foe", "name": "Foe", "model": "Indrajit", "count": 1, "hp": 200, "speed": 4, "damage": 7, "weapon": "sword"}
	foe.merge(enemy, true)
	var beat := {"type": "fight", "ref": "1.1", "weapons": weapons, "enemies": [foe], "end": end, "seconds": 15 if end == "survive" else null}
	beat.merge(extra, true)
	var result := ""
	for attempt in 3:
		_clear()
		result = await _fight(beat, _spawn({"id": "Rama", "model": "Rama", "at": [0, 8], "face": 180, "weapon": "rama_bow"}), label)
		if result != "lost":
			break
	print("%-24s %-6s %5.0f s  hurt %3.0f" % [label, result, tally["time"], tally["hurt"]])
	_expect(result == "won", label + ": " + result)
	if result == "won":
		_check_after(beat, label)


## Someone who neither moves nor fights must be hurt by every attack.
func _stand_still(attack: String) -> void:
	_clear()
	var player := _spawn({"id": "Rama", "model": "Rama", "at": [0, 8], "weapon": "rama_bow"})
	var hurt := [0.0]
	player.damaged.connect(func(amount: float) -> void: hurt[0] += amount)
	var fight := FightController.new()
	root.add_child(fight)
	controller.attach(player)
	fight.start({"weapons": ["bow"], "end": "defeat", "enemies": [{"id": "Foe", "name": "Foe", "model": "Indrajit", "hp": 200, "speed": 4,
		"damage": 6, "attack": attack, "weapon": "sword"}]}, player, cast, stage, controller)
	for i in STEP * 14:
		await physics_frame
	print("%-24s hurts a still target for %.0f" % [attack, hurt[0]])
	_expect(hurt[0] > 5.0, attack + " did not hurt a still target")
	fight.free()
	await process_frame


func _troops() -> void:
	await _sample("waves", {"count": 8, "waves": 3, "hp": 25, "damage": 4}, "defeat", ["bow", "vayavya", "agneya"])
	_expect(tally["peak"] >= 6, "waves: only %d on screen" % tally["peak"])
	await _sample("troops flee", {"count": 6, "hp": 30, "damage": 4}, "flee", ["gada"])


func _phases() -> void:
	await _sample("phases", {"attack": "charge", "hp": 60}, "defeat", ["brahma", "bow"], {"phases": [
		{"enemy": "Foe", "hp_below": 1.01, "attack": "stone_rain", "invisible": true, "who": "Foe", "text": "a", "ref": "1.1"},
		{"enemy": "Foe", "hp_below": 0.7, "attack": "ranged", "who": "Foe", "text": "b", "ref": "1.1"},
		{"enemy": "Foe", "hp_below": 0.3, "attack": "melee", "who": "Foe", "text": "c", "ref": "1.1"}]})
	_expect(tally["lines"] == 3, "phases: %d of 3 lines spoken" % tally["lines"])


func _timer() -> void:
	_clear()
	var beat := {"weapons": ["fists"], "end": "defeat", "timer": {"seconds": 6, "text": "Dusk"}, "enemies": [
		{"id": "Foe", "name": "Foe", "model": "Indrajit", "count": 1, "hp": 9000, "speed": 3, "damage": 1, "attack": "melee", "weapon": "fists"}]}
	var result := await _fight(beat, _spawn({"id": "Rama", "model": "Rama", "at": [0, 8]}), "timer")
	_expect(result == "lost" and tally["time"] < 12.0, "timer: ended %s after %.0f s" % [result, tally["time"]])


## A beaten enemy named again gets up at full strength, as the same actor.
func _again() -> void:
	var first := {"attack": "melee", "hp": 60}
	await _sample("subdue then again", first, "subdue", ["sword"])
	var foe: Actor = cast.get("Foe")
	var beat := {"weapons": ["sword"], "end": "defeat", "enemies": [
		{"id": "Foe", "name": "Foe", "model": "Indrajit", "hp": 150, "speed": 4, "damage": 3, "attack": "charge", "weapon": "gada"}]}
	var result := await _fight(beat, cast["Rama"], "again")
	_expect(result == "won" and tally["time"] > 3.0, "again: %s after %.1f s" % [result, tally["time"]])
	_expect(cast.get("Foe") == foe and foe.max_hp == 150.0 and foe.weapon == "gada", "again: the same actor did not return")


func _allies() -> void:
	_clear()
	var player := _spawn({"id": "Rama", "model": "Rama", "at": [0, 30], "weapon": "rama_bow"})
	var ally := _spawn({"id": "Lakshmana", "model": "Lakshmana", "at": [2, 4], "weapon": "lakshmana_bow"})
	var fight := FightController.new()
	root.add_child(fight)
	controller.attach(player)
	fight.start({"weapons": ["bow"], "allies": ["Lakshmana"], "end": "defeat", "enemies": [
		{"id": "Foe", "name": "Foe", "model": "Indrajit", "hp": 30, "speed": 0, "damage": 0, "attack": "melee", "weapon": "fists"}]},
		player, cast, stage, controller)
	for i in STEP * 40:
		await physics_frame
	var foe: Actor = cast["Foe"]
	_expect(foe.hp > 0.0 and foe.hp < 10.0, "allies: foe is at %.0f hp" % foe.hp)
	_expect(is_instance_valid(ally), "allies: ally lost")
	fight.free()
	await process_frame


func _freed_midway() -> void:
	for wait: int in [1, 100, 400]:
		_clear()
		var player := _spawn({"id": "Rama", "model": "Rama", "at": [0, 8], "weapon": "rama_bow"})
		var fight := FightController.new()
		root.add_child(fight)
		fight.autoplay(true)
		controller.attach(player)
		fight.start({"weapons": ["bow", "agneya"], "end": "defeat", "enemies": [{"id": "Foe", "name": "Foe", "model": "Maricha", "count": 5,
			"hp": 60, "speed": 4, "damage": 5, "attack": "ranged", "weapon": "rama_bow"}]}, player, cast, stage, controller)
		for i in wait:
			await physics_frame
		fight.free()
		_clear()
		await process_frame


func _play_kanda(number: String, only: String) -> void:
	for file in DirAccess.get_files_at(DIR):
		if not file.begins_with(number + "_"):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + file))
		for scene: Dictionary in data["scenes"]:
			if only == "" or String(scene["id"]).contains(only):
				await _play_scene(scene)


func _play_scene(scene: Dictionary) -> void:
	_clear()
	var specs := {}
	for spec: Dictionary in scene["cast"]:
		_spawn(spec)
		specs[spec["id"]] = spec
	var number := 0
	for beat: Dictionary in scene["beats"]:
		match beat["type"]:
			"enter":
				_spawn(beat["actor"])
				specs[beat["actor"]["id"]] = beat["actor"]
			"exit":
				if cast.has(beat["who"]):
					(cast[beat["who"]] as Actor).free()
					cast.erase(beat["who"])
			"fight":
				number += 1
				var label := "%s #%d" % [scene["id"], number]
				var losses := 0
				var result := ""
				while losses < 4:
					var player: Actor = cast[scene["player"]]
					_check_weapons(player, beat, label)
					result = await _fight(beat, player, label)
					if result != "lost":
						break
					losses += 1
					var ids := cast.keys()
					_clear()
					for id: String in ids:
						if specs.has(id):
							_spawn(specs[id])
				print("%-34s %-6s %5.0f s  hurt %3.0f  lost %d  %s" % [label, result, tally["time"], tally["hurt"], losses, beat["end"]])
				_expect(result == "won", label + ": " + result)
				if result == "won":
					_check_after(beat, label)


## Every weapon the beat allows must show in this player's hand.
func _check_weapons(player: Actor, beat: Dictionary, label: String) -> void:
	var before := player.weapon
	if player.skeleton.find_bone("Grip.R") < 0:
		return
	for weapon: String in beat["weapons"]:
		var shown: String = "rama_bow" if weapon in FightController.BOWS else ("iron_bar" if weapon == "gada" and beat.has("held") else weapon)
		player.equip(shown)
		_expect(weapon == "fists" or not player._held.is_empty(), "%s: %s cannot hold %s" % [label, player.id, weapon])
	player.equip(before)

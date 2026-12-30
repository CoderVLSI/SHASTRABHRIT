class_name Main
extends Node3D
## Runs the story: builds each scene, plays its beats in order, and handles menus.
## User arguments (after `--`): --scene=<id> starts there, --autopilot plays without input.

signal scene_done(id: String)
signal story_done

const REACH := 2.5
const LYING: Array[String] = ["fall", "sleep"]
## Beats that open with a shot of their own.
const SHOWN: Array[String] = ["narration", "say", "anim", "enter", "set", "hold", "move", "exit"]

var autopilot := false
var hud: Hud
var voice: Voice
var world: EnvironmentBuilder
var controller: PlayerController
var player: Actor
var cast := {}
var specs := {}

var _stage := Node3D.new()
var _props := Node3D.new()
var _lens := Camera3D.new()
var _fill := OmniLight3D.new()
var _fight: FightController
var _marker: MeshInstance3D
var _setting := {}
## Raised whenever a scene is abandoned; coroutines from older runs then stop.
var _run := 0
var _playing := false
## The shot being filmed, and the cuts still to come: [seconds, what to do].
var _shot_from := Vector3.ZERO
var _shot_at := Vector3.FORWARD
## How far the walker of the shot being chosen will go.
var _travel := Vector3.ZERO
var _shot_time := 0.0
var _shot_centre := Vector3.ZERO
var _shot_group: Array[Actor] = []
var _cuts: Array[Array] = []
var _shots := 0
## True until the first shot of a scene.
var _opening := false
var _last_speaker := ""
## Who was last turned to whom by a "turn" beat.
var _turned := {}
## The type of the beat after this one.
var _next := ""
## Those who have left the story but are still in the picture; the next cut takes them away.
var _leaving: Array[Actor] = []


func _ready() -> void:
	add_child(_stage)
	add_child(_props)
	add_child(_lens)
	# A soft light beside the lens, so that a face against the sun is not lost.
	_fill.light_energy = 0.0
	_fill.light_specular = 0.0
	_fill.light_color = Color(1.0, 0.95, 0.88)
	_fill.omni_attenuation = 0.6
	_fill.position = Vector3(-0.5, 0.35, 0.2)
	_lens.add_child(_fill)
	_lens.fov = 42.0
	world = EnvironmentBuilder.new()
	world.add_to_group("world")
	add_child(world)
	controller = PlayerController.new()
	add_child(controller)
	voice = Voice.new()
	add_child(voice)
	hud = Hud.new()
	add_child(hud)
	hud.menu_chosen.connect(_on_menu)
	_marker = _make_marker()
	add_child(_marker)
	process_mode = Node.PROCESS_MODE_PAUSABLE

	# Automated runs set autopilot before this node enters the tree, or pass the argument.
	Options.restore(get_viewport())
	var start := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--autopilot":
			autopilot = true
		elif arg.begins_with("--scene="):
			start = arg.trim_prefix("--scene=")
	Story.saving = Story.saving and not autopilot
	if start != "":
		play_from(maxi(0, Story.index_of(start)))
	else:
		_title_screen()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _playing and not get_tree().paused:
		get_viewport().set_input_as_handled()
		_pause()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F11:
		Options.change("fullscreen", get_viewport())


# --- Menus ---

func _title_screen() -> void:
	_abandon()
	world.build("forest", "dawn", "mist")
	_lens.make_current()
	_lens.global_position = Vector3(0, 2.2, 9)
	_lens.look_at(Vector3(-2, 1.6, 0))
	var figure := Actor.create({"id": "Rama", "model": "Rama", "at": [1.7, 3.4], "face": -12, "weapon": "rama_bow"})
	_stage.add_child(figure)
	var entries: Array[Dictionary] = []
	if Story.reached > 0:
		entries.append({"label": "Continue: " + str(Story.scenes[Story.current]["title"]), "action": "play", "value": Story.current})
	entries.append({"label": "Begin the Ramayana", "action": "play", "value": 0, "disabled": Story.scenes.is_empty()})
	entries.append({"label": "Kandas", "action": "kandas"})
	entries.append({"label": "Settings", "action": "settings"})
	entries.append({"label": "Quit", "action": "quit"})
	hud.open_menu("SHASTRABHRIT", "The Ramayana of Valmiki", entries, 0.15)
	hud.fade(0.0, 1.0)


func _pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.open_menu("Paused", str(Story.scenes[Story.current]["title"]), [
		{"label": "Resume", "action": "resume"},
		{"label": "Restart scene", "action": "play", "value": Story.current},
		{"label": "Settings", "action": "settings"},
		{"label": "Title screen", "action": "title"},
	])


func _settings() -> void:
	var entries := Options.entries()
	entries.append({"label": "Back", "action": "pause" if get_tree().paused else "title"})
	hud.open_menu("Settings", "", entries)


func _on_menu(action: String, value: int) -> void:
	match action:
		"play":
			play_from(value)
		"resume":
			hud.close_menu()
			get_tree().paused = false
			controller.enabled = controller.enabled
		"title":
			_title_screen()
		"settings":
			_settings()
		"pause":
			_pause()
		"fullscreen", "graphics":
			Options.change(action, get_viewport())
			_settings()
		"kandas":
			var entries: Array[Dictionary] = []
			for i in Story.kandas.size():
				var kanda := Story.kandas[i]
				entries.append({"label": "%s: %s" % [kanda["title"], kanda["subtitle"]], "action": "scenes", "value": i})
			entries.append({"label": "Back", "action": "title"})
			hud.open_menu("Kandas", "The six books", entries)
		"scenes":
			var kanda := Story.kandas[value]
			var entries: Array[Dictionary] = []
			var first := int(kanda["first"])
			for i in (kanda["scenes"] as Array).size():
				entries.append({"label": Story.scenes[first + i]["title"], "action": "play", "value": first + i})
			entries.append({"label": "Back", "action": "kandas"})
			hud.open_menu(kanda["title"], kanda["subtitle"], entries)
		"quit":
			get_tree().quit()


# --- Scenes ---

func _abandon() -> void:
	_run += 1
	_playing = false
	get_tree().paused = false
	controller.enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	voice.stop()
	_marker.visible = false
	hud.close_menu()
	hud.clear_play()
	_clear_stage()


func _clear_stage() -> void:
	if is_instance_valid(_fight):
		_fight.free()
	_fight = null
	Actor.brawling = false
	controller.enabled = false
	player = null
	_dress_stage([])
	cast.clear()
	specs.clear()
	_leaving.clear()
	_cuts.clear()
	_shot_group.clear()
	for child in _stage.get_children():
		child.free()


func play_from(index: int) -> void:
	_abandon()
	var run := _run
	_playing = true
	while index < Story.scenes.size():
		Story.enter(index)
		await _play_scene(Story.scenes[index], run)
		if run != _run:
			return
		scene_done.emit(Story.scenes[index]["id"])
		index += 1
	story_done.emit()
	_title_screen()


func _play_scene(scene: Dictionary, run: int) -> void:
	await hud.fade(1.0, _time(0.6))
	if run != _run:
		return
	hud.clear_play()
	_clear_stage()
	_setting = {"environment": scene["environment"], "time": scene["time"], "weather": scene["weather"]}
	world.build(_setting["environment"], _setting["time"], _setting["weather"])
	_dress_stage(scene.get("props", []))
	for spec: Dictionary in scene["cast"]:
		_spawn(spec)
	_take_control(cast[scene["player"]])
	_opening = true
	_last_speaker = ""
	_turned.clear()
	_group_shot(_company(player, 9.0, 12), 1.15)
	_opening = true
	var source: Dictionary = scene["source"]
	var sargas := "Sarga %d" % source["from"] if source["from"] == source["to"] else "Sargas %d to %d" % [source["from"], source["to"]]
	await hud.title_card(scene["kanda"]["title"], scene["title"], sargas, _time(4.0))
	if run != _run:
		return
	var beats: Array = scene["beats"]
	var ready := _prepare(beats, 0)
	_group_shot(_first_seen(beats, ready), 1.15)
	_opening = true
	await hud.fade(0.0, _time(0.8))
	for i in beats.size():
		if run != _run:
			return
		_next = beats[i + 1]["type"] if i + 1 < beats.size() else ""
		if i >= ready:
			await _play_beat(beats[i], run)
			if run != _run:
				return
			if beats[i]["type"] == "set":
				ready = _prepare(beats, i + 1)
				_opening = true
				_group_shot(_first_seen(beats, ready), 1.15)
				_opening = true
				await hud.fade(0.0, _time(0.5))
	controller.enabled = false


## Whom to show when the screen lights up: the company of the player, unless the story begins with others
## while the player is far off.
func _first_seen(beats: Array, at: int) -> Array[Actor]:
	if at < beats.size() and beats[at].has("look"):
		var seen := _subjects(beats[at])
		if seen.all(func(a: Actor) -> bool: return _flat_distance(a.global_position, player.global_position) > 9.0):
			return _company(seen[0], 7.0, 8)
	return _company(player, 9.0, 12)


## Does, while the screen is dark, the beats from `at` on that only arrange the stage, so that nobody is seen
## to appear, change or lie down. Returns the index of the first beat left to play.
func _prepare(beats: Array, at: int) -> int:
	while at < beats.size():
		var beat: Dictionary = beats[at]
		var held: bool = beat["type"] == "anim" and (beat["anim"] == "idle" or beat["anim"] in PoseLibrary.HOLDS)
		if not (held or beat["type"] in ["enter", "exit", "dress", "turn"]):
			break
		_show_faces(beat)
		match beat["type"]:
			"enter":
				_enter(beat)
			"exit":
				if cast.has(beat["who"]):
					(cast[beat["who"]] as Actor).free()
					cast.erase(beat["who"])
			"dress":
				_redress(beat)
			"turn":
				_turn(beat)
				(cast[beat["who"]] as Actor).turn_now()
			"anim":
				(cast[beat["who"]] as Actor).play(beat["anim"])
				(cast[beat["who"]] as Actor).settle()
		at += 1
	return at


func _show_faces(beat: Dictionary) -> void:
	for id: String in beat.get("faces", {}):
		if cast.has(id) and (cast[id] as Actor).face:
			(cast[id] as Actor).face.show_mood(beat["faces"][id])


func _enter(beat: Dictionary) -> void:
	var spec: Dictionary = (beat["actor"] as Dictionary).duplicate()
	spec["mood"] = beat.get("faces", {}).get(spec["id"], "calm")
	_spawn(spec)
	_show_faces(beat)


## Whom someone was turned to, or "" for a point, holds until they move or turn again.
func _turn(beat: Dictionary) -> void:
	var turner: Actor = cast[beat["who"]]
	_turned[beat["who"]] = beat["to"] if beat["to"] is String else ""
	if beat["to"] is String:
		turner.face_point((cast[beat["to"]] as Actor).global_position)
		turner.regard = cast[beat["to"]]
	else:
		turner.face_point(Vector3(beat["to"][0], 0, beat["to"][1]))
		turner.regard = null


func _spawn(spec: Dictionary) -> void:
	var actor := Actor.create(spec)
	_stage.add_child(actor)
	cast[spec["id"]] = actor
	specs[spec["id"]] = spec


## The same person in another costume or form, standing where they stood.
func _redress(beat: Dictionary) -> void:
	var id: String = beat["who"]
	var old := cast[id] as Actor
	if not beat.has("model") and not beat.has("scale"):
		# Only what is held or worn on the back changes.
		for key: String in ["weapon", "back", "carry"]:
			if beat.has(key):
				specs[id] = (specs[id] as Dictionary).merged({key: beat[key]}, true)
		if beat.has("weapon"):
			old.equip(str(beat["weapon"]))
		if beat.has("back"):
			old.sling(str(beat["back"]))
		if beat.has("carry"):
			old.bear(beat["carry"])
		if beat.has("blaze"):
			specs[id] = (specs[id] as Dictionary).merged({"blaze": beat["blaze"]}, true)
			old.blaze(beat["blaze"])
		return
	var spec: Dictionary = (specs[id] as Dictionary).duplicate()
	var size_before := float(spec.get("scale", 1.0))
	for key: String in ["model", "scale", "weapon", "back", "carry", "blaze"]:
		if beat.has(key):
			spec[key] = beat[key]
	if old.face:
		spec["mood"] = old.face.mood
	spec["at"] = [old.global_position.x, old.global_position.z]
	spec["y"] = old.global_position.y if old.perched else 0.0
	spec["face"] = rad_to_deg(old.rotation.y)
	old.free()
	_spawn(spec)
	if player == null or not is_instance_valid(player):
		_take_control(cast[id])
	if beat.has("scale") and not autopilot:
		(cast[id] as Actor).grow_from(size_before)


## Story objects that belong to one scene, such as a chariot. Only the player bumps into them: the story
## walks the others where it wants them.
func _dress_stage(props: Array) -> void:
	for child in _props.get_children():
		child.free()
	for spec: Dictionary in props:
		var file := "res://assets/props/%s.glb" % spec["model"]
		var prop: Node3D = (load(file) as PackedScene).instantiate() if ResourceLoader.exists(file) else world.piece_of(spec["model"])
		prop.position = Vector3(spec["at"][0], spec.get("y", 0.0), spec["at"][1])
		prop.rotation_degrees.y = spec.get("face", 0.0)
		prop.scale = Vector3.ONE * float(spec.get("scale", 1.0))
		_props.add_child(prop)
		if spec.has("coat"):
			_recoat(prop, Color.html(spec["coat"]))
		var carved := prop.find_child("Flame", true, false) as Node3D
		if carved:
			# Fire that moves in place of a carved one.
			carved.hide()
			var fire: Node3D = world.piece_of("flames")
			fire.position = carved.position + Vector3.DOWN * 0.08
			fire.scale = Vector3.ONE * 0.6
			prop.add_child(fire)
		if spec.get("solid", spec["model"] != "flames"):
			_make_solid(prop)
		var motion := prop.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if motion and motion.has_animation("Idle"):
			motion.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			motion.play("Idle")


## Gives a horse another coat; its mane, hooves and harness stay as they are.
func _recoat(prop: Node3D, coat: Color) -> void:
	var shade := coat.srgb_to_linear()
	for shape: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		var made := ArrayMesh.new()
		for i in shape.mesh.get_surface_count():
			var arrays := shape.mesh.surface_get_arrays(i)
			var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for j in colours.size():
				var c := colours[j]
				if c.r > 0.22 and c.r < 0.6 and c.g < 0.5 * c.r:
					colours[j] = shade
			arrays[Mesh.ARRAY_COLOR] = colours
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			made.surface_set_material(i, shape.mesh.surface_get_material(i))
		shape.mesh = made


func _make_solid(prop: Node3D) -> void:
	var box := _bounds(prop)
	if box.size.y < 0.7 or box.position.y > 1.2:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	prop.add_child(body)
	# In metres of the world, whatever size the prop is shown at.
	body.top_level = true
	body.global_transform = Transform3D.IDENTITY
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		var part := mesh.get_aabb()
		var shape := CollisionShape3D.new()
		var hull := BoxShape3D.new()
		hull.size = part.size * mesh.global_basis.get_scale() * 0.86
		shape.shape = hull
		shape.transform = Transform3D(mesh.global_basis.orthonormalized(), mesh.global_transform * part.get_center())
		body.add_child(shape)


func _take_control(actor: Actor) -> void:
	player = actor
	controller.attach(actor)
	controller.snap_behind()
	controller.enabled = false


func _time(seconds: float) -> float:
	return 0.01 if autopilot else seconds


func _pause_for(seconds: float) -> void:
	await get_tree().create_timer(_time(seconds), false).timeout


func _name_of(id: String) -> String:
	if cast.has(id) and is_instance_valid(cast[id]):
		return (cast[id] as Actor).display_name
	return id


# --- Beats ---

func _play_beat(beat: Dictionary, run: int) -> void:
	_show_faces(beat)
	match beat["type"]:
		"narration":
			_narrate(beat, _length_of("Narrator", beat["text"]))
			await _line("Narrator", "", beat["text"], beat["ref"], run)
		"say":
			_address(beat, _length_of(beat["who"], beat["text"]))
			await _line(beat["who"], _name_of(beat["who"]), beat["text"], beat["ref"], run)
		"goto":
			await _goto(beat, run)
		"act":
			await _act(beat, run)
		"hold":
			await _hold(beat, run)
		"move":
			var walker: Actor = cast[beat["who"]]
			var goal := _beside(cast[beat["to"]], walker) if beat["to"] is String else Vector3(beat["to"][0], 0, beat["to"][1])
			for other: Actor in cast.values():
				# The player may have stopped on the very spot.
				if beat["to"] is Array and other != walker and not other.is_walking() and not other.action() in LYING \
						and _flat_distance(other.global_position, goal) < 0.55:
					goal = _beside(other, walker)
			_turned.erase(beat["who"])
			walker.perched = false
			if autopilot:
				walker.global_position = goal
			else:
				# A few steps are walked, a longer way is run.
				var speed := float(beat.get("speed", clampf(walker.global_position.distance_to(goal) * 0.5, 1.6, 3.0)))
				walker.walk_to(goal, speed)
				if beat.get("wait", true):
					_travel = (goal - walker.global_position).limit_length(speed * 3.0)
					_group_shot([walker], 1.35)
					_travel = Vector3.ZERO
					await _pause_for(minf(3.0, walker.global_position.distance_to(goal) / speed))
		"turn":
			_turn(beat)
			if autopilot:
				(cast[beat["who"]] as Actor).turn_now()
		"enter":
			_enter(beat)
			if not _next in SHOWN:
				# Let the newcomer be seen before anything else happens.
				_group_shot([cast[beat["actor"]["id"]]], 1.25)
				await _pause_for(1.8)
		"exit":
			if cast.has(beat["who"]):
				var gone: Actor = cast[beat["who"]]
				cast.erase(beat["who"])
				if autopilot:
					gone.queue_free()
				else:
					_leaving.append(gone)
		"anim":
			var doer: Actor = cast[beat["who"]]
			if beat["anim"] == "embrace":
				var held: Actor = null
				for actor in _company(doer, 3.2, 2):
					if actor != doer:
						held = actor
				if held:
					# An embrace already shown from the other's side is not shown twice.
					if held.action() != "embrace" and doer.action() != "embrace":
						await _embrace(doer, held)
					return
			var lay := doer.action() in LYING
			doer.play(beat["anim"])
			if lay and beat["anim"] not in LYING:
				doer.step_down()
			if beat["anim"] == "fall" and not autopilot:
				_step_off_the_fallen(true)
			if beat["anim"] != "idle":
				_opening = false
				var partners: Array[Actor] = [doer]
				for actor in _company(doer, 1.6, 2):
					if actor != doer:
						partners.append(actor)
				_group_shot(partners, 1.1, doer.height if beat["anim"] in LYING else doer.height * 1.5 if beat["anim"] == "leap" else 0.0)
				await _pause_for(clampf(doer.length_of(beat["anim"]), 1.4, 3.6))
		"set":
			await hud.fade(1.0, _time(0.5))
			if run != _run:
				return
			_setting.merge(beat, true)
			world.build(_setting["environment"], _setting["time"], _setting["weather"])
			if beat.has("props") or beat.has("environment"):
				_dress_stage(beat.get("props", []))
			for actor in _leaving:
				if is_instance_valid(actor):
					actor.free()
			_leaving.clear()
			for id: String in beat.get("place", {}):
				(cast[id] as Actor).put(beat["place"][id])
				_turned.erase(id)
			if beat.has("lead"):
				_take_control(cast[beat["lead"]])
			# _play_scene lights the screen again when the stage has been arranged.
		"dress":
			_redress(beat)
		"fight":
			await _play_fight(beat, run)


func _line(speaker: String, shown_as: String, text: String, ref: String, run: int) -> void:
	controller.enabled = false
	var actor := cast.get(speaker) as Actor
	var moods: Array = Story.moods_of(speaker, text).duplicate()
	var seconds := _length_of(speaker, text)
	var gestures := 0
	if actor:
		_feel(actor, moods, 0.02)
		if actor.face:
			actor.face.speaking = true
		_gesture(actor, _shots)
	hud.show_line(shown_as, text, Story.citation(ref))
	if autopilot:
		await get_tree().process_frame
	else:
		var spoken := voice.say(speaker, text)
		var elapsed := 0.0
		# A short guard keeps the press that ended the last beat from skipping this line.
		while run == _run:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			elapsed += get_process_delta_time()
			while not _cuts.is_empty() and elapsed >= float(_cuts[0][0]):
				(_cuts.pop_front()[1] as Callable).call()
			if is_instance_valid(actor) and actor.is_inside_tree():
				_feel(actor, moods, elapsed / seconds)
				if actor.face and elapsed > seconds:
					actor.face.speaking = false
				if elapsed > (gestures + 1) * 4.2 and elapsed < seconds - 2.0:
					gestures += 1
					_gesture(actor, _shots + gestures)
			if elapsed > 0.35 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack")):
				break
			if spoken > 0.0 and elapsed > spoken + 0.5:
				break
	_cuts.clear()
	if is_instance_valid(actor) and actor.face:
		actor.face.speaking = false
		_feel(actor, moods, 1.0)
	if run == _run:
		voice.stop()
		hud.hide_line()


## Seconds a line takes to hear, or about as many to read when it has no recording.
func _length_of(speaker: String, text: String) -> float:
	var spoken := voice.length_of(speaker, text)
	return spoken if spoken > 0.0 else 1.5 + text.length() * 0.062


## Puts on the moods whose place in the line has been reached.
func _feel(actor: Actor, moods: Array, part: float) -> void:
	while not moods.is_empty() and part >= float(moods[0][0]):
		var mood: String = moods.pop_front()[1]
		if actor.face:
			actor.face.show_mood(mood)


## The player moves freely; the others watch them if near. Anyone leaving walks off.
func _free_roam() -> void:
	for actor in _onlookers():
		actor.regard = player if actor != player and _flat_distance(actor.global_position, player.global_position) < 8.0 else null
	for actor in _leaving:
		if is_instance_valid(actor):
			if actor.hp > 0.0 and actor.action() not in LYING:
				var away := actor.global_position - player.global_position
				away.y = 0.0
				actor.walk_to(actor.global_position + (away.normalized() if away.length() > 0.1 else Vector3.FORWARD) * 14.0)
			get_tree().create_timer(5.0, false).timeout.connect(actor.queue_free)
	_leaving.clear()


func _goto(beat: Dictionary, run: int) -> void:
	var goal := Vector3(beat["to"][0], 0, beat["to"][1])
	hud.set_objective(beat["objective"])
	if autopilot:
		player.global_position = goal
		await get_tree().process_frame
	else:
		controller.enabled = true
		_free_roam()
		_marker.global_position = goal
		_marker.visible = true
		while run == _run and _flat_distance(player.global_position, goal) > REACH:
			await get_tree().process_frame
	if run == _run:
		_end_task()


func _act(beat: Dictionary, run: int) -> void:
	hud.set_objective(beat["objective"])
	var target: Actor = cast.get(beat.get("target", ""))
	if not autopilot:
		controller.enabled = true
		_free_roam()
		# Someone lying, sitting or kneeling does not slide about.
		controller.move_scale = 0.0 if player.action() in ["fall", "sleep", "sit", "kneel", "grieve", "pray"] else 1.0
		await get_tree().process_frame
		while run == _run:
			await get_tree().process_frame
			var near := target == null or _flat_distance(player.global_position, target.global_position) < REACH + 0.6
			hud.set_prompt("[E]  " + str(beat["prompt"]) if near else "")
			_marker.visible = target != null and not near
			if target:
				_marker.global_position = target.global_position
			if near and Input.is_action_just_pressed("interact"):
				break
	if run != _run:
		return
	_end_task()
	if target:
		_make_room(player, target)
		player.face_point(target.global_position)
	if target and beat.get("anim", "") == "embrace":
		await _embrace(player, target)
		return
	player.play(beat.get("anim", "speak"))
	var pair: Array[Actor] = [player]
	if target:
		pair.append(target)
		player.regard = target
		target.regard = player
	_group_shot(pair, 1.1, player.height * 1.5 if beat.get("anim", "") == "leap" else 0.0)
	await _pause_for(clampf(player.length_of(beat.get("anim", "speak")), 1.4, 3.4))


## Where `who` stands to touch `other`: by the head of a great bird, otherwise on the side they come from.
func _beside(other: Actor, who: Actor) -> Vector3:
	var spot := Vector3(other.global_position.x, 0.0, other.global_position.z)
	if other.breadth > 0.6:
		var head := other.eyes()
		head.y = 0.0
		var ahead := (head - spot).normalized() if head.distance_to(spot) > 0.2 else Vector3(other.global_basis.z.x, 0, other.global_basis.z.z).normalized()
		return head + ahead * 0.6
	var way := who.global_position - other.global_position
	way.y = 0.0
	return spot + (way.normalized() if way.length() > 0.05 else Vector3.BACK) * 0.5 * (who.height + other.height) / 2.0


## One takes the other in their arms: they step together, hold, and step apart. Whoever sits, kneels or
## lies is held where they are.
func _embrace(one: Actor, other: Actor) -> void:
	_opening = false
	var gap := one.global_position - other.global_position
	gap.y = 0.0
	var way := gap.normalized() if gap.length() > 0.05 else Vector3.BACK
	var size := (one.height + other.height) / 3.8
	var still := other.action() in PoseLibrary.HOLDS
	var near := other.global_position + way * 0.5 * size
	var bird := other.breadth > 0.6
	if bird:
		near = _beside(other, one)
		way = (near - other.global_position).normalized()
	near.y = one.global_position.y
	one.halt()
	other.halt()
	one.face_point(other.global_position)
	one.regard = null
	other.regard = null
	if not still:
		other.face_point(one.global_position)
	one.play("kneel" if other.action() in ["sit", "kneel", "grieve", "fall", "sleep"] else "embrace")
	if not still:
		other.play("embrace")
	if autopilot:
		await get_tree().process_frame
		return
	create_tween().tween_property(one, "global_position", near, 0.8).set_trans(Tween.TRANS_SINE)
	_group_shot([one, other], 0.95, 0.0, way)
	await _pause_for(2.9)
	if is_instance_valid(one) and is_instance_valid(other) and not still:
		near = near + way * 0.7 if bird else other.global_position + way * 1.25 * size
		near.y = one.global_position.y
		create_tween().tween_property(one, "global_position", near, 0.7).set_trans(Tween.TRANS_SINE)
		await _pause_for(0.7)


func _hold(beat: Dictionary, run: int) -> void:
	hud.set_objective(beat["objective"])
	hud.set_prompt("Hold [E]  " + str(beat["prompt"]))
	_group_shot([player], 1.2)
	player.play(beat.get("anim", "bow_draw" if WeaponRack.is_bow(player.weapon) else "idle"))
	var held := 0.0
	var needed := _time(float(beat["seconds"]))
	while run == _run and held < needed:
		await get_tree().process_frame
		if autopilot or Input.is_action_pressed("interact"):
			held += get_process_delta_time()
		else:
			held = maxf(0.0, held - get_process_delta_time() * 0.5)
		hud.set_hold(held / needed)
	if run == _run:
		_end_task()
		# Whoever lay down stays down until the story says that they rise.
		if player.action() not in LYING:
			player.play("idle")


func _end_task() -> void:
	controller.move_scale = 1.0
	controller.enabled = false
	_marker.visible = false
	hud.set_objective("")
	hud.set_prompt("")
	hud.set_hold(-1.0)


func _play_fight(beat: Dictionary, run: int) -> void:
	# Losing respawns everyone as they stood, so remember the stage.
	var snapshot: Array[Dictionary] = []
	var lead := player.id
	for id: String in cast:
		var spec: Dictionary = (specs[id] as Dictionary).duplicate()
		var standing := cast[id] as Actor
		spec["at"] = [standing.global_position.x, standing.global_position.z]
		spec["fallen"] = standing.hp <= 0.0
		spec.erase("y")
		snapshot.append(spec)
	while run == _run:
		hud.set_objective(beat["objective"])
		hud.fight_ui(true)
		_fight = FightController.new()
		Actor.brawling = true
		add_child(_fight)
		_fight.line.connect(_on_fight_line)
		_fight.status.connect(_on_fight_status)
		if autopilot:
			_fight.autoplay(true)
		var outcome := [""]
		_fight.finished.connect(func(result: String) -> void: outcome[0] = result)
		_fight.start(beat, player, cast, world, controller)
		for id: String in cast:
			var fighter := cast[id] as Actor
			fighter.regard = null
			if fighter.face and fighter.hp > 0.0 and (fighter == player or id in beat.get("allies", [])):
				fighter.face.show_mood("resolve")
		controller.enabled = true
		controller.snap_behind()
		while run == _run and outcome[0] == "":
			await get_tree().process_frame
		if run != _run:
			return
		Actor.brawling = false
		_fight.queue_free()
		_fight = null
		_end_task()
		hud.fight_ui(false)
		hud.hide_line()
		if outcome[0] == "won":
			# Enemies who first appeared in this fight stay on stage for later beats.
			for enemy: Dictionary in beat["enemies"]:
				if cast.has(enemy["id"]) and not specs.has(enemy["id"]):
					specs[enemy["id"]] = enemy
			break
		await hud.title_card("", "The text does not end here", "Try again", _time(2.5))
		if run != _run:
			return
		_clear_stage()
		for spec in snapshot:
			_spawn(spec)
			if spec["fallen"]:
				(cast[spec["id"]] as Actor).play("fall")
		_take_control(cast[lead])
	if run == _run:
		_step_off_the_fallen()
	if beat.has("finisher") and run == _run:
		var finisher: Dictionary = beat["finisher"]
		_narrate(finisher, _length_of("Narrator", finisher["text"]))
		await _line("Narrator", "", finisher["text"], finisher["ref"], run)


## No one is left standing on a body when a fight ends, or `walking` clear when someone falls in the story.
func _step_off_the_fallen(walking := false) -> void:
	for standing: Actor in cast.values():
		if standing.hp <= 0.0 or standing.action() in LYING or standing.perched:
			continue
		for fallen: Actor in cast.values():
			if fallen == standing or fallen.action() != "fall":
				continue
			# They fall on their backs.
			var along := fallen.global_basis.z.normalized() * 0.5 * fallen.height
			var feet := fallen.global_position + along
			var head := fallen.global_position - along
			var here := standing.global_position
			feet.y = here.y
			head.y = here.y
			var nearest := Geometry3D.get_closest_point_to_segment(here, feet, head)
			var room := standing.radius + 0.3 * fallen.height
			if here.distance_to(nearest) >= room:
				continue
			var away := here - nearest
			if away.length() < 0.05:
				away = (head - feet).cross(Vector3.UP)
			var clear := nearest + away.normalized() * room
			if walking:
				if standing.action() == "" and not standing.is_walking():
					standing.walk_to(clear, 2.0)
				continue
			standing.move_and_collide(clear - here)
			standing.face_point(nearest)
			standing.turn_now()


func _on_fight_status(data: Dictionary) -> void:
	hud.fight_status(data)
	if is_instance_valid(player):
		hud.set_health(player.hp / maxf(1.0, player.max_hp))


func _on_fight_line(who: String, text: String, ref: String) -> void:
	var run := _run
	hud.show_line(_name_of(who), text, Story.citation(ref))
	var spoken := 0.0 if autopilot else voice.say(who, text)
	await _pause_for(maxf(spoken, 2.0 + text.length() * 0.045))
	# Another line may have replaced this one meanwhile.
	if run == _run and is_instance_valid(_fight):
		hud.hide_line_if(text)


# --- Staging ---

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Everyone a narration is about. The first is the one to see best.
func _subjects(beat: Dictionary) -> Array[Actor]:
	var ids: Array = beat.get("look", [])
	if ids.is_empty():
		var found: Array = []
		for id: String in cast:
			for word: String in [_name_of(id), id]:
				var at := str(beat.get("text", "")).find(word)
				if at >= 0:
					found.append([at, id])
					break
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for pair: Array in found.slice(0, 4):
			ids.append(pair[1])
	var group: Array[Actor] = []
	for id: String in ids:
		if cast.has(id) and not group.has(cast[id]):
			group.append(cast[id])
	return group if not group.is_empty() else _company(player, 7.0, 5)


## Those who stand near one actor, the nearest first, beginning with the actor.
func _company(middle: Actor, reach: float, most: int) -> Array[Actor]:
	var near: Array[Actor] = []
	for actor: Actor in cast.values():
		if _flat_distance(actor.global_position, middle.global_position) <= reach:
			near.append(actor)
	near.sort_custom(func(a: Actor, b: Actor) -> bool:
		return _flat_distance(a.global_position, middle.global_position) < _flat_distance(b.global_position, middle.global_position))
	return near.slice(0, most)


## A narration is a run of shots: those it names together, then the face of each. People who stand
## far apart are not squeezed into one distant picture; they are shown one after another.
func _narrate(beat: Dictionary, seconds: float) -> void:
	_cuts.clear()
	if player == null:
		return
	var named := _subjects(beat)
	var group: Array[Actor] = []
	for actor in named:
		var fits := true
		for other in group:
			fits = fits and _flat_distance(actor.global_position, other.global_position) < 7.0 * maxf(1.0, maxf(actor.height, other.height) / 2.2)
		if fits:
			group.append(actor)
	for actor in _onlookers():
		actor.regard = named[0] if actor != named[0] else (named[1] if named.size() > 1 else null)
	if _opening:
		# The first shot of a scene shows where we are and who is there.
		_opening = false
		var all := _company(named[0], 9.0, 12)
		_group_shot(all if all.size() > group.size() else group, 1.15)
	else:
		_group_shot(group)
	var singles: Array[Actor] = []
	for actor in named:
		if singles.size() < 3 and actor.is_model_visible() and not (named.size() == 1 and group.size() == 1 and seconds < 6.0):
			singles.append(actor)
	var step := maxf(3.4, seconds / (singles.size() + 1.0))
	for i in singles.size():
		if step * (i + 1) < seconds - 2.0:
			_cuts.append([step * (i + 1), _portrait.bind(singles[i], null)])


## Those free to look about: on stage and standing in the story.
func _onlookers() -> Array[Actor]:
	var all: Array[Actor] = []
	for actor: Actor in cast.values():
		all.append(actor)
	return all


## One shot that holds all of `group`, from the side where their faces and nothing else is in the way.
## `headroom` is for a fall or a leap, which needs more than the pose it ends in. `between` is the line
## from one to the other of two who hold each other, to be seen from the side.
func _group_shot(group: Array[Actor], room := 1.0, headroom := 0.0, between := Vector3.ZERO) -> void:
	if group.is_empty():
		return
	if group.size() == 1 and group[0].perched and not group[0].action() in LYING:
		# Up among the leaves there is only room for a near camera.
		_portrait(group[0], null)
		return
	var centre := Vector3.ZERO
	var tallest := 0.0
	for actor in group:
		centre += actor.global_position
		tallest = maxf(tallest, _stature(actor))
	tallest = maxf(tallest, headroom)
	centre /= group.size()
	var lying := group.any(func(a: Actor) -> bool: return a.action() in LYING)
	var radius := 0.0
	for actor in group:
		var half := 0.5 * actor.height if actor.action() in LYING else 0.35 * _stature(actor) / 1.9
		radius = maxf(radius, _flat_distance(actor.global_position, centre) + half)
	var lens := tan(deg_to_rad(_lens.fov * 0.5))
	var away := clampf(maxf(radius / (lens * 1.5) + radius * 0.35, tallest * 1.45) * room, 2.4, maxf(13.0, tallest * 3.0))
	var best := Vector3.ZERO
	var least := INF
	var aim := centre + Vector3.UP * tallest * (0.36 if lying and headroom == 0.0 else 0.56)
	for i in 48:
		var side := Vector3.BACK.rotated(Vector3.UP, TAU * i / 24.0)
		# Under trees there may be a clear view only from lower and nearer.
		var near := i / 24
		var from := centre + side * away * (1.0 - 0.22 * near) + Vector3.UP * minf(tallest * (0.82 - 0.3 * near) + away * 0.05 + (0.8 if lying else 0.0), 7.0)
		var cost := _cost(from, group) + 2.5 * _screened(from, aim) + 0.7 * near + 1.5 * absf(side.dot(between))
		if group[0].action() in LYING:
			# From the side, not over the soles of the feet.
			cost += 1.2 * absf(side.dot(group[0].global_basis.z.normalized()))
		if cost < least:
			least = cost
			best = from
	_aim_lens(best, aim, group)


## Head and shoulders of one actor, seen past the listener's shoulder or from the open side.
func _portrait(actor: Actor, listener: Actor) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var head := _face_of(actor)
	var size := maxf(0.55, actor.height / 1.95)
	if actor.action() in LYING:
		_lying_portrait(actor, head, size)
		return
	var toward := _front_of(actor)
	var apart := INF
	if is_instance_valid(listener) and listener != actor:
		apart = _flat_distance(listener.global_position, actor.global_position)
		toward = listener.global_position - actor.global_position
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.01 else Vector3.BACK
	# In a talk between two the camera stays on one side of the line between them.
	var hand := 1.0
	if listener and str(actor.id) > str(listener.id):
		hand = -1.0
	_shots += 1
	var tries: Array[Array] = []
	for turn: float in [0.45, 0.7, 1.0, 0.2, -0.45, -0.8, 1.4, -1.3, 1.9, -1.8]:
		tries.append([head + toward.rotated(Vector3.UP, turn * hand) * (1.75 if _shots % 2 == 0 else 2.15) * size + Vector3.UP * 0.02 * size,
			(0.0 if turn > 0.0 else (0.35 if listener else 0.05)) + maxf(0.0, absf(turn) - 1.0) * 0.6])
	if listener and apart > 1.2 and apart < 3.6 and _shots % 3 == 1 and absf(head.y - _face_of(listener).y) < 0.45:
		var beside := toward.cross(Vector3.UP) * -hand
		tries.push_front([head + toward * (apart + 1.0) + beside * 0.85 + Vector3.UP * 0.12, -0.3])
	var best := Vector3.ZERO
	var least := INF
	for i in tries.size():
		var cost := _cost(tries[i][0], [actor]) + float(tries[i][1]) + i * 0.04 + 1.5 * _screened(tries[i][0], head)
		if cost < least:
			least = cost
			best = tries[i][0]
	_aim_lens(best, head - Vector3.UP * 0.17 * size, [actor])


## The face of one who lies on the ground, from above and beside.
func _lying_portrait(actor: Actor, head: Vector3, size: float) -> void:
	var best := Vector3.ZERO
	var least := INF
	var body := head - actor.global_position
	body.y = 0.0
	for i in 48:
		var side := Vector3.BACK.rotated(Vector3.UP, TAU * i / 16.0)
		# From above if nothing hangs there, else from lower and nearer.
		var low := i / 16
		var from := head + (side * (1.55 - 0.1 * low) + Vector3.UP * (1.25 - 0.4 * low)) * size
		# From beside the head, not along the legs.
		var cost := 1.5 * absf(side.dot(body.normalized()) - 0.15) + 0.4 * low
		if world.leaf_between(from, head):
			cost += 3.0
		for other: Actor in cast.values():
			if other != actor and other.is_model_visible() and _flat_distance(other.global_position, from) < 0.7 * other.height / 1.9:
				cost += 2.0
		for prop: Node3D in _props.get_children():
			if _bounds(prop).grow(0.2).intersects_segment(from, head):
				cost += 1.0
		if cost < least:
			least = cost
			best = from
	_aim_lens(best, head - body.normalized() * 0.25 * size, [actor])


## How tall someone stands, sits or lies in the pose they are in or going into.
func _stature(actor: Actor) -> float:
	return clampf(_face_of(actor).y - actor.global_position.y + 0.12 * actor.height, 0.5, 30.0)


## Where the face is, or will be when the pose now being taken is reached.
func _face_of(actor: Actor) -> Vector3:
	var now := actor.eyes()
	if not actor.face:
		return now
	var share: float = {"fall": 0.1, "sleep": 0.1, "sit": 0.47, "kneel": 0.64, "grieve": 0.42, "bow_down": 0.75}.get(actor.action(), 0.92)
	var high := actor.global_position.y + actor.height * share
	if absf(now.y - high) < actor.height * 0.2:
		return now
	return Vector3(actor.global_position.x, high, actor.global_position.z) if share > 0.2 else Vector3(now.x, high, now.z)


## The way a face is turned.
func _front_of(actor: Actor) -> Vector3:
	var front := actor.facing if actor.facing != Vector3.ZERO and actor.is_walking() else actor.global_basis.z
	front.y = 0.0
	front = front.normalized()
	if is_instance_valid(actor.regard) and actor.regard.is_inside_tree():
		var aside := actor.regard.global_position - actor.global_position
		aside.y = 0.0
		aside = aside.normalized()
		if aside.dot(front) > -0.2:
			front = (front + aside * 1.5).normalized()
	return front


## How bad a place `from` is to film `group` from.
func _cost(from: Vector3, group: Array[Actor]) -> float:
	var cost := 0.0
	if Vector2(from.x, from.z).length() > 36.0:
		cost += 3.0
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.from = from
	# A camera inside a trunk sees nothing.
	ray.hit_from_inside = true
	var space := get_world_3d().direct_space_state
	# Nor does it hang over a pyre or an altar, in the flames.
	var below := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0, 1)
	var under := space.intersect_ray(below)
	if under and under["position"].y > group[0].global_position.y + 0.7:
		cost += 4.0
	for i in group.size():
		var actor := group[i]
		var weight := 1.0 if i == 0 else 1.0 / group.size()
		var head := _face_of(actor)
		var line := Vector2(head.x - from.x, head.z - from.z)
		var length := line.length()
		var along := line / maxf(length, 0.01)
		# Faces, not backs.
		var front := _front_of(actor)
		cost += weight * 0.75 * (1.0 + Vector2(front.x, front.z).normalized().dot(along))
		for other: Actor in cast.values():
			# One can see over a man on the ground, but not over a great bird.
			if other == actor or not other.is_model_visible() or (other.action() in LYING and other.breadth < 0.6):
				continue
			var offset := Vector2(other.global_position.x - from.x, other.global_position.z - from.z)
			var depth := offset.dot(along)
			# In a picture of two, neither may hide the other.
			var wide := other.span * (1.3 if group.has(other) else 1.0)
			if depth > -wide and depth < length - 0.25 and absf(offset.cross(along)) < wide:
				cost += 1.9 * weight
			if _travel != Vector3.ZERO and i == 0 and not other.is_walking():
				# Nor when the walker is halfway or has arrived, and the camera with them.
				for part: float in [0.5, 1.0]:
					var later := offset - Vector2(_travel.x, _travel.z) * part
					var deep := later.dot(along)
					# The nearer the lens, the more of the picture they fill.
					if deep > 0.0 and deep < length - 0.25 and absf(later.cross(along)) < wide + maxf(0.0, length * 0.6 - deep) * 0.3:
						cost += 1.0
			if other.is_walking():
				# Nor may anyone walk into the camera, or stop in front of it.
				var on := Vector2(other.heading_to().x - from.x, other.heading_to().z - from.z)
				if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, offset, on).length() < wide + 0.5:
					cost += 4.0
				var ahead := on.dot(along)
				if ahead > 0.0 and ahead < length - 0.25 and absf(on.cross(along)) < wide:
					cost += 1.0 * weight
			if offset.length() < wide + 0.35:
				cost += 5.0
			elif _travel != Vector3.ZERO:
				# The camera goes along with a walker, and must not run into anyone on the way.
				var way := Vector2(_travel.x, _travel.z)
				if offset.distance_to(way * clampf(offset.dot(way) / way.length_squared(), 0.0, 1.0)) < wide + 0.7:
					cost += 2.0
			elif i == 0 and depth > 0.0 and depth < length * 0.6 and absf(offset.cross(along)) < depth * 0.95 + wide:
				# A back or shoulder that fills the edge of the picture.
				cost += 0.2 if group.has(other) else 0.7
		for armed: Actor in cast.values():
			if armed.is_model_visible() and armed.global_position.distance_squared_to(from) < 25.0:
				for box in armed.arms():
					if box.grow(0.45).has_point(from):
						cost += 2.0 * weight
					elif box.intersects_segment(from, head):
						cost += (0.5 if armed != actor else 0.3) * weight
		for prop: Node3D in _props.get_children():
			var box := _bounds(prop)
			if box.grow(0.3).has_point(from):
				cost += 4.0
			elif box.size.y > 0.7 and box.intersects_segment(from, head) and not box.grow(0.2).has_point(head):
				cost += 1.5 * weight
		if world.leaf_between(from, head):
			cost += 3.0 * weight
		elif world.leaf_between(from, head + Vector3.DOWN * 0.3 * actor.height):
			cost += 0.8 * weight
		ray.to = head
		if not space.intersect_ray(ray).is_empty():
			cost += 2.0 * weight
	return cost


## How much of the edge of the picture is filled by leaves, a trunk or a wall close before the lens, from 0 to 1.
func _screened(from: Vector3, at: Vector3) -> float:
	var view := Basis.looking_at(at - from)
	var reach := from.distance_to(at) * 0.6
	var high := tan(deg_to_rad(_lens.fov * 0.5)) * 0.8
	var space := get_world_3d().direct_space_state
	var hidden := 0
	for corner: Vector2 in [Vector2(-1.7, 1), Vector2(0, 1), Vector2(1.7, 1), Vector2(-1.7, 0), Vector2(1.7, 0), Vector2(-1.7, -0.5), Vector2(1.7, -0.5)]:
		var to := from + view * Vector3(corner.x * high, corner.y * high, -1.0) * reach
		if world.leaf_between(from, to) or not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
			hidden += 1
	return hidden / 7.0


## The box in the world that a prop fills.
func _bounds(prop: Node3D) -> AABB:
	if not prop.has_meta("box"):
		var whole := AABB()
		for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			var box := mesh.global_transform * mesh.get_aabb()
			whole = box if whole.size == Vector3.ZERO else whole.merge(box)
		prop.set_meta("box", whole)
	return prop.get_meta("box")


## Whom a line is spoken to: the one it names, or the last speaker, or the player, or whoever is nearest.
func _listener_for(speaker: Actor, beat: Dictionary) -> Actor:
	if beat.has("to"):
		return cast.get(beat["to"])
	if cast.has(_turned.get(speaker.id, "")):
		return cast[_turned[speaker.id]]
	var text := " " + str(beat.get("text", ""))
	for id: String in cast:
		if cast[id] == speaker:
			continue
		for word: String in [_name_of(id), id]:
			for before: String in [", ", ". ", "? ", "! ", " O ", " "]:
				var at := text.find(before + word)
				# "Rama, listen" or "Listen, Rama." but not "Rama went".
				if at >= 0 and (before != " " or at == 0) and text.substr(at + before.length() + word.length(), 1) in [",", ".", "!", "?"]:
					return cast[id]
	var last := cast.get(_last_speaker) as Actor
	if last and last != speaker and last.hp > 0.0 and _flat_distance(last.global_position, speaker.global_position) < 9.0:
		return last
	if player != speaker:
		return player
	var nearest: Actor = null
	for actor: Actor in cast.values():
		if actor != speaker and (nearest == null or _flat_distance(actor.global_position, speaker.global_position) < _flat_distance(nearest.global_position, speaker.global_position)):
			nearest = actor
	return nearest


## The player can walk right up to people; before a talk the picture gives them a step of room.
func _make_room(one: Actor, other: Actor) -> void:
	if player != one and player != other:
		return
	var partner := other if player == one else one
	if partner.action() in PoseLibrary.HOLDS:
		return
	var gap := player.global_position - partner.global_position
	gap.y = 0.0
	var least := 0.75 * (player.height + partner.height) / 2.0
	if gap.length() < least and gap.length() > 0.05:
		player.global_position = partner.global_position + Vector3.UP * (player.global_position.y - partner.global_position.y) + gap.normalized() * least


func _address(beat: Dictionary, seconds: float) -> void:
	_cuts.clear()
	_opening = false
	var speaker: Actor = cast.get(beat["who"])
	if speaker == null:
		return
	var listener := _listener_for(speaker, beat)
	_last_speaker = beat["who"]
	if listener:
		if _flat_distance(listener.global_position, speaker.global_position) > 0.5:
			_make_room(speaker, listener)
			# Someone turned away on purpose stays so.
			if not speaker.action() in PoseLibrary.HOLDS and not speaker.is_walking() and _turned.get(speaker.id, "-") != "":
				speaker.face_point(listener.global_position)
			# The player was left facing wherever they last walked.
			if listener == player and not _turned.has(player.id) and not listener.action() in PoseLibrary.HOLDS and not listener.is_walking():
				listener.face_point(speaker.global_position)
		speaker.regard = listener
	for actor in _onlookers():
		if actor != speaker:
			actor.regard = speaker
	_portrait(speaker, listener)
	# In a long speech, see how it is taken.
	if seconds > 8.0 and listener and listener.face and listener.is_model_visible() and not listener.is_walking() \
			and listener.global_basis.z.dot(speaker.global_position - listener.global_position) > 0.0 and _flat_distance(listener.global_position, speaker.global_position) < 9.0:
		_cuts.append([seconds * 0.5, _portrait.bind(listener, speaker)])
		_cuts.append([seconds * 0.5 + 2.4, _portrait.bind(speaker, listener)])


## Speech in the body: a gesture for the mood, then a rest, then another.
func _gesture(speaker: Actor, turn: int) -> void:
	var mood := speaker.face.mood if speaker.face else "calm"
	var ways: Array = {"weep": ["speak_heart"], "sorrow": ["speak_heart", "speak_plead"], "pain": ["speak_heart"], "fear": ["speak_plead", "speak_heart"],
		"anger": ["speak_point", "speak_both"], "scorn": ["speak_point", "speak"], "joy": ["speak_both", "speak"], "surprise": ["speak_both", "speak_heart"],
		"love": ["speak", "speak_heart"], "resolve": ["speak", "speak_both"]}.get(mood, ["speak", "speak_both"])
	speaker.play(ways[turn % ways.size()])


## From here the lens drifts slowly inward, and keeps beside those of `group` who walk.
func _aim_lens(from: Vector3, at: Vector3, group: Array[Actor] = []) -> void:
	controller.enabled = false
	for actor in _leaving:
		if is_instance_valid(actor):
			actor.queue_free()
	_leaving.clear()
	from.y = maxf(from.y, 0.5)
	_shot_from = from
	_shot_at = at
	_shot_time = 0.0
	_fill.omni_range = from.distance_to(at) + 1.5
	_fill.light_energy = 0.7
	_shot_group = group.duplicate()
	_shot_centre = _middle(_shot_group)
	_lens.global_position = from
	_lens.look_at(at)
	_lens.make_current()
	# At a cut no one sees it: bushes give way before the lens and where people stand or stop.
	world.part(from, 1.3)
	for actor: Actor in cast.values():
		if actor.is_model_visible():
			world.part(actor.global_position, 0.5 + actor.span)
			if actor.is_walking():
				world.part(actor.heading_to(), 0.5 + actor.span)


func _middle(group: Array[Actor]) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for actor in group:
		if is_instance_valid(actor):
			sum += actor.global_position
			count += 1
	return sum / maxi(1, count)


func _process(delta: float) -> void:
	if not _playing or not _lens.current:
		_fill.light_energy = 0.0
		return
	_shot_time += delta
	var moved := Vector3.ZERO
	for actor in _shot_group:
		if not is_instance_valid(actor):
			_shot_group.clear()
			break
	if not _shot_group.is_empty():
		moved = _middle(_shot_group) - _shot_centre
		moved.y = 0.0
	var inward := 0.1 * (1.0 - exp(-_shot_time * 0.16))
	_lens.global_position = _shot_from.lerp(_shot_at, inward) + moved
	_lens.look_at(_shot_at + moved)


func _make_marker() -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.9
	mesh.bottom_radius = 0.9
	mesh.height = 5.0
	mesh.cap_top = false
	mesh.cap_bottom = false
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(Hud.GOLD, 0.22)
	mesh.material = material
	var marker := MeshInstance3D.new()
	marker.mesh = mesh
	marker.visible = false
	return marker

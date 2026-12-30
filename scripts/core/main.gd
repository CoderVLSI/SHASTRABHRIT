class_name Main
extends Node3D
## Runs the story: builds each scene, plays its beats in order, and handles menus.
## User arguments (after `--`): --scene=<id> starts there, --autopilot plays without input.

signal scene_done(id: String)
signal story_done

const REACH := 2.5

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
var _fight: FightController
var _marker: MeshInstance3D
var _setting := {}
## Raised whenever a scene is abandoned; coroutines from older runs then stop.
var _run := 0
var _playing := false


func _ready() -> void:
	add_child(_stage)
	add_child(_props)
	add_child(_lens)
	_lens.fov = 42.0
	world = EnvironmentBuilder.new()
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
	controller.enabled = false
	player = null
	_dress_stage([])
	cast.clear()
	specs.clear()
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
	_wide_shot()
	var source: Dictionary = scene["source"]
	var sargas := "Sarga %d" % source["from"] if source["from"] == source["to"] else "Sargas %d to %d" % [source["from"], source["to"]]
	await hud.title_card(scene["kanda"]["title"], scene["title"], sargas, _time(4.0))
	if run != _run:
		return
	await hud.fade(0.0, _time(0.8))
	for beat: Dictionary in scene["beats"]:
		if run != _run:
			return
		await _play_beat(beat, run)
	controller.enabled = false


func _spawn(spec: Dictionary) -> void:
	var actor := Actor.create(spec)
	_stage.add_child(actor)
	cast[spec["id"]] = actor
	specs[spec["id"]] = spec


## The same person in another costume or form, standing where they stood.
func _redress(beat: Dictionary) -> void:
	var id: String = beat["who"]
	var old := cast[id] as Actor
	var spec: Dictionary = (specs[id] as Dictionary).duplicate()
	spec["model"] = beat["model"]
	if beat.has("carry"):
		spec["carry"] = beat["carry"]
	spec["at"] = [old.global_position.x, old.global_position.z]
	spec["face"] = rad_to_deg(old.rotation.y)
	old.free()
	_spawn(spec)
	if player == null or not is_instance_valid(player):
		_take_control(cast[id])


## Story objects that belong to one scene, such as a chariot. They have no collision.
func _dress_stage(props: Array) -> void:
	for child in _props.get_children():
		child.free()
	for spec: Dictionary in props:
		var prop := (load("res://assets/props/%s.glb" % spec["model"]) as PackedScene).instantiate() as Node3D
		prop.position = Vector3(spec["at"][0], spec.get("y", 0.0), spec["at"][1])
		prop.rotation_degrees.y = spec.get("face", 0.0)
		prop.scale = Vector3.ONE * float(spec.get("scale", 1.0))
		_props.add_child(prop)
		var motion := prop.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if motion and motion.has_animation("Idle"):
			motion.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			motion.play("Idle")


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
	match beat["type"]:
		"narration":
			_wide_shot()
			await _line("Narrator", "", beat["text"], beat["ref"], run)
		"say":
			_close_shot(beat["who"])
			await _line(beat["who"], _name_of(beat["who"]), beat["text"], beat["ref"], run)
		"goto":
			await _goto(beat, run)
		"act":
			await _act(beat, run)
		"hold":
			await _hold(beat, run)
		"move":
			var walker: Actor = cast[beat["who"]]
			var goal := Vector3(beat["to"][0], 0, beat["to"][1])
			if autopilot:
				walker.global_position = goal
			else:
				walker.walk_to(goal)
				await _pause_for(minf(3.0, walker.global_position.distance_to(goal) / 3.0))
		"enter":
			_spawn(beat["actor"])
		"exit":
			if cast.has(beat["who"]):
				(cast[beat["who"]] as Actor).queue_free()
				cast.erase(beat["who"])
		"anim":
			(cast[beat["who"]] as Actor).play(beat["anim"])
			_close_shot(beat["who"])
			await _pause_for(1.6)
		"set":
			await hud.fade(1.0, _time(0.5))
			if run != _run:
				return
			_setting.merge(beat, true)
			world.build(_setting["environment"], _setting["time"], _setting["weather"])
			if beat.has("props") or beat.has("environment"):
				_dress_stage(beat.get("props", []))
			await hud.fade(0.0, _time(0.5))
		"dress":
			_redress(beat)
		"fight":
			await _play_fight(beat, run)


func _line(speaker: String, shown_as: String, text: String, ref: String, run: int) -> void:
	controller.enabled = false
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
			if elapsed > 0.35 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack")):
				break
			if spoken > 0.0 and elapsed > spoken + 0.5:
				break
	if run == _run:
		voice.stop()
		hud.hide_line()


func _goto(beat: Dictionary, run: int) -> void:
	var goal := Vector3(beat["to"][0], 0, beat["to"][1])
	hud.set_objective(beat["objective"])
	if autopilot:
		player.global_position = goal
		await get_tree().process_frame
	else:
		controller.enabled = true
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
		player.face_point(target.global_position)
	player.play(beat.get("anim", "speak"))
	await _pause_for(1.4)


func _hold(beat: Dictionary, run: int) -> void:
	hud.set_objective(beat["objective"])
	hud.set_prompt("Hold [E]  " + str(beat["prompt"]))
	_wide_shot()
	player.play(beat.get("anim", "bow_draw"))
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
		player.play("idle")


func _end_task() -> void:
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
		snapshot.append(spec)
	while run == _run:
		hud.set_objective(beat["objective"])
		hud.fight_ui(true)
		_fight = FightController.new()
		add_child(_fight)
		_fight.line.connect(_on_fight_line)
		_fight.status.connect(_on_fight_status)
		if autopilot:
			_fight.autoplay(true)
		var outcome := [""]
		_fight.finished.connect(func(result: String) -> void: outcome[0] = result)
		_fight.start(beat, player, cast, world, controller)
		controller.enabled = true
		controller.snap_behind()
		while run == _run and outcome[0] == "":
			await get_tree().process_frame
		if run != _run:
			return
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
	if beat.has("finisher") and run == _run:
		var finisher: Dictionary = beat["finisher"]
		_wide_shot()
		await _line("Narrator", "", finisher["text"], finisher["ref"], run)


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


func _head_of(actor: Actor) -> Vector3:
	for node in actor.find_children("*", "Skeleton3D", true, false):
		var skeleton := node as Skeleton3D
		var bone := skeleton.find_bone("Head")
		if bone >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	return actor.global_position + Vector3.UP * 1.6


func _wide_shot() -> void:
	if player == null:
		return
	# Look from the open side: opposite the centre of the rest of the cast.
	var centre := player.global_position
	for actor: Actor in cast.values():
		centre += actor.global_position
	centre /= cast.size() + 1
	var spread := 5.0
	for actor: Actor in cast.values():
		spread = maxf(spread, _flat_distance(actor.global_position, centre) + 4.0)
	# A giant needs room: stand far enough back to see over a man's head and up to his.
	var tallest := 1.8
	for actor: Actor in cast.values():
		tallest = maxf(tallest, actor.height)
	spread = maxf(minf(spread, 14.0), minf(tallest * 2.2, 20.0))
	var ahead := centre - player.global_position
	ahead.y = 0.0
	if ahead.length() < 0.5:
		ahead = player.global_basis.z
	# Try a ring of angles, the preferred one first, and keep the one with the clearest view.
	var best := Vector3.ZERO
	var least := INF
	for turn: float in [0.38, -0.38, 0.6, -0.6, 0.2, -0.2, 0.8, -0.8, 1.0, 0.0]:
		var side := ahead.normalized().rotated(Vector3.UP, PI * turn)
		var from := centre + side * spread + Vector3.UP * (1.8 + spread * 0.12)
		var cost := _blocked(from, centre) + absf(turn) * 0.1
		if cost < least:
			least = cost
			best = from
	_aim_lens(best, centre + Vector3.UP * minf(tallest * 0.6, 3.5))


## How much stands close in front of a camera at `from` that looks at `at`.
func _blocked(from: Vector3, at: Vector3) -> float:
	var things: Array[Node3D] = []
	things.assign(cast.values())
	things.append_array(_props.get_children())
	var line := Vector2(at.x - from.x, at.z - from.z)
	var cost := 0.0
	for thing in things:
		var reach := 3.0
		if thing is Actor:
			reach = 0.5 * maxf(1.8, (thing as Actor).height)
		var offset := Vector2(thing.global_position.x - from.x, thing.global_position.z - from.z)
		var along := offset.dot(line.normalized())
		if along > -reach and along < line.length() * 0.55 and absf(offset.cross(line.normalized())) < reach + along * 0.25:
			cost += 1.0
	for actor: Actor in cast.values():
		var toward := Vector2(actor.global_position.x - from.x, actor.global_position.z - from.z)
		# Everyone should be in the picture, and a giant should not turn his back on it.
		if absf(line.angle_to(toward)) > deg_to_rad(32):
			cost += 0.5
		if actor.height > 3.0 and Vector2(actor.global_basis.z.x, actor.global_basis.z.z).dot(toward) > 0.0:
			cost += 0.8
		# All else being equal, see the faces of those the player is with.
		elif actor != player and Vector2(actor.global_basis.z.x, actor.global_basis.z.z).normalized().dot(line.normalized()) > 0.5:
			cost += 0.6 / cast.size()
	# Trunks, pillars and walls: look from the lens to the middle of the group.
	var ray := PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * 1.5)
	ray.collide_with_areas = false
	for actor: Actor in cast.values():
		if actor is CollisionObject3D:
			ray.exclude += [(actor as CollisionObject3D).get_rid()]
	if player is CollisionObject3D:
		ray.exclude += [(player as CollisionObject3D).get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		cost += 1.0
	return cost


func _close_shot(id: String) -> void:
	var speaker: Actor = cast.get(id)
	if speaker == null:
		return
	var head := _head_of(speaker)
	var listener: Actor = player
	if speaker == player:
		listener = null
		for actor: Actor in cast.values():
			if actor != player and (listener == null or _flat_distance(actor.global_position, head) < _flat_distance(listener.global_position, head)):
				listener = actor
	var toward := speaker.global_basis.z
	if listener and _flat_distance(listener.global_position, speaker.global_position) > 0.3:
		speaker.face_point(listener.global_position)
		toward = listener.global_position - speaker.global_position
	toward.y = 0.0
	toward = toward.normalized()
	var size := maxf(1.0, head.y / 1.7)
	_aim_lens(head + toward.rotated(Vector3.UP, 0.5) * 2.7 * size + Vector3.UP * 0.05, head - Vector3.UP * 0.18 * size)
	speaker.play("speak")


func _aim_lens(from: Vector3, at: Vector3) -> void:
	controller.enabled = false
	from.y = maxf(from.y, 0.5)
	_lens.global_position = from
	_lens.look_at(at)
	_lens.make_current()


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

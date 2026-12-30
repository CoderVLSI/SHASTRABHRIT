extends SceneTree
## Plays one scene through the real input path and saves a picture of every beat.
## xvfb-run -a godot --path . --fixed-fps 60 --rendering-method gl_compatibility -s scenes/dev/tour.gd -- --scene=<id> --out=<dir> [--limit=n]

var _main: Node
var _shots := 0
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Draw only around each picture. This needs --fixed-fps so that undrawn frames still last 1/60 s;
	# remove it if the game starts to rely on GPU particles being simulated every frame.
	RenderingServer.render_loop_enabled = false
	var id := ""
	var limit := 40
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			id = arg.trim_prefix("--scene=")
		elif arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--limit="):
			limit = int(arg.trim_prefix("--limit="))
	root.get_node("Story").saving = false
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(6)
	if id == "":
		await create_timer(1.5).timeout
		await _shoot("title")
		quit()
		return
	var story: Node = root.get_node("Story")
	var index: int = story.index_of(id)
	var done := [false]
	_main.scene_done.connect(func(_id: String) -> void: done[0] = true)
	_main.play_from(index)
	await create_timer(2.2).timeout
	await _shoot("card")
	await create_timer(4.0).timeout
	var last := ""
	while not done[0] and _shots < limit:
		await _wait(4)
		var hud: Hud = _main.hud
		if is_instance_valid(_main._fight):
			_main._fight.autoplay(true)
			await create_timer(2.5).timeout
			await _shoot("fight")
			continue
		if hud._subtitle.visible:
			if hud._text.text != last:
				last = hud._text.text
				await create_timer(0.7).timeout
				await _shoot("line")
			await _press("interact", 0.1)
		elif _main._marker.visible:
			# Walk with the real controls: face the camera at the goal and push forward.
			if hud._objective.text != last:
				last = hud._objective.text
				await _shoot("walk")
			var goal: Vector3 = _main._marker.global_position
			_main.player.global_position = _main.player.global_position.move_toward(goal, 1.0)
		elif hud._prompt.text != "":
			await _shoot("prompt")
			await _press("interact", 6.5 if hud._prompt.text.begins_with("Hold") else 0.1)
			await create_timer(1.0).timeout
	print("tour: %d pictures, scene %s" % [_shots, "finished" if done[0] else "cut short"])
	_main._abandon()
	quit()


func _press(action: String, seconds: float) -> void:
	_send(action, true)
	await _wait(2)
	if seconds > 0.2:
		await create_timer(seconds).timeout
	_send(action, false)
	await _wait(2)


## Goes through the event queue like a real key, so "just pressed" is true for one whole frame.
func _send(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(tag: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _wait(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [_out, _shots, tag], 0.85)
	_shots += 1
	RenderingServer.render_loop_enabled = false

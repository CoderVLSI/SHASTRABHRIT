extends SceneTree
## Plays scenes from start to finish on autopilot.
## godot --headless --path . -s tests/test_story.gd -- [--kanda=<id>] [--part=1/3]
## Fails if a scene stalls, or if any story file is missing.

const STALL_SECONDS := 60.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kanda="):
			only = arg.trim_prefix("--kanda=")
	var part := 0
	var parts := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = int(arg.trim_prefix("--part=").get_slice("/", 0)) - 1
			parts = int(arg.get_slice("/", 1))
	var story: Node = root.get_node("Story")
	if story.kandas.size() != 6:
		printerr("FAIL: %d of 6 kandas loaded" % story.kandas.size())
		quit(1)
		return
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.autopilot = true
	root.add_child(main)
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 32
	var failed := 0
	var played := 0
	for i: int in story.scenes.size():
		var scene: Dictionary = story.scenes[i]
		if only != "" and scene["kanda"]["id"] != only:
			continue
		if i % parts != part:
			continue
		var done := [""]
		var listener := func(id: String) -> void: done[0] = id
		main.scene_done.connect(listener)
		var began := Time.get_ticks_msec()
		main.play_from(i)
		while done[0] == "" and Time.get_ticks_msec() - began < STALL_SECONDS * 1000.0:
			await process_frame
		main.scene_done.disconnect(listener)
		played += 1
		var seconds := (Time.get_ticks_msec() - began) / 1000.0
		if done[0] != scene["id"]:
			failed += 1
			printerr("FAIL %s stalled" % scene["id"])
		else:
			print("ok   %-36s %5.1fs" % [scene["id"], seconds])
	main._abandon()
	print("%d scenes played, %d failed" % [played, failed])
	quit(1 if failed or played == 0 else 0)

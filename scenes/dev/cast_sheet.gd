extends SceneTree
## Pictures of characters as the game loads them, eight to a row, holding a pose.
## xvfb-run -a godot --path . --rendering-method gl_compatibility -s scenes/dev/cast_sheet.gd -- --out=<file.png> --anim=speak --models=A,B,C


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var out := ""
	var anim := "idle"
	var place := "battlefield"
	var close := false
	var tonemap := ""
	var models: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--anim="):
			anim = arg.trim_prefix("--anim=")
		elif arg.begins_with("--place="):
			place = arg.trim_prefix("--place=")
		elif arg == "--close":
			close = true
		elif arg.begins_with("--tonemap="):
			tonemap = arg.trim_prefix("--tonemap=")
		elif arg.begins_with("--models="):
			models = arg.trim_prefix("--models=").split(",")
	var stage := Node3D.new()
	root.add_child(stage)
	var world: Node = load("res://scripts/world/environment_builder.gd").new()
	stage.add_child(world)
	world.build(place, "day", "clear")
	for i in models.size():
		var parts := models[i].split(":")
		var spec := {"id": parts[0], "model": parts[0], "at": [(i % 8 - 3.5) * 2.6, -(i / 8) * 4.0], "face": 12}
		if parts.size() > 1:
			spec["weapon"] = parts[1]
		var actor: Node3D = load("res://scripts/actors/actor.gd").create(spec)
		stage.add_child(actor)
		actor.play(anim)
	var lens := Camera3D.new()
	stage.add_child(lens)
	lens.fov = 30
	lens.look_at_from_position(Vector3(0, 5.5, 27), Vector3(0, 2.3, 0))
	if close:
		lens.look_at_from_position(Vector3(-5.2, 2, 14), Vector3(-5.2, 1.1, 0))
	if tonemap != "":  # mode,white,saturation,contrast
		var knobs := tonemap.split_floats(",")
		var env: Environment = world.find_children("*", "WorldEnvironment", true, false)[0].environment
		env.tonemap_mode = int(knobs[0]) as Environment.ToneMapper
		env.tonemap_white = knobs[1]
		env.adjustment_saturation = knobs[2]
		env.adjustment_contrast = knobs[3]
	lens.make_current()
	await create_timer(0.75).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()

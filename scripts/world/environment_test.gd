extends Node3D
## Development viewer. Left/Right change place, T time, Y weather, drag to orbit, wheel to zoom.
## Shots: godot --path . scenes/dev/environment_test.tscn -- --shots=<dir> [--env=a,b] [--time=day] [--weather=clear] [--yaw=0] [--who=Rama] [--from=x,y,z --look=x,y,z]

const WEATHERS: Array[String] = ["clear", "dust", "rain", "storm", "mist"]

var builder := EnvironmentBuilder.new()
var camera := Camera3D.new()
var label := Label.new()
var place := 0
var hour := 1
var sky := 0
var yaw := 0.0
var pitch := 0.16
var distance := 6.0


func _ready() -> void:
	add_child(builder)
	camera.fov = 65.0
	camera.far = 1200.0
	add_child(camera)
	camera.make_current()
	var args := _arguments()
	var figure: PackedScene = load("res://assets/characters/%s.glb" % args.get("who", "Rama"))
	if figure != null:
		var rama := figure.instantiate() as Node3D
		rama.rotation.y = PI
		add_child(rama)
		var player := rama.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player != null and not player.get_animation_list().is_empty():
			player.play(player.get_animation_list()[0])
	if args.has("shots"):
		await _shoot(args)
		get_tree().quit()
		return
	add_child(label)
	_show()


func _arguments() -> Dictionary:
	var out: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			out[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	return out


func _shoot(args: Dictionary) -> void:
	var ids: Array = Array((args["env"] as String).split(",")) if args.has("env") else WorldSets.IDS
	var times: Array = Array((args.get("time", "day") as String).split(","))
	var weathers: Array = Array((args.get("weather", "clear") as String).split(","))
	yaw = deg_to_rad(float(args.get("yaw", "0")))
	pitch = float(args.get("pitch", "0.16"))
	distance = float(args.get("distance", "6"))
	# Drawing costs most of the time without a GPU, so it is off except around a capture. Run with --fixed-fps 60.
	RenderingServer.render_loop_enabled = false
	for id: String in ids:
		for t: String in times:
			for w: String in weathers:
				var began := Time.get_ticks_usec()
				builder.build(id, t, w)
				var took := (Time.get_ticks_usec() - began) / 1000.0
				_frame()
				if args.has("from"):
					camera.position = _vector(args["from"])
					camera.look_at(_vector(args.get("look", "0,1.5,0")))
				RenderingServer.render_loop_enabled = true
				for i in 3:
					await RenderingServer.frame_post_draw
				var triangles := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
				var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				print("%s %s %s: %d ms, %d primitives, %d draws in frame" % [id, t, w, took, triangles, draws])
				get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [args["shots"], id, t, w])
				RenderingServer.render_loop_enabled = false


func _vector(text: String) -> Vector3:
	var n := text.split_floats(",")
	return Vector3(n[0], n[1], n[2])


func _frame() -> void:
	var target := Vector3(0, 1.5, 0)
	camera.position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.look_at(target + Vector3(0, 0.35, 0))


func _show() -> void:
	var began := Time.get_ticks_msec()
	builder.build(WorldSets.IDS[place], WorldLight.TIMES.keys()[hour], WEATHERS[sky])
	label.text = "%s  %s  %s  (%d ms)" % [builder.environment, builder.time, builder.weather, Time.get_ticks_msec() - began]
	_frame()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_RIGHT: place = wrapi(place + 1, 0, WorldSets.IDS.size())
			KEY_LEFT: place = wrapi(place - 1, 0, WorldSets.IDS.size())
			KEY_T: hour = wrapi(hour + 1, 0, 4)
			KEY_Y: sky = wrapi(sky + 1, 0, WEATHERS.size())
			_: return
		_show()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		yaw -= event.relative.x * 0.006
		pitch = clampf(pitch + event.relative.y * 0.005, -0.1, 1.4)
		_frame()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(2.5, distance * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(60.0, distance * 1.1)
		_frame()

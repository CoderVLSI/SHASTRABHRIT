class_name Options
extends RefCounted
## Window and graphics choices, kept apart from the player's progress in the story.

const PATH := "user://options.cfg"
## Name, share of the screen's resolution that the 3D picture is drawn at, edge smoothing.
const GRAPHICS := [["High", 1.0, Viewport.MSAA_2X], ["Medium", 0.77, Viewport.MSAA_2X], ["Low", 0.55, Viewport.MSAA_DISABLED]]

static var fullscreen := true
static var graphics := 0


static func restore(viewport: Viewport) -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		fullscreen = bool(file.get_value("display", "fullscreen", true))
		graphics = clampi(int(file.get_value("display", "graphics", 0)), 0, GRAPHICS.size() - 1)
	apply(viewport)


static func apply(viewport: Viewport) -> void:
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED
	# Inside the editor and in automated runs the window is left as it is.
	if OS.has_feature("template") and DisplayServer.window_get_mode() != wanted:
		DisplayServer.window_set_mode(wanted)
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if graphics > 0 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = GRAPHICS[graphics][1]
	viewport.msaa_3d = GRAPHICS[graphics][2]


static func change(what: String, viewport: Viewport) -> void:
	if what == "fullscreen":
		fullscreen = not fullscreen
	else:
		graphics = (graphics + 1) % GRAPHICS.size()
	apply(viewport)
	var file := ConfigFile.new()
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("display", "graphics", graphics)
	file.save(PATH)


static func entries() -> Array[Dictionary]:
	return [
		{"label": "Full screen: " + ("On" if fullscreen else "Off"), "action": "fullscreen"},
		{"label": "Graphics: " + str(GRAPHICS[graphics][0]), "action": "graphics"},
	]

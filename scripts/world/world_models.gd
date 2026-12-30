class_name WorldModels
extends RefCounted
## The models in assets/world. Keys are "@name", "@name:look" or "@name/Part" for one named piece of a model.

const DIR := "res://assets/world/"

## Model metres to world metres, where the model reads better larger.
const SIZE: Dictionary[String, float] = {
	"shade_tree": 1.3, "slender_tree": 1.35, "banyan": 1.15, "fruit_tree": 1.5, "flowering_tree": 1.35, "ashoka_tree": 1.15,
	"palm": 1.3, "bamboo": 1.15, "shrub": 1.3, "flower_hedge": 1.1, "grass_clump": 1.5, "fern": 1.1, "reed_bed": 1.2, "lotus_cluster": 1.5,
	"boulder": 1.5, "fallen_log": 1.4, "firewood": 1.5, "water_pot": 1.4, "ritual_vessel": 1.5, "river_boat": 1.25, "basket": 1.3,
	"leaf_hut": 1.1, "shabari_hut": 1.1, "oil_lamp": 1.5, "sleeping_mat": 1.1}

## Trees have a light far version, "<name>_far", that takes over at a distance.
const TREES: Array[String] = ["shade_tree", "slender_tree", "banyan", "fruit_tree", "flowering_tree", "ashoka_tree"]
## How much a plant gives in the wind, per metre of height squared.
const SWAY: Dictionary[String, float] = {
	"shade_tree": 0.055, "slender_tree": 0.06, "banyan": 0.035, "fruit_tree": 0.07, "flowering_tree": 0.065, "ashoka_tree": 0.055,
	"palm": 0.07, "bamboo": 0.09, "shimshapa_tree": 0.035, "shrub": 0.28, "flower_hedge": 0.2, "grass_clump": 0.7, "fern": 0.35, "reed_bed": 0.28}
## Metres after which a small thing is not drawn.
const REACH: Dictionary[String, float] = {
	"grass_clump": 42.0, "fern": 48.0, "shrub": 75.0, "flower_hedge": 75.0, "lotus_cluster": 60.0, "reed_bed": 75.0, "water_pot": 60.0,
	"basket": 50.0, "ritual_vessel": 60.0, "oil_lamp": 60.0, "fruit_tray": 50.0, "rice_sack": 50.0, "tree_stump": 70.0, "sleeping_mat": 60.0}

const LOOKS: Dictionary[String, Dictionary] = {
	"gilt": {"gilt": 1.0},
	"ivory": {"gilt": 2.0},
	"yellow": {"bloom": Color(1.0, 0.80, 0.16)},
	"pink": {"bloom": Color(1.0, 0.60, 0.66)},
	"white": {"bloom": Color(1.0, 0.95, 0.78)},
	"deep": {"tint": Color(0.80, 0.88, 0.84)},
	"wine": {"tint": Color(0.80, 0.42, 0.44)},
	"rose": {"tint": Color(1.0, 0.86, 0.78)},
	"cave": {"bare": 1.0},
	"dark": {"tint": Color(0.80, 0.78, 0.80)},
}

var _pieces: Dictionary[String, Array] = {}
var _materials: Dictionary[String, ShaderMaterial] = {}
var _shader: Shader = load("res://assets/shaders/world_model.gdshader")


static func base(key: String) -> String:
	return key.trim_prefix("@").get_slice(":", 0).get_slice("/", 0)


static func size(key: String) -> float:
	return SIZE.get(base(key).trim_suffix("_far"), 1.0)


## Meshes that make up a model, each as [Mesh, Transform3D].
func pieces(key: String) -> Array:
	if not _pieces.has(key):
		var file := base(key)
		var look := key.get_slice(":", 1) if key.contains(":") else ""
		var part := key.get_slice(":", 0).get_slice("/", 1) if key.contains("/") else ""
		var scene := (load(DIR + file + ".glb") as PackedScene).instantiate() as Node3D
		var out: Array = []
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			if part != "" and node.name != part:
				continue
			var at := Transform3D.IDENTITY
			if part == "":
				var up: Node = node
				while up != scene:
					at = (up as Node3D).transform * at
					up = up.get_parent()
			var mesh: Mesh = node.mesh if look == "" else node.mesh.duplicate() as Mesh
			for i in mesh.get_surface_count():
				var old := node.mesh.surface_get_material(i)
				var metal: bool = (old as BaseMaterial3D).metallic > 0.1 if old is BaseMaterial3D else float((old as ShaderMaterial).get_shader_parameter("metal")) > 0.5
				mesh.surface_set_material(i, _material(file, look, metal))
			out.append([mesh, at])
		scene.free()
		_pieces[key] = out
	return _pieces[key]


func _material(file: String, look: String, metal: bool) -> ShaderMaterial:
	var sway: float = SWAY.get(file.trim_suffix("_far"), 0.0)
	var id := "%s/%s/%s" % [sway, look, metal]
	if not _materials.has(id):
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("metal", 1.0 if metal else 0.0)
		m.set_shader_parameter("sway", sway)
		var values: Dictionary = LOOKS.get(look, {})
		for k: String in values:
			m.set_shader_parameter(k, values[k])
		_materials[id] = m
	return _materials[id]


func weather(values: Dictionary) -> void:
	for m: ShaderMaterial in _materials.values():
		for k: String in values:
			m.set_shader_parameter(k, values[k])


## Collider in model metres: Vector2(radius, height), Vector3 box, or null when soft or low.
static func collider(key: String) -> Variant:
	match base(key):
		"shade_tree": return Vector2(0.4, 4.0)
		"slender_tree", "fruit_tree", "flowering_tree", "ashoka_tree": return Vector2(0.3, 4.0)
		"banyan": return Vector2(0.8, 4.0)
		"shimshapa_tree": return Vector2(0.7, 4.0)
		"palm": return Vector2(0.25, 4.0)
		"bamboo": return Vector2(0.7, 3.0)
		"boulder", "mossy_rock": return Vector2(0.95, 1.4)
		"tree_stump": return Vector2(0.5, 0.6)
		"fallen_log": return Vector3(3.2, 0.7, 0.8)
		"leaf_hut", "chitrakuta_shelter": return Vector3(5.6, 3.0, 4.6)
		"shabari_hut": return Vector3(5.0, 3.0, 4.2)
		"hermitage_pavilion", "camp_shelter": return Vector3(7.0, 3.0, 5.4)
		"agastya_hermitage": return Vector3(8.0, 3.0, 6.6)
		"nandigrama_pavilion": return Vector3(7.0, 3.0, 5.4)
		"grove_pavilion", "wedding_mandapa": return Vector3(8.0, 3.0, 6.0)
		"hearth": return Vector2(0.4, 0.6)
		"well": return Vector2(1.1, 1.2)
		"column": return Vector2(0.24, 3.0)
		"market_table": return Vector3(1.6, 0.9, 0.8)
		"wooden_cart": return Vector3(2.0, 1.4, 2.4)
		"throne": return Vector3(0.9, 1.9, 0.9)
		"chest": return Vector3(0.9, 0.6, 0.5)
		"fire_altar", "fire_pit": return Vector3(1.4, 0.7, 1.4)
		"garden_pond": return Vector2(4.4, 1.1)
		"garden_wall": return Vector3(5.4, 2.4, 0.6)
		"courtyard_wall": return Vector3(4.2, 1.5, 0.3)
		"fence": return Vector3(2.4, 1.1, 0.2)
		"cliff_face": return Vector3(10.0, 6.0, 2.4)
		"window_lattice": return Vector3(2.4, 2.0, 0.3)
		"crater": return Vector2(7.0, 0.8)
		"wall_rubble": return Vector2(2.4, 1.0)
		"war_drum": return Vector2(0.45, 0.8)
		"siege_ladder": return Vector3(1.1, 3.0, 1.4)
		"banner": return Vector2(0.08, 2.4)
		"landing_steps": return Vector3(8.0, 2.0, 5.0)
		"royal_chamber": return Vector3(2.6, 0.9, 2.2)
	return null

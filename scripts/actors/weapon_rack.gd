class_name WeaponRack
extends RefCounted
## What each weapon id looks like and which hand holds it.

const DIR := "res://assets/equipment/"
const FILES := {"rama_bow": "Rama_Kodanda", "lakshmana_bow": "Lakshmana_Bow", "gada": "Hanuman_Gada",
	"sword": "Chandrahasa", "spear": "Shakti_Spear", "arrow": "Arrow", "agneya": "Agneyastra", "varuna": "Varunastra",
	"vayavya": "Vayavyastra", "naga": "Nagastra", "brahma": "Brahmastra", "quiver": "Quiver"}
## Position of the string on local X at rest, and how much further it goes at full draw.
const STRING := {"rama_bow": Vector2(0.174, 0.530), "lakshmana_bow": Vector2(0.1486, 0.4526)}

## Whose bows these are: the Kodanda and Lakshmana's bow keep their own colours in these hands only.
const BOW_OWNERS: Array[String] = ["Rama", "YoungRama", "Lakshmana", "YoungLakshmana", "Parashurama"]
## Limb and jewel of the bows other warriors carry.
const BOW_LOOKS: Array[Array] = [
	[Color(0.035, 0.03, 0.035), Color(0.62, 0.05, 0.02)], [Color(0.16, 0.02, 0.02), Color(0.9, 0.45, 0.05)],
	[Color(0.14, 0.065, 0.025), Color(0.1, 0.35, 0.2)], [Color(0.07, 0.08, 0.09), Color(0.5, 0.12, 0.6)]]

static var _bar: Array[Mesh] = []
static var _bow_paint: Dictionary[String, StandardMaterial3D] = {}
static var _axe: Array[Mesh] = []


static func is_bow(weapon: String) -> bool:
	return STRING.has(weapon)


## A bow as the character of this model carries it.
static func suit_bow(bow: Node3D, holder: String) -> void:
	for owner in BOW_OWNERS:
		if holder == owner or holder.trim_prefix(owner) in ["Forest", "Wedding", "Coronation"]:
			return
	var look := absi(hash(holder)) % BOW_LOOKS.size()
	for mesh: MeshInstance3D in bow.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var part := {0: 0, 4: 1}.get(i, -1) as int
			if part < 0:
				continue
			var key := "%d:%d" % [look, part]
			if not _bow_paint.has(key):
				var paint := mesh.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
				paint.albedo_color = BOW_LOOKS[look][part]
				paint.emission_enabled = false
				_bow_paint[key] = paint
			mesh.set_surface_override_material(i, _bow_paint[key])


static func model(weapon: String) -> Node3D:
	if weapon == "iron_bar":
		return _iron_bar()
	if weapon == "parashu":
		return _battle_axe()
	if weapon == "manava" or weapon == "aindra":
		return _glowing_arrow(weapon)
	if not FILES.has(weapon):
		return null
	return (load(DIR + String(FILES[weapon]) + ".glb") as PackedScene).instantiate()


## Manava and Aindra have no model of their own: a plain arrow with a coloured light about the head.
static func _glowing_arrow(weapon: String) -> Node3D:
	var arrow := model("arrow")
	var halo := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.3
	sphere.radial_segments = 12
	sphere.rings = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.95, 0.9, 0.7, 0.55) if weapon == "manava" else Color(1.0, 0.65, 0.2, 0.6)
	sphere.material = material
	halo.mesh = sphere
	halo.position.y = 0.72
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.add_child(halo)
	return arrow


## Parashurama's axe: a long shaft and one broad crescent blade.
static func _battle_axe() -> Node3D:
	if _axe.is_empty():
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.62, 0.65, 0.7)
		steel.metallic = 0.8
		steel.roughness = 0.3
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.27, 0.12, 0.06)
		wood.roughness = 0.6
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.9, 0.62, 0.2)
		gold.metallic = 0.7
		gold.roughness = 0.35
		for size: Vector2 in [Vector2(0.017, 1.15), Vector2(0.027, 0.05)]:
			var rod := CylinderMesh.new()
			rod.top_radius = size.x
			rod.bottom_radius = size.x
			rod.height = size.y
			rod.radial_segments = 10
			rod.rings = 1
			rod.material = wood if _axe.is_empty() else gold
			_axe.append(rod)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		var steps := 10
		for i in steps:
			var ring: Array[Array] = []
			for k in [i, i + 1]:
				var t := float(k) / steps * 2.0 - 1.0
				# The neck by the shaft is thick and short, the edge thin and long.
				ring.append([Vector3(0.0, t * 0.05, 0.016), Vector3(-0.24 + 0.09 * t * t, t * 0.19, 0.0), Vector3(0.0, t * 0.05, -0.016)])
			for side in 2:
				var a: Vector3 = ring[0][side]
				var b: Vector3 = ring[1][side]
				var c: Vector3 = ring[1][side + 1]
				var d: Vector3 = ring[0][side + 1]
				for v: Vector3 in [a, c, b, a, d, c]:
					tool.add_vertex(v)
		tool.generate_normals()
		steel.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.set_material(steel)
		_axe.append(tool.commit())
	var axe := Node3D.new()
	for part: Array in [[0, 0.25], [1, 0.62], [1, 0.78], [1, -0.3], [2, 0.7]]:
		var piece := MeshInstance3D.new()
		piece.mesh = _axe[part[0]]
		piece.position.y = part[1]
		axe.add_child(piece)
	return axe


static func _iron_bar() -> Node3D:
	if _bar.is_empty():
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.13, 0.13, 0.15)
		iron.metallic = 0.7
		iron.roughness = 0.55
		for size: Vector2 in [Vector2(0.03, 1.8), Vector2(0.042, 0.05)]:
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = size.x
			cylinder.bottom_radius = size.x
			cylinder.height = size.y
			cylinder.radial_segments = 12
			cylinder.rings = 1
			cylinder.material = iron
			_bar.append(cylinder)
	var bar := Node3D.new()
	# Gripped a third of the way up, like the mace.
	for at: float in [INF, -0.42, 0.25, 0.75, 1.25]:
		var part := MeshInstance3D.new()
		part.mesh = _bar[0] if at == INF else _bar[1]
		part.position.y = 0.45 if at == INF else at
		bar.add_child(part)
	return bar

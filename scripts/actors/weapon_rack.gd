class_name WeaponRack
extends RefCounted
## What each weapon id looks like and which hand holds it.

const DIR := "res://assets/equipment/"
const FILES := {"rama_bow": "Rama_Kodanda", "lakshmana_bow": "Lakshmana_Bow", "gada": "Hanuman_Gada",
	"sword": "Chandrahasa", "spear": "Shakti_Spear", "arrow": "Arrow", "agneya": "Agneyastra", "varuna": "Varunastra",
	"vayavya": "Vayavyastra", "naga": "Nagastra", "brahma": "Brahmastra", "quiver": "Quiver"}
## Position of the string on local X at rest, and how much further it goes at full draw.
const STRING := {"rama_bow": Vector2(0.174, 0.530), "lakshmana_bow": Vector2(0.1486, 0.4526)}

static var _bar: Array[Mesh] = []


static func is_bow(weapon: String) -> bool:
	return STRING.has(weapon)


static func model(weapon: String) -> Node3D:
	if weapon == "iron_bar":
		return _iron_bar()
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

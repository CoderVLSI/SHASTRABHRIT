class_name WorldProps
extends RefCounted
## Prop library. mesh("name") or mesh("name:variant") returns a cached mesh standing on y = 0, facing +Z.

const P := WorldMesh.Pattern

const PLASTER := Color(0.90, 0.85, 0.74)
const WHITE := Color(0.95, 0.94, 0.90)
const GOLD := Color(0.93, 0.70, 0.27)
const TEAK := Color(0.42, 0.25, 0.14)
const DARKWOOD := Color(0.28, 0.17, 0.10)
const BAMBOO := Color(0.74, 0.60, 0.32)
const THATCH := Color(0.72, 0.56, 0.30)
const MUD := Color(0.66, 0.47, 0.32)
const BRICK := Color(0.68, 0.33, 0.21)
const TILE := Color(0.66, 0.27, 0.16)
const VERMILION := Color(0.78, 0.16, 0.10)
const CORAL := Color(0.88, 0.33, 0.26)
const TEAL := Color(0.08, 0.45, 0.42)
const INDIGO := Color(0.16, 0.20, 0.46)
const PLUM := Color(0.40, 0.10, 0.28)
const STONE := Color(0.62, 0.57, 0.50)
const LAMPLIGHT := Color(1.0, 0.72, 0.32)

var models := WorldModels.new()
var solid: ShaderMaterial
var foliage: ShaderMaterial
var flame: ShaderMaterial
## Set while building the distant version of a prop.
var _plain := false
var _cache: Dictionary[String, ArrayMesh] = {}

# dark, light, blossom, share of blossom, height, spread, trunk
var _trees: Dictionary[String, Array] = {
	"mango": [Color(0.10, 0.27, 0.09), Color(0.38, 0.56, 0.16), Color(0.86, 0.72, 0.30), 0.05, 7.5, 3.4, Color(0.36, 0.25, 0.17)],
	"sala": [Color(0.13, 0.32, 0.12), Color(0.46, 0.62, 0.20), Color(0.95, 0.90, 0.70), 0.12, 10.5, 2.5, Color(0.45, 0.33, 0.23)],
	"ashoka": [Color(0.09, 0.28, 0.12), Color(0.28, 0.48, 0.16), Color(0.95, 0.30, 0.08), 0.52, 7.0, 2.9, Color(0.34, 0.23, 0.17)],
	"ashokagold": [Color(0.12, 0.30, 0.12), Color(0.36, 0.50, 0.16), Color(0.98, 0.66, 0.12), 0.52, 7.0, 2.9, Color(0.34, 0.23, 0.17)],
	"karnikara": [Color(0.20, 0.36, 0.12), Color(0.50, 0.58, 0.18), Color(1.0, 0.80, 0.14), 0.48, 7.0, 2.8, Color(0.42, 0.31, 0.21)],
	"kimshuka": [Color(0.20, 0.30, 0.13), Color(0.45, 0.48, 0.18), Color(0.96, 0.36, 0.10), 0.60, 7.5, 2.6, Color(0.40, 0.31, 0.24)],
	"kadamba": [Color(0.12, 0.31, 0.12), Color(0.40, 0.57, 0.20), Color(0.98, 0.66, 0.60), 0.34, 8.0, 3.0, Color(0.38, 0.28, 0.20)],
	"champaka": [Color(0.14, 0.34, 0.14), Color(0.42, 0.62, 0.22), Color(0.99, 0.90, 0.58), 0.36, 7.2, 2.6, Color(0.42, 0.33, 0.25)],
	"shimshapa": [Color(0.24, 0.34, 0.10), Color(0.72, 0.66, 0.18), Color(1.0, 0.80, 0.22), 0.30, 11.0, 5.2, Color(0.44, 0.31, 0.18)],
	"gloom": [Color(0.05, 0.13, 0.08), Color(0.18, 0.30, 0.14), Color(0.30, 0.32, 0.14), 0.05, 11.5, 3.8, Color(0.22, 0.18, 0.15)],
}


func _init() -> void:
	solid = _material("world_prop")
	foliage = _material("world_foliage")
	flame = _material("world_flame")


static func _material(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/%s.gdshader" % file)
	return m


func mesh(key: String) -> ArrayMesh:
	if not _cache.has(key):
		var parts := key.split(":")
		var variant := int(parts[1]) if parts.size() > 1 else 0
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var made := ArrayMesh.new()
		var bits := parts[0].split("_", true, 1)
		if bits[0] == "tree":
			_tree(made, bits[1], variant, rng, false)
		elif bits[0] == "far":
			_tree(made, bits[1], variant, rng, true)
		else:
			call("_" + parts[0], made, variant, rng)
		_cache[key] = made
	return _cache[key]


## Simple collider for a prop: Vector2(radius, height), Vector3 box size, or null when it is soft or low.
func collider(key: String) -> Variant:
	if key.begins_with("@"):
		return WorldModels.collider(key)
	match key.get_slice(":", 0):
		"tree_shimshapa": return Vector2(0.95, 5.0)
		"tree_gloom": return Vector2(0.6, 5.0)
		"tree_mango", "tree_sala", "tree_ashoka", "tree_ashokagold", "tree_karnikara", "tree_kimshuka", "tree_kadamba", "tree_champaka": return Vector2(0.38, 4.0)
		"palm": return Vector2(0.28, 5.0)
		"pine", "dead_tree": return Vector2(0.4, 4.0)
		"bamboo": return Vector2(0.8, 3.0)
		"rock": return Vector2(0.95, 1.2)
		"boulder": return Vector2(2.1, 3.0)
		"crag": return Vector2(2.2, 6.0)
		"stalagmite": return Vector2(0.7, 3.0)
		"hut_round": return Vector2(2.3, 3.0)
		"hut_long": return Vector3(5.4, 3.0, 3.4)
		"house", "mansion": return Vector3(8.4, 6.0, 6.4)
		"pillar_wood", "pillar_stone", "pillar_gold", "pillar_crystal": return Vector2(0.55, 6.0)
		"lampstand": return Vector2(0.25, 2.0)
		"altar": return Vector3(1.9, 0.7, 1.9)
		"yupa": return Vector2(0.2, 6.0)
		"stall": return Vector3(3.0, 2.0, 2.0)
		"chariot_wreck": return Vector3(2.4, 1.6, 2.6)
		"couch": return Vector3(3.4, 0.9, 1.9)
		"flagpole": return Vector2(0.12, 6.0)
		"chest": return Vector3(1.3, 0.8, 0.7)
		"logs": return Vector3(3.2, 0.9, 1.4)
	return null


# --- plants -------------------------------------------------------------------------------------

func _tree(out: ArrayMesh, kind: String, variant: int, rng: RandomNumberGenerator, far: bool) -> void:
	var d := _trees[kind]
	var h: float = d[4] * rng.randf_range(0.88, 1.14)
	var spread: float = d[5]
	var m := WorldMesh.new()
	var trunk: Color = (d[6] as Color).lightened(0.24)
	var lean := Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5))
	var girth := 0.045 * h * (1.3 if spread > 5.0 else 1.0)
	var fork := h * (0.42 if kind != "sala" else 0.6)
	m.paint(trunk, P.WOOD)
	m.tube(PackedVector3Array([Vector3(0, -0.15, 0), Vector3(0, 0.35, 0), lean * 0.3 + Vector3.UP * fork * 0.5, lean + Vector3.UP * fork]),
		PackedFloat32Array([girth * 1.75, girth * 1.05, girth * 0.8, girth * 0.72]), 5 if far else 8)
	var clusters: Array[Array] = []
	var arms := 3 if far else (8 if spread > 5.0 else 5)
	var top := lean + Vector3.UP * fork
	for i in arms:
		var a := TAU * (float(i) + rng.randf() * 0.5) / float(arms) + variant
		var reach := spread * rng.randf_range(0.5, 0.78)
		var end := top + Vector3(cos(a) * reach, h * rng.randf_range(0.16, 0.34), sin(a) * reach)
		if not far:
			var mid := top.lerp(end, 0.5) + Vector3.UP * 0.25
			m.tube(PackedVector3Array([top - Vector3.UP * 0.3, mid, end]), PackedFloat32Array([girth * 0.5, girth * 0.32, girth * 0.12]), 5)
		clusters.append([end, spread * rng.randf_range(0.4, 0.54)])
	clusters.append([top + Vector3(rng.randf_range(-0.4, 0.4), h * 0.42, rng.randf_range(-0.4, 0.4)), spread * 0.56])
	if kind == "sala" and not far:
		clusters.append([top + Vector3(0.0, h * 0.24, 0.0), spread * 0.6])
	m.commit(out, solid)
	var canopy := top + Vector3.UP * h * 0.2
	for c: Array in clusters:
		var r: float = c[1]
		m.leaves(c[0], Vector3(r, r * 0.72, r), 18 if far else int(52 + 30 * r), 0.9 if far else 0.33 + 0.02 * spread, d[0], d[1], d[2], d[3], rng, 0.16, canopy)
	m.commit(out, foliage)


func _palm(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var h := rng.randf_range(7.0, 9.5)
	var bend := Vector3(1.0, 0.0, 0.3 * variant) * rng.randf_range(0.6, 1.7)
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 7:
		var t := float(i) / 6.0
		pts.append(Vector3(0, h * t - 0.1, 0) + bend * t * t)
		radii.append(lerpf(0.27, 0.13, t) + (0.12 if i == 0 else 0.0))
	m.paint(Color(0.50, 0.40, 0.29), P.WOOD)
	m.tube(pts, radii, 7)
	var head := pts[6]
	m.paint(Color(0.45, 0.28, 0.12))
	for i in 5:
		var a := TAU * i / 5.0
		m.blob(head + Vector3(cos(a) * 0.26, -0.25, sin(a) * 0.26), Vector3.ONE * 0.17, rng, 0.0, false, 4, 6)
	m.commit(out, solid)
	for i in 15:
		var a := TAU * i / 15.0 + rng.randf() * 0.3
		var up := rng.randf_range(0.1, 0.95)
		m.blade(head, Vector3(cos(a), up, sin(a)).normalized(), rng.randf_range(2.9, 3.7), 0.42, rng.randf_range(1.6, 2.6), 6, Color(0.16, 0.36, 0.12), Color(0.50, 0.63, 0.20), 0.45)
	m.commit(out, foliage)


func _plantain(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.50, 0.55, 0.26), P.WOOD)
	m.cyl(Vector3(0, -0.1, 0), 0.19, 0.12, 1.9, 7)
	m.commit(out, solid)
	for i in 9:
		var a := TAU * i / 9.0 * 2.0 + rng.randf() * 0.4
		m.blade(Vector3(0, 1.75, 0), Vector3(cos(a), rng.randf_range(0.6, 1.7), sin(a)).normalized(), rng.randf_range(1.8, 2.5), 0.34, rng.randf_range(0.5, 1.4), 5, Color(0.16, 0.42, 0.13), Color(0.52, 0.72, 0.24), 0.3)
	m.commit(out, foliage)


func _bamboo(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.52, 0.60, 0.24), P.WOOD)
	var tips: Array[Vector3] = []
	for i in 10:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.8
		var foot := Vector3(cos(a) * r, -0.1, sin(a) * r)
		var h := rng.randf_range(5.0, 8.0)
		var tip := foot + Vector3(cos(a) * h * 0.24, h, sin(a) * h * 0.24)
		m.tube(PackedVector3Array([foot, foot.lerp(tip, 0.5) - Vector3(cos(a), 0, sin(a)) * 0.35, tip]), PackedFloat32Array([0.075, 0.06, 0.025]), 5)
		tips.append(tip)
	m.commit(out, solid)
	for t in tips:
		m.leaves(t - Vector3.UP * 0.5, Vector3(0.95, 1.3, 0.95), 26, 0.42, Color(0.22, 0.38, 0.12), Color(0.60, 0.70, 0.26), Color.WHITE, 0.0, rng, 0.3, t - Vector3.UP)
	m.commit(out, foliage)


func _pine(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var h := rng.randf_range(9.0, 12.0)
	m.paint(Color(0.36, 0.25, 0.18), P.WOOD)
	m.cyl(Vector3(0, -0.2, 0), 0.33, 0.06, h, 7)
	m.commit(out, solid)
	for i in 7:
		var t := float(i) / 6.0
		var r := lerpf(2.4, 0.6, t)
		m.leaves(Vector3(0, lerpf(h * 0.30, h * 0.97, t), 0), Vector3(r, 0.75, r), int(26 + 26 * r * 0.6), 0.55, Color(0.07, 0.21, 0.14), Color(0.27, 0.43, 0.22), Color.WHITE, 0.0, rng, 0.1, Vector3(0, h * 0.4, 0))
	m.commit(out, foliage)


func _dead_tree(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.30, 0.25, 0.22), P.WOOD)
	var top := Vector3(rng.randf_range(-0.6, 0.6), 5.5, rng.randf_range(-0.6, 0.6))
	var mid := Vector3(rng.randf_range(-0.5, 0.5), 2.6, rng.randf_range(-0.5, 0.5))
	m.tube(PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0, 0.4, 0), mid, top]), PackedFloat32Array([0.6, 0.34, 0.26, 0.05]), 7)
	for i in 7:
		var from := mid.lerp(top, rng.randf_range(0.0, 0.8))
		var a := rng.randf() * TAU
		var reach := rng.randf_range(1.2, 2.6)
		var elbow := from + Vector3(cos(a), 0.35, sin(a)) * reach * 0.5
		m.tube(PackedVector3Array([from, elbow, elbow + Vector3(cos(a + 0.6), 0.9, sin(a + 0.6)) * reach * 0.6]), PackedFloat32Array([0.13, 0.08, 0.015]), 4)
	m.commit(out, solid)


func _shrub(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var bloom: Color = [Color(0.96, 0.96, 0.90), Color(0.93, 0.30, 0.42), Color(0.98, 0.74, 0.18), Color(0.62, 0.36, 0.78)][variant % 4]
	var m := WorldMesh.new()
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf()
		m.leaves(Vector3(cos(a) * 0.45, 0.42, sin(a) * 0.45), Vector3(0.6, 0.5, 0.6), 30, 0.25, Color(0.12, 0.30, 0.11), Color(0.42, 0.58, 0.20), bloom, 0.25, rng, 0.08, Vector3(0, 0.2, 0))
	m.commit(out, foliage)


func _fern(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf() * 0.4
		m.blade(Vector3.ZERO, Vector3(cos(a), rng.randf_range(0.8, 1.5), sin(a)).normalized(), rng.randf_range(0.8, 1.2), 0.13, 0.5, 3, Color(0.12, 0.30, 0.10), Color(0.42, 0.58, 0.20), 0.14)
	m.commit(out, foliage)


func _grass(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var dark := Color(0.22, 0.36, 0.11) if variant < 2 else Color(0.52, 0.45, 0.22)
	var light := Color(0.58, 0.66, 0.24) if variant < 2 else Color(0.80, 0.70, 0.38)
	for i in 8:
		var a := rng.randf() * TAU
		var foot := Vector3(cos(a), 0.0, sin(a)) * rng.randf() * 0.22
		var tip := foot + Vector3(cos(a) * 0.16, rng.randf_range(0.2, 0.42), sin(a) * 0.16)
		var side := Vector3(-sin(a), 0.0, cos(a)) * 0.028
		m.color = dark
		m.extra = Vector2(0.02, 0.0)
		m._push(foot - side, Vector3.UP)
		m._push(foot + side, Vector3.UP)
		m.color = light
		m.extra = Vector2(0.12, 0.0)
		m._push(tip, Vector3.UP)
	m.commit(out, foliage)


func _flowers(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var tone: Color = [Color(0.98, 0.72, 0.12), Color(0.96, 0.95, 0.90), Color(0.92, 0.25, 0.30), Color(0.70, 0.42, 0.85)][variant % 4]
	var m := WorldMesh.new()
	for i in 6:
		var foot := Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35))
		var head := foot + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0.2, 0.4), rng.randf_range(-0.05, 0.05))
		m.color = Color(0.28, 0.44, 0.14)
		m.extra = Vector2(0.03, 0.0)
		m.tri(foot - Vector3(0.015, 0, 0), foot + Vector3(0.015, 0, 0), head, Vector3.UP, Vector3.UP, Vector3.UP)
		m.color = tone.lerp(Color.WHITE, rng.randf() * 0.2)
		m.extra = Vector2(0.09, 0.0)
		for k in 5:
			var a := TAU * k / 5.0
			var b := a + 0.5
			m.tri(head, head + Vector3(cos(a), 0.35, sin(a)) * 0.085, head + Vector3(cos(b), 0.35, sin(b)) * 0.085, Vector3.UP, Vector3.UP, Vector3.UP)
	m.commit(out, foliage)


func _reeds(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 12:
		var a := rng.randf() * TAU
		m.blade(Vector3(cos(a), 0, sin(a)) * rng.randf() * 0.4, Vector3(cos(a) * 0.2, 1.0, sin(a) * 0.2).normalized(), rng.randf_range(1.0, 1.8), 0.045, 0.2, 3, Color(0.28, 0.40, 0.14), Color(0.72, 0.68, 0.34), 0.3)
	m.commit(out, foliage)


func _lotus(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf()
		var c := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.45, 0.95) + Vector3.UP * (0.03 + 0.006 * i)
		var r := rng.randf_range(0.28, 0.44)
		m.paint(Color(0.16, 0.42, 0.18).lerp(Color(0.36, 0.58, 0.24), rng.randf()))
		for k in 9:
			var b := TAU * k / 10.0 + a
			var e := TAU * (k + 1) / 10.0 + a
			m.tri(c, c + Vector3(cos(b) * r, 0.02, sin(b) * r), c + Vector3(cos(e) * r, 0.02, sin(e) * r), Vector3.UP, Vector3.UP, Vector3.UP)
	var tone: Color = [Color(0.96, 0.52, 0.64), Color(0.98, 0.94, 0.92), Color(0.42, 0.50, 0.88)][variant % 3]
	for ring in 2:
		for k in 8:
			var a := TAU * (k + 0.5 * ring) / 8.0
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a)) * 0.085
			var foot := Vector3(0, 0.2, 0)
			var tip := foot + dir * (0.27 - 0.1 * ring) + Vector3.UP * (0.13 + 0.13 * ring)
			var belly := foot + dir * (0.18 - 0.05 * ring) + Vector3.UP * 0.05
			m.paint(tone.lerp(Color.WHITE, 0.35 * ring))
			var n := (Vector3.UP + dir * 0.4).normalized()
			m.tri(foot, belly + side, tip, n, n, n)
			m.tri(foot, belly - side, tip, n, n, n)
	m.paint(Color(0.98, 0.80, 0.25))
	m.lathe(Vector3(0, 0.2, 0), PackedVector2Array([Vector2(0.03, 0), Vector2(0.07, 0.08), Vector2(0, 0.1)]), 6)
	m.commit(out, foliage)


func _creeper(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	# Hangs between two trunks; its origin is the middle of the span at ground level.
	var m := WorldMesh.new()
	m.paint(Color(0.24, 0.20, 0.13), P.WOOD)
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 9:
		var t := float(i) / 8.0 * 2.0 - 1.0
		pts.append(Vector3(t * 4.0, 5.2 + t * t * 2.2, rng.randf_range(-0.2, 0.2)))
		radii.append(0.055)
	m.tube(pts, radii, 4)
	m.commit(out, solid)
	for i in 14:
		var p := pts[rng.randi_range(1, 7)]
		m.blade(p, Vector3(rng.randf_range(-0.3, 0.3), -1.0, rng.randf_range(-0.3, 0.3)).normalized(), rng.randf_range(0.6, 1.9), 0.14, 0.0, 3, Color(0.10, 0.22, 0.09), Color(0.28, 0.40, 0.15), 0.2)
	m.commit(out, foliage)


# --- stone and earth ----------------------------------------------------------------------------

func _stone(out: ArrayMesh, tone: Color, size: Vector3, rough: float, rng: RandomNumberGenerator, detail: int) -> void:
	var m := WorldMesh.new()
	m.paint(tone, P.ROCK)
	m.blob(Vector3(0, size.y * 0.55, 0), size, rng, rough, true, detail, detail + 3)
	m.commit(out, solid)


func _rock(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	_stone(out, STONE, Vector3(rng.randf_range(0.8, 1.2), rng.randf_range(0.5, 0.8), rng.randf_range(0.7, 1.0)), 0.16, rng, 6)


func _boulder(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	_stone(out, STONE, Vector3(rng.randf_range(2.0, 2.5), rng.randf_range(1.5, 2.1), rng.randf_range(1.8, 2.3)), 0.13, rng, 8)


func _crag(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(STONE, P.ROCK)
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf()
		var h := rng.randf_range(2.6, 5.0)
		m.blob(Vector3(cos(a) * 0.9, h * 0.5, sin(a) * 0.9), Vector3(1.4, h * 0.72, 1.3), rng, 0.15, true, 7, 8)
	m.commit(out, solid)


func _stalagmite(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.55, 0.47, 0.40), P.ROCK)
	for i in 4:
		var h := rng.randf_range(0.9, 3.2)
		var p := Vector3(rng.randf_range(-0.7, 0.7), -0.1, rng.randf_range(-0.7, 0.7)) if i > 0 else Vector3(0, -0.1, 0)
		m.lathe(p, PackedVector2Array([Vector2(h * 0.24, 0), Vector2(h * 0.17, h * 0.25), Vector2(h * 0.11, h * 0.55), Vector2(h * 0.07, h * 0.8), Vector2(0, h)]), 7, true, rng.randf())
	m.commit(out, solid)


func _stalactite(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.48, 0.41, 0.36), P.ROCK)
	for i in 4:
		var h := rng.randf_range(1.5, 4.5)
		var p := Vector3(rng.randf_range(-1.2, 1.2), 0.4, rng.randf_range(-1.2, 1.2))
		m.lathe(p, PackedVector2Array([Vector2(0, -h), Vector2(h * 0.05, -h * 0.75), Vector2(h * 0.1, -h * 0.4), Vector2(h * 0.2, 0)]), 7, true, rng.randf())
	m.commit(out, solid)


func _shells(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 4:
		var p := Vector3(rng.randf_range(-0.6, 0.6), 0.03, rng.randf_range(-0.6, 0.6))
		m.at(p, rng.randf() * TAU)
		m.paint([Color(0.97, 0.90, 0.80), Color(0.95, 0.70, 0.62), Color(0.98, 0.96, 0.93)][i % 3])
		m.xf.basis *= Basis(Vector3.RIGHT, PI * 0.5)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.0, -0.09), Vector2(0.05, -0.02), Vector2(0.075, 0.04), Vector2(0.04, 0.09), Vector2(0.0, 0.17)]), 7)
	m.commit(out, solid)


func _logs(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 6:
		var row := 0 if i < 3 else (1 if i < 5 else 2)
		var x := (i - 1) * 0.42 if row == 0 else ((i - 3.5) * 0.42 if row == 1 else 0.0)
		m.paint(TEAK.lerp(Color(0.55, 0.42, 0.30), rng.randf()), P.WOOD)
		var y := 0.2 + row * 0.36
		m.tube(PackedVector3Array([Vector3(-1.55, y, x), Vector3(1.55 + rng.randf() * 0.2, y, x)]), PackedFloat32Array([0.21, 0.19]), 7)
		m.paint(Color(0.80, 0.62, 0.40))
		m.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-1.55, y, x))
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.21, 0), Vector2(0, 0.01)]), 7)
		m.xf = Transform3D.IDENTITY
	m.commit(out, solid)


# --- building parts -----------------------------------------------------------------------------

func _finial(m: WorldMesh, p: Vector3, s: float) -> void:
	m.paint(GOLD, P.PLAIN, 1.0)
	m.lathe(p, _scaled([Vector2(0.20, 0), Vector2(0.22, 0.05), Vector2(0.10, 0.10), Vector2(0.24, 0.26), Vector2(0.20, 0.38), Vector2(0.07, 0.46), Vector2(0.10, 0.52), Vector2(0.0, 0.85)], s), 8)


func _scaled(points: Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p * s)
	return out


## Pot base, banded shaft and spreading capital, after carved timber pillars.
func _pillar(m: WorldMesh, p: Vector3, h: float, r: float, shaft: Color, trim: Color, pattern: int, sides := 8, shaft_metal := 0.0) -> void:
	m.paint(trim, P.PLAIN, 1.0)
	m.box(p, Vector3(r * 3.0, r * 0.5, r * 3.0))
	m.paint(shaft, pattern, shaft_metal)
	m.lathe(p + Vector3.UP * r * 0.5, _scaled([Vector2(1.0, 0), Vector2(1.45, 0.55), Vector2(1.35, 1.1), Vector2(0.95, 1.5)], r), sides)
	m.paint(trim, P.PLAIN, 1.0)
	m.lathe(p + Vector3.UP * r * 2.0, _scaled([Vector2(0.95, 0), Vector2(1.2, 0.12), Vector2(1.2, 0.3), Vector2(0.95, 0.42)], r), sides)
	m.paint(shaft, pattern, shaft_metal)
	m.lathe(p + Vector3.UP * r * 2.4, PackedVector2Array([Vector2(r * 0.95, 0), Vector2(r * 0.8, h - r * 5.4)]), sides, sides <= 8)
	m.paint(trim, P.PLAIN, 1.0)
	m.lathe(p + Vector3.UP * (h * 0.55), _scaled([Vector2(0.88, 0), Vector2(1.08, 0.1), Vector2(1.08, 0.5), Vector2(0.86, 0.6)], r), sides)
	m.lathe(p + Vector3.UP * (h - r * 3.0), _scaled([Vector2(0.8, 0), Vector2(1.15, 0.2), Vector2(0.9, 0.45), Vector2(1.55, 1.4), Vector2(1.55, 1.6), Vector2(0.0, 1.6)], r), sides)
	m.paint(shaft, pattern, shaft_metal)
	m.box(p + Vector3.UP * (h - r * 1.4), Vector3(r * 2.3, r * 1.4, r * 2.3), 1.55)


func _pillar_wood(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	_pillar(m, Vector3.ZERO, 9.0, 0.42, Color(0.55, 0.15, 0.09), GOLD, P.WOOD, 8)
	m.commit(out, solid)


func _pillar_stone(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	_pillar(m, Vector3.ZERO, 6.4, 0.3, WHITE, GOLD, P.PLASTER, 8)
	m.commit(out, solid)


func _pillar_gold(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	_pillar(m, Vector3.ZERO, 11.0, 0.5, PLUM, GOLD, P.PLAIN, 12, 0.25)
	m.commit(out, solid)


func _pillar_crystal(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color.WHITE)
	_pillar(m, Vector3.ZERO, 11.0, 0.5, Color(0.55, 0.82, 0.88), GOLD, P.PLAIN, 8, 0.5)
	m.commit(out, solid)


func _hut_round(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(MUD, P.PLASTER)
	m.cyl(Vector3.ZERO, 2.75, 2.65, 0.28, 14)
	m.lathe(Vector3(0, 0.28, 0), PackedVector2Array([Vector2(2.05, 0), Vector2(2.0, 2.0)]), 14)
	m.paint(Color(0.86, 0.78, 0.62))
	m.lathe(Vector3(0, 0.3, 0), PackedVector2Array([Vector2(2.07, 0.25), Vector2(2.07, 0.42)]), 14)
	m.paint(Color(0.12, 0.08, 0.05))
	m.box(Vector3(0, 0.28, 1.86), Vector3(1.0, 1.75, 0.34))
	m.paint(BAMBOO, P.WOOD)
	for s: float in [-0.55, 0.55]:
		m.cyl(Vector3(s, 0.28, 2.06), 0.06, 0.06, 1.85, 6)
	m.box(Vector3(0, 2.08, 2.06), Vector3(1.4, 0.12, 0.14))
	for i in 7:
		var a := TAU * i / 7.0 + 0.22
		m.cyl(Vector3(cos(a) * 2.5, 0.2, sin(a) * 2.5), 0.06, 0.05, 1.9, 6)
	m.paint(THATCH, P.THATCH)
	m.lathe(Vector3(0, 1.75, 0), PackedVector2Array([Vector2(2.7, 0.1), Vector2(3.05, 0.0), Vector2(3.0, 0.25), Vector2(2.2, 1.05), Vector2(1.2, 1.95), Vector2(0.35, 2.6), Vector2(0.12, 3.1), Vector2(0, 3.15)]), 18)
	m.paint(Color(0.45, 0.30, 0.15), P.WOOD)
	m.lathe(Vector3(0, 4.3, 0), PackedVector2Array([Vector2(0.36, 0), Vector2(0.42, 0.08), Vector2(0.3, 0.16)]), 10)
	m.paint(THATCH.darkened(0.35), P.THATCH)
	m.lathe(Vector3(0, 1.72, 0), PackedVector2Array([Vector2(0.0, 1.0), Vector2(2.7, 0.1)]), 14)
	m.commit(out, solid)


## Leaf hut as Lakshmana builds it: earth floor, bamboo posts, branches and kusha thatch (Aranya 15).
func _hut_long(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(MUD, P.PLASTER)
	m.box(Vector3.ZERO, Vector3(6.4, 0.3, 4.6), 0.97)
	m.box(Vector3(0, 0, 2.6), Vector3(1.8, 0.15, 0.8))
	m.paint(Color(0.58, 0.55, 0.28), P.THATCH)
	m.box(Vector3(0, 0.3, -0.45), Vector3(5.2, 2.2, 2.9))
	m.paint(Color(0.12, 0.08, 0.05))
	m.box(Vector3(0, 0.3, 0.86), Vector3(1.2, 1.85, 0.3))
	m.paint(BAMBOO, P.WOOD)
	for x: float in [-2.75, -1.35, 1.35, 2.75]:
		m.cyl(Vector3(x, 0.3, 1.9), 0.085, 0.075, 2.25, 7)
		m.cyl(Vector3(x, 0.3, -2.0), 0.085, 0.075, 2.25, 7)
	for x: float in [-0.68, 0.68]:
		m.cyl(Vector3(x, 0.3, 1.05), 0.06, 0.06, 2.0, 6)
	for z: float in [1.9, -2.0]:
		m.tube(PackedVector3Array([Vector3(-3.4, 2.55, z), Vector3(3.4, 2.55, z)]), PackedFloat32Array([0.08, 0.08]), 6)
	m.paint(THATCH, P.THATCH)
	m.vault(Vector3(0, 2.35, -0.05), 7.0, 5.0, 2.3, THATCH.lightened(0.12))
	m.paint(THATCH.darkened(0.3), P.THATCH)
	m.quad(Vector3(-3.4, 2.5, -2.4), Vector3(3.4, 2.5, -2.4), Vector3(3.4, 2.5, 2.3), Vector3(-3.4, 2.5, 2.3), Vector3.DOWN)
	m.paint(BAMBOO, P.WOOD)
	m.tube(PackedVector3Array([Vector3(-3.6, 4.92, -0.05), Vector3(3.6, 4.92, -0.05)]), PackedFloat32Array([0.09, 0.09]), 6)
	m.commit(out, solid)
	for i in 7:
		var x := rng.randf_range(-2.8, 2.8)
		m.leaves(Vector3(x, 4.0 + rng.randf() * 0.5, rng.randf_range(0.6, 1.5)), Vector3(0.55, 0.22, 0.4), 12, 0.36, Color(0.30, 0.38, 0.14), Color(0.62, 0.60, 0.26), Color.WHITE, 0.0, rng, 0.03, Vector3(x, 2.0, 0))
	m.commit(out, foliage)


## Many-storeyed house: pillared verandah, latticed windows, flared cornices, vaulted roof with finials.
func _building(out: ArrayMesh, storeys: int, wall: Color, trim: Color, roof: Color, rich: float, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var w := 8.2
	var d := 6.2
	m.paint(trim.darkened(0.2), P.MASONRY)
	m.box(Vector3.ZERO, Vector3(w + 1.0, 0.9, d + 1.0), 0.97)
	for i in 3:
		m.box(Vector3(0, 0, (d + 1.0) * 0.5 + 0.18 + 0.3 * (2 - i)), Vector3(2.2, 0.3 * (i + 1) - 0.02, 0.34))
	var y := 0.9
	for s in storeys:
		var h := 3.1 if s == 0 else 2.7
		m.paint(wall, P.PLASTER)
		m.box(Vector3(0, y, 0), Vector3(w, h, d), 0.985)
		var cols := 5 if w > 6.0 else 4
		for i in cols:
			var x := lerpf(-w * 0.5 + 0.3, w * 0.5 - 0.3, float(i) / (cols - 1))
			m.paint(trim, P.WOOD if rich < 0.5 else P.PLAIN, rich)
			m.lathe(Vector3(x, y, d * 0.5 + 0.38), PackedVector2Array([Vector2(0.2, 0), Vector2(0.21, 0.3), Vector2(0.12, 0.45), Vector2(0.11, h - 0.5), Vector2(0.25, h - 0.12), Vector2(0.25, h)]), 6)
			if i < cols - 1:
				var cx := x + (w - 0.6) / (cols - 1) * 0.5
				var door := s == 0 and i == cols / 2 - 1
				_opening(m, Vector3(cx, y + (0.0 if door else 0.75), d * 0.5), Vector2(0.95, 2.1 if door else 1.35), trim, rich, 0.0)
		for side: float in [-1.0, 1.0]:
			for i in 2:
				_opening(m, Vector3(side * w * 0.5, y + 0.75, (i - 0.5) * d * 0.5), Vector2(0.95, 1.35), trim, rich, side * PI * 0.5)
		y += h
		m.paint(roof if rich < 0.5 else GOLD, P.TILES if rich < 0.5 else P.PLAIN, rich)
		m.box(Vector3(0, y + 0.22, 0), Vector3(w + 1.8, 0.28, d + 1.8), 0.88)
		m.paint(trim, P.WOOD if rich < 0.5 else P.PLAIN, rich)
		m.box(Vector3(0, y, 0), Vector3(w + 1.0, 0.24, d + 1.0), 1.06)
		y += 0.48
		w *= 0.8
		d *= 0.8
		if s < storeys - 1:
			m.paint(trim, P.PLAIN, rich)
			for r: float in [0.35, 0.62]:
				m.box(Vector3(0, y + r, d * 0.5 + 0.75), Vector3(w + 1.4, 0.08, 0.08))
			for i in 7:
				m.box(Vector3(lerpf(-w * 0.5 - 0.6, w * 0.5 + 0.6, i / 6.0), y - 0.05, d * 0.5 + 0.75), Vector3(0.1, 0.75, 0.1))
			for c: float in [-1.0, 1.0]:
				m.paint(roof, P.TILES if rich < 0.5 else P.PLAIN, rich)
				m.lathe(Vector3(c * (w * 0.5 + 0.55), y - 0.05, d * 0.5 + 0.35), PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.72, 0.28), Vector2(0.5, 0.72), Vector2(0.12, 0.98)]), 4, true, PI * 0.25)
				_finial(m, Vector3(c * (w * 0.5 + 0.55), y + 0.9, d * 0.5 + 0.35), 0.6)
	m.paint(roof, P.TILES if rich < 0.5 else P.PLAIN, rich * 0.8)
	m.vault(Vector3(0, y, 0), w * 1.08, d * 1.02, d * 0.52, GOLD if rich > 0.5 else trim.lightened(0.1), rich)
	for i in 3:
		_finial(m, Vector3((i - 1) * w * 0.4, y + d * 0.55, 0), 1.0)
	m.commit(out, solid)


func _opening(m: WorldMesh, p: Vector3, size: Vector2, trim: Color, rich: float, yaw: float) -> void:
	var keep := m.xf
	m.xf = keep * Transform3D(Basis(Vector3.UP, yaw), p)
	m.paint(trim, P.PLAIN, rich)
	m.box(Vector3(0, -0.06, 0), Vector3(size.x + 0.3, size.y + 0.2, 0.14))
	m.paint(LAMPLIGHT.darkened(0.55), P.PLAIN, 0.0, 0.85)
	m.box(Vector3(0, 0.02, 0.05), Vector3(size.x, size.y, 0.09))
	if _plain:
		m.xf = keep
		return
	m.paint(trim.darkened(0.15), P.PLAIN, rich)
	for i in 3:
		m.box(Vector3((i - 1) * size.x * 0.3, 0.02, 0.12), Vector3(0.05, size.y, 0.05))
	for i in 3:
		m.box(Vector3(0, size.y * (0.22 + 0.27 * i), 0.12), Vector3(size.x, 0.05, 0.05))
	m.xf = keep


func _house(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var walls: Array[Color] = [Color(0.93, 0.87, 0.74), Color(0.90, 0.72, 0.52), Color(0.95, 0.90, 0.82), Color(0.84, 0.58, 0.42)]
	var trims: Array[Color] = [Color(0.55, 0.18, 0.10), Color(0.40, 0.22, 0.12), Color(0.10, 0.42, 0.40), Color(0.60, 0.22, 0.12)]
	_building(out, 1 + (variant + 1) % 3, walls[variant % 4], trims[variant % 4], TILE.lerp(Color(0.50, 0.30, 0.18), 0.3 * (variant % 3)), 0.0, rng)


## Lanka's houses stand white and close, golden at window and door (Sundara 2).
func _mansion(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	_building(out, 3 + variant % 3, WHITE, GOLD, [GOLD, CORAL.darkened(0.1), GOLD][variant % 3], 1.0, rng)


## The same mansion for the far terraces, without its window bars.
func _tower(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	_plain = true
	_mansion(out, variant, rng)
	_plain = false


func _wall(out: ArrayMesh, gold: bool) -> void:
	# A 10 m stretch of rampart with stepped merlons.
	var m := WorldMesh.new()
	var face := GOLD.darkened(0.08) if gold else BRICK
	var metal := 0.75 if gold else 0.0
	m.paint(face.darkened(0.25), P.MASONRY, metal)
	m.box(Vector3.ZERO, Vector3(10.4, 1.5, 3.4), 0.94)
	m.paint(face, P.MASONRY, metal)
	m.box(Vector3(0, 1.5, 0), Vector3(10.02, 6.0, 2.4), 0.98)
	m.paint(WHITE if gold else PLASTER, P.PLASTER)
	m.box(Vector3(0, 7.5, 0), Vector3(10.05, 0.5, 3.0), 1.05)
	m.paint(CORAL if gold else Color(0.55, 0.18, 0.10))
	m.box(Vector3(0, 5.4, 0), Vector3(10.03, 0.35, 2.55))
	m.paint(face, P.MASONRY, metal)
	for i in 5:
		var x := (i - 2) * 2.0
		m.box(Vector3(x, 8.0, 0.9), Vector3(1.4, 0.7, 0.6))
		m.box(Vector3(x, 8.7, 0.9), Vector3(0.8, 0.5, 0.6))
		if gold and not _plain:
			_finial(m, Vector3(x, 9.2, 0.9), 0.6)
	m.commit(out, solid)


func _rampart(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	_plain = variant == 1
	_wall(out, true)
	_plain = false


func _citywall(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	_wall(out, false)


func _bastion(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	var gold := variant == 0
	var face := GOLD.darkened(0.08) if gold else BRICK
	var m := WorldMesh.new()
	m.paint(face, P.MASONRY, 0.75 if gold else 0.0)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(3.6, 0), Vector2(3.2, 1.6), Vector2(3.0, 9.0), Vector2(3.6, 9.6), Vector2(3.6, 10.2), Vector2(0, 10.2)]), 12)
	m.paint(WHITE if gold else PLASTER)
	for i in 8:
		var a := TAU * i / 8.0
		m.cyl(Vector3(cos(a) * 2.7, 10.2, sin(a) * 2.7), 0.18, 0.15, 2.4, 6)
	m.paint(GOLD if gold else TILE, P.PLAIN if gold else P.TILES, 1.0 if gold else 0.0)
	m.lathe(Vector3(0, 12.6, 0), PackedVector2Array([Vector2(0, 0), Vector2(4.0, 0), Vector2(3.9, 0.35), Vector2(3.0, 1.1), Vector2(2.3, 2.3), Vector2(1.0, 3.3), Vector2(0.25, 3.7), Vector2(0, 3.75)]), 16)
	_finial(m, Vector3(0, 16.2, 0), 2.0)
	m.commit(out, solid)


## Gateway with curved crossbeams on two posts.
func _torana(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var post: Color = [PLASTER, GOLD, Color(0.55, 0.18, 0.10)][variant]
	var metal := 1.0 if variant == 1 else 0.0
	var gold := GOLD
	for s: float in [-1.0, 1.0]:
		m.paint(post, P.PLASTER if variant == 0 else (P.PLAIN if variant == 1 else P.WOOD), metal)
		m.box(Vector3(s * 4.2, 0, 0), Vector3(1.7, 0.8, 1.7), 0.92)
		m.box(Vector3(s * 4.2, 0.8, 0), Vector3(1.1, 7.6, 1.1), 0.94)
		m.paint(gold, P.PLAIN, 1.0)
		for y: float in [2.2, 4.4, 6.4]:
			m.box(Vector3(s * 4.2, y, 0), Vector3(1.24, 0.28, 1.24))
		m.box(Vector3(s * 4.2, 8.2, 0), Vector3(1.3, 0.5, 1.3), 1.35)
	for k in 3:
		var y := 8.7 + k * 1.35
		var half := 6.4 - k * 0.7
		m.paint(CORAL if variant == 1 else post, P.PLAIN if variant == 1 else P.WOOD)
		for i in 10:
			var x0 := lerpf(-half, half, i / 10.0)
			var x1 := lerpf(-half, half, (i + 1) / 10.0)
			var c0 := 0.75 * (1.0 - pow(x0 / half, 2.0))
			var c1 := 0.75 * (1.0 - pow(x1 / half, 2.0))
			_beam(m, Vector3(x0, y + c0, 0), Vector3(x1, y + c1, 0), 0.62, 0.8)
		m.paint(gold, P.PLAIN, 1.0)
		for s: float in [-1.0, 1.0]:
			m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * half, y + 0.3, -0.45))
			m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, 0), Vector2(0.55, 0), Vector2(0.55, 0.9), Vector2(0, 0.9)]), 12)
			m.xf = Transform3D.IDENTITY
			if k < 2:
				m.box(Vector3(s * 2.0, y + 1.1, 0), Vector3(0.45, 0.75, 0.5))
	for x: float in [-3.0, 0.0, 3.0]:
		_finial(m, Vector3(x, 12.2 + 0.65 * (1.0 - absf(x) / 3.0), 0), 1.5 if x == 0.0 else 1.0)
	m.commit(out, solid)
	# Garland of mango leaves and marigolds.
	for i in 13:
		var t := i / 12.0
		var p := Vector3(lerpf(-3.6, 3.6, t), 8.3 - sin(t * PI) * 0.9, 0.2)
		m.leaves(p, Vector3(0.28, 0.24, 0.24), 12, 0.18, Color(0.12, 0.36, 0.12), Color(0.35, 0.55, 0.18), Color(1.0, 0.60, 0.08), 0.6, rng, 0.03, p)
	m.commit(out, foliage)


func _beam(m: WorldMesh, a: Vector3, b: Vector3, h: float, d: float) -> void:
	var z := Vector3(0, 0, d * 0.5)
	var u := Vector3(0, h, 0)
	m.quad(a + z, b + z, b + z + u, a + z + u, Vector3.BACK)
	m.quad(a - z, b - z, b - z + u, a - z + u, Vector3.FORWARD)
	m.quad(a + u - z, b + u - z, b + u + z, a + u + z, Vector3.UP)
	m.quad(a - z, b - z, b + z, a + z, Vector3.DOWN)


## White sanctuary hall of the Ashoka grove: ranks of pillars, coral stairs, golden terraces (Sundara 15).
func _chaitya(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(GOLD, P.MASONRY, 0.8)
	m.box(Vector3.ZERO, Vector3(38, 1.6, 26), 0.98)
	m.paint(WHITE, P.PLASTER)
	m.box(Vector3(0, 1.6, 0), Vector3(35, 0.5, 23))
	m.paint(CORAL)
	for i in 7:
		m.box(Vector3(0, 0, 13.0 + 0.4 * (6 - i) + 0.2), Vector3(9.0, 0.3 * (i + 1), 0.42))
	for tier in 3:
		var w := 32.0 - tier * 8.5
		var d := 20.0 - tier * 5.0
		var y := 2.1 + tier * 6.2
		var h := 5.0
		m.paint(Color(0.82, 0.80, 0.76), P.PLASTER)
		m.box(Vector3(0, y, 0), Vector3(w - 4.0, h, d - 4.0))
		m.paint(WHITE, P.PLASTER)
		var n := int(w / 1.6)
		for i in n + 1:
			var x := lerpf(-w * 0.5 + 0.5, w * 0.5 - 0.5, float(i) / n)
			for z: float in [d * 0.5 - 0.5, d * 0.5 - 1.6]:
				m.lathe(Vector3(x, y, z), PackedVector2Array([Vector2(0.24, 0), Vector2(0.17, 0.4), Vector2(0.15, h - 0.6), Vector2(0.32, h)]), 6)
		var nz := int(d / 1.8)
		for i in nz:
			var z := lerpf(-d * 0.5 + 0.5, d * 0.5 - 1.6, float(i) / nz)
			for s: float in [-1.0, 1.0]:
				m.lathe(Vector3(s * (w * 0.5 - 0.5), y, z), PackedVector2Array([Vector2(0.24, 0), Vector2(0.17, 0.4), Vector2(0.15, h - 0.6), Vector2(0.32, h)]), 5)
		m.paint(GOLD, P.PLAIN, 1.0)
		m.box(Vector3(0, y + h, 0), Vector3(w + 0.6, 0.35, d + 0.6), 1.03)
		m.paint(WHITE, P.PLASTER)
		m.box(Vector3(0, y + h + 0.35, 0), Vector3(w + 1.8, 0.85, d + 1.8), 0.86)
		for s: float in [-1.0, 1.0]:
			_finial(m, Vector3(s * (w * 0.5 - 0.4), y + h + 1.1, d * 0.5 - 0.4), 1.4)
	m.paint(WHITE, P.PLASTER)
	m.vault(Vector3(0, 20.7, 0), 14.0, 9.0, 5.0, GOLD, 1.0)
	for i in 5:
		_finial(m, Vector3((i - 2) * 3.0, 26.0, 0), 1.9)
	m.commit(out, solid)


# --- furnishings --------------------------------------------------------------------------------

func _throne(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	# 0 royal, 1 Lanka, 2 plain wooden seat holding Rama's sandals.
	var m := WorldMesh.new()
	var step: Color = [Color(0.62, 0.20, 0.13), Color(0.75, 0.88, 0.90), BRICK][variant]
	for i in 3:
		m.paint(step if i % 2 == 0 else step.lightened(0.15), P.MASONRY if variant == 2 else P.PLASTER, 0.35 if variant == 1 else 0.0)
		m.box(Vector3(0, 0.25 * i, -0.4 * i), Vector3(9.0 - 1.5 * i, 0.25, 6.4 - 1.2 * i))
		m.paint(GOLD, P.PLAIN, 1.0)
		m.box(Vector3(0, 0.25 * i + 0.15, -0.4 * i + (6.4 - 1.2 * i) * 0.5), Vector3(9.02 - 1.5 * i, 0.08, 0.06))
	var frame := TEAK if variant == 2 else GOLD
	var fm := 0.0 if variant == 2 else 1.0
	m.paint(frame, P.WOOD if variant == 2 else P.PLAIN, fm)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.7, -0.3]:
			m.lathe(Vector3(x, 0.75, z), PackedVector2Array([Vector2(0.2, 0), Vector2(0.24, 0.12), Vector2(0.13, 0.25), Vector2(0.2, 0.45), Vector2(0.2, 0.55)]), 8)
	m.box(Vector3(0, 1.28, -1.0), Vector3(2.5, 0.18, 1.8))
	m.paint(VERMILION if variant < 2 else Color(0.86, 0.50, 0.16), P.CLOTH)
	m.box(Vector3(0, 1.46, -1.0), Vector3(2.2, 0.16, 1.5), 0.94)
	m.paint(frame, P.WOOD if variant == 2 else P.PLAIN, fm)
	m.box(Vector3(0, 1.46, -1.85), Vector3(2.4, 1.9, 0.16), 0.92)
	m.paint(PLUM if variant == 1 else VERMILION, P.CLOTH)
	m.box(Vector3(0, 1.75, -1.76), Vector3(1.8, 1.3, 0.05), 0.92)
	m.paint(frame, P.PLAIN, fm)
	m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 3.45, -1.93))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, 0), Vector2(0.72, 0), Vector2(0.72, 0.16), Vector2(0.5, 0.2), Vector2(0.45, 0.14), Vector2(0, 0.14)]), 16)
	m.xf = Transform3D.IDENTITY
	for x: float in [-1.15, 1.15]:
		_finial(m, Vector3(x, 3.3, -1.85), 0.8)
		if variant < 2:
			m.paint(GOLD, P.PLAIN, 1.0)
			m.blob(Vector3(x, 1.75, -0.35), Vector3(0.2, 0.24, 0.3), rng, 0.0, false, 5, 8)
			m.box(Vector3(x, 1.46, -0.9), Vector3(0.16, 0.42, 1.4))
	if variant == 2:
		m.paint(GOLD, P.PLAIN, 0.7)
		for x: float in [-0.22, 0.22]:
			m.box(Vector3(x, 1.63, -0.9), Vector3(0.2, 0.1, 0.55), 0.96)
			m.lathe(Vector3(x, 1.73, -0.72), PackedVector2Array([Vector2(0.02, 0), Vector2(0.02, 0.07), Vector2(0.045, 0.1), Vector2(0, 0.13)]), 8)
	# White umbrella of kingship.
	m.paint(GOLD, P.PLAIN, 1.0)
	m.cyl(Vector3(0, 0.75, -2.3), 0.06, 0.05, 5.0, 6)
	m.paint(WHITE, P.CLOTH)
	m.lathe(Vector3(0, 5.2, -1.6), PackedVector2Array([Vector2(1.7, 0.0), Vector2(1.72, 0.25), Vector2(1.3, 0.62), Vector2(0.6, 0.9), Vector2(0, 0.98)]), 16)
	m.lathe(Vector3(0, 5.2, -1.6), PackedVector2Array([Vector2(0, 0.7), Vector2(1.68, 0.03)]), 16)
	m.paint(GOLD, P.PLAIN, 1.0)
	m.lathe(Vector3(0, 5.2, -1.6), PackedVector2Array([Vector2(1.74, -0.08), Vector2(1.76, 0.1)]), 16)
	m.tube(PackedVector3Array([Vector3(0, 5.7, -2.3), Vector3(0, 6.0, -1.6)]), PackedFloat32Array([0.04, 0.04]), 5)
	_finial(m, Vector3(0, 6.1, -1.6), 0.8)
	m.commit(out, solid)


func _lampstand(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(GOLD, P.PLAIN, 1.0)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.38, 0), Vector2(0.4, 0.08), Vector2(0.16, 0.2), Vector2(0.09, 0.4), Vector2(0.14, 0.55), Vector2(0.06, 0.7), Vector2(0.06, 1.3), Vector2(0.12, 1.4), Vector2(0.06, 1.5), Vector2(0.09, 1.7), Vector2(0.38, 1.84), Vector2(0.42, 1.92), Vector2(0.0, 1.86)]), 10)
	m.commit(out, solid)
	_flames(m, [Vector3(0, 1.86, 0)], 0.5, 0.75)
	m.commit(out, flame)


func _flames(m: WorldMesh, spots: Array, w: float, h: float) -> void:
	# UV is the quad's own here; the flame shader turns the quad to the camera.
	m.color = Color.WHITE
	for p: Vector3 in spots:
		var corners: Array[Vector2] = [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]
		for c in corners:
			m.surface = Vector2(c.x + 0.5, 1.0 - c.y)
			m._push(p + Vector3(c.x * w, c.y * h, 0), Vector3.BACK)
	m.surface = Vector2.ZERO


func _fire(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	_flames(m, [Vector3.ZERO], 1.0, 1.4)
	m.commit(out, flame)


func _altar(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(BRICK, P.MASONRY)
	for i in 3:
		m.box(Vector3(0, 0.22 * i, 0), Vector3(1.9 - 0.3 * i, 0.22, 1.9 - 0.3 * i))
	m.paint(Color(0.16, 0.10, 0.08))
	m.box(Vector3(0, 0.64, 0), Vector3(1.0, 0.05, 1.0))
	m.paint(Color(0.45, 0.30, 0.18), P.WOOD)
	for i in 5:
		var a := PI * i / 5.0
		m.tube(PackedVector3Array([Vector3(cos(a) * 0.45, 0.68, sin(a) * 0.45), Vector3(-cos(a) * 0.45, 0.82, -sin(a) * 0.45)]), PackedFloat32Array([0.05, 0.04]), 5)
	m.commit(out, solid)
	_flames(m, [Vector3(0, 0.7, 0)], 0.9, 1.3)
	m.commit(out, flame)


## Brick fire altar laid as an eagle with spread, gold-flecked wings (Bala 14).
func _eagle_altar(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for layer in 3:
		var s := 1.0 - 0.07 * layer
		var y := 0.24 * layer
		m.paint(BRICK.lightened(0.06 * layer), P.MASONRY)
		m.box(Vector3(0, y, 0), Vector3(4.0 * s, 0.25, 4.0 * s))
		for side: float in [-1.0, 1.0]:
			for i in 4:
				# Each step of the wing sweeps back a little, as the pinions do.
				m.box(Vector3(side * (2.7 + i * 1.3), y, 0.4 - i * 0.42), Vector3(1.32, 0.25, (3.6 - i * 0.55) * s))
		m.box(Vector3(0, y, -2.8), Vector3(2.4 * s, 0.25, 1.9 * s))
		m.box(Vector3(0, y, -4.2), Vector3(3.6 * s, 0.25, 1.3 * s))
		m.box(Vector3(0, y, 2.6), Vector3(1.5 * s, 0.25, 1.4 * s))
		m.box(Vector3(0, y, 3.6), Vector3(0.8 * s, 0.25, 0.9 * s))
	m.paint(GOLD, P.PLAIN, 1.0)
	for i in 70:
		var x := rng.randf_range(-7.0, 7.0)
		var z := rng.randf_range(-1.2, 1.2) + 0.4 - maxf(absf(x) - 2.7, 0.0) * 0.32
		m.box(Vector3(x, 0.735, z), Vector3(0.30, 0.05, 0.20))
	m.paint(Color(0.14, 0.09, 0.07))
	m.box(Vector3(0, 0.72, 0), Vector3(1.9, 0.08, 1.9))
	m.paint(Color(0.45, 0.30, 0.18), P.WOOD)
	for i in 7:
		var a := PI * i / 7.0
		m.tube(PackedVector3Array([Vector3(cos(a) * 0.85, 0.82, sin(a) * 0.85), Vector3(-cos(a) * 0.85, 1.1, -sin(a) * 0.85)]), PackedFloat32Array([0.09, 0.07]), 5)
	m.commit(out, solid)
	_flames(m, [Vector3(0, 0.85, 0), Vector3(0.45, 0.8, 0.2), Vector3(-0.45, 0.8, -0.1)], 1.6, 2.6)
	m.commit(out, flame)


## Sacrificial post: eight-sided, draped in cloth and banded with gold (Bala 14).
func _yupa(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint([Color(0.52, 0.33, 0.18), Color(0.45, 0.20, 0.12), Color(0.62, 0.45, 0.26)][variant % 3], P.WOOD)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.24, 0), Vector2(0.2, 7.4), Vector2(0, 7.5)]), 8, true)
	m.paint(GOLD, P.PLAIN, 1.0)
	for y: float in [0.5, 3.4, 5.2, 6.8]:
		m.lathe(Vector3(0, y, 0), PackedVector2Array([Vector2(0.24, 0), Vector2(0.29, 0.05), Vector2(0.29, 0.22), Vector2(0.22, 0.27)]), 8, true)
	m.lathe(Vector3(0, 7.4, 0), PackedVector2Array([Vector2(0.2, 0), Vector2(0.36, 0.1), Vector2(0.36, 0.3), Vector2(0.18, 0.36), Vector2(0, 0.7)]), 8, true)
	m.paint([VERMILION, Color(0.95, 0.66, 0.14), WHITE][variant % 3], P.CLOTH)
	m.lathe(Vector3(0, 3.65, 0), PackedVector2Array([Vector2(0.36, 0), Vector2(0.27, 0.5), Vector2(0.27, 1.5)]), 10)
	m.commit(out, solid)


func _pyre(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(STONE, P.ROCK)
	m.box(Vector3.ZERO, Vector3(4.6, 0.18, 3.0), 0.96)
	for layer in 6:
		for i in 6:
			m.paint(Color(0.56, 0.34, 0.20).lerp(Color(0.38, 0.22, 0.13), rng.randf()), P.WOOD)
			var y := 0.32 + layer * 0.25
			var o := (i - 2.5)
			if layer % 2 == 0:
				m.tube(PackedVector3Array([Vector3(-1.8, y, o * 0.36), Vector3(1.8 + rng.randf() * 0.2, y, o * 0.36)]), PackedFloat32Array([0.13, 0.12]), 6)
			else:
				m.tube(PackedVector3Array([Vector3(o * 0.62, y, -1.1), Vector3(o * 0.62, y, 1.1 + rng.randf() * 0.15)]), PackedFloat32Array([0.13, 0.12]), 6)
	m.paint(Color(0.94, 0.90, 0.82), P.CLOTH)
	m.box(Vector3(0, 1.72, 0), Vector3(3.0, 0.1, 1.3))
	m.commit(out, solid)
	for i in 22:
		var t := TAU * i / 22.0
		var p := Vector3(cos(t) * 1.65, 1.74, sin(t) * 0.85)
		m.leaves(p, Vector3(0.17, 0.1, 0.17), 8, 0.12, Color(0.90, 0.55, 0.10), Color(1.0, 0.76, 0.20), Color(0.98, 0.96, 0.90), 0.35, rng, 0.0, p - Vector3.UP)
	m.commit(out, foliage)


func _pot(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	if variant == 0:
		m.paint(Color(0.66, 0.34, 0.20))
	else:
		m.paint(GOLD, P.PLAIN, 1.0)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.14, 0), Vector2(0.3, 0.12), Vector2(0.34, 0.28), Vector2(0.24, 0.46), Vector2(0.13, 0.52), Vector2(0.2, 0.6), Vector2(0.1, 0.58), Vector2(0, 0.5)]), 12)
	m.commit(out, solid)
	if variant == 1:
		for i in 5:
			var a := TAU * i / 5.0
			m.blade(Vector3(0, 0.55, 0), Vector3(cos(a), 1.3, sin(a)).normalized(), 0.38, 0.08, 0.1, 2, Color(0.14, 0.38, 0.12), Color(0.4, 0.6, 0.2), 0.02)
		m.commit(out, foliage)


func _firewood(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 9:
		m.paint(TEAK.lerp(Color(0.6, 0.46, 0.3), rng.randf()), P.WOOD)
		m.tube(PackedVector3Array([Vector3(-0.6, 0.08 + 0.13 * (i / 4), (i % 4) * 0.16 - 0.24), Vector3(0.6, 0.08 + 0.13 * (i / 4), (i % 4) * 0.16 - 0.2)]), PackedFloat32Array([0.07, 0.06]), 5)
	m.commit(out, solid)


## Low seat of kusha grass with a deerskin's place left empty.
func _mat(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	if variant == 0:
		m.paint(Color(0.70, 0.62, 0.32), P.THATCH)
		m.box(Vector3(0, 0, 0), Vector3(1.1, 0.07, 0.9))
	else:
		m.paint(Color(0.80, 0.24, 0.14), P.CLOTH)
		m.box(Vector3(0, 0, 0), Vector3(1.2, 0.16, 1.2), 0.92)
	m.commit(out, solid)


func _bark_line(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	# Hermits' bark garments drying on a line.
	var m := WorldMesh.new()
	m.paint(BAMBOO, P.WOOD)
	for x: float in [-1.6, 1.6]:
		m.cyl(Vector3(x, 0, 0), 0.06, 0.05, 2.1, 6)
	m.tube(PackedVector3Array([Vector3(-1.6, 2.0, 0), Vector3(0, 1.9, 0), Vector3(1.6, 2.0, 0)]), PackedFloat32Array([0.02, 0.02, 0.02]), 4)
	for i in 3:
		m.paint([Color(0.62, 0.42, 0.24), Color(0.82, 0.46, 0.18), Color(0.72, 0.55, 0.34)][i], P.CLOTH)
		m.box(Vector3(-0.95 + i * 0.95, 0.85, 0), Vector3(0.75, 1.1, 0.04))
	m.commit(out, solid)


func _flagpole(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(GOLD if variant != 3 else DARKWOOD, P.PLAIN, 1.0 if variant != 3 else 0.0)
	m.cyl(Vector3.ZERO, 0.1, 0.06, 8.0, 7)
	if variant != 3:
		_finial(m, Vector3(0, 8.0, 0), 0.8)
	m.commit(out, solid)
	var tone: Color = [Color(0.95, 0.52, 0.08), VERMILION, WHITE, Color(0.36, 0.10, 0.12)][variant % 4]
	for i in 8:
		for v in 2:
			var x0 := i * 0.42
			var x1 := x0 + 0.42
			var y0 := 7.7 - v * 0.75 * (1.0 - x0 / 3.6) - x0 * 0.12
			var y1 := 7.7 - v * 0.75 * (1.0 - x1 / 3.6) - x1 * 0.12
			var yb0 := y0 - 0.75 * (1.0 - x0 / 3.6)
			var yb1 := y1 - 0.75 * (1.0 - x1 / 3.6)
			m.color = tone if v == 0 else tone.darkened(0.08)
			var n := Vector3(0, 0.3, 1).normalized()
			var pts: Array[Vector3] = [Vector3(x0, y0, 0), Vector3(x1, y1, 0), Vector3(x1, yb1, 0), Vector3(x0, yb0, 0)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				m.extra = Vector2(pts[k].x * 0.13, 0)
				m._push(pts[k], n)
	m.commit(out, foliage)


func _bunting(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	# Garland slung between two points 8 m apart, 6 m up.
	var m := WorldMesh.new()
	for i in 17:
		var t := i / 16.0
		var p := Vector3(lerpf(-4.0, 4.0, t), 6.0 - sin(t * PI) * 1.0, 0)
		if variant == 0:
			m.leaves(p, Vector3(0.24, 0.2, 0.2), 9, 0.17, Color(0.14, 0.36, 0.12), Color(0.35, 0.55, 0.18), Color(1.0, 0.62, 0.10), 0.75, rng, 0.05, p)
		else:
			m.color = [VERMILION, Color(0.98, 0.72, 0.15), WHITE, TEAL][i % 4]
			m.extra = Vector2(0.04, 0)
			m.tri(p - Vector3(0.22, 0, 0), p + Vector3(0.22, 0, 0), p - Vector3(0, 0.55, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK)
	m.commit(out, foliage)


func _curtain(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	# Drawn-back drape filling a bay 5 m wide and 6 m high.
	var m := WorldMesh.new()
	var tone: Color = [Color(0.76, 0.15, 0.12), Color(0.92, 0.58, 0.14), PLUM, TEAL][variant % 4]
	for s: float in [-1.0, 1.0]:
		for i in 8:
			for k in 6:
				var p: Array[Vector3] = []
				for q: Vector2 in [Vector2(i, k), Vector2(i + 1, k), Vector2(i + 1, k + 1), Vector2(i, k + 1)]:
					var ty := q.y / 6.0
					var gather := lerpf(1.0, 0.32, sin(clampf(ty / 0.62, 0.0, 1.0) * PI * 0.5)) if ty < 0.62 else lerpf(0.32, 0.42, (ty - 0.62) / 0.38)
					var x := s * (2.5 - q.x / 8.0 * 2.4 * gather)
					p.append(Vector3(x, 6.0 * (1.0 - ty) + 0.06, 0.13 * sin(q.x * 2.4) * (0.5 + ty)))
				m.color = tone.lightened(0.09) if i % 2 == 0 else tone.darkened(0.16)
				if k == 5:
					m.color = GOLD
				var n := (p[1] - p[0]).cross(p[3] - p[0]).normalized()
				if n.z < 0.0:
					n = -n
				for v: int in [0, 1, 2, 0, 2, 3]:
					m.extra = Vector2(0.05 * (1.0 - p[v].y / 6.0), 0)
					m._push(p[v], n)
	m.commit(out, foliage)


func _couch(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(GOLD, P.PLAIN, 1.0)
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.75, 0.75]:
			m.lathe(Vector3(x, 0, z), PackedVector2Array([Vector2(0.16, 0), Vector2(0.2, 0.1), Vector2(0.1, 0.2), Vector2(0.17, 0.38), Vector2(0.17, 0.5)]), 8)
	m.paint(TEAK, P.WOOD)
	m.box(Vector3(0, 0.46, 0), Vector3(3.5, 0.18, 1.9))
	m.paint(Color(0.95, 0.92, 0.85), P.CLOTH)
	m.box(Vector3(0, 0.64, 0), Vector3(3.3, 0.24, 1.75), 0.95)
	m.paint(VERMILION, P.CLOTH)
	m.box(Vector3(0.7, 0.66, 0), Vector3(1.7, 0.25, 1.8), 0.96)
	m.paint(GOLD, P.CLOTH, 0.3)
	for z: float in [-0.45, 0.45]:
		m.blob(Vector3(-1.35, 1.0, z), Vector3(0.24, 0.17, 0.4), rng, 0.0, false, 5, 8)
	m.paint(TEAK, P.WOOD)
	m.box(Vector3(-1.72, 0.6, 0), Vector3(0.12, 1.1, 1.8), 0.85)
	m.commit(out, solid)


func _chest(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(TEAK, P.WOOD)
	m.box(Vector3.ZERO, Vector3(1.3, 0.6, 0.7))
	m.box(Vector3(0, 0.6, 0), Vector3(1.34, 0.2, 0.74), 0.88)
	m.paint(GOLD, P.PLAIN, 1.0)
	for x: float in [-0.45, 0.45]:
		m.box(Vector3(x, 0, 0), Vector3(0.1, 0.62, 0.74))
	m.box(Vector3(0, 0.45, 0.36), Vector3(0.2, 0.22, 0.05))
	m.commit(out, solid)


func _lattice(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	# Pierced screen, 4 m by 3.4 m.
	var m := WorldMesh.new()
	m.paint(GOLD, P.PLAIN, 0.9)
	m.box(Vector3(0, 0, 0), Vector3(4.2, 0.2, 0.25))
	m.box(Vector3(0, 3.2, 0), Vector3(4.2, 0.2, 0.25))
	for x: float in [-2.0, 2.0]:
		m.box(Vector3(x, 0.2, 0), Vector3(0.2, 3.0, 0.22))
	m.paint(TEAK, P.WOOD)
	for i in 13:
		var o := -5.0 + i * 0.6
		for s: float in [-1.0, 1.0]:
			var a := Vector3(o, 0.2, 0)
			var b := Vector3(o + 3.0, 3.2, 0)
			if a.x < -1.95:
				a = Vector3(-1.95, 0.2 + (-1.95 - o), 0)
			if b.x > 1.95:
				b = Vector3(1.95, 3.2 - (o + 3.0 - 1.95), 0)
			if b.x - a.x > 0.1:
				m.tube(PackedVector3Array([Vector3(a.x * s, a.y, 0.02 * s), Vector3(b.x * s, b.y, 0.02 * s)]), PackedFloat32Array([0.035, 0.035]), 4)
	m.commit(out, solid)


func _stall(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(TEAK, P.WOOD)
	m.box(Vector3.ZERO, Vector3(3.0, 0.85, 1.4), 0.97)
	for x: float in [-1.6, 1.6]:
		for z: float in [-0.9, 0.9]:
			m.cyl(Vector3(x, 0, z), 0.07, 0.06, 2.6, 6)
	var tone: Color = [Color(0.88, 0.45, 0.12), TEAL, Color(0.72, 0.16, 0.14)][variant % 3]
	for i in 8:
		m.paint(tone if i % 2 == 0 else Color(0.96, 0.90, 0.78), P.PLAIN)
		var x0 := -2.0 + i * 0.5
		m.quad(Vector3(x0, 2.45, 1.5), Vector3(x0 + 0.5, 2.45, 1.5), Vector3(x0 + 0.5, 3.1, 0), Vector3(x0, 3.1, 0), Vector3(0, 0.9, 0.4).normalized())
		m.quad(Vector3(x0, 2.45, -1.5), Vector3(x0 + 0.5, 2.45, -1.5), Vector3(x0 + 0.5, 3.1, 0), Vector3(x0, 3.1, 0), Vector3(0, 0.9, -0.4).normalized())
		m.quad(Vector3(x0, 2.43, 1.5), Vector3(x0 + 0.5, 2.43, 1.5), Vector3(x0 + 0.5, 3.08, 0), Vector3(x0, 3.08, 0), Vector3(0, -0.9, -0.4).normalized())
		m.quad(Vector3(x0, 2.45, 1.5), Vector3(x0 + 0.5, 2.45, 1.5), Vector3(x0 + 0.5, 2.18, 1.52), Vector3(x0, 2.18, 1.52), Vector3.BACK)
	for i in 9:
		m.paint([Color(0.98, 0.66, 0.10), Color(0.86, 0.22, 0.12), Color(0.55, 0.66, 0.20)][i % 3])
		m.blob(Vector3(-1.2 + (i % 5) * 0.6, 0.98, -0.3 + 0.55 * (i / 5)), Vector3(0.24, 0.17, 0.24), rng, 0.05, false, 4, 7)
	m.commit(out, solid)


# --- war and sea --------------------------------------------------------------------------------

func _wheel(m: WorldMesh, t: Transform3D, r: float) -> void:
	m.xf = t
	m.paint(DARKWOOD, P.WOOD)
	m.lathe(Vector3(0, -0.07, 0), PackedVector2Array([Vector2(r * 0.84, 0), Vector2(r, 0), Vector2(r, 0.14), Vector2(r * 0.84, 0.14), Vector2(r * 0.84, 0)]), 16)
	for i in 8:
		var a := TAU * i / 8.0
		m.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * r * 0.88]), PackedFloat32Array([0.05, 0.035]), 4)
	m.paint(GOLD, P.PLAIN, 1.0)
	m.lathe(Vector3(0, -0.14, 0), PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.28), Vector2(0, 0.28)]), 8)
	m.xf = Transform3D.IDENTITY


func _chariot_wreck(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var tilt := Basis(Vector3.BACK, 0.38) * Basis(Vector3.RIGHT, 0.12)
	_wheel(m, Transform3D(tilt * Basis(Vector3.BACK, PI * 0.5), Vector3(-1.05, 0.78, 0)), 0.85)
	_wheel(m, Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(2.3, 0.12, 0.9)), 0.85)
	m.xf = Transform3D(tilt, Vector3(0, 0.55, 0))
	m.paint(Color(0.55, 0.14, 0.10), P.WOOD)
	m.box(Vector3(0, 0, 0), Vector3(1.7, 0.14, 1.9))
	m.box(Vector3(0, 0.14, 0.9), Vector3(1.7, 0.95, 0.1), 1.06)
	for x: float in [-0.82, 0.82]:
		m.box(Vector3(x, 0.14, 0.2), Vector3(0.09, 0.75, 1.5))
	m.paint(GOLD, P.PLAIN, 1.0)
	m.box(Vector3(0, 1.08, 0.9), Vector3(1.85, 0.1, 0.16))
	m.paint(DARKWOOD, P.WOOD)
	m.tube(PackedVector3Array([Vector3(0, 0.05, 0.9), Vector3(0.1, -0.1, 2.2), Vector3(0.3, 0.25, 3.3)]), PackedFloat32Array([0.09, 0.08, 0.05]), 6)
	m.commit(out, solid)


func _arrows(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 7:
		var p := Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.4, 1.4))
		var dir := Vector3(rng.randf_range(-0.4, 0.4), 1.0, rng.randf_range(0.2, 0.7)).normalized()
		m.paint(Color(0.55, 0.40, 0.24), P.WOOD)
		m.tube(PackedVector3Array([p - dir * 0.05, p + dir * 0.85]), PackedFloat32Array([0.018, 0.018]), 4)
		m.paint([WHITE, VERMILION, GOLD][i % 3])
		for k in 3:
			var side := dir.cross(Vector3.RIGHT).rotated(dir, TAU * k / 3.0) * 0.07
			m.tri(p + dir * 0.62, p + dir * 0.86 + side, p + dir * 0.86, side.cross(dir), side.cross(dir), side.cross(dir))
			m.tri(p + dir * 0.62, p + dir * 0.86 + side, p + dir * 0.86, -side.cross(dir), -side.cross(dir), -side.cross(dir))
	m.commit(out, solid)


func _shield(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.xf = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.12, 0))
	m.paint(PLUM)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.5, 0), Vector2(0.4, 0.1), Vector2(0.15, 0.17)]), 14)
	m.paint(GOLD, P.PLAIN, 1.0)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 0.17), Vector2(0.1, 0.24), Vector2(0, 0.26)]), 10)
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.5, -0.03), Vector2(0.56, 0.0), Vector2(0.49, 0.05)]), 14)
	m.xf = Transform3D(Basis(Vector3.BACK, 1.35), Vector3(0.9, 0.06, 0.3))
	m.paint(DARKWOOD, P.WOOD)
	m.cyl(Vector3.ZERO, 0.035, 0.03, 2.2, 5)
	m.paint(Color(0.75, 0.77, 0.80), P.PLAIN, 0.8)
	m.lathe(Vector3(0, 2.2, 0), PackedVector2Array([Vector2(0.03, 0), Vector2(0.1, 0.12), Vector2(0, 0.45)]), 4, true)
	m.commit(out, solid)


## Uprooted trunk laid into the causeway, its crown still in leaf (Yuddha 22).
func _felled_tree(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.42, 0.30, 0.20), P.WOOD)
	m.tube(PackedVector3Array([Vector3(-4.0, 0.25, 0), Vector3(-1, 0.28, 0.2), Vector3(3.0, 0.4, 0)]), PackedFloat32Array([0.42, 0.3, 0.16]), 8)
	for i in 7:
		var a := TAU * i / 7.0
		m.tube(PackedVector3Array([Vector3(-3.8, 0.3, 0), Vector3(-4.5, 0.35 + sin(a) * 0.5, cos(a) * 0.6), Vector3(-4.9, 0.35 + sin(a) * 0.9, cos(a) * 1.1)]), PackedFloat32Array([0.16, 0.08, 0.02]), 4)
	m.commit(out, solid)
	for i in 4:
		m.leaves(Vector3(2.6 + i * 0.6, 0.65, (i % 2 - 0.5) * 1.3), Vector3(0.95, 0.55, 0.9), 34, 0.4, Color(0.16, 0.32, 0.12), Color(0.45, 0.58, 0.20), Color(0.98, 0.72, 0.25), 0.14, rng, 0.05, Vector3(3, 0, 0))
	m.commit(out, foliage)


func _swan(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.97, 0.97, 0.95))
	m.blob(Vector3(0, 0.2, 0), Vector3(0.24, 0.2, 0.42), rng, 0.0, false, 6, 8)
	m.tube(PackedVector3Array([Vector3(0, 0.25, 0.32), Vector3(0, 0.48, 0.5), Vector3(0, 0.75, 0.42), Vector3(0, 0.86, 0.5)]), PackedFloat32Array([0.1, 0.06, 0.05, 0.065]), 6)
	m.blob(Vector3(0, 0.87, 0.53), Vector3(0.07, 0.065, 0.1), rng, 0.0, false, 4, 6)
	m.xf = Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0, 0.25, -0.35))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.13, 0), Vector2(0, 0.3)]), 6)
	m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.55), Vector3(0, 0.86, 0.6))
	m.paint(Color(0.93, 0.42, 0.12))
	m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.035, 0), Vector2(0, 0.15)]), 5)
	m.commit(out, solid)


## Hill of terraces for a city that climbs: radius 1 at the foot, scaled when placed.
func _terraces(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var y := -4.0
	for i in 3:
		var r := 62.0 - i * 19.0
		m.paint(Color(0.50, 0.42, 0.33), P.ROCK)
		var profile := PackedVector2Array([Vector2(r + 7.0, y), Vector2(r + 1.5, y + 7.0), Vector2(r, y + 13.0), Vector2(r - 1.0, y + 13.0)])
		m.lathe(Vector3.ZERO, profile, 40, true)
		m.paint(Color(0.35, 0.46, 0.20), P.ROCK)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(r - 0.8, y + 13.0), Vector2(r - 22.0, y + 13.4)]), 40)
		y += 13.0
	m.commit(out, solid)


func _vimana_house(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	_building(out, 1 + variant % 2, Color(0.95, 0.90, 0.80), GOLD, GOLD, 1.0, rng)


func _balustrade(out: ArrayMesh, variant: int, rng: RandomNumberGenerator) -> void:
	# A 5 m run of railing with bells (0 gold and gem, 1 stone, 2 coral).
	var m := WorldMesh.new()
	var tone: Color = [GOLD, WHITE, CORAL][variant]
	var metal := 1.0 if variant == 0 else 0.0
	m.paint(tone, P.PLAIN, metal)
	m.box(Vector3(0, 0, 0), Vector3(5.1, 0.18, 0.36))
	m.box(Vector3(0, 0.98, 0), Vector3(5.1, 0.16, 0.34), 1.04)
	for i in 6:
		m.lathe(Vector3(-2.08 + i * 0.83, 0.18, 0), PackedVector2Array([Vector2(0.09, 0), Vector2(0.13, 0.2), Vector2(0.06, 0.42), Vector2(0.12, 0.6), Vector2(0.09, 0.8)]), 6)
	m.box(Vector3(-2.5, 0, 0), Vector3(0.36, 1.4, 0.42))
	_finial(m, Vector3(-2.5, 1.4, 0), 0.55)
	if variant == 0:
		m.paint(Color(0.10, 0.55, 0.52), P.PLAIN, 0.3, 0.25)
		m.blob(Vector3(-2.5, 0.8, 0.22), Vector3(0.1, 0.14, 0.06), rng, 0.0, false, 4, 6)
		m.paint(GOLD, P.PLAIN, 1.0)
		for i in 5:
			m.lathe(Vector3(-1.66 + i * 0.83, 0.74, 0.0), PackedVector2Array([Vector2(0.09, 0), Vector2(0.07, 0.08), Vector2(0.03, 0.16), Vector2(0, 0.18)]), 6)
	m.commit(out, solid)


func _puff(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf()
		var r := rng.randf_range(2.2, 4.2) if i > 0 else 5.0
		m.blob(Vector3(cos(a) * 5.0, r * 0.35, sin(a) * 3.0) if i > 0 else Vector3(0, 1.8, 0), Vector3(r, r * 0.7, r), rng, 0.0, false, 9, 14)
	m.commit(out, null)


func _boat(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	var ribs := 10
	for i in ribs:
		var t0 := float(i) / ribs * 2.0 - 1.0
		var t1 := float(i + 1) / ribs * 2.0 - 1.0
		var rows: Array = []
		for t: float in [t0, t1]:
			var w := 0.95 * pow(1.0 - t * t, 0.6) + 0.04
			var lift := 0.75 * pow(absf(t), 3.0)
			rows.append([Vector3(-w, 0.75 + lift, t * 3.6), Vector3(-w * 0.7, 0.1 + lift * 0.8, t * 3.4), Vector3(w * 0.7, 0.1 + lift * 0.8, t * 3.4), Vector3(w, 0.75 + lift, t * 3.6)])
		m.paint(TEAK, P.WOOD)
		for k in 3:
			var a: Vector3 = rows[0][k]
			var b: Vector3 = rows[0][k + 1]
			var c: Vector3 = rows[1][k + 1]
			var d: Vector3 = rows[1][k]
			var n := (b - a).cross(d - a).normalized()
			if n.dot(Vector3((a.x + b.x), -0.6, 0)) < 0.0:
				n = -n
			m.quad(a, b, c, d, n)
			var inset := -n * 0.05
			m.quad(a + inset, b + inset, c + inset, d + inset, -n)
		m.paint(GOLD, P.PLAIN, 0.6)
		for k: int in [0, 3]:
			m.tube(PackedVector3Array([rows[0][k], rows[1][k]]), PackedFloat32Array([0.05, 0.05]), 4)
	m.paint(BAMBOO, P.WOOD)
	for z: float in [-1.6, 0.0, 1.6]:
		m.box(Vector3(0, 0.55, z), Vector3(1.6, 0.07, 0.4))
	m.commit(out, solid)


## Thatched shelter on bamboo posts, open on every side.
func _shed(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(MUD, P.PLASTER)
	m.box(Vector3.ZERO, Vector3(10.0, 0.2, 7.4), 0.98)
	m.paint(BAMBOO, P.WOOD)
	for x: float in [-4.4, 0.0, 4.4]:
		for z: float in [-3.1, 3.1]:
			m.cyl(Vector3(x, 0.2, z), 0.13, 0.11, 4.0, 7)
	for z: float in [-3.1, 3.1]:
		m.tube(PackedVector3Array([Vector3(-5.2, 4.15, z), Vector3(5.2, 4.15, z)]), PackedFloat32Array([0.12, 0.12]), 6)
	m.paint(THATCH, P.THATCH)
	m.vault(Vector3(0, 4.1, 0), 11.0, 7.6, 2.9, THATCH.lightened(0.12))
	m.paint(THATCH.darkened(0.35), P.THATCH)
	m.quad(Vector3(-5.4, 4.3, -3.6), Vector3(5.4, 4.3, -3.6), Vector3(5.4, 4.3, 3.6), Vector3(-5.4, 4.3, 3.6), Vector3.DOWN)
	m.commit(out, solid)


## Stepped golden seat built round the shimshapa's trunk.
func _terrace_ring(out: ArrayMesh, _variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	for i in 2:
		var r := 3.6 - i * 0.9
		m.paint(CORAL, P.MASONRY)
		m.lathe(Vector3(0, i * 0.35, 0), PackedVector2Array([Vector2(r, 0), Vector2(r, 0.28)]), 24)
		m.paint(GOLD, P.PLAIN, 0.7)
		m.lathe(Vector3(0, i * 0.35, 0), PackedVector2Array([Vector2(r + 0.06, 0.27), Vector2(r + 0.06, 0.35), Vector2(r - 1.0 if i == 0 else 0.0, 0.35)]), 24)
	m.commit(out, solid)


## Kerb of gems and gold around a pond of the given variant's sides.
func _pool_rim(out: ArrayMesh, variant: int, _rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	if variant == 0:
		m.paint(WHITE, P.PLASTER)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.17, 0), Vector2(1.17, 0.022), Vector2(1.08, 0.022), Vector2(1.08, 0.045), Vector2(1.0, 0.045), Vector2(1.0, 0)]), 32)
		m.paint(CORAL)
		m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.075, 0.046), Vector2(1.03, 0.046)]), 32)
	m.commit(out, solid)


func _nest_of_rocks(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	# Broken blocks fitted together, the fabric of the causeway.
	var m := WorldMesh.new()
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf()
		var r := rng.randf_range(0.6, 1.5)
		m.paint(STONE.lerp(Color(0.48, 0.40, 0.34), rng.randf()), P.ROCK)
		m.blob(Vector3(cos(a) * 1.9, r * 0.2, sin(a) * 1.9), Vector3(r * 1.2, r * 0.8, r), rng, 0.18, true, 5, 7)
	m.commit(out, solid)


func _laid_trunk(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	# Mostly buried: only its back stands 5 cm proud of the roadway.
	var m := WorldMesh.new()
	m.paint(Color(0.78, 0.55, 0.35).lerp(Color(0.92, 0.74, 0.52), rng.randf()), P.WOOD)
	var r := rng.randf_range(0.7, 1.0)
	m.tube(PackedVector3Array([Vector3(-5.2, 0.045 - r * 0.8, 0), Vector3(0, 0.055 - r, rng.randf_range(-0.2, 0.2)), Vector3(5.4, 0.04 - r * 0.7, 0)]), PackedFloat32Array([r * 0.8, r, r * 0.7]), 12)
	m.commit(out, solid)


func _laid_slab(out: ArrayMesh, _variant: int, rng: RandomNumberGenerator) -> void:
	var m := WorldMesh.new()
	m.paint(Color(0.80, 0.76, 0.68).lerp(Color(0.95, 0.90, 0.80), rng.randf()), P.PLASTER)
	var top: Array[Vector3] = []
	for i in 6:
		var a := TAU * (i + rng.randf() * 0.6) / 6.0
		top.append(Vector3(cos(a) * rng.randf_range(0.55, 0.9), rng.randf_range(0.015, 0.045), sin(a) * rng.randf_range(0.45, 0.7)))
	for i in 6:
		var p := top[i]
		var q := top[(i + 1) % 6]
		m.tri(Vector3(0, 0.05, 0), p, q, Vector3.UP, Vector3.UP, Vector3.UP)
		var n := Vector3(p.x + q.x, 0.6, p.z + q.z).normalized()
		m.quad(p, q, Vector3(q.x * 1.1, -0.1, q.z * 1.1), Vector3(p.x * 1.1, -0.1, p.z * 1.1), n)
	m.commit(out, solid)

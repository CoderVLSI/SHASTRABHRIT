class_name WorldMesh
extends RefCounted
## Builds vertex-coloured geometry in code. Winding is always taken from the normals given.

enum Pattern { PLAIN, MASONRY, THATCH, WOOD, ROCK, PLASTER, TILES, CLOTH }

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var uvs := PackedVector2Array()
var uvs2 := PackedVector2Array()

## Applied to everything added while it is set.
var xf := Transform3D.IDENTITY
var color := Color.WHITE
var surface := Vector2.ZERO
var extra := Vector2.ZERO


func paint(c: Color, pattern: int = Pattern.PLAIN, metal := 0.0, glow := 0.0) -> WorldMesh:
	color = c
	surface = Vector2(metal, glow)
	extra = Vector2(0.0, pattern)
	return self


func at(p: Vector3, yaw := 0.0, scale := Vector3.ONE) -> WorldMesh:
	xf = Transform3D(Basis(Vector3.UP, yaw).scaled_local(scale), p)
	return self


func commit(mesh: ArrayMesh, material: Material) -> void:
	if verts.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uvs2
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	verts = PackedVector3Array()
	norms = PackedVector3Array()
	cols = PackedColorArray()
	uvs = PackedVector2Array()
	uvs2 = PackedVector2Array()
	xf = Transform3D.IDENTITY


func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if (c - a).cross(b - a).dot(na + nb + nc) < 0.0:
		_push(a, na)
		_push(c, nc)
		_push(b, nb)
	else:
		_push(a, na)
		_push(b, nb)
		_push(c, nc)


func _push(p: Vector3, n: Vector3) -> void:
	verts.append(xf * p)
	norms.append((xf.basis * n).normalized())
	cols.append(color)
	uvs.append(surface)
	uvs2.append(extra)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	tri(a, b, c, n, n, n)
	tri(a, c, d, n, n, n)


func quad_smooth(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
	tri(a, b, c, na, nb, nc)
	tri(a, c, d, na, nc, nd)


## Box standing on `base`; `top` scales the upper face for tapers and flared cornices.
func box(base: Vector3, size: Vector3, top := 1.0, bottom := true) -> void:
	var h := size * 0.5
	var l: Array[Vector3] = []
	var u: Array[Vector3] = []
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		l.append(base + Vector3(s.x * h.x, 0.0, s.y * h.z))
		u.append(base + Vector3(s.x * h.x * top, size.y, s.y * h.z * top))
	var out: Array[Vector3] = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	for i in 4:
		var j := (i + 1) % 4
		var n := (u[i] - l[i]).cross(l[j] - l[i]).normalized()
		if n.dot(out[i]) < 0.0:
			n = -n
		quad(l[i], l[j], u[j], u[i], n)
	quad(u[0], u[1], u[2], u[3], Vector3.UP)
	if bottom:
		quad(l[0], l[1], l[2], l[3], Vector3.DOWN)


## Turned shape. `profile` runs bottom to top as (radius, height). Few sides read as faceted.
func lathe(base: Vector3, profile: PackedVector2Array, sides: int, flat := false, spin := 0.0) -> void:
	var ring := PackedVector2Array()
	for i in sides + 1:
		var a := TAU * float(i) / float(sides) + spin
		ring.append(Vector2(cos(a), sin(a)))
	for s in profile.size() - 1:
		var p := profile[s]
		var q := profile[s + 1]
		var slope := Vector2(q.y - p.y, p.x - q.x)
		if slope.length_squared() < 0.0000001:
			continue
		slope = slope.normalized()
		for i in sides:
			var r0 := ring[i]
			var r1 := ring[i + 1]
			var n0 := Vector3(r0.x * slope.x, slope.y, r0.y * slope.x)
			var n1 := Vector3(r1.x * slope.x, slope.y, r1.y * slope.x)
			if flat:
				n0 = (n0 + n1).normalized()
				n1 = n0
			var a := base + Vector3(r0.x * p.x, p.y, r0.y * p.x)
			var b := base + Vector3(r1.x * p.x, p.y, r1.y * p.x)
			var c := base + Vector3(r1.x * q.x, q.y, r1.y * q.x)
			var d := base + Vector3(r0.x * q.x, q.y, r0.y * q.x)
			if p.x > 0.0001:
				tri(a, b, c, n0, n1, n1)
			if q.x > 0.0001:
				tri(a, c, d, n0, n1, n0)


func cyl(base: Vector3, r0: float, r1: float, h: float, sides := 8) -> void:
	lathe(base, PackedVector2Array([Vector2(r0, 0.0), Vector2(r1, h), Vector2(0.0, h)]), sides)


## Round-sectioned path for trunks, branches, ropes and curved beams.
func tube(points: PackedVector3Array, radii: PackedFloat32Array, sides := 6) -> void:
	var prev: Array[Vector3] = []
	var prev_n: Array[Vector3] = []
	var side := Vector3.RIGHT
	for i in points.size():
		var dir := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		side = (side - dir * side.dot(dir))
		if side.length_squared() < 0.001:
			side = dir.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := dir.cross(side)
		var ring: Array[Vector3] = []
		var ring_n: Array[Vector3] = []
		for k in sides + 1:
			var a := TAU * float(k) / float(sides)
			var n := side * cos(a) + up * sin(a)
			ring_n.append(n)
			ring.append(points[i] + n * radii[i])
		if i > 0:
			for k in sides:
				quad_smooth(prev[k], prev[k + 1], ring[k + 1], ring[k], prev_n[k], prev_n[k + 1], ring_n[k + 1], ring_n[k])
		prev = ring
		prev_n = ring_n


## Barrel-vaulted roof along X with horseshoe gables, the roof of early Indian timber halls.
func vault(base: Vector3, length: float, width: float, height: float, rim: Color, metal := 0.0) -> void:
	var segs := 10
	var pts: Array[Vector2] = []
	for i in segs + 1:
		var a := PI * float(i) / float(segs)
		var z := cos(a) * width * 0.5 * (1.0 + 0.14 * sin(a))
		var y := pow(sin(a), 0.72) * height
		if i == segs / 2:
			y += height * 0.1
		pts.append(Vector2(z, y))
	var hx := length * 0.5
	for i in segs:
		var p := pts[i]
		var q := pts[i + 1]
		var n := Vector3(0.0, p.x - q.x, q.y - p.y).normalized()
		if n.dot(Vector3(0.0, (p.y + q.y) * 0.5 + 0.1, (p.x + q.x) * 0.5)) < 0.0:
			n = -n
		quad(base + Vector3(-hx, p.y, p.x), base + Vector3(hx, p.y, p.x), base + Vector3(hx, q.y, q.x), base + Vector3(-hx, q.y, q.x), n)
	var keep := [color, surface, extra]
	for s: float in [-1.0, 1.0]:
		paint(rim, Pattern.PLAIN, metal)
		for i in segs:
			var p := pts[i]
			var q := pts[i + 1]
			var x := s * (hx + 0.12)
			quad(base + Vector3(x, p.y * 1.05, p.x * 1.05), base + Vector3(x, q.y * 1.05, q.x * 1.05), base + Vector3(x, q.y * 0.82, q.x * 0.82), base + Vector3(x, p.y * 0.82, p.x * 0.82), Vector3(s, 0, 0))
			var n := Vector3(0.0, p.y + q.y, p.x + q.x).normalized()
			quad(base + Vector3(x, p.y * 1.05, p.x * 1.05), base + Vector3(x, q.y * 1.05, q.x * 1.05), base + Vector3(x - s * 0.5, q.y * 1.05, q.x * 1.05), base + Vector3(x - s * 0.5, p.y * 1.05, p.x * 1.05), n)
		paint(rim.darkened(0.55), Pattern.WOOD)
		for i in segs:
			tri(base + Vector3(s * hx * 0.98, 0.0, 0.0), base + Vector3(s * hx * 0.98, pts[i].y, pts[i].x), base + Vector3(s * hx * 0.98, pts[i + 1].y, pts[i + 1].x), Vector3(s, 0, 0), Vector3(s, 0, 0), Vector3(s, 0, 0))
	color = keep[0]
	surface = keep[1]
	extra = keep[2]


## Lumpy rounded mass. `rough` displaces it, `facet` gives broken stone rather than a smooth shape.
func blob(center: Vector3, radius: Vector3, rng: RandomNumberGenerator, rough := 0.2, facet := true, rings := 5, sides := 8) -> void:
	var grid: Array[PackedVector3Array] = []
	for i in rings + 1:
		var lat := PI * float(i) / float(rings)
		var row := PackedVector3Array()
		for k in sides:
			var lon := TAU * (float(k) + 0.5 * float(i % 2)) / float(sides)
			var k_out := 1.0 + (rng.randf() - 0.5) * 2.0 * rough
			if i == 0 or i == rings:
				k_out = 1.0
			row.append(Vector3(sin(lat) * cos(lon), -cos(lat), sin(lat) * sin(lon)) * k_out)
		row.append(row[0])
		grid.append(row)
	for i in rings:
		for k in sides:
			var a := grid[i][k]
			var b := grid[i][k + 1]
			var c := grid[i + 1][k + 1]
			var d := grid[i + 1][k]
			_blob_tri(center, radius, a, b, c, facet)
			_blob_tri(center, radius, a, c, d, facet)


func _blob_tri(center: Vector3, radius: Vector3, a: Vector3, b: Vector3, c: Vector3, facet: bool) -> void:
	var pa := a * radius
	var pb := b * radius
	var pc := c * radius
	var n := (pc - pa).cross(pb - pa)
	if n.length_squared() < 0.0000001:
		return
	if facet:
		n = n.normalized()
		if n.dot(pa + pb + pc) < 0.0:
			n = -n
		tri(center + pa, center + pb, center + pc, n, n, n)
	else:
		tri(center + pa, center + pb, center + pc, (a / radius).normalized(), (b / radius).normalized(), (c / radius).normalized())


## A tuft of leaf blades over a sphere. Normals follow the whole canopy, so it lights as one soft mass.
func leaves(center: Vector3, radius: Vector3, count: int, leaf: float, dark: Color, light: Color, bloom: Color, bloom_share: float, rng: RandomNumberGenerator, sway: float, canopy: Vector3) -> void:
	extra = Vector2(sway, 0.0)
	surface = Vector2.ZERO
	var golden := PI * (3.0 - sqrt(5.0))
	var turn := rng.randf() * TAU
	for i in count:
		var y := 1.0 - 2.0 * (float(i) + 0.5) / float(count)
		if y < -0.75:
			continue
		var r := sqrt(1.0 - y * y)
		var dir := Vector3(cos(golden * i + turn) * r, y, sin(golden * i + turn) * r)
		var p := center + dir * radius * rng.randf_range(0.78, 1.08)
		var n := ((p - canopy).normalized() + dir * 0.7 + Vector3.UP * 0.25).normalized()
		var t := Vector3(rng.randf() - 0.5, rng.randf() - 0.7, rng.randf() - 0.5).cross(dir)
		if t.length_squared() < 0.001:
			t = Vector3.RIGHT
		t = t.normalized() * leaf * rng.randf_range(0.75, 1.25)
		var b := dir.cross(t) * 0.42
		var lift := dir * leaf * 0.22
		if rng.randf() < bloom_share * clampf(0.7 + dir.y, 0.2, 1.5):
			color = bloom.lerp(Color.WHITE, rng.randf() * 0.18)
			t *= 0.62
			b *= 1.15
		else:
			color = dark.lerp(light, clampf(0.5 + 0.42 * dir.y + rng.randf_range(-0.22, 0.22), 0.0, 1.0))
		tri(p - t, p + b + lift, p + t, n, n, n)
		tri(p - t, p - b + lift, p + t, n, n, n)
	color = dark.lerp(light, 0.22)
	extra = Vector2(sway * 0.6, 0.0)
	blob(center, radius * 0.8, rng, 0.08, false, 4, 7)


## Arching strip, used for palm fronds, plantain leaves, ferns, reeds and grass.
func blade(root: Vector3, dir: Vector3, length: float, width: float, droop: float, segs: int, dark: Color, light: Color, sway: float) -> void:
	surface = Vector2.ZERO
	var side := dir.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized()
	var prev := root
	var prev_w := width * 0.25
	for i in segs:
		var t := float(i + 1) / float(segs)
		var p := root + dir * length * t + Vector3.DOWN * droop * t * t
		var w := width * sin(PI * clampf(0.12 + t * 0.88, 0.0, 1.0))
		var n := (side.cross(p - prev)).normalized()
		if n.y < 0.0:
			n = -n
		n = (n + Vector3.UP * 0.4).normalized()
		var fold := Vector3.UP * w * 0.35
		color = dark.lerp(light, t)
		extra = Vector2(sway * t, 0.0)
		quad(prev, p, p + side * w - fold, prev + side * prev_w - fold * (prev_w / maxf(w, 0.001)), (n + side * 0.35).normalized())
		quad(prev, p, p - side * w - fold, prev - side * prev_w - fold * (prev_w / maxf(w, 0.001)), (n - side * 0.35).normalized())
		prev = p
		prev_w = w

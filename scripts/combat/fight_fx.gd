class_name FightFx
extends Node3D
## Pooled ground marks, puffs, clouds, fires and sounds for a fight.

const DANGER := Color(0.95, 0.32, 0.12)
const HOLY := Color(1.0, 0.82, 0.35)
const SOUND := Color(0.75, 0.9, 1.0)

const MARK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float progress = 0.0;
uniform int shape = 0; // 0 filling circle, 1 filling strip, 2 widening ring, 3 steady ring
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	if (shape == 1) {
		float edge = max(abs(p.x), 0.0);
		a = 0.14 + 0.32 * step(1.0 - UV.y, progress) + 0.5 * smoothstep(0.86, 0.94, edge);
	} else if (shape == 2) {
		a = smoothstep(0.16, 0.0, abs(r - progress * 0.92)) * (1.0 - progress);
	} else if (shape == 3) {
		a = smoothstep(0.1, 0.0, abs(r - 0.88)) * (0.6 + 0.4 * sin(progress * 40.0));
	} else {
		a = (0.14 + 0.32 * step(r, progress) + 0.6 * smoothstep(0.86, 0.94, r)) * step(r, 1.0);
	}
	ALBEDO = tint.rgb;
	ALPHA = a * tint.a;
}
"""


class Mark:
	var node: MeshInstance3D
	var material: ShaderMaterial
	var left := 0.0
	var span := 1.0
	var radius := 0.0
	## Strips run from `node` along `direction`.
	var direction := Vector3.ZERO
	var length := 0.0
	var harmful := false


class Zone:
	var particles: CPUParticles3D
	var place := Vector3.ZERO
	var radius := 0.0
	var left := 0.0
	var fire := false


var _marks: Array[Mark] = []
var _zones: Array[Zone] = []
var _puffs: Array[CPUParticles3D] = []
var _next_puff := 0
var _players: Array[AudioStreamPlayer3D] = []
var _next_player := 0

static var _shader: Shader
static var _quad: PlaneMesh
static var _soft: Texture2D


func _init() -> void:
	name = "FightFx"
	if _shader == null:
		_shader = Shader.new()
		_shader.code = MARK_SHADER
		_quad = PlaneMesh.new()
		_quad.size = Vector2(2, 2)
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		texture.width = 64
		texture.height = 64
		_soft = texture
	for i in 14:
		var puff := _emitter(false)
		_puffs.append(puff)
		add_child(puff)
	for i in 12:
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 14.0
		player.max_distance = 90.0
		_players.append(player)
		add_child(player)


func _emitter(additive: bool) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.emitting = false
	emitter.one_shot = true
	emitter.explosiveness = 0.92
	emitter.amount = 14
	emitter.lifetime = 0.6
	emitter.direction = Vector3.UP
	emitter.spread = 80.0
	emitter.gravity = Vector3(0, -2.5, 0)
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _soft
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.proximity_fade_enabled = false
	quad.material = material
	emitter.mesh = quad
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.85))
	fade.set_color(1, Color(1, 1, 1, 0))
	emitter.color_ramp = fade
	return emitter


func puff(at: Vector3, color: Color, size := 0.4, speed := 2.5) -> void:
	var emitter := _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _puffs.size()
	emitter.global_position = at
	emitter.color = color
	emitter.scale_amount_min = size * 0.6
	emitter.scale_amount_max = size * 1.3
	emitter.initial_velocity_min = speed * 0.4
	emitter.initial_velocity_max = speed
	emitter.restart()


func sound(which: String, at: Vector3, volume := 0.0, pitch := 1.0) -> void:
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = FightSounds.get_sound(which)
	player.global_position = at
	player.volume_db = volume
	player.pitch_scale = pitch
	player.play()


# --- Marks -------------------------------------------------------------------

func _take_mark(shape: int, color: Color, seconds: float) -> Mark:
	var mark: Mark = null
	for one in _marks:
		if one.left <= 0.0:
			mark = one
			break
	if mark == null:
		mark = Mark.new()
		mark.node = MeshInstance3D.new()
		mark.node.mesh = _quad
		mark.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.material = ShaderMaterial.new()
		mark.material.shader = _shader
		mark.node.material_override = mark.material
		add_child(mark.node)
		_marks.append(mark)
	mark.left = seconds
	mark.span = seconds
	mark.harmful = false
	mark.length = 0.0
	mark.material.set_shader_parameter("shape", shape)
	mark.material.set_shader_parameter("tint", color)
	mark.material.set_shader_parameter("progress", 0.0)
	mark.node.visible = true
	return mark


func circle(at: Vector3, radius: float, seconds: float, color := DANGER) -> Mark:
	var mark := _take_mark(0, color, seconds)
	mark.radius = radius
	mark.harmful = color == DANGER
	mark.node.global_transform = Transform3D(Basis.from_scale(Vector3(radius, 1, radius)), Vector3(at.x, 0.06, at.z))
	return mark


func strip(from: Vector3, direction: Vector3, length: float, half_width: float, seconds: float) -> Mark:
	var mark := _take_mark(1, DANGER, seconds)
	mark.radius = half_width
	mark.length = length
	mark.direction = direction
	mark.harmful = true
	var basis := Basis(Vector3.UP.cross(direction) * half_width, Vector3.UP, -direction * length * 0.5)
	mark.node.global_transform = Transform3D(basis, Vector3(from.x, 0.06, from.z) + direction * length * 0.5)
	return mark


func ring(at: Vector3, radius: float, seconds: float, color: Color, steady := false) -> void:
	var mark := _take_mark(3 if steady else 2, color, seconds)
	mark.radius = radius
	mark.node.global_transform = Transform3D(Basis.from_scale(Vector3(radius, 1, radius)), Vector3(at.x, 0.07, at.z))


## The way out of a blow that is about to land here, or zero if the ground is safe.
func way_out(at: Vector3, within: float) -> Vector3:
	for mark in _marks:
		if mark.left <= 0.0 or not mark.harmful or mark.left > within:
			continue
		if mark.length > 0.0:
			var from := mark.node.global_position - mark.direction * mark.length * 0.5
			var along := (at - from).dot(mark.direction)
			var side := (at - from).dot(Vector3.UP.cross(mark.direction))
			if along > -0.5 and along < mark.length + 0.5 and absf(side) < mark.radius + 0.5:
				return Vector3.UP.cross(mark.direction) * (1.0 if side >= 0.0 else -1.0)
		else:
			var away := at - mark.node.global_position
			away.y = 0.0
			if away.length() < mark.radius + 0.4:
				return away.normalized() if away.length() > 0.05 else Vector3.RIGHT
	for zone in _zones:
		if zone.left > 0.0 and zone.fire and zone.place.distance_to(at) < zone.radius + 0.4:
			return (at - zone.place).normalized() if at.distance_to(zone.place) > 0.05 else Vector3.RIGHT
	return Vector3.ZERO


# --- Zones -------------------------------------------------------------------

func _take_zone(fire: bool) -> Zone:
	for zone in _zones:
		if zone.left <= 0.0 and zone.fire == fire and not zone.particles.emitting:
			return zone
	var zone := Zone.new()
	zone.fire = fire
	zone.particles = _emitter(fire)
	zone.particles.one_shot = false
	zone.particles.explosiveness = 0.0
	zone.particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	add_child(zone.particles)
	_zones.append(zone)
	return zone


func add_fire(at: Vector3, radius: float, seconds: float) -> void:
	var zone := _take_zone(true)
	zone.place = Vector3(at.x, 0, at.z)
	zone.radius = radius
	zone.left = seconds
	var p := zone.particles
	p.global_position = zone.place + Vector3(0, 0.1, 0)
	p.amount = 18
	p.lifetime = 0.7
	p.emission_sphere_radius = radius * 0.8
	p.gravity = Vector3(0, 2.5, 0)
	p.spread = 15.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.6
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.8
	p.color = Color(1.0, 0.45, 0.12)
	p.emitting = true


func add_dust(at: Vector3, radius: float, seconds: float) -> void:
	var zone := _take_zone(false)
	zone.place = Vector3(at.x, 0, at.z)
	zone.radius = radius
	zone.left = seconds
	var p := zone.particles
	p.global_position = zone.place + Vector3(0, 1.0, 0)
	p.amount = 40
	p.lifetime = 2.2
	p.preprocess = 0.5
	p.emission_sphere_radius = radius * 0.8
	p.gravity = Vector3(0, 0.1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = Color(0.62, 0.52, 0.4, 0.55)
	p.emitting = true


func inside(at: Vector3, fire: bool) -> bool:
	for zone in _zones:
		if zone.left > 0.0 and zone.fire == fire and Vector2(at.x - zone.place.x, at.z - zone.place.z).length() < zone.radius:
			return true
	return false


## Water puts out fire; wind clears dust.
func clear_zones(at: Vector3, radius: float, fire: bool) -> void:
	for zone in _zones:
		if zone.left > 0.0 and zone.fire == fire and zone.place.distance_to(at) < radius + zone.radius:
			zone.left = 0.0
			zone.particles.emitting = false


func _physics_process(delta: float) -> void:
	for mark in _marks:
		if mark.left <= 0.0:
			continue
		mark.left -= delta
		if mark.left <= 0.0:
			mark.node.visible = false
		else:
			mark.material.set_shader_parameter("progress", 1.0 - mark.left / mark.span)
	for zone in _zones:
		if zone.left > 0.0:
			zone.left -= delta
			if zone.left <= 0.0:
				zone.particles.emitting = false

shader_type spatial;
// Shoreline fade is computed from the shore line, not the depth buffer, so both renderers agree.
render_mode cull_disabled, depth_draw_opaque;
#include "res://assets/shaders/world_noise.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.25, 0.6, 0.58);
uniform vec3 deep : source_color = vec3(0.04, 0.2, 0.34);
uniform vec3 sky_tint : source_color = vec3(0.7, 0.85, 0.95);
uniform vec3 foam_color : source_color = vec3(0.95, 0.97, 0.96);
uniform vec2 shore_dir = vec2(0.0, -1.0);
uniform float shore_dist = 26.0;
// Above zero the water has two shores this far apart: a causeway's sides or a pool's radius.
uniform float mirrored = 0.0;
uniform float pool_radius = 0.0;
uniform vec2 pool_center = vec2(0.0);
uniform vec2 flow = vec2(0.4, 0.05);
uniform float swell = 0.0;
uniform float ripple = 1.0;
uniform float surf = 0.4;

varying vec3 wp;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = smoothstep(42.0, 90.0, length(w.xz));
	VERTEX.y += swell * far * (sin(w.x * 0.11 + TIME * 0.8) + sin(w.z * 0.15 + TIME * 1.1 + w.x * 0.05)) * 0.5;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float waves(vec2 p) {
	return noise3(vec3(p * 0.9 + flow * TIME, TIME * 0.35)) + 0.5 * noise3(vec3(p * 2.3 - flow.yx * TIME * 1.4, TIME * 0.5 + 4.0));
}

void fragment() {
	vec2 p = wp.xz;
	float dist = length(VERTEX);
	float wob = (noise3(vec3(p * 0.35, 1.0)) - 0.5) * 3.2;
	float d;
	if (pool_radius > 0.0) {
		d = pool_radius - length(p - pool_center) + wob * 0.25;
	} else if (mirrored > 0.0) {
		d = abs(dot(p, shore_dir)) - mirrored + wob;
	} else {
		d = dot(p, shore_dir) - shore_dist + wob;
	}
	float wash = sin(TIME * 0.55 + p.x * 0.05) * surf * 1.6;
	d += wash;
	float detail = 1.0 - smoothstep(20.0, 140.0, dist);
	float e = 0.12;
	float h = waves(p);
	vec2 g = vec2(waves(p + vec2(e, 0.0)) - h, waves(p + vec2(0.0, e)) - h) / e;
	vec3 n = normalize(vec3(-g.x * 0.16 * ripple * (0.15 + detail), 1.0, -g.y * 0.16 * ripple * (0.15 + detail)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float depth = smoothstep(0.0, 14.0, d);
	vec3 c = mix(shallow, deep, depth);
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(view, n), 0.0, 1.0), 4.0);
	c = mix(c, sky_tint, clamp(fres * 0.7 + 0.04, 0.0, 0.58));
	float foam = smoothstep(0.55, 0.2, abs(d - 0.45)) * smoothstep(0.25, 0.7, noise3(vec3(p * 1.7, TIME * 0.4)) + surf * 0.6);
	foam += surf * smoothstep(0.93, 1.0, sin(d * 0.9 - TIME * 0.9 + wob)) * smoothstep(9.0, 1.0, d) * smoothstep(0.35, 0.7, noise3(vec3(p * 1.1, TIME * 0.3)));
	foam += swell * detail * smoothstep(1.02, 1.3, h) * 0.5;
	foam = clamp(foam, 0.0, 0.9);
	ALBEDO = mix(c, foam_color, foam);
	ROUGHNESS = mix(0.14, 0.7, foam);
	SPECULAR = 0.55;
	ALPHA = clamp(smoothstep(-0.05, 1.6, d) * mix(0.62, 0.97, depth) + foam * step(0.0, d), 0.0, 0.98);
}

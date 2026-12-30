shader_type spatial;
// One material for every solid prop, so each prop costs a single draw call.
// COLOR = sRGB colour, UV = (metal, glow), UV2 = (unused, pattern).
render_mode cull_back;
#include "res://assets/shaders/world_noise.gdshaderinc"

uniform float lamp = 1.0;
uniform float wet = 0.0;
uniform float ground_shade = 1.0;

varying vec3 obj_pos;
varying vec3 obj_normal;
varying vec3 world_pos;

void vertex() {
	obj_pos = VERTEX;
	obj_normal = NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 face_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y > a.x && a.y > a.z) {
		return p.xz;
	}
	return a.x > a.z ? p.zy : p.xy;
}

void fragment() {
	vec3 albedo = COLOR.rgb;
	float metal = UV.x;
	float rough = mix(0.86, 0.34, metal);
	int pattern = int(UV2.y + 0.5);
	float dist = length(VERTEX);
	float detail = 1.0 - smoothstep(25.0, 90.0, dist);
	float broad = noise3(world_pos * 0.45);
	float shade = 1.0;
	vec2 fuv = face_uv(obj_pos, normalize(obj_normal));
	if (pattern == 1) {
		vec2 cell = fuv / vec2(0.62, 0.26);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 edge = abs(fract(cell) - 0.5) * 2.0;
		float mortar = smoothstep(0.86, 0.97, max(edge.x, edge.y * 0.96));
		shade = mix(1.0, mix(0.88 + 0.22 * hash31(vec3(floor(cell), 3.0)), 0.62, mortar), detail);
	} else if (pattern == 2) {
		float streak = noise3(vec3(fuv.x * 22.0, fuv.y * 1.8, 1.0));
		float row = fract(obj_pos.y * 1.9);
		shade = mix(1.0, (0.68 + 0.5 * streak) * mix(0.74, 1.06, smoothstep(0.0, 0.35, row)), max(detail, 0.35));
	} else if (pattern == 3) {
		shade = mix(1.0, 0.8 + 0.36 * noise3(obj_pos * vec3(13.0, 1.4, 13.0)), detail);
	} else if (pattern == 4) {
		float strata = noise3(vec3(world_pos.x * 0.25, world_pos.y * 2.2, world_pos.z * 0.25));
		shade = 0.72 + 0.34 * strata + 0.2 * (fbm3(world_pos * 1.7) - 0.5);
		// Moss gathers on what faces the sky.
		albedo = mix(albedo, albedo * vec3(0.78, 1.0, 0.62), smoothstep(0.55, 0.95, obj_normal.y) * broad);
	} else if (pattern == 5) {
		shade = 0.93 + 0.12 * (fbm3(world_pos * vec3(1.6, 0.5, 1.6)) - 0.3);
	} else if (pattern == 6) {
		vec2 cell = vec2(fuv.x * 2.6, obj_pos.y * 3.2);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		float scale_edge = length(vec2(fract(cell.x) - 0.5, (1.0 - fract(cell.y)) * 0.55));
		shade = mix(1.0, 1.08 - 0.45 * smoothstep(0.32, 0.6, scale_edge), detail);
	} else if (pattern == 7) {
		float fold = 0.5 + 0.5 * sin(fuv.x * 9.0 + sin(fuv.y * 1.3) * 0.8);
		shade = 0.72 + 0.38 * fold;
	} else {
		shade = 0.95 + 0.1 * broad;
	}
	shade *= mix(1.0, 0.62 + 0.38 * smoothstep(-0.1, 1.6, world_pos.y), ground_shade);
	albedo = to_linear(albedo) * shade;
	albedo *= 1.0 - 0.28 * wet;
	ALBEDO = albedo;
	METALLIC = metal * 0.65;
	SPECULAR = 0.4;
	ROUGHNESS = mix(rough, 0.32, wet * 0.6);
	EMISSION = albedo * UV.y * lamp + albedo * metal * 0.10;
}

shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://assets/shaders/world_noise.gdshaderinc"

uniform float strength = 1.0;
varying float seed;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 w = origin + right * VERTEX.x * s + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	seed = fract(origin.x * 3.7 + origin.z * 5.3) * 20.0;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float lick = noise3(vec3(x * 2.2, y * 2.6 - TIME * 2.6, seed)) - 0.5;
	x += lick * 0.75 * y;
	float width = 0.62 * sqrt(clamp(y * 6.0, 0.0, 1.0)) * (1.0 - pow(max(y, 0.0), 1.4));
	float body = smoothstep(width, width * 0.25, abs(x)) * smoothstep(0.0, 0.06, y);
	body *= 0.75 + 0.5 * noise3(vec3(x * 3.0, y * 4.0 - TIME * 3.4, seed + 4.0));
	vec3 c = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.72, 0.25), clamp(body * 1.3 - y * 0.6, 0.0, 1.0));
	ALBEDO = c * strength * 1.25;
	ALPHA = clamp(body, 0.0, 1.0);
}

shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
#include "res://assets/shaders/world_noise.gdshaderinc"

uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.6, 0.7, 0.85);
uniform vec3 sun_dir = vec3(0.3, 0.8, 0.3);
uniform float opacity = 0.75;
uniform bool deck = false;
uniform float drift = 0.0;
uniform float wrap = 320.0;

varying vec3 wn;
varying vec3 wp;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	if (!deck) {
		// Passing clouds give a craft that stands still its sense of travel.
		float moved = mod(origin.z + drift * TIME + wrap * 0.5, wrap) - wrap * 0.5;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 0.0, moved - origin.z);
	}
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (deck) {
		float r = length(wp.xz);
		float n = fbm3(vec3(wp.xz * 0.16 + vec2(0.0, drift * TIME * 0.05), TIME * 0.03));
		float n2 = fbm3(vec3(wp.xz * 0.16 + sun_dir.xz * 0.12 + vec2(0.0, drift * TIME * 0.05), TIME * 0.03));
		ALBEDO = mix(shade, lit, clamp(0.55 + (n - n2) * 5.0, 0.0, 1.0));
		float body = smoothstep(0.3, 0.68, n);
		ALPHA = opacity * mix(0.06, 1.0, body) * smoothstep(38.0, 27.0, r + (n - 0.5) * 14.0);
	} else {
		vec3 n = normalize(wn);
		float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		float puff = fbm3(wp * 0.35);
		ALBEDO = mix(shade, lit, clamp(dot(n, normalize(sun_dir)) * 0.45 + 0.5 + (puff - 0.5) * 0.5, 0.0, 1.0));
		ALPHA = opacity * smoothstep(0.08, 0.75, facing + (puff - 0.5) * 0.35);
	}
}

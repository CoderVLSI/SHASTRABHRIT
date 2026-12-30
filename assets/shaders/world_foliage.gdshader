shader_type spatial;
// COLOR = sRGB colour, UV = (metal, glow), UV2.x = how freely the vertex moves in the wind.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://assets/shaders/world_noise.gdshaderinc"

uniform float wind = 0.35;
uniform float wet = 0.0;

varying float height;
varying vec3 canopy_normal;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.1 + w.x * 0.16 + w.z * 0.11) * 0.6 + 0.4;
	vec3 sway = vec3(gust + 0.35 * sin(TIME * 3.7 + w.x * 2.1 + w.y), 0.22 * sin(TIME * 4.3 + w.z * 2.7), 0.45 * sin(TIME * 2.3 + w.z * 1.7 + w.x));
	vec3 local = (inverse(mat3(MODEL_MATRIX)) * sway);
	VERTEX += local * UV2.x * wind;
	height = w.y;
	canopy_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	NORMAL = normalize(canopy_normal + vec3(0.0, 0.0001, 0.0)); // Both sides of a leaf carry the canopy's normal.
	// Gentler than true sRGB: leaves pass light and look dull without the lift.
	vec3 albedo = pow(max(COLOR.rgb, vec3(0.0001)), vec3(1.75)) * (0.8 + 0.2 * smoothstep(-0.05, 0.6, height));
	ALBEDO = albedo * (1.0 - 0.2 * wet);
	ROUGHNESS = 0.9;
	BACKLIGHT = albedo * 0.45;
	EMISSION = albedo * UV.y;
}

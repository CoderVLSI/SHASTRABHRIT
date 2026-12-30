shader_type spatial;
// Models from assets/world. COLOR is linear, painted per vertex; there are no textures.
render_mode cull_disabled, diffuse_lambert_wrap;

uniform float metal = 0.0;
uniform float sway = 0.0; // 0 for things that stand still
uniform float wind = 0.35;
uniform float wet = 0.0;
uniform float lamp = 0.4;
uniform float gilt = 0.0; // 1 turns the pack's black and red masonry to Lanka's gold, 2 to white with gold
uniform vec4 bloom : source_color = vec4(0.0); // alpha 1 recolours the blossoms
uniform float bare = 0.0; // 1 turns grass on a rock into rock, for places without sun
uniform vec3 tint : source_color = vec3(1.0);

varying vec3 paint;
varying float ember;

void vertex() {
	vec3 c = COLOR.rgb;
	if (metal < 0.5) {
		ember = step(0.95, c.r) * step(0.2, c.g) * step(c.b, 0.25);
		float warm = c.r / max(c.b, 0.001);
		if (gilt > 0.5) {
			float dark = step(max(c.r, max(c.g, c.b)), 0.09) * step(warm, 2.4);
			float red = step(0.1, c.r) * step(c.r, 0.40) * step(c.g * 2.4, c.r) * (1.0 - dark);
			vec3 gold = vec3(0.62, 0.34, 0.085);
			vec3 panel = gilt > 1.5 ? vec3(0.90, 0.80, 0.60) : vec3(0.78, 0.47, 0.13) * (0.62 + 1.7 * c.r);
			c = mix(c, gold * (0.75 + 4.0 * c.r), dark);
			c = mix(c, panel, red);
		}
		if (bare > 0.5 && c.g > c.r * 1.03) {
			c = vec3(0.17, 0.125, 0.09) * (0.7 + 2.0 * c.g);
		}
		if (bloom.a > 0.5 && c.r > 0.3 && c.g < c.r * 0.72) {
			c = bloom.rgb * (0.72 + 0.45 * c.r);
		}
	}
	paint = max(c * tint, vec3(0.0));
	if (sway > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float gust = sin(TIME * 1.1 + w.x * 0.16 + w.z * 0.11) * 0.6 + 0.4;
		vec3 push = vec3(gust + 0.3 * sin(TIME * 3.1 + w.x * 0.9 + w.y), 0.0, 0.45 * sin(TIME * 2.1 + w.z * 0.7 + w.x * 0.4));
		float reach = max(VERTEX.y, 0.0) * sway;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * push * reach * reach * wind;
	}
}

void fragment() {
	vec3 paint_safe = max(paint, vec3(0.0));
	ALBEDO = paint_safe * (1.0 - 0.18 * wet);
	METALLIC = metal * 0.45;
	ROUGHNESS = mix(0.82, 0.38, metal) * (1.0 - 0.3 * wet);
	SPECULAR = 0.3;
	EMISSION = paint_safe * (ember * 0.9 + metal * 0.10 * lamp);
}

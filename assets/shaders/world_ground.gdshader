shader_type spatial;
#include "res://assets/shaders/world_noise.gdshaderinc"

uniform vec3 color_a : source_color = vec3(0.4, 0.5, 0.2);
uniform vec3 color_b : source_color = vec3(0.5, 0.42, 0.25);
uniform vec3 color_c : source_color = vec3(0.6, 0.5, 0.3);
uniform vec3 line_color : source_color = vec3(0.9, 0.7, 0.25);
// 0 earth, 1 paved highway with verges, 2 inlaid palace floor, 3 sand ripples, 4 crystal deck
uniform int style = 0;
uniform float road_half = 9.0;
uniform float clearing = 14.0;
// Half width of a sandy footpath that winds through the grass along z; 0 for none.
uniform float path = 0.0;
uniform float wet = 0.0;
uniform float shine = 0.0;
uniform vec2 shore_dir = vec2(0.0, -1.0);
uniform float shore_dist = 1000.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float d, float w) {
	float aa = fwidth(d) + 0.001;
	return 1.0 - smoothstep(w, w + aa, abs(d));
}

vec3 inlay(vec2 p, vec3 base, vec3 alt, vec3 gold, float fade) {
	vec2 cell = p / 2.4;
	vec2 id = floor(cell);
	float check = mod(id.x + id.y, 2.0);
	vec3 c = mix(base, alt, check * 0.8) * (0.92 + 0.12 * hash31(vec3(id, 1.0)));
	vec2 q = abs(fract(cell) - 0.5);
	c = mix(c, gold, line(0.5 - max(q.x, q.y), 0.012) * fade);
	float r = length(p);
	if (r < 9.4) {
		float a = atan(p.y, p.x);
		float petals = 5.2 + 1.5 * abs(cos(a * 8.0));
		float inner = 2.6 + 0.9 * abs(cos(a * 6.0 + 0.4));
		c = mix(base, alt, step(r, petals) * 0.9);
		c = mix(c, base * 1.08, step(r, petals - 0.35) * step(inner, r) * 0.75);
		c = mix(c, alt, step(r, inner - 0.25));
		c = mix(c, gold, max(max(line(r - petals, 0.07), line(r - inner, 0.06)), max(line(r - 9.1, 0.16), line(r - 8.3, 0.05))));
	}
	return c;
}

void fragment() {
	vec2 p = wp.xz;
	float r = length(p);
	float dist = length(VERTEX);
	float near = 1.0 - smoothstep(12.0, 55.0, dist);
	float broad = fbm3(vec3(p * 0.085, 2.0));
	float mid = fbm3(vec3(p * 0.55, 5.0));
	float fine = noise3(vec3(p * 5.5, 9.0));
	vec3 c;
	float rough = 0.95;
	float metal = 0.0;
	if (style == 2 || style == 4) {
		c = inlay(p, color_a, color_b, line_color, 1.0);
		rough = mix(0.6, 0.22, shine);
		if (style == 4) {
			c += 0.05 * mid;
		}
	} else {
		float worn = 1.0 - smoothstep(clearing * 0.35, clearing * 1.0, r + (mid - 0.5) * 14.0);
		c = mix(color_a, color_b, smoothstep(0.38, 0.66, broad));
		if (path > 0.0) {
			float middle = 2.2 * sin(p.y * 0.11) + 1.2 * sin(p.y * 0.23 + 1.0) - 0.8;
			float edge = abs(p.x - middle) - path * (1.0 + 0.45 * smoothstep(10.0, 0.0, r)) + (mid - 0.5) * 2.4;
			worn = max(worn * 0.55, (1.0 - smoothstep(-0.25, 0.25, edge)) * (1.0 - smoothstep(34.0, 58.0, r + (mid - 0.5) * 20.0)));
		}
		c = mix(c, color_c, worn * 0.88);
		c *= 0.8 + 0.4 * mid;
		float crisp = noise3(vec3(p * 17.0, 4.0));
		c *= mix(1.0, 0.80 + 0.22 * fine + 0.18 * crisp, near);
		// Scattered pebbles and leaf litter.
		vec2 grain = p * 2.3;
		vec3 id = vec3(floor(grain), 6.0);
		vec2 spot = fract(grain) - 0.5 - 0.3 * vec2(hash31(id) - 0.5, hash31(id + 3.0) - 0.5);
		float chip = step(0.72, hash31(id + 9.0)) * smoothstep(0.13, 0.09, length(spot * vec2(1.0, 1.5)));
		c = mix(c, mix(color_b * 0.62, color_c * 1.12, hash31(id + 5.0)), chip * near * 0.75);
		if (style == 3) {
			float ripple = sin((p.y + mid * 3.0) * 3.2 + p.x * 0.5);
			c *= 1.0 + 0.05 * ripple * near;
		}
		if (style == 1) {
			float half_w = road_half + (mid - 0.5) * 0.25;
			float on_road = 1.0 - smoothstep(half_w - 0.05, half_w + 0.05, abs(p.x));
			vec2 cell = p / vec2(1.5, 1.1);
			cell.x += 0.5 * mod(floor(cell.y), 2.0);
			vec2 edge = abs(fract(cell) - 0.5) * 2.0;
			float joint = smoothstep(0.93, 0.985, max(edge.x, edge.y)) * near;
			vec3 stone = color_c * (0.9 + 0.2 * hash31(vec3(floor(cell), 2.0))) * (0.9 + 0.2 * mid);
			stone *= 1.0 - 0.3 * joint;
			// Broad highways kept sprinkled with water, Bala 5.
			float damp = smoothstep(0.5, 0.7, broad + 0.25 * mid) * 0.35;
			c = mix(c, stone * (1.0 - damp * 0.5), on_road);
			rough = mix(rough, 0.55 - damp * 0.6, on_road);
			c = mix(c, line_color, (1.0 - smoothstep(0.22, 0.28, abs(abs(p.x) - road_half - 0.1))) * 0.9);
		}
		// Damp margin where water meets the bank.
		float shore = dot(p, shore_dir) - shore_dist + (mid - 0.5) * 4.0;
		float damp_edge = smoothstep(-5.0, 1.0, shore);
		c = mix(c, c * vec3(0.55, 0.52, 0.48), damp_edge);
		rough = mix(rough, 0.5, damp_edge);
	}
	c *= (style == 2 || style == 4) ? 0.74 : 0.78;
	c *= 1.0 - 0.25 * wet;
	float puddle = wet * smoothstep(0.56, 0.68, mid);
	ALBEDO = c * (1.0 - 0.35 * puddle);
	ROUGHNESS = mix(rough, 0.12, puddle);
	SPECULAR = 0.35;
	METALLIC = metal;
}

shader_type sky;
// No TIME here: a still sky needs its reflection map rendered only once.
#include "res://assets/shaders/world_noise.gdshaderinc"

uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 below : source_color;
uniform vec3 disc_color : source_color = vec3(1.0);
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.6);
uniform vec3 disc_dir = vec3(0.0, 1.0, 0.0);
uniform float disc_size = 0.03;
uniform float halo = 0.5;
uniform float cover = 0.4;
uniform float stars = 0.0;
uniform float seed = 0.0;

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(horizon, top, pow(up, 0.52));
	c = mix(c, below, smoothstep(0.0, -0.25, d.y));
	float to_disc = dot(d, normalize(disc_dir));
	c += disc_color * halo * (0.35 * pow(max(to_disc, 0.0), 10.0) + 0.45 * pow(max(to_disc, 0.0), 90.0));
	if (stars > 0.0 && d.y > 0.0) {
		vec3 cell = floor(d * 130.0);
		float s = hash31(cell + 5.0);
		vec3 off = fract(d * 130.0) - 0.5;
		c += vec3(0.85, 0.9, 1.0) * step(0.9955, s) * smoothstep(0.42, 0.05, length(off)) * stars * smoothstep(0.02, 0.3, d.y);
	}
	float disc = smoothstep(cos(disc_size), cos(disc_size * 0.86), to_disc);
	c = mix(c, disc_color * 1.25, disc);
	if (d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.16);
		float n = fbm3(vec3(uv * 1.5 + seed, seed));
		float n2 = fbm3(vec3(uv * 1.5 + seed + normalize(disc_dir.xz + 0.001) * 0.14, seed));
		float body = smoothstep(1.0 - cover, 1.28 - cover, n + 0.18);
		vec3 lit = mix(cloud_shade, cloud_color, clamp(0.62 + (n - n2) * 4.0, 0.0, 1.0));
		c = mix(c, lit, body * smoothstep(0.01, 0.22, d.y) * 0.88);
	}
	COLOR = c;
}

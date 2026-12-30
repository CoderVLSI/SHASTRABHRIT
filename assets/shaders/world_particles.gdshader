shader_type spatial;
// A box of drifting quads moved entirely on the GPU: no warm-up, the same in both renderers.
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 box = vec3(60.0, 14.0, 60.0);
uniform vec3 velocity = vec3(0.0, -1.0, 0.0);
uniform float swirl = 0.0;
uniform vec2 size = vec2(0.05);
uniform bool streak = false;
uniform float twinkle = 0.0;
uniform float grow = 0.0;
uniform float glow = 1.0;
uniform float spread = 1.0;

varying float fade;

void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 p = s.xyz * box + velocity * TIME * (0.75 + 0.5 * s.w);
	p.xz += swirl * vec2(sin(TIME * (0.4 + s.w) + s.x * 40.0), cos(TIME * (0.5 + s.y) + s.z * 40.0));
	p.y += swirl * 0.5 * sin(TIME * (0.6 + s.z) + s.w * 30.0);
	vec3 f = fract(p / box);
	p = f * box - vec3(box.x * 0.5, 0.0, box.z * 0.5);
	p.xz *= mix(1.0, spread, f.y);
	fade = smoothstep(0.0, 0.12, f.y) * smoothstep(1.0, 0.72, f.y);
	fade *= mix(1.0, 0.5 + 0.5 * sin(TIME * (1.5 + 2.0 * s.w) + s.x * 50.0), twinkle);
	vec3 centre = (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec2 q = VERTEX.xy * size * (0.6 + 0.8 * s.w) * (1.0 + grow * f.y);
	if (streak) {
		vec3 dir = normalize((VIEW_MATRIX * vec4(velocity, 0.0)).xyz);
		vec3 side = normalize(cross(dir, normalize(centre)));
		VERTEX = centre + dir * q.y + side * q.x;
	} else {
		float a = s.y * 6.28;
		VERTEX = centre + vec3(cos(a) * q.x - sin(a) * q.y, sin(a) * q.x + cos(a) * q.y, 0.0);
	}
	fade *= smoothstep(0.6, 2.5, -centre.z);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = tint.rgb * glow;
	ALPHA = tint.a * fade * smoothstep(1.0, 0.1, r);
}

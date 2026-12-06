// Molten rock: slow flowing glow under a cracked dark crust.
shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 hot : source_color = vec4(1.0, 0.62, 0.18, 1.0);
uniform vec4 warm : source_color = vec4(0.85, 0.18, 0.04, 1.0);
uniform vec4 crust : source_color = vec4(0.06, 0.02, 0.02, 1.0);
uniform vec2 flow = vec2(0.0, 0.08);
uniform float energy = 3.0;

varying vec3 wpos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.1 + vec2(3.7, 1.1);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * 0.6;
	float t = TIME;
	float warp = fbm(p + flow * t * 2.0);
	float heat = fbm(p * 1.3 + warp * 1.8 - flow * t * 6.0);
	float cr = smoothstep(0.42, 0.6, fbm(p * 2.2 + warp + flow * t));
	vec3 c = mix(warm.rgb, hot.rgb, smoothstep(0.35, 0.75, heat));
	c = mix(c * energy, crust.rgb, cr * 0.92);
	ALBEDO = c;
}

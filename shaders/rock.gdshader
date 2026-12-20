// Cave rock: low-poly spheres and boxes pushed into jagged boulders by 3D
// noise in the vertex shader, coloured with layered strata, soot and warm
// edges, with optional glowing veins (the hell realms).
shader_type spatial;
render_mode diffuse_burley;
global uniform float ps1_jitter;

uniform vec4 color_a : source_color = vec4(0.22, 0.17, 0.15, 1.0);
uniform vec4 color_b : source_color = vec4(0.09, 0.07, 0.07, 1.0);
uniform float displace = 0.35;
uniform float freq = 0.6;
uniform float strata = 3.0;
uniform vec4 vein_color : source_color = vec4(1.0, 0.32, 0.06, 1.0);
uniform float veins = 0.0;
uniform float seed = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i);
	float n100 = hash13(i + vec3(1, 0, 0));
	float n010 = hash13(i + vec3(0, 1, 0));
	float n110 = hash13(i + vec3(1, 1, 0));
	float n001 = hash13(i + vec3(0, 0, 1));
	float n101 = hash13(i + vec3(1, 0, 1));
	float n011 = hash13(i + vec3(0, 1, 1));
	float n111 = hash13(i + vec3(1, 1, 1));
	return mix(mix(mix(n000, n100, u.x), mix(n010, n110, u.x), u.y),
		mix(mix(n001, n101, u.x), mix(n011, n111, u.x), u.y), u.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.07 + vec3(5.2, 1.3, 7.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = fbm3(wp * freq + seed);
	// Flatten the noise into facets so boulders look cleaved, not lumpy.
	float facet = floor(n * 5.0) / 5.0;
	VERTEX += NORMAL * (mix(n, facet, 0.6) - 0.5) * displace * 2.0;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// PS1 mode (Settings, video/ps1_jitter): vertices snap to a coarse screen
	// grid, the wobble of fixed-point hardware. 0 leaves them where they are.
	vec4 ps1_clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (ps1_jitter > 0.0) {
		vec2 ps1_grid = vec2(ps1_jitter * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, ps1_jitter) * 0.5;
		ps1_clip.xy = round(ps1_clip.xy / ps1_clip.w * ps1_grid) / ps1_grid * ps1_clip.w;
	}
	POSITION = ps1_clip;
}

void fragment() {
	float n = fbm3(wpos * 1.3 + seed);
	float fine = noise3(wpos * 9.0);
	float band = sin(wpos.y * strata + n * 4.0) * 0.5 + 0.5;
	vec3 c = mix(color_b.rgb, color_a.rgb, clamp(band * 0.6 + n * 0.6 - 0.15, 0.0, 1.0));
	c *= 0.8 + fine * 0.35;
	// Upward faces catch dust; downward faces are sooty.
	float up = normalize(wnrm).y;
	c = mix(c, c * 1.35 + vec3(0.03, 0.02, 0.01), clamp(up, 0.0, 1.0) * 0.5);
	c = mix(c, c * 0.5, clamp(-up, 0.0, 1.0) * 0.6);
	// Faceted shading: the face normal from screen derivatives, mixed in.
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	// The derivative cross product's sign depends on the rasterizer: make
	// the face normal point toward the camera, or lit faces render black.
	if (dot(fn, VIEW) < 0.0) {
		fn = -fn;
	}
	NORMAL = normalize(mix(NORMAL, fn, 0.65));
	ALBEDO = c;
	ROUGHNESS = 0.88 - fine * 0.1;
	SPECULAR = 0.3;
	if (veins > 0.0) {
		float v = 1.0 - smoothstep(0.0, 0.035, abs(fbm3(wpos * 0.7 + seed * 3.0) - 0.5));
		v *= smoothstep(1.5, -0.5, wpos.y);
		EMISSION = vein_color.rgb * v * veins * (0.8 + 0.2 * sin(TIME * 1.7 + wpos.x));
	}
}

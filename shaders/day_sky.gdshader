shader_type sky;
// Daylight sky for the prologue (Bethabara and the valley): a soft
// gradient, a warm sun disk with a halo, and drifting fair-weather clouds
// lit from the sun's side. Colours come from the Sky ramp of the palette;
// this sky never appears below the Gates of Hades.

uniform vec3 top_color : source_color = vec3(0.3, 0.5, 0.82);
uniform vec3 horizon_color : source_color = vec3(0.86, 0.8, 0.66);
uniform vec3 ground_color : source_color = vec3(0.3, 0.34, 0.22);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.95, 0.86);
uniform vec3 cloud_shade : source_color = vec3(0.56, 0.6, 0.72);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.48;
uniform float cloud_speed = 0.006;
uniform float sun_disk = 0.9993;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.5;
	mat2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < octaves; i++) {
		v += a * noise(p);
		p = r * p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, pow(clamp(h, 0.0, 1.0), 0.5));
	if (h < 0.0) {
		col = mix(horizon_color, ground_color, clamp(-h * 5.0, 0.0, 1.0));
	}
	vec3 sun_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.3, 0.6, -0.7));
	float sd = max(dot(d, sun_dir), 0.0);
	vec3 sun_col = LIGHT0_ENABLED ? LIGHT0_COLOR : vec3(1.0, 0.86, 0.66);
	// Halo and disk. The disk only in the visible pass, so reflections and
	// ambient light do not pick up a hot spot.
	col += sun_col * (pow(sd, 10.0) * 0.22 + pow(sd, 120.0) * 0.35);
	if (!AT_CUBEMAP_PASS) {
		col += sun_col * smoothstep(sun_disk, sun_disk + 0.0004, sd) * 6.0;
	}
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.18) * 1.6;
		float t = TIME * cloud_speed;
		int oct = AT_CUBEMAP_PASS ? 3 : 6;
		vec2 wind = vec2(t, t * 0.35);
		float n = fbm(uv + wind, oct);
		float cov = 1.0 - cloud_cover;
		float c = smoothstep(cov, cov + 0.28, n);
		// Self-shadow: sample again a little toward the sun.
		float n2 = fbm(uv + wind + sun_dir.xz * 0.12, oct);
		float lit = clamp(0.55 + (n - n2) * 4.0, 0.0, 1.0);
		vec3 cc = mix(cloud_shade, cloud_lit, lit);
		cc += sun_col * pow(sd, 6.0) * 0.4 * (1.0 - c);
		c *= smoothstep(0.0, 0.22, h);
		col = mix(col, cc, c * 0.95);
	}
	COLOR = col;
}

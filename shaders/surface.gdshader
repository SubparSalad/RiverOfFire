// Procedural surfaces for walls, floors and roofs: placeholder materials that
// already have real detail (shape, mortar, wear, grime, a normal map) so the
// lighting reads before painted textures exist.
//
// pattern: 0 broken flagstones   1 ashlar (cut stone courses)   2 planks
//          3 cobbles             4 rough plaster                5 shingles
//          6 relief bronze panels
// Projection is triplanar in world space, so meshes need no UVs.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
global uniform float ps1_jitter;

uniform int pattern = 0;
uniform float scale = 1.0;           // tiles per metre
uniform vec4 color_a : source_color = vec4(0.30, 0.26, 0.24, 1.0);
uniform vec4 color_b : source_color = vec4(0.18, 0.15, 0.14, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.05, 0.04, 0.04, 1.0);
uniform float mortar = 0.06;
uniform float grime = 0.5;
uniform float roughness_base = 0.9;
uniform float metallic_base = 0.0;
uniform float bump = 1.0;
// Glowing cracks (hell floors): colour and strength. Zero turns them off.
uniform vec4 glow_color : source_color = vec4(1.0, 0.35, 0.08, 1.0);
uniform float glow = 0.0;
uniform float wetness = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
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
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// Voronoi: x = distance to the cell border, y = cell id.
vec2 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g) * 0.8 + 0.1;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
				id = hash12(n + g);
			}
		}
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 o = hash22(n + g) * 0.8 + 0.1;
			vec2 r = g + o - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return vec2(md, id);
}

// Height (0 = mortar, 1 = stone top), cell id, and crack mask.
vec3 surface(vec2 p) {
	float h = 1.0;
	float id = 0.0;
	float crack = 0.0;
	if (pattern == 0 || pattern == 3) {
		vec2 v = voronoi(p * (pattern == 3 ? 1.6 : 1.0));
		float m = pattern == 3 ? mortar * 1.8 : mortar;
		h = smoothstep(0.0, m, v.x);
		if (pattern == 3) {
			h = sqrt(clamp(v.x / 0.35, 0.0, 1.0));
		}
		id = v.y;
		crack = 1.0 - smoothstep(0.0, m * 0.6, v.x);
	} else if (pattern == 1 || pattern == 5 || pattern == 6) {
		float rows = pattern == 5 ? 3.0 : 2.0;
		vec2 q = vec2(p.x, p.y * rows);
		float row = floor(q.y);
		q.x += hash12(vec2(row, 3.0)) * 0.7 + mod(row, 2.0) * 0.5;
		vec2 cell = floor(q);
		vec2 f = fract(q);
		id = hash12(cell);
		float mx = mortar * 0.6;
		float my = mortar * rows * 0.6;
		if (pattern == 5) {
			// Shingles: rounded bottoms overlapping the row below.
			float curve = 0.25 * (1.0 - pow(abs(f.x * 2.0 - 1.0), 2.0));
			h = smoothstep(0.0, 0.25, f.y - 0.05 + curve) * smoothstep(0.0, 0.08, min(f.x, 1.0 - f.x));
			h = mix(h, 1.0, smoothstep(0.4, 1.0, f.y) * 0.3);
		} else {
			h = smoothstep(0.0, mx, min(f.x, 1.0 - f.x)) * smoothstep(0.0, my, min(f.y, 1.0 - f.y));
		}
		if (pattern == 6) {
			// Raised border and a sunken field on every panel.
			float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
			h = mix(h, 0.6, smoothstep(0.08, 0.12, e) * (1.0 - smoothstep(0.3, 0.34, e)) * 0.6);
		}
		crack = 1.0 - h;
	} else if (pattern == 2) {
		float plank = floor(p.x * 1.0);
		vec2 f = fract(vec2(p.x, p.y * 0.25 + hash12(vec2(plank, 1.0))));
		id = hash12(vec2(plank, floor(p.y * 0.25 + hash12(vec2(plank, 1.0)))));
		h = smoothstep(0.0, mortar, min(f.x, 1.0 - f.x)) * smoothstep(0.0, mortar * 0.25, min(f.y, 1.0 - f.y));
		h *= 0.85 + 0.15 * sin(p.y * 6.0 + fbm(p * vec2(2.0, 0.3)) * 8.0);
		crack = 1.0 - h;
	} else {
		h = 0.6 + 0.4 * fbm(p * 2.0);
		id = fbm(p * 0.3);
	}
	return vec3(h, id, crack);
}

void vertex() {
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

// One projection of the triplanar mapping: albedo, height and glow.
void sample_plane(vec2 uv, out vec3 alb, out float height, out float glow_amt, out float rough) {
	vec2 p = uv * scale;
	vec3 s = surface(p);
	float detail = fbm(p * 6.0);
	float big = fbm(p * 0.35 + 3.1);
	vec3 stone = mix(color_b.rgb, color_a.rgb, clamp(s.y * 0.7 + detail * 0.45 - 0.1, 0.0, 1.0));
	stone *= 0.85 + 0.3 * big;
	// Grime gathers in the low parts and in big blotches.
	float dirt = grime * (1.0 - s.x * 0.8) * (0.6 + 0.8 * fbm(p * 1.3 + 7.0));
	stone = mix(stone, stone * 0.45, clamp(dirt, 0.0, 1.0));
	alb = mix(mortar_color.rgb, stone, s.x);
	height = s.x * 0.8 + detail * 0.2;
	glow_amt = s.z * smoothstep(0.35, 0.7, fbm(p * 0.5 + 11.0));
	rough = roughness_base - wetness * (1.0 - s.x) * 0.6 - detail * 0.08;
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 alb = vec3(0.0);
	float hgt = 0.0;
	float glw = 0.0;
	float rgh = 0.0;
	vec3 a; float h; float g; float r;
	if (w.y > 0.01) {
		sample_plane(wpos.xz, a, h, g, r);
		alb += a * w.y; hgt += h * w.y; glw += g * w.y; rgh += r * w.y;
	}
	if (w.x > 0.01) {
		sample_plane(wpos.zy, a, h, g, r);
		alb += a * w.x; hgt += h * w.x; glw += g * w.x; rgh += r * w.x;
	}
	if (w.z > 0.01) {
		sample_plane(wpos.xy, a, h, g, r);
		alb += a * w.z; hgt += h * w.z; glw += g * w.z; rgh += r * w.z;
	}
	// Bump from screen-space derivatives of the height (one sample per
	// projection instead of three).
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhdx = dFdx(hgt) * bump * 0.035;
	float dhdy = dFdy(hgt) * bump * 0.035;
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
	ALBEDO = alb;
	ROUGHNESS = clamp(rgh, 0.05, 1.0);
	METALLIC = metallic_base;
	SPECULAR = 0.35 + wetness * 0.3;
	AO = mix(0.55, 1.0, hgt);
	AO_LIGHT_AFFECT = 0.4;
	if (glow > 0.0) {
		float flick = 0.8 + 0.2 * sin(TIME * 2.0 + wpos.x * 0.7 + wpos.z * 0.5);
		EMISSION = glow_color.rgb * glw * glow * flick;
	}
}

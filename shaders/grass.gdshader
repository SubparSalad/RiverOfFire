shader_type spatial;
// Grass tufts, wildflowers and leaf cards for the green prologue.
// One shader for every tuft in a MultiMesh: the blades bend with a rolling
// gust that travels across the field, plus a small per-blade flutter.
// The blade texture packs two masks: R is the blade shade, G marks the
// tips where a flower head sits. INSTANCE_CUSTOM.a > 0.5 turns a tuft into
// wildflowers and INSTANCE_CUSTOM.rgb is the flower colour.
render_mode world_vertex_coords, cull_disabled, depth_draw_opaque;

uniform sampler2D blade_tex : hint_default_white, filter_nearest_mipmap;
uniform float wind_strength = 0.14;
uniform vec2 wind_dir = vec2(0.94, 0.34);
uniform float wind_speed = 1.4;
uniform float gust_scale = 0.18;
uniform float root_dark = 0.5;
uniform float translucency = 0.45;

varying float v_tip;
varying vec4 v_flower;

void vertex() {
	v_tip = clamp(1.0 - UV.y, 0.0, 1.0);
	v_flower = INSTANCE_CUSTOM;
	vec2 wp = VERTEX.xz;
	float gust = sin(dot(wp, wind_dir) * gust_scale - TIME * wind_speed) * 0.5 + 0.5;
	gust = gust * gust;
	float flutter = sin(TIME * 3.7 + VERTEX.x * 1.9 + VERTEX.z * 2.3) * 0.18;
	float bend = (0.25 + gust * 0.9 + flutter) * wind_strength * v_tip * v_tip;
	VERTEX.xz += wind_dir * bend * 1.2;
	VERTEX.y -= bend * bend * 2.0;
	// Light the tuft like the ground it grows from.
	NORMAL = normalize(vec3(wind_dir.x * bend, 1.0, wind_dir.y * bend));
}

void fragment() {
	vec4 t = texture(blade_tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// Instance colours are authored in sRGB; light in linear space.
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 c = base * mix(root_dark, 1.08, v_tip) * mix(0.82, 1.0, t.r);
	if (v_flower.a > 0.5 && t.g > 0.5) {
		c = pow(v_flower.rgb, vec3(2.2));
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	BACKLIGHT = c * translucency;
}

// Billboard flame for braziers, torches and candles: a soft teardrop that
// licks upward, additive so it blooms through the glow pass.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 inner : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform vec4 outer : source_color = vec4(1.0, 0.3, 0.05, 1.0);
uniform float energy = 2.5;
uniform float seed = 0.0;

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

void vertex() {
	// Face the camera around the vertical axis only (Godot's fixed-Y billboard).
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	uv.y = -uv.y;
	float t = TIME * 2.2 + seed * 10.0;
	float n = vnoise(vec2(uv.x * 3.0, uv.y * 2.0 - t * 2.5));
	float n2 = vnoise(vec2(uv.x * 6.0 + 4.0, uv.y * 4.0 - t * 4.0));
	vec2 q = uv;
	q.x += (n - 0.5) * 0.35 * (uv.y + 1.0);
	// Teardrop: wide at the base, a tip that wavers.
	float width = mix(0.55, 0.05, clamp((q.y + 0.7) / 1.6, 0.0, 1.0));
	float body = 1.0 - smoothstep(width * 0.6, width, abs(q.x));
	body *= smoothstep(-0.95, -0.6, q.y) * (1.0 - smoothstep(0.3 + n2 * 0.5, 0.95, q.y));
	float core = body * (1.0 - smoothstep(0.0, 0.5, length(q * vec2(1.6, 1.0) + vec2(0.0, 0.35))));
	vec3 c = mix(outer.rgb * body, inner.rgb, core);
	ALBEDO = c * energy;
	ALPHA = body;
}

// Lit pixel-art sprite for the 2.5D look.
// Low-res sprite sheets drawn on camera-facing quads inside a lit 3D scene:
// - nearest filtering keeps the pixels crisp,
// - a normal map lets torches and fire light the sprite from the side,
// - a directional rim term outlines the silhouette against dark backgrounds,
// - alpha scissor keeps hard edges and lets sprites cast proper shadows.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_nearest, repeat_disable;
// Glowing parts (blades, eyes, lenses). Black where nothing glows.
uniform sampler2D emission_tex : source_color, hint_default_black, filter_nearest, repeat_disable;
uniform float emission_strength = 0.0;
uniform vec2 frames = vec2(1.0, 1.0);
uniform float frame = 0.0;
uniform bool flip_h = false;
uniform float normal_strength = 1.0;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.72, 0.42, 1.0);
uniform float rim_strength = 0.9;
// Screen-space direction the rim light comes from (x right, y up).
uniform vec2 rim_dir = vec2(-0.55, 0.85);
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float emission_boost = 0.0;

vec2 frame_uv(vec2 uv) {
	vec2 u = uv;
	if (flip_h) {
		u.x = 1.0 - u.x;
	}
	float f = floor(frame + 0.5);
	vec2 cell = vec2(mod(f, frames.x), floor(f / frames.x));
	return (cell + u) / frames;
}

void fragment() {
	vec2 uv = frame_uv(UV);
	vec4 c = texture(albedo_tex, uv) * tint;
	vec2 texel = 1.0 / vec2(textureSize(albedo_tex, 0));

	vec3 n = texture(normal_tex, uv).rgb;
	if (flip_h) {
		n.x = 1.0 - n.x;
	}

	// Silhouette edge: opaque pixel next to a transparent one.
	float a_min = min(
		min(texture(albedo_tex, uv + vec2(texel.x, 0.0)).a, texture(albedo_tex, uv - vec2(texel.x, 0.0)).a),
		min(texture(albedo_tex, uv + vec2(0.0, texel.y)).a, texture(albedo_tex, uv - vec2(0.0, texel.y)).a));
	float edge = clamp(c.a - a_min, 0.0, 1.0);
	// Weight the edge by how much its normal faces the rim light.
	vec2 en = n.xy * 2.0 - 1.0;
	float facing = length(en) > 0.01 ? dot(normalize(en), normalize(rim_dir)) : 0.0;
	float rim = edge * smoothstep(-0.2, 0.8, facing) + 0.35 * smoothstep(0.35, 0.9, facing) * c.a;

	ALBEDO = mix(c.rgb, flash_color.rgb, flash);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	EMISSION = rim_color.rgb * rim * rim_strength
		+ flash_color.rgb * flash * 0.8
		+ c.rgb * emission_boost
		+ texture(emission_tex, uv).rgb * emission_strength;
}

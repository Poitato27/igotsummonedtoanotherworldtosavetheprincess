// Makes a painted background feel alive at almost no cost: a crossfade between two times of day (from
// tools/art/edit.py time_of_day) and small motion driven by one hand-painted RGBA mask:
//   R = sway (banners, foliage, smoke: bends sideways, more towards the top of the masked area)
//   G = flicker (torches, braziers, windows: brightness wobbles, stronger at night)
//   B = shimmer (water, heat haze: small ripple of the picture)
//   A = unused (keep 255)
// The mask is the same size as the background (or any size: it is sampled in UV). Black = still.
// Used by scripts/presentation/alive_background.gd, which sets `motion` to 0 when Reduced motion is on.
shader_type canvas_item;

uniform sampler2D from_tex : source_color, filter_linear_mipmap;
uniform sampler2D to_tex : source_color, filter_linear_mipmap;
uniform sampler2D mask_tex : hint_default_black, filter_linear;
uniform float blend : hint_range(0.0, 1.0) = 0.0;      // 0 = from_tex, 1 = to_tex
uniform float motion : hint_range(0.0, 1.0) = 1.0;     // 0 = no motion at all (Reduced motion)
uniform float night : hint_range(0.0, 1.0) = 0.0;      // scales flicker: torches matter at night
uniform float sway_px = 3.0;                            // max sideways bend in texture pixels
uniform float sway_speed = 1.3;
uniform float flicker_amount = 0.18;
uniform float shimmer_px = 1.5;
uniform float time_offset = 0.0;                        // set per instance so two backgrounds never move in sync

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float t = (TIME + time_offset) * motion;
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 m = texture(mask_tex, UV);
	vec2 uv = UV;
	// Sway: a slow wave plus gusts; phase varies across the picture so banners don't move as one.
	float gust = noise(vec2(t * 0.35, UV.y * 3.0));
	uv.x += m.r * motion * sway_px * px.x * sin(t * sway_speed + UV.x * 18.0 + UV.y * 7.0) * (0.6 + 0.8 * gust);
	// Shimmer: two crossing ripples.
	uv += m.b * motion * shimmer_px * px * vec2(sin(t * 2.1 + UV.y * 140.0), cos(t * 1.7 + UV.x * 120.0));
	vec4 a = texture(from_tex, uv);
	vec4 b = texture(to_tex, uv);
	vec4 c = mix(a, b, blend);
	// Flicker: brightness noise, more at night; never darker than the painted picture by much.
	float f = noise(vec2(t * 7.0, UV.x * 40.0 + UV.y * 25.0)) - 0.35;
	c.rgb *= 1.0 + m.g * motion * flicker_amount * (0.4 + 0.6 * night) * f;
	COLOR = c * COLOR;
}

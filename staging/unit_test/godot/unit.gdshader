shader_type canvas_item;
// Painted unit sprite: idle breathing, dark outline, white hit flash. Works with a CanvasTexture normal map.
uniform float time_s = 0.0;
uniform float phase = 0.0;
uniform float breath_amp = 0.012;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.12, 0.07, 0.05, 1.0);
uniform float outline_px = 1.5;

vec2 warp(vec2 uv) {
	float h = 1.0 - uv.y;
	float b = breath_amp * (0.5 + 0.5 * sin(time_s * 2.2 + phase));
	uv.y = 1.0 - h * (1.0 - b * smoothstep(0.2, 0.75, h));
	return uv;
}

void fragment() {
	vec2 uv = warp(UV);
	vec4 c = texture(TEXTURE, uv);
	vec2 px = TEXTURE_PIXEL_SIZE * outline_px;
	float a = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398;
		a = max(a, texture(TEXTURE, uv + vec2(cos(ang), sin(ang)) * px).a);
	}
	vec4 o = vec4(outline_color.rgb, a * outline_color.a);
	c = mix(o, vec4(c.rgb, 1.0), c.a);
	c.a = max(c.a, o.a);
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = c * COLOR;
	NORMAL_MAP = texture(NORMAL_TEXTURE, uv).rgb;
}

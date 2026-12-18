shader_type canvas_item;
// Board unit: white hit flash and a dark cut-out outline.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.10, 0.06, 0.04, 0.85);
uniform float outline_px = 1.2;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * outline_px;
	float a = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398;
		a = max(a, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * px).a);
	}
	vec4 o = vec4(outline_color.rgb, a * outline_color.a);
	vec4 m = mix(o, vec4(c.rgb, 1.0), c.a);
	m.a = max(c.a, o.a);
	m.rgb = mix(m.rgb, vec3(1.0), flash);
	COLOR = m * COLOR;
}

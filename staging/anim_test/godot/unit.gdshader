shader_type canvas_item;
// Puppet-lite idle + readability for one cut-out sprite.
// breath: stretch up from the feet; sway: top of the sprite moves side to side (hair, head, cape).
uniform float time_s = 0.0;
uniform float breath_amp = 0.012;
uniform float sway_amp = 0.006;
uniform float phase = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.06, 0.05, 0.08, 1.0);
uniform float outline_px = 1.5;
uniform bool idle_on = true;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec2 warp(vec2 uv) {
	if (!idle_on) return uv;
	float h = 1.0 - uv.y;                       // 0 at feet, 1 at top
	float b = breath_amp * (0.5 + 0.5 * sin(time_s * 2.2 + phase));
	uv.y = 1.0 - h * (1.0 - b * smoothstep(0.2, 0.75, h));
	uv.x += sway_amp * sin(time_s * 1.6 + phase + 1.3) * h * h;
	return uv;
}

void fragment() {
	vec2 uv = warp(UV);
	vec4 c = texture(TEXTURE, uv);
	// outline: max alpha of neighbours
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
	if (dissolve > 0.0) {
		float n = noise(UV * vec2(18.0, 30.0));
		float edge = n - dissolve * 1.15;
		if (edge < 0.0) discard;
		c.rgb = mix(c.rgb, vec3(1.0, 0.45, 0.1), smoothstep(0.12, 0.0, edge));
	}
	COLOR = c * COLOR;
}

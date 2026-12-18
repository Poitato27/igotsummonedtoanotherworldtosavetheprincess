shader_type canvas_item;
// Board unit: white hit flash, a dark cut-out outline, soft light from the board's torches through
// the painted normal map (r = right, g = up, b = towards the camera), a cold moon rim, and the
// grey, cool look of enemy previews.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.10, 0.06, 0.04, 0.85);
uniform float outline_px = 1.2;
uniform sampler2D normal_tex : filter_linear;
uniform bool has_normal = false;
// -1 when the sprite is mirrored (normals point the other way in x).
uniform float flip_x = 1.0;
// Directions to the two nearest torches in sprite space (x right, y up) and how strong each is.
uniform vec2 light_a = vec2(-1.0, 0.3);
uniform vec2 light_b = vec2(1.0, 0.3);
uniform float light_a_k = 0.5;
uniform float light_b_k = 0.5;
uniform vec3 torch_color : source_color = vec3(1.0, 0.74, 0.42);
uniform vec3 rim_color : source_color = vec3(0.58, 0.70, 1.0);
uniform float light_amount = 0.32;
uniform float rim_k = 0.22;
// 0..1: grey and cool (enemy previews in prep).
uniform float ghost = 0.0;
// 0..1: darker (units on the bench).
uniform float dark = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * outline_px;
	float a = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398;
		a = max(a, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * px).a);
	}
	vec3 rgb = c.rgb;
	if (has_normal) {
		vec3 n = texture(normal_tex, UV).rgb * 2.0 - 1.0;
		n.x *= flip_x;
		n = normalize(n);
		vec3 la = normalize(vec3(light_a, 0.9));
		vec3 lb = normalize(vec3(light_b, 0.9));
		float da = max(dot(n, la), 0.0) * light_a_k;
		float db = max(dot(n, lb), 0.0) * light_b_k;
		// Keep the painted brightness on average: darken a little, then add the warm light back.
		vec3 lit = rgb * (1.0 - light_amount * 0.55) + rgb * torch_color * (da + db) * light_amount;
		float rim = pow(clamp(1.0 - n.z, 0.0, 1.0), 2.0) * clamp(0.35 + n.y, 0.0, 1.0);
		lit += rim_color * rim * rim_k;
		rgb = lit;
	}
	if (ghost > 0.0) {
		float g = dot(rgb, vec3(0.299, 0.587, 0.114));
		vec3 cool = vec3(g * 0.86, g * 0.92, g * 1.08) + vec3(0.06, 0.07, 0.10);
		rgb = mix(rgb, cool, ghost);
	}
	rgb *= 1.0 - dark;
	vec4 o = vec4(outline_color.rgb, a * outline_color.a);
	vec4 m = mix(o, vec4(rgb, 1.0), c.a);
	m.a = max(c.a, o.a);
	m.rgb = mix(m.rgb, vec3(1.0), flash);
	COLOR = m * COLOR;
}

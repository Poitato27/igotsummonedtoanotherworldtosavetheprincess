// Hair and cloth sway for one full-canvas layer.
// Zero movement at root_y (in UV), growing toward the bottom of the layer.
shader_type canvas_item;

uniform float root_y = 0.1;
uniform float amp = 0.004;      // max sideways shift, in UV (0.004 of canvas width)
uniform float speed = 1.3;      // radians per second
uniform float phase = 0.0;
uniform float wave = 5.0;       // how wavy along the height
uniform float enabled = 1.0;    // 0 for reduced motion

void fragment() {
	float w = clamp((UV.y - root_y) / max(1.0 - root_y, 0.001), 0.0, 1.0);
	w = w * w;
	float off = sin(TIME * speed + phase - UV.y * wave) * amp * w * enabled;
	COLOR = texture(TEXTURE, UV - vec2(off, 0.0));
}

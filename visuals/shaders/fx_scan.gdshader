shader_type spatial;
// The Recon Satellite's scan (visuals/calldown_fx.gd): a curtain of light that
// stands on the deck, the fan of light it hangs from, and the strip of deck it
// has just read. `part` picks which. UV.x runs along the line in meters,
// UV.y from the deck (0) to the top, or from the line (0) to the back.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.31, 0.94, 0.85, 1.0);
uniform int part = 0;
uniform float strength = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grid(float x, float wide) {
	float d = abs(fract(x) - 0.5);
	return smoothstep(0.5 - wide, 0.5, d);
}

void fragment() {
	float x = UV.x;
	float y = clamp(UV.y, 0.0, 1.0);
	float a = 0.0;
	if (part == 0) {
		// Columns of data running up out of a white-hot foot.
		float col = floor(x * 3.0);
		float run = fract(y * 1.6 - TIME * (0.6 + 1.1 * hash(vec2(col, 3.0))) + hash(vec2(col, 7.0)));
		float beam = smoothstep(0.55, 1.0, run) * step(0.45, hash(vec2(col, floor(TIME * 1.5))));
		float tall = 0.55 + 0.45 * hash(vec2(col, 11.0));
		float veil = pow(max(1.0 - y, 0.0001), 1.6);
		a = veil * 0.42 + beam * 0.55 * (1.0 - smoothstep(tall * 0.4, tall, y));
		a += grid(x * 0.5, 0.03) * 0.25 * (1.0 - y);
		a += exp(-y * 26.0) * 2.2;
	} else if (part == 1) {
		// The fan: soft rays that fade toward the satellite's sides.
		float side = abs(x * 2.0 - 1.0);
		float ray = 0.6 + 0.4 * sin(x * 60.0 + TIME * 3.0) * sin(x * 23.0 - TIME * 2.0);
		a = (1.0 - smoothstep(0.2, 1.0, side)) * ray * (0.10 + 0.14 * y);
	} else {
		// The deck just read: a grid that cools behind the line.
		float back = 1.0 - y;
		a = back * back * (0.10 + 0.5 * max(grid(x * 0.8, 0.05), grid(UV2.y * 0.8, 0.05)));
	}
	ALBEDO = mix(color.rgb, vec3(1.0), clamp(a - 0.9, 0.0, 0.8)) * a * strength;
	ALPHA = 1.0;
}

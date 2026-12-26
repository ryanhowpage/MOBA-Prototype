shader_type canvas_item;
// Night Express Mail: airmail stripes run round the picture like the edge of
// an envelope, and a postmark lands in the bottom right corner.

#include "kill_frame.gdshaderinc"

const vec3 PAPER = vec3(1.0, 0.95, 0.82);
const vec3 AMBER = vec3(0.96, 0.62, 0.16);
const vec3 LILAC = vec3(0.52, 0.40, 0.86);
const vec3 INK = vec3(1.0, 0.86, 0.52);

float ring(float d, float r, float wide) {
	return smoothstep(wide, wide * 0.5, abs(d - r));
}

void fragment() {
	vec2 p = spot(UV);
	// The striped border, unrolled from the corners inward.
	float rim = min(aspect - abs(p.x), 1.0 - abs(p.y));
	float band = smoothstep(0.105, 0.098, rim) * smoothstep(0.012, 0.018, rim);
	float run = fract((p.x + p.y) * 1.9 - 0.55 * t);
	float soft = 0.02;
	float amber = smoothstep(0.0, soft, run) * smoothstep(0.30, 0.30 - soft, run);
	float lilac = smoothstep(0.5, 0.5 + soft, run) * smoothstep(0.80, 0.80 - soft, run);
	vec3 col = mix(mix(PAPER, AMBER, amber), LILAC, lilac);
	// It is drawn round the frame, both ways from the top left.
	float reach = (p.x + aspect + p.y + 1.0) / (2.0 * aspect + 2.0);
	float alpha = band * smoothstep(0.0, 0.08, t * 5.0 - reach);
	alpha = max(alpha, 0.22 * exp(-rim * 9.0) * step(0.09, rim));

	// The postmark comes down from twice its size and stays.
	float fall = clamp((t - 0.14) / 0.10, 0.0, 1.0);
	float size = mix(2.0, 1.0, fall * fall);
	vec2 q = (p - vec2(aspect - 0.42, 0.60)) / size;
	q = mat2(vec2(cos(0.22), sin(0.22)), vec2(-sin(0.22), cos(0.22))) * q;
	float d = length(q);
	float ink = max(ring(d, 0.26, 0.016), ring(d, 0.165, 0.010));
	// Ticks round the rim, where the name of the post office goes.
	float turn = atan(q.y, q.x);
	ink = max(ink, smoothstep(0.032, 0.022, abs(d - 0.212)) * step(0.45, fract(turn * 3.8197)));
	// A crane's two wings in the middle.
	float wing = abs(q.y + 0.02 + 0.55 * abs(abs(q.x) - 0.045) - 0.03);
	ink = max(ink, smoothstep(0.022, 0.012, wing) * step(abs(q.x), 0.115));
	// The wavy lines that cancel the stamp, off to the left.
	float wave = q.y + 0.018 * sin(q.x * 26.0);
	float bars = smoothstep(0.014, 0.007, abs(abs(wave) - 0.05)) + smoothstep(0.014, 0.007, abs(abs(wave) - 0.15));
	ink = max(ink, bars * step(q.x, -0.28) * smoothstep(-0.80, -0.70, q.x));
	ink *= 0.75 + 0.25 * noise(q * 60.0);
	ink *= step(0.001, fall);
	col = mix(col, INK, step(alpha, ink));
	COLOR = vec4(col, frame(max(alpha, ink), UV));
}

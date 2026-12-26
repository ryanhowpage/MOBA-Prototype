shader_type canvas_item;
// Core Breach's kill effect: hazard stripes slide in along the edges of the
// screen and the blue glow of an open core rises behind them.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 YELLOW = vec3(0.95, 0.72, 0.10);
const vec3 INK = vec3(0.05, 0.055, 0.07);
const vec3 DEEP = vec3(0.02, 0.40, 0.58);
const vec3 BLUE = vec3(0.40, 0.88, 1.0);
const vec3 WHITE = vec3(0.92, 0.99, 1.0);

void fragment() {
	vec2 p = spot(UV);
	// How far in from the nearest edge, and the way along it.
	vec2 gap = vec2(aspect, 1.0) - abs(p);
	float in_ = min(gap.x, gap.y);
	float along = gap.x < gap.y ? p.y * sign(p.x) : -p.x * sign(p.y);
	float come = 1.0 - pow(1.0 - clamp(t / 0.30, 0.0, 1.0), 3.0);
	float wide = 0.085 * come;
	// The tape: slanted stripes that run round the frame and stop.
	float run = along * 5.5 + in_ * 5.5 + (1.0 - come) * 5.0;
	float stripe = smoothstep(0.46, 0.50, abs(fract(run) - 0.5) * 2.0);
	float tape = step(in_, wide);
	float lip = 1.0 - smoothstep(0.003, 0.010, abs(in_ - wide - 0.012));
	// The glow stands up from below and hangs in soft columns.
	float up = smoothstep(0.06, 0.55, t);
	float low = clamp(0.5 + 0.5 * p.y, 0.0, 1.0);
	float haze = exp(-max(in_ - wide, 0.0) * mix(9.0, 4.5, low * up));
	float sway = 0.65 + 0.35 * noise(vec2(p.x * 3.0 + t, p.y * 1.2 + t * 2.0));
	float glow = haze * sway * up * step(wide, in_);
	vec3 light = mix(INK, YELLOW, stripe) * tape * 0.95;
	light += mix(DEEP, BLUE, glow) * glow * 0.9 + WHITE * lip * up * 0.8;
	float shown = frame(0.85, UV);
	COLOR = vec4(min(light, vec3(1.0)) * shown, frame(max(tape * 0.85, glow * 0.5), UV));
}

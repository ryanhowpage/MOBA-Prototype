shader_type canvas_item;
// Total Eclipse's kill effect: the daylight at the edges of the screen goes
// dim, from sunset to night, and for one second the stars come out.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.018, 0.020, 0.050);
const vec3 DUSK = vec3(0.80, 0.42, 0.13);
const vec3 WHITE = vec3(0.95, 0.96, 1.0);

float stars(vec2 p, float size, float share, float at) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float pick = hash(cell + at);
	vec2 off = (vec2(hash(cell + 3.7 + at), hash(cell + 9.1 + at)) - 0.5) * 0.6;
	float d = length(f - off);
	// Each comes out in its own time and breathes a little.
	float out_ = smoothstep(0.22 + 0.18 * hash(cell + 5.0), 0.42 + 0.18 * hash(cell + 5.0), t);
	float glint = exp(-abs(f.x - off.x) * 30.0) * exp(-abs(f.y - off.y) * 8.0) + exp(-abs(f.y - off.y) * 30.0) * exp(-abs(f.x - off.x) * 8.0);
	return step(1.0 - share, pick) * out_ * (exp(-d * d / (size * size)) + glint * 0.35 * step(1.0 - share * 0.35, pick));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	vec2 p = spot(UV);
	// The shadow comes in from one side and passes over.
	float come = smoothstep(0.0, 0.30, t - 0.05 * (0.5 + 0.5 * q.x));
	float dark = smoothstep(1.02 - 0.32 * come, 1.10 - 0.18 * come, r + 0.03 * noise(p * 3.0));
	// Sunset all the way round, where the night begins.
	float rim = exp(-abs(r - mix(1.0, 0.80, come)) * 16.0) * (1.0 - 0.55 * come);
	float sky = stars(p * 9.0, 0.055, 0.42, 0.0) + 0.7 * stars(p * 17.0, 0.07, 0.30, 21.0);
	vec3 light = NIGHT * dark + DUSK * rim * 0.75 + WHITE * sky * smoothstep(0.72, 0.90, r);
	float shown = frame(0.85, UV);
	COLOR = vec4(min(light, vec3(1.0)) * shown, frame(max(dark * 0.85, rim * 0.45), UV));
}

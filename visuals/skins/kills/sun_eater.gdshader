shader_type canvas_item;
// Sun Eater's kill effect: the moon's edge slides in over the edges of the
// screen until only a ring of sun is left round the fight, with streamers
// blowing off it and one last bead of light.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.80, 0.30, 0.02);
const vec3 GOLD = vec3(1.0, 0.70, 0.20);
const vec3 WHITE = vec3(1.0, 0.95, 0.82);

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	// 1 along the ring, which follows the shape of the screen.
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	float close = smoothstep(0.0, 0.22, t);
	float ring = mix(1.12, 0.90, close) + 0.05 * smoothstep(0.5, 1.0, t);
	vec2 p = spot(UV);
	vec2 way = normalize(p + vec2(1e-5));
	float out_ = r - ring;
	// The corona: fine threads that lean and drift, longest at the corners.
	vec2 turn = way * 7.0;
	float threads = noise(turn * 1.6 + vec2(t * 0.8, out_ * 2.0)) * 0.6 + noise(turn * 5.0 + vec2(out_ * 5.0 - t * 2.0)) * 0.4;
	float streamers = exp(-max(out_, 0.0) * mix(26.0, 9.0, threads)) * step(0.0, out_);
	float glow = exp(-abs(out_) * 34.0);
	float line = 1.0 - smoothstep(0.002, 0.010, abs(out_));
	// The last bead of light, up and to the right.
	float bead = exp(-length(vec2((dot(way, normalize(vec2(1.0, -0.62))) - 1.0) * 60.0, out_ * 22.0)));
	vec3 light = DEEP * streamers * (0.35 + 0.9 * threads) + GOLD * (glow * 0.75 + streamers * 0.25) + WHITE * (line + bead * 1.2);
	float dark = smoothstep(-0.02, 0.06, out_) * 0.85;
	float a = frame(max(dark, glow * 0.3), UV);
	float shown = frame(0.85, UV);
	COLOR = vec4(min(light, vec3(1.0)) * shown * 0.9, a);
}

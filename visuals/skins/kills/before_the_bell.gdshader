shader_type canvas_item;
// Before The Bell's kill: checkered tape races once round the edge of the
// screen and snaps where its ends meet (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 SNOW = vec3(0.97, 0.98, 1.0);
const vec3 INK = vec3(0.04, 0.05, 0.08);
const vec3 GOLD = vec3(1.0, 0.84, 0.40);

// How far round the frame (0 to 1, from the middle of the bottom) a point is.
float lap_at(vec2 p) {
	vec2 q = p / vec2(aspect, 1.0);
	float round_ = 4.0 * (aspect + 1.0);
	float s;
	if (abs(q.x) > abs(q.y)) {
		s = q.x > 0.0 ? aspect + 1.0 - p.y : 3.0 * aspect + 3.0 + p.y;
	} else if (q.y < 0.0) {
		s = 2.0 * aspect + 2.0 - p.x;
	} else {
		s = p.x < 0.0 ? round_ + p.x : p.x;
	}
	return s / round_;
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = vec2(aspect, 1.0) - abs(p);
	float side = min(q.x, q.y);
	float lap = lap_at(p);
	float round_ = 4.0 * (aspect + 1.0);
	float run = 1.0 - pow(1.0 - clamp(t / 0.48, 0.0, 1.0), 1.8);
	float snap = clamp((t - 0.50) / 0.42, 0.0, 1.0);
	// The two ends whip back from the finish, at the bottom.
	float near = min(lap, 1.0 - lap);
	float whip = exp(-near * 9.0) * snap;
	float wave = 0.012 * sin(lap * 90.0 - t * 30.0) + whip * 0.13 * sin(near * 60.0 - t * 34.0);
	float mid = 0.115 + wave;
	float wide = 0.075;
	float off = side - mid;
	float torn = snap * 0.13 + 0.006 * sin(off * 160.0);
	float on = (1.0 - smoothstep(wide - 0.006, wide, abs(off))) * step(lap, run) * step(torn * step(0.001, snap), near + 0.0005);
	float squares = mod(floor(lap * round_ / wide) + step(0.0, off), 2.0);
	vec3 col = mix(INK, SNOW, squares);
	float hem = smoothstep(wide - 0.014, wide - 0.008, abs(off));
	col = mix(col, GOLD, hem);
	col *= 0.90 + 0.10 * cos(lap * 90.0 - t * 30.0);
	// What runs in front of it: light, in three thin trails.
	float behind = run - lap;
	float head = step(0.0, behind) * exp(-behind * 26.0) * (1.0 - smoothstep(0.42, 0.55, t));
	float trails = exp(-abs(off) * 60.0) + exp(-abs(off - 0.13) * 80.0) * 0.8;
	float glow = head * trails;
	col = mix(col, vec3(0.86, 0.97, 1.0), clamp(glow, 0.0, 0.8));
	// The burst of paper where it gives.
	vec2 c = p - vec2(0.0, 0.92);
	float far = length(c * vec2(0.55, 1.0));
	vec2 cell = floor(p * 26.0);
	float bit = step(0.80, hash(cell)) * step(length(fract(p * 26.0) - 0.5), 0.36);
	float burst = bit * snap * step(far, 0.10 + snap * 0.75) * step(snap * 0.35, far) * (1.0 - snap * 0.6);
	col = mix(col, hash(cell + 7.0) > 0.5 ? GOLD : SNOW, burst * (1.0 - on));
	COLOR.rgb = col;
	COLOR.a = frame(max(max(on, clamp(glow, 0.0, 0.9)), burst), UV);
}

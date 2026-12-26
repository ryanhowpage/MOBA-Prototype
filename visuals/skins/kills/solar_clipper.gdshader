shader_type canvas_item;
// Solar Clipper's kill: the sun comes up along the bottom of the screen and
// gold sails pass across it (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 GOLD = vec3(1.0, 0.76, 0.28);
const vec3 WHITE = vec3(1.0, 0.98, 0.88);
const vec3 DUSK = vec3(0.62, 0.36, 0.72);

// A square-rigged ship, 1 tall, standing on y = 0 round x = 0. Returns how
// much of it is here and how lit it is.
vec2 clipper(vec2 q) {
	float shape = 0.0;
	float light = 0.6;
	for (int m = 0; m < 3; m++) {
		float x = q.x - (float(m) - 1.0) * 0.34;
		float high = m == 1 ? 1.0 : 0.84;
		for (int s = 0; s < 3; s++) {
			float foot = 0.17 + 0.265 * float(s) * high;
			float v = (q.y - foot) / (0.24 * high);
			if (v < 0.0 || v > 1.0) {
				continue;
			}
			// Full of wind: it bulges the way she sails.
			float belly = 0.07 * sin(PI * v);
			float wide = mix(0.155, 0.125, v) * (1.0 - 0.16 * float(s));
			float here = smoothstep(wide + 0.008, wide - 0.004, abs(x - belly));
			shape = max(shape, here);
			light = mix(light, 0.62 + 0.38 * smoothstep(-wide, wide, x - belly) * (0.6 + 0.4 * sin(PI * v)), here);
		}
		shape = max(shape, smoothstep(0.011, 0.006, abs(x)) * step(0.0, q.y) * step(q.y, high + 0.03));
	}
	float hull = step(-0.02, q.y) * step(q.y, 0.15 + 0.10 * q.x * q.x) * step(abs(q.x + 0.05 * (0.15 - q.y)), 0.50 + 0.9 * (q.y - 0.06));
	light = mix(light, 0.25, hull * (1.0 - step(0.12, q.y)));
	return vec2(max(shape, hull), light);
}

void fragment() {
	vec2 p = spot(UV);
	float up = 1.0 - p.y; // 0 at the bottom of the screen
	float rise = 1.0 - pow(1.0 - clamp(t / 0.5, 0.0, 1.0), 3.0);

	// The horizon: a line that runs out from the middle, and the glow on it.
	float out_ = rise * (aspect + 0.4);
	float reach = smoothstep(out_, out_ - 0.5, abs(p.x));
	float line = exp(-abs(up - 0.055) * 60.0) * reach;
	float sky = exp(-max(up - 0.05, 0.0) * 5.5) * reach * 0.75;
	// The sun, half over the line, and its rays.
	vec2 q = vec2(p.x, up - mix(-0.20, 0.04, rise));
	float d = length(q);
	float sun = smoothstep(0.205, 0.195, d) * step(0.055, up);
	float ang = atan(q.x, q.y);
	float rays = smoothstep(0.35, 0.9, sin(ang * 26.0 + t * 1.5) * 0.5 + 0.5) * exp(-max(d - 0.2, 0.0) * 2.6) * 0.55 * rise;
	// Light on the water below the line.
	float water = step(up, 0.055) * (0.6 + 0.4 * noise(vec2(p.x * 26.0, up * 60.0 + t * 6.0))) * reach;
	// The sides of the screen catch the light, bottom first.
	float side = exp(-(aspect - abs(p.x)) * 6.0) * smoothstep(2.3 * rise + 0.1, 2.3 * rise - 0.9, up) * 0.6;

	float glow = max(max(line, sky), max(rays, max(water, side)));
	vec3 col = mix(DUSK, GOLD, smoothstep(0.10, 0.55, glow));
	col = mix(col, WHITE, clamp(line + sun * 0.85 + smoothstep(0.75, 1.0, water) * 0.5, 0.0, 1.0));
	float a = max(glow, sun);

	// Two ships pass, one each way.
	for (int i = 0; i < 2; i++) {
		float way = i == 0 ? 1.0 : -1.0;
		float x = p.x * way - mix(-1.5, -0.45, t) * (i == 0 ? 1.0 : 1.05);
		float size = i == 0 ? 0.40 : 0.33;
		vec2 ship = clipper(vec2(x, up - 0.05 - 0.008 * sin(t * 9.0 + float(i) * 2.0)) / size);
		float seen = ship.x * smoothstep(0.02, 0.2, t);
		col = mix(col, mix(vec3(0.55, 0.30, 0.10), vec3(1.0, 0.86, 0.46), ship.y), seen);
		a = max(a, seen);
	}
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}

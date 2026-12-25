shader_type spatial;
// Corvid's ground patterns: the shadows and tracks of her flock.
// Pattern numbers follow `grounds` in corvid.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The shadow of a crow, beak at +Y, wings beating with `beat`.
float crow(vec2 p, float size, float beat) {
	p /= size;
	float x = abs(p.x);
	float hull = 1.0 - smoothstep(0.8, 1.0, length(vec2(p.x*6.0, p.y*2.0)));
	float reach = 1.0 + 0.25*beat;
	float wing = step(x, reach)*(1.0 - smoothstep(0.2*(1.1 - x/reach) + 0.02, 0.2*(1.1 - x/reach) + 0.08, abs(p.y - 0.12 + x*x*0.45)));
	return max(hull, wing);
}

// One footprint: three toes and a spur.
float foot(vec2 p) {
	float m = line(p.x, 0.03)*step(abs(p.y), 0.14);
	m += line(abs(p.x) - (p.y + 0.02)*0.8, 0.03)*step(0.0, p.y)*step(p.y, 0.12);
	return m;
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		float m = 0.0;
		for (int i = 0; i < 4; i++) {
			m += foot(p - vec2(mod(float(i), 2.0)*0.36 - 0.18, float(i)*0.36 - 0.54));
		}
		return m;
	}
	if (pattern == 4) {
		// Three shadows for three hits.
		float slice = 6.2831853/3.0;
		float b = mod(a, slice) - slice*0.5;
		return crow(vec2(sin(b), cos(b))*r - vec2(0.0, 0.5), 0.3, 0.0);
	}
	// Shadows wheeling around the middle.
	float n = pattern == 1 ? 6.0 : (pattern == 2 ? 4.0 : 5.0);
	float slice = 6.2831853/n;
	float turn = a - t*(pattern == 2 ? -1.4 : 1.6);
	float b = mod(turn, slice) - slice*0.5;
	vec2 q = vec2(sin(b), cos(b))*r - vec2(0.0, 0.58);
	float m = crow(vec2(-q.y, q.x), 0.26, sin(t*18.0 + floor(turn/slice)*2.0));
	if (pattern == 3) {
		m += line(r - 0.24, 0.03) + line(abs(p.x) - abs(p.y), 0.03)*step(r, 0.2);
	}
	return m;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"

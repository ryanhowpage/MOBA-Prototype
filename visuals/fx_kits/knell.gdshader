shader_type spatial;
// Knell's ground patterns: rings of sound and candlelight on the deck.
// Pattern numbers follow `grounds` in knell.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Light thrown by a flame: soft in the middle, never quite still.
float candlelight(float r, float a, float t, float far) {
	float waver = 0.05*sin(t*5.0 + a*3.0) + 0.03*sin(t*11.0 - a*5.0);
	return pow(max(0.0, 1.0 - r/(far + waver)), 1.6);
}

// The outline of a bell, mouth down, `s` tall.
float bell(vec2 p, float s) {
	p /= s;
	float y = clamp((p.y + 0.5), 0.0, 1.0);
	float half_w = mix(0.22, 0.30, y) + 0.24*pow(y, 5.0);
	float side = line(abs(p.x) - half_w, 0.07)*step(-0.5, p.y)*step(p.y, 0.5);
	float ends = line(p.y - 0.5, 0.06)*step(abs(p.x), 0.56) + line(p.y + 0.5, 0.06)*step(abs(p.x), 0.22);
	float clapper = 1.0 - smoothstep(0.08, 0.13, length(p - vec2(0.0, 0.62)));
	return min(side + ends + clapper, 1.0);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Still water under the sound: rings left behind the front.
		float rings = pow(0.5 + 0.5*cos((r*7.0 - t*0.8)*TAU), 10.0);
		return rings*0.55*smoothstep(0.1, 0.5, r);
	}
	if (pattern == 2) {
		float ticks = step(0.80, r)*step(r, 0.86)*line(mod(a + t*0.05, TAU/12.0) - TAU/24.0, 0.05);
		return candlelight(r, a, t, 0.85) + ticks;
	}
	if (pattern == 3) {
		float wind = mod(a*2.0/TAU + r*2.0 - t*0.4, 1.0);
		return line(wind - 0.5, 0.13)*smoothstep(0.15, 0.35, r)*step(r, 0.85);
	}
	if (pattern == 4) {
		// Five bells round the light, one for each stroke.
		float seg = mod(a + TAU*0.25 + TAU/10.0, TAU/5.0) - TAU/10.0;
		vec2 q = vec2(sin(seg)*r, 0.60 - cos(seg)*r);
		return bell(q, 0.24) + 0.7*line(r - 0.38, 0.02) + 0.5*candlelight(r, a, t, 0.36);
	}
	return candlelight(r, a, t, 0.95) + 0.5*line(r - 0.8, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"

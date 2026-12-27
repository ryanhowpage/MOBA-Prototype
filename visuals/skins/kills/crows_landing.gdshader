shader_type canvas_item;
// Murder Of Crows: crows drop onto the bottom and top edges, turn their heads
// to look at you, and fly off.

#include "kill_frame.gdshaderinc"

const vec3 COAT = vec3(0.035, 0.038, 0.055);
const vec3 COLD = vec3(0.90, 0.94, 1.0);

float oval(vec2 p, vec2 at, vec2 size, float turn) {
	p -= at;
	float c = cos(turn);
	float s = sin(turn);
	p = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
	return (length(p / size) - 1.0) * min(size.x, size.y);
}

// The outside of one bird 1 unit tall sitting at the origin, up along +Y. It
// sits side on, facing the sign of `look`; `open` spreads the wings. y holds
// the eye.
vec2 crow(vec2 p, float look, float open, float flap) {
	vec2 q = vec2(p.x * sign(look), p.y);
	// Chest up and forward, tail down and back.
	float d = oval(q, vec2(-0.02, 0.40), vec2(0.30, 0.150), 0.85);
	vec2 back = q - vec2(-0.16, 0.24);
	vec2 way = normalize(vec2(-0.62, -0.60));
	float along = dot(back, way);
	d = min(d, max(abs(dot(back, vec2(-way.y, way.x))) - 0.050 - 0.06 * along, max(-along, along - 0.34)));
	// Two thin legs.
	d = min(d, max(min(abs(q.x - 0.02), abs(q.x - 0.10)) - 0.014, max(-q.y, q.y - 0.28)));
	vec2 h = q - vec2(0.18, 0.72);
	d = min(d, oval(h, vec2(0.0), vec2(0.130, 0.108), 0.15));
	// A long heavy bill, tipped down a little.
	float bill = max(abs(h.y + 0.01 + 0.26 * h.x) - 0.060 * (1.0 - clamp(h.x / 0.34, 0.0, 1.0)), max(-h.x, h.x - 0.32));
	d = min(d, bill);
	if (open > 0.02) {
		// Both wings up and out, their long feathers spread.
		vec2 w = vec2(abs(q.x + 0.02), q.y - 0.46);
		float wing = oval(w, vec2(0.36 * open, 0.20 * open * flap), vec2(0.40 * open, 0.13 * open), 0.55 * flap);
		wing += open * 0.030 * (1.0 + cos(w.x * 46.0)) * step(w.y, 0.55 * flap * w.x);
		d = min(d, wing);
	}
	float eye = length(h - vec2(0.035, 0.022)) + 0.035 * step(length(h - vec2(0.040, 0.022)), 0.014);
	return vec2(d, eye);
}

void fragment() {
	vec2 p = spot(UV);
	float shape = 0.0;
	float rim = 0.0;
	float eyes = 0.0;
	for (int side = 0; side < 2; side++) {
		float low = float(side);
		float tall = 0.42 - 0.08 * low;
		float gap = 0.36;
		// The top row hangs back: the birds there sit on the edge, upright.
		vec2 q = vec2(p.x + gap * 0.5 * low, side == 0 ? 1.0 - p.y : -(p.y + 1.0) + tall * 1.05 - 0.02);
		float home = floor(q.x / gap);
		for (int k = -1; k <= 1; k++) {
			float id = home + float(k);
			float seed = hash(vec2(id, 3.0 + low));
			if (seed < 0.14) {
				continue;
			}
			float size = tall * (0.82 + 0.28 * hash(vec2(id, 9.0 + low)));
			float start = 0.22 * seed;
			float go = 0.66 + 0.16 * hash(vec2(id, 5.0 + low));
			float down = smoothstep(start, start + 0.12, t);
			float off = smoothstep(go, go + 0.26, t);
			vec2 at = vec2((id + 0.5) * gap + 0.05 * (seed - 0.5) + (1.0 - down) * 0.3 * (seed - 0.5) + off * 0.8 * (seed - 0.5), (1.0 - down) * 0.32 + off * 0.5);
			float open = max(1.0 - down, smoothstep(0.0, 0.2, off));
			float turned = smoothstep(start + 0.18, start + 0.24, t);
			// Away from the middle at first, then round to it.
			float look = (at.x > 0.0 ? -1.0 : 1.0) * (seed > 0.7 ? turned * 2.0 - 1.0 + 0.001 : 1.0) * (1.0 - 0.45 * turned);
			vec2 c = crow((q - at) / size, look, open, sin(t * 60.0 + seed * 9.0));
			float on = smoothstep(0.012, -0.012, c.x);
			shape = max(shape, on);
			rim = max(rim, smoothstep(0.035, 0.0, abs(c.x)) );
			eyes = max(eyes, smoothstep(0.042, 0.026, c.y) * on * (0.4 + 0.6 * turned));
		}
	}
	float dusk = 0.35 * smoothstep(0.55, 1.0, max(abs(p.x) / aspect, abs(p.y)));
	vec3 col = mix(COAT, COLD, clamp(max(rim * 0.85, eyes), 0.0, 1.0));
	COLOR = vec4(col, frame(max(max(shape * 0.9, dusk), max(rim * 0.8, eyes)) * 1.25, UV));
}

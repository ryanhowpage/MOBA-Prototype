shader_type canvas_item;
// Edge Of The Map's kill: old map paper creeps in from the edges, and an ink
// serpent swims in the corner (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 PAPER = vec3(0.94, 0.85, 0.62);
const vec3 AGED = vec3(0.70, 0.50, 0.26);
const vec3 INK = vec3(0.10, 0.17, 0.52);

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// The serpent: loops of a wave above a waterline, a head at the front. `q`
// runs along it from its tail (0) to its head (1).
float serpent(vec2 q, float grown) {
	float body = 0.0;
	float x = q.x * 3.5;
	float arch = abs(sin(x * PI)) * 0.26 * smoothstep(-0.1, 0.35, q.x);
	float thick = 0.035 + 0.030 * smoothstep(0.0, 0.7, q.x);
	if (q.x > 0.0 && q.x < min(grown, 0.90)) {
		body = 1.0 - smoothstep(thick, thick + 0.014, abs(q.y - arch) * 0.62);
		// Scales, left open in the drawing, and the fins on its back.
		body *= 1.0 - 0.55 * step(0.72, fract(q.x * 34.0)) * step(abs(q.y - arch), thick);
		float fin = q.y - arch - thick * 1.5;
		body = max(body, step(0.0, fin) * step(fin, 0.085 * (1.0 - fract(q.x * 17.0))));
		body *= step(-0.01, q.y);
	}
	vec2 h = q - vec2(0.93, 0.30);
	float neck = 1.0 - smoothstep(0.042, 0.055, seg(q, vec2(0.86, 0.0), vec2(0.90, 0.28)));
	float skull = 1.0 - smoothstep(0.0, 0.012, length(h * vec2(1.0, 1.35)) - 0.065);
	float jaw = 1.0 - smoothstep(0.016, 0.028, min(seg(h, vec2(0.03, 0.01), vec2(0.16, 0.015)), seg(h, vec2(0.02, -0.03), vec2(0.13, -0.065))));
	float horn = 1.0 - smoothstep(0.008, 0.018, seg(h, vec2(-0.03, 0.04), vec2(-0.10, 0.13)));
	float eye = 1.0 - smoothstep(0.012, 0.018, length(h - vec2(0.018, 0.018)));
	float head = max(max(neck, skull), max(jaw, horn)) * (1.0 - eye);
	return max(body, head * smoothstep(0.86, 0.92, grown));
}

float waves(vec2 p) {
	float row = floor(p.y * 13.0);
	float x = p.x * 15.0 + row * 1.9;
	float y = fract(p.y * 13.0) - 0.5;
	return (1.0 - smoothstep(0.06, 0.16, abs(y - 0.26 * abs(sin(x)) + 0.12))) * step(0.55, fract(x / TAU + row * 0.37));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 e = abs(UV * 2.0 - 1.0);
	float rim = pow(pow(e.x, 5.0) + pow(e.y, 5.0), 0.2);
	float rough = 0.10 * (noise(p * 3.0) - 0.5) + 0.05 * (noise(p * 11.0) - 0.5) + 0.018 * (noise(p * 40.0) - 0.5);
	float creep = mix(1.12, 0.80, smoothstep(0.0, 0.42, t));
	// More of it in the corner where the serpent swims.
	float corner = exp(-dot(p - vec2(aspect, 1.0), p - vec2(aspect, 1.0)) * 1.5);
	float in_ = rim + rough - creep + corner * 0.16 * smoothstep(0.05, 0.4, t);
	float sheet = smoothstep(0.0, 0.010, in_);
	vec3 col = mix(PAPER, AGED, 0.55 * noise(p * 2.3) * noise(p * 7.0) + 0.75 * (1.0 - smoothstep(0.0, 0.05, in_)));
	// The map on it: waves, and a checked border by the edge.
	float ink = 0.55 * waves(p) * smoothstep(0.04, 0.09, in_);
	vec2 from = vec2(aspect, 1.0) - abs(p);
	float border = min(from.x, from.y);
	float along = from.x < from.y ? p.y : p.x;
	float check = step(0.022, border) * step(border, 0.040) * step(0.5, fract(along * 5.0));
	ink = max(ink, max(check, 1.0 - smoothstep(0.002, 0.005, min(abs(border - 0.020), abs(border - 0.042)))));
	vec2 q = (p - vec2(aspect - 1.02, 0.90)) / vec2(0.90, -0.62);
	float beast = serpent(q, smoothstep(0.12, 0.55, t) * 1.05);
	float clear_ = (1.0 - smoothstep(0.30, 0.42, abs(q.y - 0.16))) * step(-0.05, q.x) * step(q.x, 1.12);
	ink = max(ink * (1.0 - clear_ * smoothstep(0.1, 0.3, t)), beast);
	COLOR.rgb = mix(col, INK, clamp(ink, 0.0, 1.0));
	COLOR.a = frame(max(sheet, beast), UV);
}

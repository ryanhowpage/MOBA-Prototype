shader_type canvas_item;
// Rewound's kill effect: broken glass lies apart along the edges of the
// screen, flies back together piece by piece, and the last cracks close until
// the frame is whole.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 VIOLET = vec3(0.56, 0.36, 0.96);
const vec3 PALE = vec3(0.95, 0.92, 1.0);
const vec3 GILT = vec3(1.0, 0.80, 0.42);

// The nearest and second nearest of a jittered grid of points: the pieces.
// xy is the nearest piece's id, z the way to its border.
vec3 pane(vec2 q) {
	vec2 cell = floor(q);
	vec2 id = cell;
	float near_ = 9.0;
	float next = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 o = c + 0.5 + 0.42 * (vec2(hash(c), hash(c + 7.3)) * 2.0 - 1.0);
			float d = length(q - o);
			if (d < near_) {
				next = near_;
				near_ = d;
				id = c;
			} else if (d < next) {
				next = d;
			}
		}
	}
	return vec3(id, next - near_);
}

void fragment() {
	vec2 p = spot(UV);
	// How far apart everything still is, 1 to 0. All of it runs inward.
	float apart = 1.0 - smoothstep(0.05, 0.62, t);
	vec2 q = p * (3.4 + 1.1 * apart);
	vec3 piece = pane(q);
	float when = hash(piece.xy + 3.1);
	float loose = 1.0 - smoothstep(0.10 + 0.32 * when, 0.30 + 0.34 * when, t);
	// The gap round a piece shuts as it lands; a flash of gold runs along it.
	float gap = piece.z - 0.34 * loose;
	float glass = smoothstep(0.0, 0.05, gap);
	float seam = 1.0 - smoothstep(0.0, 0.07 + 0.05 * loose, abs(gap));
	float landed = smoothstep(0.02, 0.10, 1.0 - loose) * (1.0 - smoothstep(0.62, 0.82, t));
	float tone_ = 0.55 + 0.45 * hash(piece.xy + 9.0);
	float shine = smoothstep(0.35, 0.0, abs(fract((p.x - p.y) * 0.7 + 0.6 * hash(piece.xy) + 0.5 * loose) - 0.5));
	vec3 col = mix(VIOLET * tone_, PALE, 0.35 * shine);
	col = mix(col, mix(PALE, GILT, landed), seam);
	float a = 0.42 * glass + 0.75 * seam * mix(1.0, 0.0, smoothstep(0.66, 0.9, t));
	// Whole again: one clean line of gold round the frame.
	vec2 e = abs(UV * 2.0 - 1.0);
	float rim = smoothstep(0.93, 0.97, max(e.x, e.y));
	float whole = smoothstep(0.52, 0.68, t);
	col = mix(col, GILT, rim * whole);
	a = max(a * (1.0 - 0.5 * whole), 0.8 * rim * whole);
	COLOR = vec4(col, frame(a * 1.35, UV));
}

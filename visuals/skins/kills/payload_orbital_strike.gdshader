shader_type canvas_item;
// Orbital Strike's kill: a round gunsight closes on the edges of the screen, turns
// a notch and locks (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 GOLD = vec3(1.0, 0.76, 0.23);
const vec3 WHITE = vec3(1.0, 0.97, 0.86);
const vec3 DARK = vec3(0.07, 0.05, 0.02);

void fragment() {
	vec2 p = spot(UV);
	vec2 e = vec2(p.x / aspect, p.y);
	// An oval, so it follows the screen.
	float r = length(e);
	float close = 1.0 - pow(1.0 - clamp(t / 0.34, 0.0, 1.0), 3.0);
	float far = mix(1.55, 0.99, close);
	float turn = mix(0.9, 0.0, smoothstep(0.05, 0.40, t));
	float a = atan(e.y, e.x) + turn;
	float locked = smoothstep(0.36, 0.42, t);
	float ring = 1.0 - smoothstep(0.006, 0.012, abs(r - far));
	ring = max(ring, 1.0 - smoothstep(0.003, 0.008, abs(r - far - 0.075)));
	// Range marks round it, every sixth one long.
	float s = a / TAU * 72.0;
	float near = abs(fract(s) - 0.5) * 2.0;
	float long_ = mod(floor(s), 6.0) < 1.0 ? 0.075 : 0.035;
	float marks = step(0.80, near) * step(far, r) * step(r, far + long_);
	// Four heavy brackets on the diagonals, that bite when it locks.
	float b = abs(fract(a / TAU * 4.0) - 0.5) * 2.0;
	float jaw = mix(0.12, 0.05, locked);
	float brackets = step(0.62, 1.0 - b) * smoothstep(jaw + 0.040, jaw + 0.030, abs(r - far - jaw * 0.3)) * step(far - 0.02, r);
	brackets *= 1.0 - 0.55 * step(0.12, b) * step(b, 0.30);
	// The four lines that point in.
	float wires = (1.0 - smoothstep(0.003, 0.008, min(abs(p.x), abs(p.y)))) * step(far - mix(0.02, 0.10, locked), r);
	float ink = max(max(ring, marks), max(brackets, wires));
	float halo = exp(-abs(r - far) * 14.0) * 0.40;
	float shade = smoothstep(far, far + 0.05, r) * 0.55;
	vec3 col = mix(DARK, GOLD, clamp(halo, 0.0, 1.0));
	col = mix(col, mix(GOLD, WHITE, 0.25 + 0.45 * locked * (1.0 - smoothstep(0.42, 0.70, t))), ink);
	COLOR.rgb = col;
	COLOR.a = frame(max(max(ink, halo), shade), UV);
}

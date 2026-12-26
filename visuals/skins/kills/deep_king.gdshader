shader_type canvas_item;
// Deep King's kill: rows of teeth rise from the bottom of the screen and close
// from the top, with sea water behind them (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 SEA = vec3(0.05, 0.27, 0.42);
const vec3 LIT = vec3(0.30, 0.70, 0.84);
const vec3 IVORY = vec3(1.0, 0.98, 0.88);
const vec3 GUM = vec3(0.12, 0.20, 0.32);

// One row of teeth standing on the edge, `y` in from it. Returns how much of
// a tooth is here, and how light it is.
vec2 teeth(float x, float y, float count, float tall, float shift) {
	float cell = x * count + shift;
	float id = floor(cell);
	float u = fract(cell) - 0.5;
	float big = tall * (0.82 + 0.3 * hash(vec2(id, shift + 3.0)));
	// Hooked a little, broad at the root.
	float k = clamp(y / big, 0.0, 1.0);
	float lean = 0.12 * k * k * (hash(vec2(id, 8.0)) > 0.5 ? 1.0 : -1.0);
	float half_wide = 0.47 * pow(max(1.0 - k, 0.0), 0.72);
	float in_ = smoothstep(half_wide, half_wide - 0.05, abs(u - lean)) * step(y, big);
	float light = 0.72 + 0.28 * smoothstep(-0.1, 0.12, u - lean) - 0.35 * (1.0 - k) * (1.0 - k);
	return vec2(in_, light);
}

void fragment() {
	vec2 p = spot(UV);
	// The jaw is curved: the teeth at the sides stand further in.
	float bend = 0.20 * pow(abs(p.x) / aspect, 2.0);
	float up_low = 1.0 - pow(1.0 - clamp(t / 0.22, 0.0, 1.0), 3.0);
	float down_top = pow(clamp((t - 0.12) / 0.20, 0.0, 1.0), 2.0);
	float away = 0.25 * smoothstep(0.6, 1.0, t);
	float low = (1.0 - p.y) - bend - mix(-0.45, 0.0, up_low) + away;
	float top = (1.0 + p.y) - bend - mix(-0.45, 0.0, down_top) + away;

	float murk = edge(UV) * (0.5 + 0.3 * noise(p * vec2(2.5, 5.0) + vec2(0.0, t * 4.0)));
	vec3 col = mix(SEA, LIT, smoothstep(0.52, 0.8, noise(p * vec2(3.0, 8.0) + vec2(t * 2.0, 0.0))) * 0.7);
	float a = murk;
	for (int side = 0; side < 2; side++) {
		float y = side == 0 ? low : top;
		for (int row = 1; row >= 0; row--) {
			float back = float(row);
			vec2 tooth = teeth(p.x, y - 0.03 - 0.05 * back, 5.4 + 1.2 * back, 0.30 + 0.05 * back, 0.5 * back + float(side) * 0.37);
			vec3 paint = mix(IVORY, IVORY * vec3(0.62, 0.74, 0.80), back) * tooth.y;
			col = mix(col, paint, tooth.x);
			a = max(a, tooth.x);
		}
		float gum = smoothstep(0.085, 0.06, y + 0.02 * noise(vec2(p.x * 9.0, float(side))));
		col = mix(col, GUM, gum);
		a = max(a, gum);
	}
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}

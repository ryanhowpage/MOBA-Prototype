shader_type canvas_item;
// Silent Film's kill effect: the round black of an old film closes in from the
// edges, holds for a breath with dust and scratches on it, and opens again.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

void fragment() {
	vec2 p = spot(UV);
	float shut = smoothstep(0.02, 0.36, t) * (1.0 - smoothstep(0.58, 0.96, t));
	// An iris is round, stretched here to the shape of the screen.
	float far = length(p / vec2(aspect, 1.0)) / 1.4142;
	float open = mix(1.10, 0.66, shut);
	float black = smoothstep(open - 0.012, open + 0.012, far);
	float ring = 1.0 - smoothstep(0.0, 0.010, abs(far - open + 0.022));
	// Grain and scratches change a dozen times a second, all of them faint.
	float beat = floor(t * 12.0);
	float grain = hash(floor(p * 170.0) + beat);
	float lane = floor(p.x * 46.0);
	float scratch = step(0.965, hash(vec2(lane, beat))) * (1.0 - smoothstep(0.05, 0.16, abs(fract(p.x * 46.0) - 0.5)));
	float speck = smoothstep(0.90, 0.95, noise(p * 13.0 + beat * 5.0));
	vec3 col = vec3(0.025 + 0.05 * grain + 0.32 * scratch + 0.38 * speck);
	col = mix(col, vec3(0.88, 0.86, 0.82), ring * (1.0 - black * 0.3));
	float a = max(black * 1.5, max(ring * 0.9, 0.18 * scratch));
	COLOR = vec4(col, frame(a * 1.3, UV));
}

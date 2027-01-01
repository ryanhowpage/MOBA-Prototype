shader_type canvas_item;
// Mirror Queen's kill effect: a gilt mirror frame with thorns closes in from
// the edge of the screen, its glass catches the light once, and it opens again.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

// How far inside the frame's rounded rectangle p lies, 0 at its line.
float inside(vec2 p, float in_by) {
	vec2 b = vec2(aspect, 1.0) - in_by - 0.22;
	vec2 q = abs(p) - b;
	return 0.22 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0));
}

void fragment() {
	vec2 p = spot(UV);
	float shut = smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.66, 1.0, t));
	float d = inside(p, mix(-0.24, 0.10, shut));
	// Along the frame, for whatever repeats on it.
	float along = abs(p.x) * (1.0 / aspect) > abs(p.y) ? p.y : p.x;
	float wood = smoothstep(-0.115, -0.10, d) * (1.0 - smoothstep(0.0, 0.012, d));
	float round_ = clamp((d + 0.055) / 0.055, -1.0, 1.0);
	float bead = 0.5 + 0.5 * cos(along * 62.0);
	float light = 0.55 + 0.45 * round_ + 0.25 * bead * smoothstep(0.35, 0.0, abs(round_ - 0.2));
	vec3 gold = mix(vec3(0.38, 0.22, 0.05), vec3(1.0, 0.80, 0.36), clamp(light, 0.0, 1.0));
	gold += vec3(0.35, 0.30, 0.18) * smoothstep(0.16, 0.0, abs(round_ - 0.45));
	// Thorny briar wound along its inner lip.
	float wave = 0.030 * sin(along * 13.0);
	float stem = 1.0 - smoothstep(0.009, 0.015, abs(d - 0.028 - wave));
	float saw = fract(along * 6.5 + 0.2);
	float thorn = step(abs(saw - 0.5) * 0.30 + (d - 0.028 - wave), 0.062) * step(0.0, d - 0.028 - wave) * step(abs(saw - 0.5), 0.20);
	float briar = max(stem, thorn);
	// Outside the frame is the night; inside, one slow sheen crosses the glass.
	float out_ = 1.0 - smoothstep(-0.115, -0.10, d);
	float sheen = smoothstep(0.24, 0.0, abs((p.x + p.y * 0.6) / aspect - mix(-1.9, 1.9, t)));
	float star = smoothstep(0.985, 1.0, noise(p * 26.0)) * out_;
	vec3 col = mix(vec3(0.55, 0.70, 1.0), vec3(0.93, 0.96, 1.0), sheen);
	float a = (0.10 + 0.30 * sheen) * smoothstep(0.30, 0.0, d);
	col = mix(col, vec3(0.05, 0.08, 0.26) + star, out_);
	a = mix(a, 0.75, out_);
	col = mix(col, gold, wood);
	a = max(a, 0.85 * wood);
	col = mix(col, vec3(0.13, 0.08, 0.20) + 0.25 * vec3(1.0, 0.8, 0.4) * thorn, briar * (1.0 - wood));
	a = max(a, 0.85 * briar);
	COLOR = vec4(col, frame(a * 1.5, UV));
}
